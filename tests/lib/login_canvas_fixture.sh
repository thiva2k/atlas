#!/usr/bin/env bash
# Private environment shared by login-canvas lifecycle and activation tests.
login_canvas_test_home() {
  _LC_TEST_HOME="$(mktemp -d "${TMPDIR:-/tmp}/atlas-login-canvas.XXXXXX")" || return 1
  export HOME="$_LC_TEST_HOME"
  trap 'command rm -rf -- "$_LC_TEST_HOME"' EXIT
  export XDG_CONFIG_HOME="$HOME/.config" XDG_CONFIG_DIRS="$HOME/config-dirs"
  export XDG_DATA_HOME="$HOME/.local/share" XDG_DATA_DIRS="$HOME/data-dirs"
  export XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache"
  export XDG_RUNTIME_DIR="$HOME/runtime" GNUPGHOME="$HOME/gnupg" TMPDIR="$HOME/tmp"
  export ATLAS_STATE_DIR="$XDG_STATE_HOME/atlas"
  export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/no-session-bus"
  export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/no-system-bus"
  unset DISPLAY WAYLAND_DISPLAY DBUS_STARTER_ADDRESS DBUS_STARTER_BUS_TYPE
  unset SESSION_MANAGER XAUTHORITY SSH_AUTH_SOCK GPG_AGENT_INFO
  mkdir -p "$XDG_CONFIG_HOME" "$XDG_CONFIG_DIRS" "$XDG_DATA_HOME" "$XDG_DATA_DIRS" \
    "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$XDG_RUNTIME_DIR" "$GNUPGHOME" "$TMPDIR" || return 1
  chmod 700 "$XDG_RUNTIME_DIR" "$GNUPGHOME" "$TMPDIR" || return 1
}

lc_ok() { if "$@"; then return 0; else return 1; fi; }
lc_fails() { if "$@"; then return 1; else LC_FAILURE_STATUS=$?; return 0; fi; }

