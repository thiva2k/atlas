#!/usr/bin/env bash
# Bounded configuration ownership record. Never execute marker contents.
_git_fail() { log::error "$*; inspect the paths and retry the recorded action with atlasctl"; return 1; }
_git_path_ok() {
  [[ "$1" = /* && "$1" != *[[:cntrl:]]* && "$1" != *'"'* && "$1" != *'\'* ]] ||
    _git_fail 'Git paths must be absolute and contain no controls, quotes or backslashes'
}
_git_platform() {
  local detected
  detected="$(os::platform_detect)" || { _git_fail 'cannot establish Git platform'; return 1; }
  _GIT_PLATFORM="${detected//$'\t'/:}"
  case "$_GIT_PLATFORM" in
    fedora:44:x86_64:mutable|debian:13:x86_64:mutable|ubuntu:24.04:x86_64:mutable|ubuntu:26.04:x86_64:mutable) ;;
    *) _git_fail "unreviewed Git platform $_GIT_PLATFORM"; return 1 ;;
  esac
}
_git_resolve_executable() {
  local kind path
  kind="$(type -t git)" || return 1
  [ "$kind" = file ] || return 2
  path="$(type -P git)" || return 2
  readlink -f -- "$path"
}
_git_native_executable_present() { [ -e /usr/bin/git ] || [ -L /usr/bin/git ]; }
_git_select_source() {
  local rc owner package=git
  [[ "$_GIT_PLATFORM" != fedora:* ]] || package=git-core
  _GIT_SOURCE=absent; _GIT_EXECUTABLE=; _GIT_IDENTITY=none
  if _GIT_EXECUTABLE="$(_git_resolve_executable)"; then
    _git_path_ok "$_GIT_EXECUTABLE" || return 1
    [ -f "$_GIT_EXECUTABLE" ] && [ -x "$_GIT_EXECUTABLE" ] && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 "$_GIT_EXECUTABLE" --version >/dev/null 2>&1 || {
      _git_fail 'selected Git is broken; repair your Git executable first'; return 1; }
    if [ "$_GIT_EXECUTABLE" != /usr/bin/git ]; then
      _GIT_SOURCE=external
      return 0
    fi
    if os::native_pkg_probe "$package"; then :; else
      _git_fail 'native Git package cannot be verified; repair the native installation'; return 1
    fi
    if owner="$(os::native_pkg_owner /usr/bin/git)"; then :; else
      _git_fail 'native Git owner cannot be verified'; return 1
    fi
    case "$_GIT_PLATFORM:$owner" in
      fedora:44:x86_64:mutable:git-core.x86_64|debian:13:x86_64:mutable:git|debian:13:x86_64:mutable:git:amd64|ubuntu:24.04:x86_64:mutable:git|ubuntu:24.04:x86_64:mutable:git:amd64|ubuntu:26.04:x86_64:mutable:git|ubuntu:26.04:x86_64:mutable:git:amd64) ;;
      *) _git_fail "unexpected native Git owner $owner"; return 1 ;;
    esac
    _GIT_SOURCE=native; _GIT_IDENTITY="$owner"
    return 0
  else rc=$?; fi
  [ "$rc" -eq 1 ] || { _git_fail 'ambiguous Git command resolution'; return 1; }
  if _git_native_executable_present; then
    _git_fail 'native Git exists outside your PATH; put /usr/bin in PATH'; return 1
  fi
  if os::native_pkg_probe "$package"; then
    _git_fail 'Git package is installed but its executable is missing; repair it with your package manager'; return 1
  else rc=$?; fi
  [ "$rc" -eq 1 ] || { _git_fail 'Git package query failed; no installation attempted'; return 1; }
}
_git_hash() {
  if [ ! -e "$1" ] && [ ! -L "$1" ]; then printf 'absent\n'; return 0; fi
  local hash
  [ -f "$1" ] && [ ! -L "$1" ] && [ -O "$1" ] || return 1
  hash="$(sha256sum -- "$1")" || return 1
  printf '%s\n' "${hash%% *}"
}
_git_read_state() {
  local marker line key value size n=0
  marker="$(_git_install_marker)"
  _GIT_STATE=none
  _GIT_RECORD=()
  [ -e "$marker" ] || [ -L "$marker" ] || return 0
  [ -f "$marker" ] && [ ! -L "$marker" ] && [ -O "$marker" ] || { _git_fail 'unsafe Git state marker'; return 1; }
  _git_guard_parent "$(dirname -- "$marker")" || return 1
  size="$(stat -c %s -- "$marker")" || return 1
  if [ "$size" -eq 0 ]; then
    [[ "$_GIT_PLATFORM" = fedora:* ]] || { _git_fail 'legacy Git marker belongs to Fedora'; return 1; }
    _GIT_STATE=legacy; return 0
  fi
  [ "$size" -le 16384 ] && [ "$(stat -c %a -- "$marker")" = 600 ] || { _git_fail 'invalid Git marker size or mode (expected 600)'; return 1; }
  if IFS= read -r -d '' line < "$marker"; then _git_fail 'NUL in Git marker'; return 1; fi
  while IFS= read -r line; do
    n=$((n + 1))
    [ "${#line}" -le 4096 ] && [[ "$line" != *[[:cntrl:]]* && "$line" = *=* ]] || return 1
    key="${line%%=*}"; value="${line#*=}"
    case "$key" in schema|state|platform|source|native_identity|executable|fragment|global_config|fragment_before|fragment_after) ;; *) _git_fail 'unknown Git marker field'; return 1 ;; esac
    [ -z "${_GIT_RECORD[$key]+yes}" ] || { _git_fail 'duplicate Git marker field'; return 1; }
    _GIT_RECORD[$key]="$value"
  done < "$marker"
  [ -z "$line" ] || { _git_fail "unterminated Git marker record"; return 1; }
  [ "$n" -eq 10 ] && [ "${_GIT_RECORD[schema]:-}" = atlas-git-v1 ] || { _git_fail 'incomplete or unknown Git marker schema'; return 1; }
  for key in state platform source native_identity executable fragment global_config fragment_before fragment_after; do
    [ -n "${_GIT_RECORD[$key]:-}" ] || return 1
  done
  [ "${_GIT_RECORD[platform]}" = "$_GIT_PLATFORM" ] &&
    [ "${_GIT_RECORD[fragment]}" = "$(_git_fragment)" ] &&
    [ "${_GIT_RECORD[global_config]}" = "$_GIT_REAL" ] || { _git_fail 'Git marker platform or bound paths changed'; return 1; }
  for key in fragment_before fragment_after; do
    value="${_GIT_RECORD[$key]}"
    [[ "$value" = absent || "$value" =~ ^[0-9a-f]{64}$ ]] || return 1
  done
  _GIT_STATE="${_GIT_RECORD[state]}"
  case "$_GIT_STATE" in
    installing|updating) [[ "${_GIT_RECORD[fragment_after]}" =~ ^[0-9a-f]{64}$ ]] || return 1 ;;
    removing) [ "${_GIT_RECORD[fragment_after]}" = absent ] || return 1 ;;
    ready) [[ "${_GIT_RECORD[fragment_after]}" =~ ^[0-9a-f]{64}$ ]] && [ "${_GIT_RECORD[fragment_before]}" = "${_GIT_RECORD[fragment_after]}" ] || return 1 ;;
    *) _git_fail 'unknown Git transition'; return 1 ;;
  esac
  case "${_GIT_RECORD[source]}" in
    external) [ "${_GIT_RECORD[native_identity]}" = none ] && [ "${_GIT_RECORD[executable]}" != /usr/bin/git ] || return 1 ;;
    native) [ "${_GIT_RECORD[executable]}" = /usr/bin/git ] && [ "${_GIT_RECORD[native_identity]}" != none ] || return 1 ;;
    *) return 1 ;;
  esac
  _git_path_ok "${_GIT_RECORD[executable]}"
}
declare -A _GIT_RECORD=()
_git_source_matches() {
  case "$_GIT_STATE" in none|legacy) return 0 ;; esac
  [ "${_GIT_RECORD[source]}" = "$_GIT_SOURCE" ] &&
    [ "${_GIT_RECORD[native_identity]}" = "$_GIT_IDENTITY" ] &&
    [ "${_GIT_RECORD[executable]}" = "$_GIT_EXECUTABLE" ] || { _git_fail 'recorded Git source changed; restore the selected executable first'; return 1; }
}
_git_transition_matches() {
  local current
  case "$_GIT_STATE" in installing|updating|removing) ;;
    *) return 0 ;;
  esac
  current="$(_git_hash "$(_git_fragment)")" || return 1
  [ "$current" = "${_GIT_RECORD[fragment_before]}" ] || [ "$current" = "${_GIT_RECORD[fragment_after]}" ] || {
    _git_fail 'Git fragment diverged from the pending operation; preserve it and inspect before retry'; return 1; }
}
_git_write_state() {
  local state="$1" before="$2" after="$3" candidate
  candidate="$(mktemp "$(_git_install_marker).tmp.XXXXXX")" || return 1
  _git_track "$candidate"
  printf 'schema=atlas-git-v1\nstate=%s\nplatform=%s\nsource=%s\nnative_identity=%s\nexecutable=%s\nfragment=%s\nglobal_config=%s\nfragment_before=%s\nfragment_after=%s\n' \
    "$state" "$_GIT_PLATFORM" "$_GIT_SOURCE" "$_GIT_IDENTITY" "$_GIT_EXECUTABLE" "$(_git_fragment)" "$_GIT_REAL" "$before" "$after" > "$candidate" || return 1
  chmod 600 "$candidate" || return 1
  mv -fT -- "$candidate" "$(_git_install_marker)"
}
