#!/usr/bin/env bash
# Phase A only: capture/read/asset preconditions, no ownership/schema extension.

LC_PRE='
set -euo pipefail
source "$ATLAS_ROOT/tests/lib/login_canvas_fixture.sh"
login_canvas_safety_fixture || exit 1
'

for lc_hook in activate deactivate; do
  if [ "$lc_hook" = activate ]; then lc_states='absent inactive activating active'
  else lc_states='activating active'; fi
  for lc_state in $lc_states; do
    for lc_key in plugin image; do
      for lc_output in empty plausible; do
        assert_status "login-canvas $lc_hook refuses $lc_key failed read ($lc_state, $lc_output)" 0 bash -c "$LC_PRE"'
lc_seed "$2" || exit 1
lc_snapshot || exit 1
LC_READ_FAIL_KEY="$3"
if [ "$4" = plausible ]; then LC_READ_FAIL_OUTPUT="org.kde.image"; else LC_READ_FAIL_OUTPUT=; fi
lc_fails "module::$1" || exit 1
grep -qxF "read-$3" "$LC_FAULT_LOG" || exit 1
lc_unchanged || exit 1
' login-canvas "$lc_hook" "$lc_state" "$lc_key" "$lc_output"
      done
    done
  done
done

for lc_hook in activate deactivate; do
  for lc_key in plugin image; do
    for lc_value in empty lf terminal-lf cr terminal-cr; do
      assert_status "login-canvas $lc_hook rejects $lc_key $lc_value before mutation" 0 bash -c "$LC_PRE"'
if [ "$1" = activate ]; then lc_seed inactive || exit 1; else lc_seed activating || exit 1; fi
case "$3" in
  empty) value= ;;
  lf) printf -v value "first\nsecond" ;;
  terminal-lf) printf -v value "first\n" ;;
  cr) printf -v value "first\rsecond" ;;
  terminal-cr) printf -v value "first\r" ;;
esac
printf "%s" "$value" > "$HOME/keys/$2" || exit 1
lc_snapshot || exit 1
lc_fails "module::$1" || exit 1
grep -q "^$2 " "$LC_READ_LOG" || exit 1
lc_unchanged || exit 1
' login-canvas "$lc_hook" "$lc_key" "$lc_value"
    done
  done
done

for lc_key in plugin image; do
  for lc_case in literal failure changed; do
    assert_status "login-canvas rejects $lc_key absent-token ambiguity ($lc_case)" 0 bash -c "$LC_PRE"'
lc_seed inactive || exit 1
printf "%s" __ATLAS_ABSENT__ > "$HOME/keys/$1" || exit 1
LC_CONFIRM_KEY="$1" LC_CONFIRM_FAULT="$2"
lc_snapshot || exit 1
lc_fails module::activate || exit 1
grep -qxF "confirm-$1" "$LC_FAULT_LOG" || exit 1
lc_unchanged || exit 1
' login-canvas "$lc_key" "$lc_case"
  done
done

assert_status "login-canvas raw nonempty priors roundtrip without stdout chatter" 0 bash -c "$LC_PRE"'
lc_seed absent || exit 1
printf "%s" "plugin = with spaces\\backslash" > "$HOME/keys/plugin" || exit 1
printf "%s" "file:///folder/a = b\\c.png" > "$HOME/keys/image" || exit 1
cp -a "$HOME/keys" "$HOME/prior" || exit 1
lc_ok module::activate > "$HOME/activate.out" || exit 1
[ ! -s "$HOME/activate.out" ] || exit 1
lc_ok module::deactivate > "$HOME/deactivate.out" || exit 1
[ ! -s "$HOME/deactivate.out" ] || exit 1
command cmp -s "$HOME/prior/plugin" "$HOME/keys/plugin" || exit 1
command cmp -s "$HOME/prior/image" "$HOME/keys/image" || exit 1
'