# Raw per-key files preserve present-empty values and terminal line breaks.
# The config path itself models the file whose access KConfig must establish.
login_canvas_safety_fixture() {
  login_canvas_test_home || return 1
  export ATLAS_LOGIN_CANVAS_SYSTEM_ASSET="$HOME/system/atlas-login-canvas.png"
  source "$ATLAS_ROOT/internal/error.sh" || return 1
  source "$ATLAS_ROOT/internal/log.sh" || return 1
  source "$ATLAS_ROOT/internal/os.sh" || return 1
  source "$ATLAS_ROOT/modules/desktop/login-canvas/module.sh" || return 1
  mkdir -p "$HOME/source" "$HOME/etc" "$HOME/keys" || return 1
  cp "$ATLAS_ROOT/modules/desktop/login-canvas/assets/atlas-login-canvas.png" "$HOME/source/asset.png" || return 1
  LC_CONF="$HOME/etc/plasmalogin.conf"
  LC_READ_LOG="$HOME/read.log" LC_WRITE_LOG="$HOME/write.log" LC_FAULT_LOG="$HOME/fault.log"
  LC_PRIVILEGE_LOG="$HOME/privilege.log"
  : > "$LC_CONF" || return 1
  : > "$LC_READ_LOG" || return 1
  : > "$LC_WRITE_LOG" || return 1
  : > "$LC_FAULT_LOG" || return 1
  : > "$LC_PRIVILEGE_LOG" || return 1
  os::is_fedora() { return 0; }
  os::is_root() { [ "${LC_ROOT:-1}" = 1 ]; }
  sudo() {
    if [ "${1:-}" = -n ]; then shift; fi
    printf '%s\n' "$*" >> "$LC_PRIVILEGE_LOG" || return 1
    local arg
    case "${1:-}" in
      true|test|kreadconfig6|kwriteconfig6) ;;
      install|rm)
        for arg in "$@"; do
          case "$arg" in /*) case "$arg" in "$HOME"/*) ;; *) return 96 ;; esac ;; esac
        done ;;
      *) return 97 ;;
    esac
    "$@"
  }
  _login_canvas_asset_source() { printf '%s\n' "$HOME/source/asset.png"; }
  _login_canvas_conf_file() { printf '%s\n' "$LC_CONF"; }
  kreadconfig6() {
    local key= default= file=
    while [ "$#" -gt 0 ]; do
      case "$1" in
        --key) key="$2"; shift 2 ;;
        --default) default="$2"; shift 2 ;;
        --file) file="$2"; shift 2 ;;
        *) shift ;;
      esac
    done
    [ "$file" = "$LC_CONF" ] || return 91
    case "$key" in WallpaperPluginId) key=plugin ;; Image) key=image ;; *) return 92 ;; esac
    printf '%s %s\n' "$key" "$default" >> "$LC_READ_LOG" || return 1
    if [ "${LC_READ_FAIL_KEY:-}" = "$key" ]; then
      printf 'read-%s\n' "$key" >> "$LC_FAULT_LOG" || return 1
      printf '%s' "${LC_READ_FAIL_OUTPUT:-}"
      return 73
    fi
    if [ "${LC_CONFIRM_KEY:-}" = "$key" ] && [ "$default" != __ATLAS_ABSENT__ ]; then
      printf 'confirm-%s\n' "$key" >> "$LC_FAULT_LOG" || return 1
      case "${LC_CONFIRM_FAULT:-}" in
        failure) printf 'plausible\n'; return 74 ;;
        changed) printf 'changed-during-read\n'; return 0 ;;
      esac
    fi
    if [ "${LC_DEFAULT_ONLY:-0}" = 1 ]; then printf '%s\n' "$default"; return 0; fi
    if [ -e "$HOME/keys/$key" ]; then command cat "$HOME/keys/$key" || return 1
    else printf '%s' "$default"; fi
    printf '\n'
  }
  kwriteconfig6() {
    local key= file= value= delete=0
    while [ "$#" -gt 0 ]; do
      case "$1" in
        --key) key="$2"; shift 2 ;;
        --file) file="$2"; shift 2 ;;
        --group|--type) shift 2 ;;
        --delete) delete=1; shift ;;
        *) value="$1"; shift ;;
      esac
    done
    [ "$file" = "$LC_CONF" ] || return 93
    case "$key" in WallpaperPluginId) key=plugin ;; Image) key=image ;; *) return 94 ;; esac
    printf 'config %s %s\n' "$key" "$delete" >> "$LC_WRITE_LOG" || return 1
    if [ "$delete" = 1 ]; then command rm -f -- "$HOME/keys/$key"
    else printf '%s' "$value" > "$HOME/keys/$key"; fi
  }
  install() {
    local dest="${!#}"
    case "$dest" in "$HOME"/*) ;; *) return 95 ;; esac
    printf 'copy %s\n' "$dest" >> "$LC_WRITE_LOG" || return 1
    command install "$@"
  }
  # Model effective access denial even if the test process itself runs as root.
  test() {
    if { [ "${1:-}" = -r ] || [ "${1:-}" = -x ]; } && [ "${2:-}" = "${LC_DENY_PATH:-}" ]; then
      printf 'access-denied\n' >> "$LC_FAULT_LOG" || return 1
      return 1
    fi
    builtin test "$@"
  }
  cmp() {
    if [ "${LC_COMPARE_FAIL:-0}" = 1 ]; then
      printf 'compare-error\n' >> "$LC_FAULT_LOG" || return 1
      printf 'plausible stdout\n'
      return 2
    fi
    command cmp "$@"
  }
}

lc_seed() {
  lc_ok module::install || return 1
  printf '%s' org.kde.slideshow > "$HOME/keys/plugin" || return 1
  printf '%s' /prior.jpg > "$HOME/keys/image" || return 1
  case "$1" in
    absent) ;;
    inactive) _login_canvas_act_write inactive || return 1 ;;
    activating)
      _login_canvas_act_write activating org.kde.slideshow /prior.jpg || return 1
      printf '%s' org.kde.image > "$HOME/keys/plugin" || return 1 ;;
    active) lc_ok module::activate || return 1 ;;
    *) return 1 ;;
  esac
}

lc_snapshot() {
  mkdir -p "$HOME/before" || return 1
  cp -a "$HOME/keys" "$HOME/before/keys" || return 1
  local path name
  for name in marker system; do
    case "$name" in marker) path="$(_login_canvas_act_marker)" ;; system) path="$(_login_canvas_system_asset)" ;; esac
    if [ -e "$path" ] || [ -L "$path" ]; then cp -a "$path" "$HOME/before/$name" || return 1; fi
  done
  : > "$LC_WRITE_LOG" || return 1
  : > "$LC_READ_LOG" || return 1
  : > "$LC_FAULT_LOG" || return 1
  : > "$LC_PRIVILEGE_LOG" || return 1
}

lc_unchanged() {
  local name path key
  for key in plugin image; do
    if [ -e "$HOME/before/keys/$key" ]; then
      command cmp -s -- "$HOME/before/keys/$key" "$HOME/keys/$key" || return 1
    else [ ! -e "$HOME/keys/$key" ] || return 1; fi
  done
  for name in marker system; do
    case "$name" in marker) path="$(_login_canvas_act_marker)" ;; system) path="$(_login_canvas_system_asset)" ;; esac
    if [ -e "$HOME/before/$name" ]; then
      [ -f "$path" ] && [ ! -L "$path" ] || return 1
      command cmp -s -- "$HOME/before/$name" "$path" || return 1
      [ "$(stat -c %a "$HOME/before/$name")" = "$(stat -c %a "$path")" ] || return 1
    else [ ! -e "$path" ] && [ ! -L "$path" ] || return 1; fi
  done
  [ -f "$LC_WRITE_LOG" ] && [ ! -s "$LC_WRITE_LOG" ]
}
