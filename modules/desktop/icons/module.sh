#!/usr/bin/env bash
# desktop/icons - RFC-0018.
MODULE_NAME="icons"
MODULE_DESCRIPTION="Icons: installs Atlas-approved modern professional icon assets."
MODULE_DEPENDS=()

_ICONS_PACKAGE="papirus-icon-theme"
_icons_marker() { printf '%s\n' "${ATLAS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/atlas}/installed/desktop-icons"; }
_icons_package_installed() { os::pkg_installed "$1"; }
_icons_marker_init() { _ICONS_MARKER_STATE=absent; }
_icons_marker_load() {
  _icons_marker_init
  local marker="$(_icons_marker)" line key val seen_schema=0 seen_state=0
  [ -e "$marker" ] || return 0
  [ -f "$marker" ] && [ ! -L "$marker" ] && [ -r "$marker" ] || { log::error "Icons marker is not a readable regular file"; return 1; }
  [ "$(stat -c '%a' "$marker" 2>/dev/null)" = "600" ] || { log::error "Icons marker mode must be 600"; return 1; }
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"; [ -z "$line" ] && continue
    case "$line" in schema=1) seen_schema=1 ;; state=*) val="${line#state=}"; case "$val" in installing|installed|detached) _ICONS_MARKER_STATE="$val" ;; *) return 1 ;; esac; seen_state=1 ;; package=papirus-icon-theme) ;; *) log::error "Icons marker has invalid line: $line"; return 1 ;; esac
  done < "$marker"
  [ "$seen_schema" -eq 1 ] && [ "$seen_state" -eq 1 ] || { log::error "Icons marker is incomplete"; return 1; }
}
_icons_marker_write() {
  local state="$1" marker dir tmp
  marker="$(_icons_marker)"; dir="$(dirname "$marker")"
  mkdir -p "$dir" || return 1; chmod 700 "$dir" || return 1
  tmp="$(mktemp "$dir/.desktop-icons.XXXXXX")" || return 1
  { printf 'schema=1\nstate=%s\npackage=%s\n' "$state" "$_ICONS_PACKAGE"; } > "$tmp" || { rm -f "$tmp"; return 1; }
  chmod 600 "$tmp" || { rm -f "$tmp"; return 1; }
  mv -f "$tmp" "$marker" || { rm -f "$tmp"; return 1; }
}
module::check() { _icons_marker_load || return 1; [ "$_ICONS_MARKER_STATE" = installed ] || return 1; _icons_package_installed "$_ICONS_PACKAGE"; }
module::install() { os::is_fedora || { log::error "desktop/icons supports Fedora only"; return 1; }; _icons_marker_load || return 1; _icons_marker_write installing || return 1; _icons_package_installed "$_ICONS_PACKAGE" || os::dnf_install "$_ICONS_PACKAGE" || return 1; _icons_package_installed "$_ICONS_PACKAGE" || return 1; _icons_marker_write installed; }
module::verify() { _icons_marker_load || return 1; case "$_ICONS_MARKER_STATE" in absent) log::info "desktop/icons is not installed by Atlas"; return 0 ;; detached) return 0 ;; installing) return 1 ;; esac; _icons_package_installed "$_ICONS_PACKAGE"; }
module::update() { module::install; }
module::remove() { _icons_marker_load || return 1; case "$_ICONS_MARKER_STATE" in absent|detached) return 0 ;; esac; _icons_marker_write detached; }
module::backup() { log::info "nothing to back up: desktop/icons owns no user config"; }
module::restore() { log::info "nothing to restore: reinstall desktop/icons to reconstruct package intent"; }

# --- RFC-0030 activation, amended by RFC-0042 (kdeglobals [Icons] Theme -> Papirus-Dark) ---
_ICONS_ACT_VALUE="Papirus-Dark"
_ICONS_ACT_ABSENT="__ATLAS_ABSENT__"
_ICONS_ACT_CONFIRM_ABSENT="__ATLAS_ICONS_CONFIRM_ABSENT__"
_ICONS_CHANGEICONS="${ATLAS_ICONS_CHANGEICONS:-/usr/libexec/plasma-changeicons}"
_icons_act_marker() { printf '%s\n' "${ATLAS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/atlas}/activated/desktop-icons"; }
_icons_read() { kreadconfig6 --file kdeglobals --group Icons --key Theme --default "${1:-$_ICONS_ACT_ABSENT}"; }
# A recordable/restorable icon theme: one nonempty line; not a -qmljsdebugger=
# argument, which QCoreApplication drops from kwriteconfig6's argv even after --.
_icons_value_valid() { case "$1" in ''|*$'\n'*|*$'\r'*|-qmljsdebugger=*|--qmljsdebugger=*) return 1 ;; esac; }