for lc_absent in plugin image both; do
  assert_status "login-canvas genuine $lc_absent absence survives roundtrip" 0 bash -c "$LC_PRE"'
lc_seed absent || exit 1
case "$1" in plugin|both) command rm -f "$HOME/keys/plugin" || exit 1 ;; esac
case "$1" in image|both) command rm -f "$HOME/keys/image" || exit 1 ;; esac
cp -a "$HOME/keys" "$HOME/prior" || exit 1
lc_ok module::activate || exit 1
for key in plugin image; do
  if [ ! -e "$HOME/prior/$key" ]; then grep -qxF "prior_$key=__ATLAS_ABSENT__" "$(_login_canvas_act_marker)" || exit 1; fi
done
lc_ok module::deactivate || exit 1
for key in plugin image; do
  if [ -e "$HOME/prior/$key" ]; then command cmp -s "$HOME/prior/$key" "$HOME/keys/$key" || exit 1
  else [ ! -e "$HOME/keys/$key" ] || exit 1; fi
done
' login-canvas "$lc_absent"
done

for lc_asset in source staged; do
  for lc_fault in missing changed symlink unreadable; do
    assert_status "login-canvas refuses $lc_asset $lc_fault before deployment" 0 bash -c "$LC_PRE"'
lc_seed inactive || exit 1
if [ "$1" = source ]; then path="$(_login_canvas_asset_source)"; else path="$(_login_canvas_asset_file)"; fi
case "$2" in
  missing) command rm -f "$path" || exit 1 ;;
  changed) printf altered > "$path" || exit 1 ;;
  symlink) cp "$path" "$HOME/replacement" || exit 1; command rm -f "$path" || exit 1; ln -s "$HOME/replacement" "$path" || exit 1 ;;
  unreadable)
    chmod 000 "$path" || exit 1
    # Root may still read mode-000 files. Model an effective read failure through
    # the comparison adapter in that environment instead of claiming chmod did it.
    if [ -r "$path" ]; then LC_COMPARE_FAIL=1; fi ;;
esac
lc_snapshot || exit 1
lc_fails module::activate || exit 1
lc_unchanged || exit 1
' login-canvas "$lc_asset" "$lc_fault"
  done
done

assert_status "login-canvas comparison error cannot authorize deployment" 0 bash -c "$LC_PRE"'
lc_seed inactive || exit 1
lc_snapshot || exit 1
LC_COMPARE_FAIL=1
lc_fails module::activate || exit 1
grep -qxF compare-error "$LC_FAULT_LOG" || exit 1
lc_unchanged || exit 1
'

assert_status "login-canvas successful interrupted activation retains original priors" 0 bash -c "$LC_PRE"'
lc_seed activating || exit 1
lc_ok module::activate || exit 1
grep -qxF prior_plugin=org.kde.slideshow "$(_login_canvas_act_marker)" || exit 1
grep -qxF prior_image=/prior.jpg "$(_login_canvas_act_marker)" || exit 1
lc_ok module::deactivate || exit 1
[ "$(cat "$HOME/keys/plugin")" = org.kde.slideshow ] || exit 1
[ "$(cat "$HOME/keys/image")" = /prior.jpg ] || exit 1
'

for lc_fault in missing changed; do
  assert_status "login-canvas deactivation survives $lc_fault user asset" 0 bash -c "$LC_PRE"'
lc_seed active || exit 1
if [ "$1" = missing ]; then command rm -f "$(_login_canvas_asset_file)" || exit 1
else printf changed > "$(_login_canvas_asset_file)" || exit 1; fi
lc_ok module::deactivate || exit 1
[ "$(cat "$HOME/keys/plugin")" = org.kde.slideshow ] || exit 1
[ "$(cat "$HOME/keys/image")" = /prior.jpg ] || exit 1
' login-canvas "$lc_fault"
done

for lc_hook in activate deactivate; do
  for lc_tool in kreadconfig6 kwriteconfig6; do
    assert_status "login-canvas $lc_hook requires $lc_tool before mutation" 0 bash -c "$LC_PRE"'
