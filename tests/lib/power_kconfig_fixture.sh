#!/usr/bin/env bash
# Optional real KConfig integration, isolated from the operator's desktop.
_power_kconfig_roundtrip() (
  set -uo pipefail
  umask 077
  local fixture_home
  fixture_home=$(mktemp -d) || exit 99
  trap 'rm -rf -- "$fixture_home"' EXIT
  mkdir -p "$fixture_home"/{.config,.cache,.local/share,.local/state,runtime,config-dirs,data-dirs} || exit 99
  # An explicit nonexistent bus prevents automatic discovery of a live session.
  # env -i also discards display, Qt plugin, KDE and caller configuration overrides.
  env -i PATH="$PATH" ATLAS_ROOT="$ATLAS_ROOT" HOME="$fixture_home" \
    XDG_CONFIG_HOME="$fixture_home/.config" XDG_CONFIG_DIRS="$fixture_home/config-dirs" \
    XDG_DATA_HOME="$fixture_home/.local/share" XDG_DATA_DIRS="$fixture_home/data-dirs" \
    XDG_STATE_HOME="$fixture_home/.local/state" XDG_CACHE_HOME="$fixture_home/.cache" \
    XDG_RUNTIME_DIR="$fixture_home/runtime" QT_QPA_PLATFORM=offscreen \
    DBUS_SESSION_BUS_ADDRESS="unix:path=$fixture_home/runtime/no-session-bus" \
    bash -c '
      set -euo pipefail
      source "$ATLAS_ROOT/internal/error.sh"
      source "$ATLAS_ROOT/internal/log.sh"
      source "$ATLAS_ROOT/internal/os.sh"
      source "$ATLAS_ROOT/modules/desktop/power/module.sh"
      _power_write_value "$HOME/roundtrip.conf" AC batterySaver bool true
      [ "$(_power_read_value "$HOME/roundtrip.conf" AC batterySaver bool "$_POWER_ABSENT")" = true ]
      [ "$(_power_read_value "$HOME/roundtrip.conf" AC missingKey bool "$_POWER_ABSENT")" = "$_POWER_ABSENT" ]
    '
)

_power_kconfig_isolation_fixture() (
  set -uo pipefail
  local fixture_root
  fixture_root=$(mktemp -d) || exit 99
  trap 'rm -rf -- "$fixture_root"' EXIT
  mkdir -p "$fixture_root/bin" "$fixture_root/operator-config" || exit 99
  printf untouched > "$fixture_root/operator-config/sentinel"
  {
    printf '#!/usr/bin/env bash\n'
    printf 'record=%q\n' "$fixture_root/calls"
    cat <<'STUB'
set -uo pipefail
[ "$XDG_CONFIG_HOME" = "$HOME/.config" ] || exit 90
[ "$XDG_CONFIG_DIRS" = "$HOME/config-dirs" ] || exit 90
[ "$XDG_DATA_DIRS" = "$HOME/data-dirs" ] || exit 90
[ "$XDG_DATA_HOME" = "$HOME/.local/share" ] || exit 90
[ "$XDG_STATE_HOME" = "$HOME/.local/state" ] || exit 90
[ "$XDG_CACHE_HOME" = "$HOME/.cache" ] || exit 90
[ "$XDG_RUNTIME_DIR" = "$HOME/runtime" ] || exit 90
[ "$DBUS_SESSION_BUS_ADDRESS" = "unix:path=$HOME/runtime/no-session-bus" ] || exit 90
[ "$QT_QPA_PLATFORM" = offscreen ] || exit 90
[ -z "${DISPLAY+x}" ] && [ -z "${WAYLAND_DISPLAY+x}" ] || exit 90
[ -z "${ATLAS_CONFIG_HOME+x}" ] && [ -z "${KDEHOME+x}" ] || exit 90
[ "$(stat -c %a "$XDG_RUNTIME_DIR")" = 700 ] || exit 90
file='' key='' fallback=''
while [ "$#" -gt 0 ]; do
  case "$1" in
    --file) file="$2"; shift 2 ;;
    --key) key="$2"; shift 2 ;;
    --default) fallback="$2"; shift 2 ;;
    *) shift ;;
  esac
done
[ "$file" = "$HOME/roundtrip.conf" ] || exit 90
printf '%s\n' "${0##*/}" >> "$record"
case "${0##*/}" in
  kwriteconfig6) printf true > "$file" ;;
  kreadconfig6)
    if [ "$key" = batterySaver ]; then cat "$file"; else printf '%s\n' "$fallback"; fi ;;
  *) exit 90 ;;
esac
STUB
  } > "$fixture_root/bin/kreadconfig6"
  chmod +x "$fixture_root/bin/kreadconfig6" || exit 99
  ln -s kreadconfig6 "$fixture_root/bin/kwriteconfig6" || exit 99
  export PATH="$fixture_root/bin:$PATH"
  export XDG_CONFIG_HOME="$fixture_root/operator-config" ATLAS_CONFIG_HOME="$fixture_root/operator-config"
  export KDEHOME="$fixture_root/operator-config" DISPLAY=:123 WAYLAND_DISPLAY=operator-display
  export DBUS_SESSION_BUS_ADDRESS=unix:path=/operator-bus
  _power_kconfig_roundtrip || exit 1
  [ "$(cat "$fixture_root/operator-config/sentinel")" = untouched ] || exit 1
  [ "$(wc -l < "$fixture_root/calls")" = 3 ]
)