# Ordinary-access preflight for the files the kdeglobals query may consult.
# KConfig returns success with a default or lower-priority value after an
# unreadable source, so the read status alone cannot prove what was read.
# <absolute candidate path>: 0 for a readable regular file, or for positive
# absence below searchable ancestors; 1 otherwise. No repair is attempted.
_icons_config_candidate_ok() {
  local file="$1" dir="${1%/*}"
  while [ -n "$dir" ] && [ "$dir" != / ]; do
    if [ -e "$dir" ] || [ -L "$dir" ]; then
      # Resolving this directory proves every ancestor was traversable.
      [ -d "$dir" ] && [ -x "$dir" ] || return 1
      break
    fi
    # A missing component before ".." is unresolved traversal, not absence.
    case "$dir" in */..) return 1 ;; esac
    dir="${dir%/*}"
  done
  if [ -e "$file" ]; then [ -f "$file" ] && [ -r "$file" ]; else [ ! -L "$file" ]; fi
}
# Roots follow Qt: an absolute XDG_CONFIG_HOME kept raw (the reader resolves it
# physically), else $HOME/.config; absolute XDG_CONFIG_DIRS entries cleaned
# lexically like QDir::cleanPath, else /etc/xdg. /etc/kde5rc unless KDE_SKIP_KDERC
# is set at all (KConfig tests presence, so an empty value also skips it).
_icons_config_access_ok() {
  local home_root entry root file found=0
  local -a dirs=() roots=()
  case "${XDG_CONFIG_HOME:-}" in
    /*) home_root="$XDG_CONFIG_HOME" ;;
    *) case "${HOME:-}" in
         /*) home_root="$HOME/.config" ;;
         *) log::error "cannot locate the KDE configuration: XDG_CONFIG_HOME is not an absolute path and HOME is not absolute — set HOME or XDG_CONFIG_HOME to an absolute directory and retry"; return 1 ;;
       esac ;;
  esac
  case "$home_root${XDG_CONFIG_DIRS:-}" in *$'\n'*|*$'\r'*)
    log::error "XDG_CONFIG_HOME, HOME or XDG_CONFIG_DIRS contains a line break — fix the environment and retry"; return 1 ;;
  esac
  roots+=("$home_root")
  IFS=: read -r -a dirs <<< "${XDG_CONFIG_DIRS:-}"
  for entry in "${dirs[@]}"; do
    case "$entry" in /*) ;; *) continue ;; esac
    root="$(realpath -ms -- "$entry")" || { log::error "cannot resolve XDG_CONFIG_DIRS entry $entry — fix XDG_CONFIG_DIRS, then retry"; return 1; }
    roots+=("$root"); found=1
  done
  [ "$found" = 1 ] || roots+=(/etc/xdg)
  for root in "${roots[@]}"; do
    for file in "$root/kdeglobals" "$root/system.kdeglobals"; do
      _icons_config_candidate_ok "$file" || {
        log::error "KDE configuration $file cannot be read safely (unreadable, not a regular file, a dangling link, or below an inaccessible, non-directory or unresolved '..' path) — make it a readable file or remove it, fix its parent directories, then retry"
        return 1
      }
    done
  done
  if [ -z "${KDE_SKIP_KDERC+set}" ]; then
    _icons_config_candidate_ok /etc/kde5rc || { log::error "KDE configuration /etc/kde5rc cannot be read safely — ask an administrator to fix it, then retry"; return 1; }
  fi
}
# Prints the exact current icon theme (or the absent sentinel) with no trailing
# newline; fails on any doubtful read. Messages stay neutral about what changed:
# callers say whether a write already happened.
_icons_capture() {
  local value confirmed
  _icons_config_access_ok || return 1
  # Preserve terminal value newlines until validation; strip only KConfig's own.
  value="$(_icons_read && printf '\034')" || {
    log::error "failed to read the icon theme — repair the read error, then retry"; return 1;
  }
  value="${value%$'\034'}"; value="${value%$'\n'}"
  _icons_value_valid "$value" || {
    log::error "the current icon theme name is empty, multi-line or a Qt debugger option, so Atlas cannot record or restore it — select another icon theme, then retry"; return 1;
  }
  if [ "$value" = "$_ICONS_ACT_ABSENT" ]; then
    confirmed="$(_icons_read "$_ICONS_ACT_CONFIRM_ABSENT" && printf '\034')" || {
      log::error "failed to confirm that no icon theme is set — repair the read error, then retry"; return 1;
    }
    confirmed="${confirmed%$'\034'}"; confirmed="${confirmed%$'\n'}"
    [ "$confirmed" = "$_ICONS_ACT_CONFIRM_ABSENT" ] || {
      log::error "the icon theme uses the reserved name $_ICONS_ACT_ABSENT or changed during the read — select another icon theme or retry after the change finishes"; return 1;
    }
  fi
  printf '%s' "$value"
}
# plasma-changeicons and kwriteconfig6 can exit 0 without saving, so read the
# effective value back once before any terminal record; it must match exactly
# (confirmed absence only for an absent prior). $2 is the record state kept on
# failure. One read at one moment: not a durability or atomic guarantee.
_icons_verify_saved() {
  local saved
  saved="$(_icons_capture)" || { log::error "could not confirm the icon theme after writing it; the setting may already have been written, and the activation record was kept in state $2 with the recorded prior — fix the reported problem, then rerun the same command"; return 1; }
  [ "$saved" = "$1" ] || { log::error "KDE reported success, but the icon theme reads back as '$saved' instead of '$1'; the setting may already have been written, and the activation record was kept in state $2 with the recorded prior — make sure the directory holding kdeglobals is writable and no system kdeglobals sets [Icons] Theme, then rerun the same command"; return 1; }
}
_icons_act_init() { _ICONS_ACT_STATE=absent; _ICONS_ACT_PRIOR=; }
_icons_act_load() {
  _icons_act_init
  local marker line key val seen_schema=0 seen_state=0 seen_prior=0
  marker="$(_icons_act_marker)"; [ -e "$marker" ] || return 0
  [ -f "$marker" ] && [ ! -L "$marker" ] && [ -r "$marker" ] || { log::error "icons activation marker not a readable regular file: $marker"; return 1; }
  [ "$(stat -c '%a' "$marker" 2>/dev/null)" = "600" ] || { log::error "icons activation marker mode must be 600: $marker"; return 1; }
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"; [ -z "$line" ] && continue
    case "$line" in *=*) key="${line%%=*}"; val="${line#*=}" ;; *) log::error "icons activation marker invalid line: $line"; return 1 ;; esac
    case "$key" in
      schema) [ "$val" = 1 ] || { log::error "icons activation schema unsupported: $val"; return 1; }; seen_schema=1 ;;
      state) case "$val" in activating|active|inactive) _ICONS_ACT_STATE="$val" ;; *) log::error "icons activation state invalid: $val"; return 1 ;; esac; seen_state=1 ;;
      prior_icontheme) _ICONS_ACT_PRIOR="$val"; seen_prior=1 ;;
      *) log::error "icons activation marker unknown key: $key"; return 1 ;;
    esac
  done < "$marker"
  [ "$seen_schema" -eq 1 ] && [ "$seen_state" -eq 1 ] || { log::error "icons activation marker missing schema/state"; return 1; }
  case "$_ICONS_ACT_STATE" in
    inactive) [ "$seen_prior" -eq 0 ] || { log::error "icons activation marker has prior under inactive"; return 1; } ;;
    activating|active)
      [ "$seen_prior" -eq 1 ] && [ -n "$_ICONS_ACT_PRIOR" ] || { log::error "icons activation marker missing prior under $_ICONS_ACT_STATE"; return 1; }
      _icons_value_valid "$_ICONS_ACT_PRIOR" || { log::error "icons activation marker prior_icontheme is not a restorable icon theme name; the record was left unchanged — select an icon theme yourself, then delete $marker to disown"; return 1; } ;;
  esac
}
_icons_act_write() {
  local state="$1" prior="${2:-}" marker dir tmp
  marker="$(_icons_act_marker)"; dir="$(dirname "$marker")"
  mkdir -p "$dir" || return 1; chmod 700 "$dir" || return 1
  tmp="$(mktemp "$dir/.desktop-icons.act.XXXXXX")" || return 1
  { printf 'schema=1\nstate=%s\n' "$state"; case "$state" in activating|active) printf 'prior_icontheme=%s\n' "$prior" ;; esac; } > "$tmp" || { rm -f "$tmp"; return 1; }
  chmod 600 "$tmp" || { rm -f "$tmp"; return 1; }; mv -f "$tmp" "$marker" || { rm -f "$tmp"; return 1; }
}
module::activate() {
  _icons_marker_load || return 1
  [ "$_ICONS_MARKER_STATE" = installed ] || { log::error "desktop/icons is not installed; run 'atlas install desktop/icons' before activating"; return 1; }
  { command -v kreadconfig6 && command -v kwriteconfig6; } >/dev/null 2>&1 || { log::error "kreadconfig6/kwriteconfig6 not found"; return 1; }
  [ -x "$_ICONS_CHANGEICONS" ] || { log::error "plasma-changeicons not found at $_ICONS_CHANGEICONS; cannot activate icons"; return 1; }
  _icons_act_load || return 1
  local current; current="$(_icons_capture)" || { log::error "no icon setting or activation record was changed"; return 1; }
  if [ "$_ICONS_ACT_STATE" = active ]; then
    [ "$current" = "$_ICONS_ACT_VALUE" ] && { log::info "Papirus-Dark icons already active"; return 0; }
    log::error "icon theme changed since activation (now: $current); refusing to clobber — delete $(_icons_act_marker) to disown"; return 1
  fi
  local prior="$_ICONS_ACT_PRIOR"; [ -n "$prior" ] || prior="$current"
  _icons_act_write activating "$prior" || return 1
  # RFC-0042: Qt's offscreen platform without GLX, for this one command only.
  QT_QPA_PLATFORM=offscreen QT_QPA_OFFSCREEN_NO_GLX=1 "$_ICONS_CHANGEICONS" "$_ICONS_ACT_VALUE" >/dev/null 2>&1 || { log::error "plasma-changeicons failed to apply the Atlas icon theme; the setting may already have changed, and the activation record was kept in state activating with the recorded prior — fix the reported problem, then rerun the same command"; return 1; }
  _icons_verify_saved "$_ICONS_ACT_VALUE" activating || return 1
  _icons_act_write active "$prior" || return 1
  log::info "Papirus-Dark icons activated (applies live or on next login; prior recorded: $prior)"
}
module::deactivate() {
  _icons_act_load || return 1
  case "$_ICONS_ACT_STATE" in absent|inactive) log::info "desktop/icons is not activated by Atlas"; return 0 ;; esac
  command -v kwriteconfig6 >/dev/null 2>&1 || { log::error "kwriteconfig6 not found"; return 1; }
  local current prior="$_ICONS_ACT_PRIOR"; current="$(_icons_capture)" || { log::error "no icon setting or activation record was changed"; return 1; }
  if [ "$_ICONS_ACT_STATE" = active ] && [ "$current" != "$_ICONS_ACT_VALUE" ]; then
    if [ "$current" = "$prior" ]; then _icons_act_write inactive || return 1; log::info "icons already restored to $prior; marked inactive"; return 0; fi
    log::error "icon theme changed since activation (now: $current); refusing to restore — delete $(_icons_act_marker) to disown"; return 1
  fi
  if [ "$prior" = "$_ICONS_ACT_ABSENT" ]; then
    kwriteconfig6 --file kdeglobals --group Icons --key Theme --delete "" >/dev/null 2>&1 || { log::error "kwriteconfig6 failed to remove the Theme key; the setting may already have changed, and the activation record was kept in state $_ICONS_ACT_STATE with the recorded prior — fix the reported problem, then rerun the same command"; return 1; }
  else
    # RFC-0042: kwriteconfig6 writes the name exactly; "--" keeps option-like
    # names (e.g. --delete, -dash) a literal value.
    kwriteconfig6 --file kdeglobals --group Icons --key Theme -- "$prior" >/dev/null 2>&1 || { log::error "kwriteconfig6 failed to restore prior icon theme '$prior'; the setting may already have changed, and the activation record was kept in state $_ICONS_ACT_STATE with the recorded prior — fix the reported problem, then rerun the same command"; return 1; }
  fi
  _icons_verify_saved "$prior" "$_ICONS_ACT_STATE" || return 1
  _icons_act_write inactive || return 1
  log::info "desktop/icons deactivated; restored $prior (applies at next login)"
}
