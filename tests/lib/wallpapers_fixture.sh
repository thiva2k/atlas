#!/usr/bin/env bash
# Private paths and conditional-hook assertions shared by wallpaper tests.
wp_test_home() {
  _WP_TEST_HOME="$(mktemp -d "${TMPDIR:-/tmp}/atlas-wallpapers.XXXXXX")" || return 1
  export HOME="$_WP_TEST_HOME"
  trap 'command rm -rf -- "$_WP_TEST_HOME"' EXIT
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

# The production runner calls hooks conditionally, disabling errexit recursively.
# Callers check these assertions too; an expected failure cannot mask later checks.
wp_ok() { if "$@"; then return 0; else return 1; fi; }
wp_fails() { if "$@"; then return 1; else WP_FAILURE_STATUS=$?; return 0; fi; }

wp_snapshot_activation() {
  cp "$APPLETSRC" "$HOME/before-appletsrc" || return 1
  if [ -e "$(_wp_act_marker)" ]; then
    cp -p "$(_wp_act_marker)" "$HOME/before-activation" || return 1
  else
    rm -f "$HOME/before-activation" || return 1
  fi
  : > "$WP_WRITE_LOG" || return 1
  : > "$WP_APPLY_LOG" || return 1
  : > "$WP_READ_LOG" || return 1
}
wp_activation_unchanged() {
  cmp -s "$HOME/before-appletsrc" "$APPLETSRC" || return 1
  if [ -e "$HOME/before-activation" ]; then
    cmp -s "$HOME/before-activation" "$(_wp_act_marker)" || return 1
    [ "$(stat -c %a "$(_wp_act_marker)")" = "$(stat -c %a "$HOME/before-activation")" ] || return 1
  else
    [ ! -e "$(_wp_act_marker)" ] && [ ! -L "$(_wp_act_marker)" ] || return 1
  fi
  [ -f "$WP_WRITE_LOG" ] && [ -f "$WP_APPLY_LOG" ] && [ -f "$WP_READ_LOG" ] || return 1
  [ ! -s "$WP_WRITE_LOG" ] && [ ! -s "$WP_APPLY_LOG" ]
}
