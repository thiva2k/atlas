#!/usr/bin/env bash
MODULE_NAME="git"
MODULE_DESCRIPTION="Distributed version control: installs git and applies Atlas's global defaults."
MODULE_DEPENDS=()

# Absolute path to this module's directory (for its config/ fragment source).
_GIT_MODULE_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)" || return 1
source "$_GIT_MODULE_DIR/state.sh" || return 1

# --- module-local helpers ----------------------------------------------------

_git_fragment_dir() {
  printf '%s\n' "${ATLAS_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/atlas}/git"
}
_git_fragment() { printf '%s\n' "$(_git_fragment_dir)/gitconfig"; }
_git_install_marker() { printf '%s\n' "${ATLAS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/atlas}/installed/core-git"; }

# Match Git's single write target. Two implicit global files need explicit choice.
_git_xdg_config() { printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/git/config"; }
_git_config_file() {
  if [ -n "${GIT_CONFIG_GLOBAL+x}" ]; then printf '%s\n' "$GIT_CONFIG_GLOBAL"
  elif [ ! -e "$HOME/.gitconfig" ] && [ ! -L "$HOME/.gitconfig" ] && { [ -e "$(_git_xdg_config)" ] || [ -L "$(_git_xdg_config)" ]; }; then
    _git_xdg_config
  else printf '%s\n' "$HOME/.gitconfig"; fi
}

# True if our fragment path is already an include.path in ~/.gitconfig.
# Capture, then match with a here-string: `git config … | grep -q` lets grep close
# the pipe on its first match, git takes SIGPIPE (141), and under a hook's `pipefail`
# the pipeline reads as failed even when the include WAS present.
_git_include_present() {
  local paths; paths="$("$_GIT_EXECUTABLE" config --global --get-all include.path 2>/dev/null)" || return 1
  grep -qxF "$(_git_fragment)" <<<"$paths"
}

# The block we prepend. Git resolves config positionally and expands an include
# at the position of the directive, so this must come BEFORE the user's own
# sections: then anything they set below overrides our default (RFC-0001 §4.4).
# The path is quoted, as core/git's own writer would, so a `#` or `;` in it is not
# read as a comment.
_git_include_block() { printf '[include]\n\tpath = "%s"\n\n' "${1:-$(_git_fragment)}"; }

_git_global_config_mentions_fragment() {
  [ -r "$(_git_config_file)" ] || return 1
  grep -qF "$(_git_fragment)" "$(_git_config_file)"
}

_git_atlas_state_present() {
  [ -e "$(_git_install_marker)" ] || [ -L "$(_git_install_marker)" ] || [ -e "$(_git_fragment)" ] || [ -L "$(_git_fragment)" ] || _git_global_config_mentions_fragment
}

# True if the Atlas [include] is the first section of $1 (blanks/comments skipped).
_git_include_is_first() {
  local file="$1"
  [ -r "$file" ] || return 1
  # Inspect only two significant lines; config values never enter shell traces.
  # ARGV preserves the fragment literally, without awk -v escape decoding.
  awk '
    BEGIN { expected = "path = \"" ARGV[2] "\""; ARGC = 2 }
    /^[[:space:]]*([#;].*)?$/ { next }
    {
      gsub(/^[[:space:]]+|[[:space:]]+$/, "")
      if (++n == 1 && $0 != "[include]") exit 1
      if (n == 2) { matched = ($0 == expected); exit }
    }
    END { exit !matched }
  ' "$file" "$(_git_fragment)" || return 1
}

# Strip the supported legacy include forms pointing at our fragment: quoted or bare (an older Atlas wrote it bare via `git config --add`),
# `path=x` or `path = x`, and the inline `[include] path = x` form. The value is
# compared as a literal string, so a path with regex metacharacters is safe.
# `[includeIf …]` is deliberately NOT matched — it is a different section.
# Only called on input Git has already parsed successfully.
_git_strip_include() {
  local last newline=0
  last="$(tail -c 1 -- "$1")" || return 1
  [ -n "$last" ] || newline=1
  awk -v newline="$newline" -v frag="$(_git_fragment)" '
    function emit(s) {
      if (emitted) printf "%s\n", previous
      previous = s; emitted = 1
    }
    function value(s) {                       # "  path = \"x\" " -> x
      sub(/^[^=]*=[[:space:]]*/, "", s)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", s)
      if (s ~ /^".*"$/) s = substr(s, 2, length(s) - 2)
      return s
    }
    # Close the pending section. If our line was the ONLY thing in an [include]
    # section, the now-empty header goes too (with the blank line we wrote after
    # it) — otherwise `remove` would not be a clean revert. A section we did not
    # strip from is always emitted verbatim.
    function endsec(   i, start) {
      start = 1
      if (hdr != "" && stripped && !kept) {
        while (start <= nb && buf[start] ~ /^[[:space:]]*$/) start++
      } else if (hdr != "") {
        emit(hdr)
      }
      for (i = start; i <= nb; i++) emit(buf[i])
      hdr = ""; nb = 0; stripped = 0; kept = 0
    }
    /^[[:space:]]*\[/ {                       # any section header
      endsec()
      if ($0 ~ /^[[:space:]]*\[[Ii][Nn][Cc][Ll][Uu][Dd][Ee]\][[:space:]]*(path[[:space:]]*=.*)?$/) {
        insec = 1
        rest = $0
        if (sub(/^[[:space:]]*\[[^]]*\][[:space:]]*/, "", rest) && rest != "") {
          if (value(rest) == frag) { stripped = 1; next }   # inline: [include] path = frag
          kept = 1; emit($0); next                             # inline, someone else s
        }
        hdr = $0; next                        # hold: it may end up empty
      }
      insec = 0; emit($0); next                  # [includeIf …] and every other section
    }
    insec {
      if ($0 ~ /^[[:space:]]*path[[:space:]]*=/ && value($0) == frag) { stripped = 1; next }
      if ($0 ~ /^[[:space:]]*([#;].*)?$/) { buf[++nb] = $0; next }   # blank/comment: hold
      kept = 1                                # a real key: the section survives
      if (hdr != "") { emit(hdr); hdr = "" }
      for (i = 1; i <= nb; i++) emit(buf[i])
      nb = 0
      emit($0); next
    }
    { emit($0) }
    END { endsec(); if (emitted) printf "%s%s", previous, (newline ? "\n" : "") }
  ' "$1"
}

# A single EXIT safety net; explicit cleanup also reports failed unlink operations.
_GIT_CLEANUP=()
declare -A _GIT_LOCK_IDS=()
_git_cleanup() {
  local path index identity rc=0
  for index in "${!_GIT_CLEANUP[@]}"; do
    path="${_GIT_CLEANUP[$index]}"
    [ -n "$path" ] || continue
    if [ ! -e "$path" ] && [ ! -L "$path" ]; then _GIT_CLEANUP[$index]=; continue; fi
    if [ -n "${_GIT_LOCK_IDS[$path]+yes}" ]; then
      identity="$(stat -c %d:%i -- "$path")" || { rc=1; continue; }
      if [ "$identity" != "${_GIT_LOCK_IDS[$path]}" ]; then
        log::error "lock was replaced; leaving it untouched: $path"
        _GIT_CLEANUP[$index]=; rc=1; continue
      fi
    fi
    if rm -f -- "$path"; then _GIT_CLEANUP[$index]=; else rc=1; fi
  done
  if [ "$rc" -eq 0 ]; then _GIT_CLEANUP=(); _GIT_LOCK_IDS=(); fi
  return "$rc"
}
_git_track() {
  if [ -z "${_GIT_TRAP_SET:-}" ]; then trap '_git_cleanup' EXIT; _GIT_TRAP_SET=1; fi
  _GIT_CLEANUP+=("$1")
}
_git_refuse() {
  die "$ATLAS_EXIT_MODULE" "$1" 'Atlas will not modify conflicting Git configuration' \
    'inspect the reported paths, repair the conflict, then retry atlasctl install or update core/git'
}
# Check every existing directory component; never chmod existing user directories.
_git_guard_parent() {
  local path="$1" mode owner
  while [ "$path" != / ]; do
    if [ -e "$path" ] || [ -L "$path" ]; then
      [ -d "$path" ] && [ ! -L "$path" ] || { _git_fail "unsafe directory $path"; return 1; }
      mode="$(stat -c %a -- "$path")" && owner="$(stat -c %u -- "$path")" || return 1
      [ "$owner" = "$EUID" ] || [ "$owner" = 0 ] || { _git_fail "foreign directory $path"; return 1; }
      if (( (8#$mode & 0022) != 0 )); then
        [ "$owner" = 0 ] && (( (8#$mode & 01000) != 0 )) || { _git_fail "writable-by-others directory $path"; return 1; }
      fi
    fi
    path="$(dirname -- "$path")" || return 1
  done
}
_git_resolve_config() {
  local target
  if [ -z "${GIT_CONFIG_GLOBAL+x}" ] && { [ -e "$HOME/.gitconfig" ] || [ -L "$HOME/.gitconfig" ]; } &&
      { [ -e "$(_git_xdg_config)" ] || [ -L "$(_git_xdg_config)" ]; }; then
    _git_fail 'both ~/.gitconfig and XDG git/config exist; review their settings and explicitly select GIT_CONFIG_GLOBAL before retrying'
    return 1
  fi
  target="$(_git_config_file)"
  _git_path_ok "$target" && _git_path_ok "$(_git_fragment)" && _git_path_ok "$(_git_install_marker)" || return 1
  if [ -L "$target" ]; then
    [ -f "$target" ] || { _git_fail "dangling or nonregular config $target"; return 1; }
    _GIT_REAL="$(readlink -f -- "$target")" || return 1
  else _GIT_REAL="$target"; fi
  _git_path_ok "$_GIT_REAL"
}
_git_config() { GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 "$_GIT_EXECUTABLE" config "$@"; }
# Relative includes are resolved from the logical pathname Git opens. A staged
# file in a symlink target's different directory would observe different values.
_git_guard_include_origin() {
  local target keys key values value rc
  target="$(_git_config_file)"
  [ -L "$target" ] && [ "$(dirname -- "$target")" != "$(dirname -- "$_GIT_REAL")" ] || return 0
  if keys="$(_git_config --file "$_GIT_REAL" --name-only --get-regexp '^(include|includeif\..*)\.path$')"; then :
  else rc=$?; [ "$rc" -eq 1 ] && return 0; return 1; fi
  while IFS= read -r key; do
    values="$(_git_config --file "$_GIT_REAL" --get-all "$key")" || return 1
    while IFS= read -r value; do
      case "$value" in /*|'~/'*) ;;
        *) _git_fail 'relative include in a symlinked Git config has a different origin; use absolute include paths before retrying'; return 1 ;;
      esac
    done <<< "$values"
  done <<< "$keys"
}
_git_guard_config() {
  local path dir
  _git_resolve_config || _git_refuse 'unsupported global config path'
  for path in "$(_git_fragment)" "$(_git_install_marker)" "$_GIT_REAL"; do
    dir="$(dirname -- "$path")" || return 1
    _git_guard_parent "$dir" || _git_refuse "unsafe parent for $path"
    if [ -e "$path" ] || [ -L "$path" ]; then
      [ -f "$path" ] && [ ! -L "$path" ] && [ -O "$path" ] && [ -w "$path" ] || _git_refuse "unsafe file $path"
    fi
  done
  dir="$(dirname -- "$_GIT_REAL")" || return 1
  [ -d "$dir" ] && [ -w "$dir" ] || _git_refuse "global config parent is not writable: $dir"
  if [ -s "$_GIT_REAL" ]; then
    [ -n "$_GIT_EXECUTABLE" ] || _git_refuse 'make Git available before editing an existing global config'
    _git_config --file "$_GIT_REAL" --list >/dev/null 2>&1 || _git_refuse 'Git cannot parse the global config'
    _git_guard_include_origin || _git_refuse 'cannot safely preserve symlink-relative include semantics'
  fi
}
_git_lock() {
  local path="$1"
  if ! (umask 077; set -C; : > "$path") 2>/dev/null; then _git_refuse "lock already exists or cannot be created: $path"; fi
  _git_track "$path"
  _GIT_LOCK_IDS[$path]=unverifiable
  _GIT_LOCK_IDS[$path]="$(stat -c %d:%i -- "$path")" || return 1
}
_git_stage_config() {
  local block="$1" fragment="${2:-$(_git_fragment)}" dir paths rc
  dir="$(dirname -- "$_GIT_REAL")" || return 1
  _GIT_CANDIDATE="$(mktemp "$dir/.atlas-gitconfig.XXXXXX")" || return 1
  _git_track "$_GIT_CANDIDATE"
  if [ "$block" = with-block ]; then _git_include_block "$fragment" > "$_GIT_CANDIDATE" || return 1; fi
  if [ -f "$_GIT_REAL" ]; then
    _git_strip_include "$_GIT_REAL" >> "$_GIT_CANDIDATE" || return 1
    chmod --reference="$_GIT_REAL" "$_GIT_CANDIDATE" || return 1
  else chmod 600 "$_GIT_CANDIDATE" || return 1; fi
  _git_config --file "$_GIT_CANDIDATE" --includes --list >/dev/null 2>&1 || return 1
  # The with-block candidate points at a distinct staged fragment. Any remaining
  # live owned include is an unsupported legacy spelling, not user content to
  # silently duplicate (or leave dangling during remove).
  if paths="$(_git_config --file "$_GIT_CANDIDATE" --get-all include.path)"; then
    if grep -qxF "$(_git_fragment)" <<< "$paths"; then
      _git_fail 'an owned include uses unsupported syntax; normalize it to the documented include block before retrying'
      return 1
    fi
  else rc=$?; [ "$rc" -eq 1 ] || return 1; fi
}
_git_apply_identity() {
  local key input value rc diagnostic
  diagnostic="$(mktemp "$(dirname -- "$_GIT_REAL")/.atlas-git-query.XXXXXX")" || return 1
  _git_track "$diagnostic"
  for key in name email; do
    input="ATLAS_GIT_USER_${key^^}"
    value="$(env::get "$input" || true)"
    if [ -z "$value" ]; then log::warn "$input is unset; set it when you need a Git commit identity"; continue; fi
    if _git_config --file "$_GIT_CANDIDATE" --includes --get "user.$key" >/dev/null 2> "$diagnostic"; then rc=0; else rc=$?; fi
    [ ! -s "$diagnostic" ] || { _git_fail 'Git identity query produced a diagnostic'; return 1; }
    case "$rc" in
      0) ;;
      1) _git_config --file "$_GIT_CANDIDATE" "user.$key" "$value" || { _git_fail 'cannot write requested identity to candidate'; return 1; } ;;
      *) _git_fail 'Git identity query failed'; return 1 ;;
    esac
  done
}
_git_health() {
  [ "$_GIT_SOURCE" != absent ] || return 1
  [ -f "$(_git_fragment)" ] && [ ! -L "$(_git_fragment)" ] && [ -O "$(_git_fragment)" ] || return 1
  _git_include_present && _git_include_is_first "$_GIT_REAL" || return 1
  local resolved
  [ "$(_git_config --file "$(_git_fragment)" --get init.defaultBranch 2>/dev/null)" = main ] || return 1
  resolved="$("$_GIT_EXECUTABLE" config --global --includes --get-all init.defaultBranch 2>/dev/null)" || return 1
  grep -qxF main <<< "$resolved"
}
_git_inspect() {
  _git_platform && _git_resolve_config && _git_read_state && _git_select_source && _git_source_matches
}
module::check() {
  _git_atlas_state_present || return 1
  _git_inspect || return 1
  case "$_GIT_STATE" in ready|legacy|none) ;; *) _git_fail "incomplete Git operation: $_GIT_STATE"; return 1 ;; esac
  _git_health
}
module::verify() {
  if ! _git_atlas_state_present; then log::info 'core/git is not installed by Atlas; skipping verification'; return 0; fi
  module::check || { _git_fail 'managed Git configuration is incomplete or unhealthy'; return 1; }
}
_git_authorize() {
  local verb="$1"
  _git_read_state && _git_source_matches && _git_transition_matches || return 1
  case "$_GIT_STATE" in
    none)
      if _git_atlas_state_present; then _git_fail 'markerless Git remnants are not ownership authority; preserve and inspect them'; return 1; fi
      [ "$verb" = install ] || { _git_fail 'Git has no recorded installation'; return 1; } ;;
    installing) [ "$verb" = install ] || [ "$verb" = remove ] || { _git_fail 'resume pending install first'; return 1; } ;;
    updating) [ "$verb" = update ] || [ "$verb" = remove ] || { _git_fail 'resume pending update first'; return 1; } ;;
    removing) [ "$verb" = remove ] || { _git_fail 'repeat the remove hook to finish pending removal first'; return 1; } ;;
  esac
}
_git_mutate_locked() {
  local verb="$1" locked_real="$2" before after staged pending final
  _git_guard_config || return 1
  [ "$_GIT_REAL" = "$locked_real" ] || { _git_fail "global config target changed while locking"; return 1; }
  _git_select_source || return 1
  _git_authorize "$verb" || return 1
  if [ "$_GIT_SOURCE" = absent ]; then
    [ "$verb" = install ] && [ "$_GIT_STATE" = none ] || { _git_fail 'restore the missing Git executable before this operation'; return 1; }
    os::native_pkg_install git || { _git_fail 'Git package installation failed; retry after repairing the native failure'; return 1; }
    _git_select_source && [ "$_GIT_SOURCE" = native ] || { _git_fail 'installed Git did not validate'; return 1; }
  fi
  if [ "$verb" = install ] && [ "$_GIT_STATE" = ready ] && _git_health; then return 0; fi
  before="$(_git_hash "$(_git_fragment)")" || return 1
  if [ "$verb" = remove ]; then
    _git_stage_config without-block || return 1
    if [ "$_GIT_STATE" != removing ]; then _git_write_state removing "$before" absent || return 1; fi
    mv -fT -- "$_GIT_CANDIDATE" "$_GIT_REAL" || return 1
    # Recheck ownership bytes after removing only the include.
    [ "$(_git_hash "$(_git_fragment)")" = "$before" ] || return 1
    rm -f -- "$(_git_fragment)" || return 1
    rm -f -- "$(_git_install_marker)" || return 1
    log::info 'removed Atlas Git configuration; Git and your identity remain yours'
    return 0
  fi
  staged="$(mktemp "$(_git_fragment_dir)/.gitconfig.XXXXXX")" || return 1
  _git_track "$staged"
  cp -- "$_GIT_MODULE_DIR/config/gitconfig" "$staged" && chmod 600 "$staged" || return 1
  _git_config --file "$staged" --list >/dev/null 2>&1 || return 1
  after="$(_git_hash "$staged")" || return 1
  [ "$(_git_config --file "$staged" --get init.defaultBranch)" = main ] || return 1
  _git_stage_config with-block "$staged" || return 1
  if [ "$verb" = install ]; then _git_apply_identity || return 1; pending=installing; else pending=updating; fi
  # The staged include made parsing and identity reads observe the future fragment.
  # Restore the canonical live include without changing the remainder of the file.
  final="$(mktemp "$(dirname -- "$_GIT_REAL")/.atlas-gitconfig.XXXXXX")" || return 1
  _git_track "$final"
  _git_include_block > "$final" && tail -n +4 "$_GIT_CANDIDATE" >> "$final" &&
    chmod --reference="$_GIT_CANDIDATE" "$final" && mv -fT -- "$final" "$_GIT_CANDIDATE" || return 1
  _git_write_state "$pending" "$before" "$after" || return 1
  mv -fT -- "$staged" "$(_git_fragment)" || return 1
  mv -fT -- "$_GIT_CANDIDATE" "$_GIT_REAL" || return 1
  _git_health || { _git_fail 'published Git configuration did not verify; retry the pending action'; return 1; }
  _git_write_state ready "$after" "$after" || return 1
  if [ "$_GIT_SOURCE" = external ]; then log::info "using external Git $_GIT_EXECUTABLE; its installation and updates remain user-managed"; fi
}
_git_mutate() {
  local verb="$1" rc
  if [ "$verb" = remove ] && ! _git_atlas_state_present; then return 0; fi
  _git_inspect || _git_refuse "cannot validate Git source, marker or configuration paths"
  _git_guard_config || return 1
  _git_authorize "$verb" || return 1
  (umask 077; mkdir -p -- "$(dirname -- "$(_git_install_marker)")" "$(_git_fragment_dir)") || return 1
  _git_lock "$(_git_install_marker).lock" || return 1
  _git_lock "$_GIT_REAL.lock" || return 1
  if _git_mutate_locked "$verb" "$_GIT_REAL"; then rc=0; else rc=$?; fi
  _git_cleanup || { _git_fail 'Git temporary-file or lock cleanup failed'; return 1; }
  return "$rc"
}
module::install() { _git_mutate install; }
module::update() { _git_mutate update; }
module::remove() { _git_mutate remove; }
module::backup() { log::info 'nothing to back up: Git defaults are regenerable; user files are not Atlas-owned'; return 0; }
module::restore() { log::info 'nothing to restore: atlasctl install core/git regenerates Atlas defaults'; return 0; }