lc_seed active || exit 1
lc_snapshot || exit 1
LC_MISSING_TOOL="$2"
command() {
  if [ "${1:-}" = -v ] && [ "${2:-}" = "$LC_MISSING_TOOL" ]; then return 1; fi
  builtin command "$@"
}
lc_fails "module::$1" || exit 1
lc_unchanged || exit 1
' login-canvas "$lc_hook" "$lc_tool"
  done
done

for lc_state in absent inactive; do
  assert_status "login-canvas $lc_state deactivation needs no reads or tools" 0 bash -c "$LC_PRE"'
lc_seed "$1" || exit 1
lc_snapshot || exit 1
command() { if [ "${1:-}" = -v ]; then return 1; fi; builtin command "$@"; }
LC_READ_FAIL_KEY=plugin
lc_ok module::deactivate || exit 1
[ ! -s "$LC_READ_LOG" ] || exit 1
lc_unchanged || exit 1
' login-canvas "$lc_state"
done

# KConfig can return success/default for unreadable input. Model that result
# explicitly; only privileged access preflight can reject these cases.
for lc_hook in activate deactivate; do
  for lc_root in 0 1; do
    for lc_access in file parent dangling directory fifo; do
      assert_status "login-canvas $lc_hook config $lc_access refuses before mutation (root=$lc_root)" 0 bash -c "$LC_PRE"'
if [ "$1" = activate ]; then lc_seed inactive || exit 1; else lc_seed active || exit 1; fi
LC_ROOT="$2" LC_DEFAULT_ONLY=1
case "$3" in
  file) LC_DENY_PATH="$LC_CONF" ;;
  parent) LC_DENY_PATH="$(dirname "$LC_CONF")" ;;
  dangling) command rm -f "$LC_CONF" || exit 1; ln -s "$HOME/no-config" "$LC_CONF" || exit 1 ;;
  directory) command rm -f "$LC_CONF" || exit 1; mkdir "$LC_CONF" || exit 1 ;;
  fifo) command rm -f "$LC_CONF" || exit 1; mkfifo "$LC_CONF" || exit 1 ;;
esac
lc_snapshot || exit 1
lc_fails "module::$1" || exit 1
case "$3" in file|parent) grep -qxF access-denied "$LC_FAULT_LOG" || exit 1 ;; esac
[ ! -s "$LC_READ_LOG" ] || exit 1
if [ "$LC_ROOT" = 0 ]; then
  access_path="$LC_CONF"
  [ "$3" != parent ] || access_path="$(dirname "$LC_CONF")"
  grep -F -- "$access_path" "$LC_PRIVILEGE_LOG" >/dev/null || exit 1
fi
lc_unchanged || exit 1
' login-canvas "$lc_hook" "$lc_root" "$lc_access"
    done
  done
done

for lc_access in missing symlink; do
  assert_status "login-canvas config $lc_access supports valid capture" 0 bash -c "$LC_PRE"'
lc_seed absent || exit 1
if [ "$1" = missing ]; then
  command rm -f "$LC_CONF" "$HOME/keys/plugin" "$HOME/keys/image" || exit 1
else
  mv "$LC_CONF" "$HOME/etc/real.conf" || exit 1
  ln -s "$HOME/etc/real.conf" "$LC_CONF" || exit 1
fi
lc_ok module::activate || exit 1
lc_ok module::deactivate || exit 1
if [ "$1" = missing ]; then [ ! -e "$HOME/keys/plugin" ] && [ ! -e "$HOME/keys/image" ] || exit 1
else
  [ -L "$LC_CONF" ] || exit 1
  [ "$(cat "$HOME/keys/plugin")" = org.kde.slideshow ] || exit 1
  [ "$(cat "$HOME/keys/image")" = /prior.jpg ] || exit 1
fi
' login-canvas "$lc_access"
done
