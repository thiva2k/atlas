#!/usr/bin/env bash
# desktop/wallpapers activation - RFC-0033 (per-containment, discovery-based).

PRE='
set -euo pipefail
source "$ATLAS_ROOT/tests/lib/wallpapers_fixture.sh"
wp_test_home || exit 1
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/modules/desktop/wallpapers/module.sh"
source "$ATLAS_ROOT/tests/fixtures/wp_mocks.sh"
os::is_fedora() { return 0; }
ATLAS_URL="$(_wp_atlas_url)"; ATLAS_PATH="$(_wp_atlas_image)"
MARK() { _wp_act_marker; }
'
PRE="${PRE%$'\n'}"

# --- preconditions -------------------------------------------------------------
assert_status "wallpapers activate fails when not installed" 0 bash -c "$PRE; wp_seed_single; wp_snapshot_activation || exit 1; wp_fails module::activate || exit 1; wp_activation_unchanged || exit 1"
assert_status "wallpapers activate fails with no appletsrc" 0 bash -c "$PRE; wp_ok module::install || exit 1; cp \"\$(_wallpapers_marker)\" \"\$HOME/install-before\" || exit 1; wp_fails module::activate || exit 1; cmp -s \"\$HOME/install-before\" \"\$(_wallpapers_marker)\" || exit 1; [ ! -e \"\$APPLETSRC\" ] && [ ! -e \"\$(MARK)\" ] && [ -f \"\$WP_APPLY_LOG\" ] && [ ! -s \"\$WP_APPLY_LOG\" ] && [ -f \"\$WP_WRITE_LOG\" ] && [ ! -s \"\$WP_WRITE_LOG\" ] || exit 1"

# --- discovery + record prior + apply ------------------------------------------
assert_status "wallpapers activate captures desktop [1], ignores panel [2], applies Atlas" 0 bash -c "$PRE; wp_seed_single 'file:///stock/a.png'; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(MARK)\"; grep -qxF containments=1 \"\$(MARK)\"; grep -qxF 'prior_image_1=file:///stock/a.png' \"\$(MARK)\"; [ \"\$(wp_cur 1)\" = \"\$ATLAS_URL\" ]"

# --- idempotent (also proves URL normalization: current==Atlas is not drift) ----
assert_status "wallpapers second activate is a no-op" 0 bash -c "$PRE; wp_seed_single 'file:///stock/a.png'; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate >/dev/null 2>&1; cp \"\$(MARK)\" \"\$HOME/m1\"; wp_ok module::activate >/dev/null 2>&1; cmp -s \"\$HOME/m1\" \"\$(MARK)\"; grep -qxF state=active \"\$(MARK)\""

# --- refuse-at-activate on a non-image plugin ----------------------------------
assert_status "wallpapers refuses to activate over a slideshow (no state written)" 0 bash -c "$PRE; wp_seed_single; kwriteconfig6 --file \"\$APPLETSRC\" --group Containments --group 1 --key wallpaperplugin org.kde.slideshow; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate 2>/dev/null && exit 1; [ ! -e \"\$(MARK)\" ]"

# --- restores exactly ----------------------------------------------------------
assert_status "wallpapers deactivate restores the exact prior and clears escrow" 0 bash -c "$PRE; wp_seed_single 'file:///stock/a.png'; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate >/dev/null 2>&1; wp_ok module::deactivate >/dev/null 2>&1; [ \"\$(wp_cur 1)\" = 'file:///stock/a.png' ]; grep -qxF state=inactive \"\$(MARK)\"; ! grep -q prior_image \"\$(MARK)\"; ! grep -q containments \"\$(MARK)\""

# --- absent-sentinel: no Image key before activation ---------------------------
assert_status "wallpapers records absent sentinel and deletes the key on restore" 0 bash -c "$PRE; wp_seed_single; kwriteconfig6 --file \"\$APPLETSRC\" --group Containments --group 1 --group Wallpaper --group org.kde.image --group General --key Image --delete ''; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate >/dev/null 2>&1; grep -qxF prior_image_1=__ATLAS_ABSENT__ \"\$(MARK)\"; [ \"\$(wp_cur 1)\" = \"\$ATLAS_URL\" ]; wp_ok module::deactivate >/dev/null 2>&1; [ \"\$(wp_cur 1)\" = __NONE__ ]"

# --- refuse-to-clobber ---------------------------------------------------------
assert_status "wallpapers activate refuses drift and preserves prior" 0 bash -c "$PRE; wp_seed_single 'file:///stock/a.png'; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate >/dev/null 2>&1; kwriteconfig6 --file \"\$APPLETSRC\" --group Containments --group 1 --group Wallpaper --group org.kde.image --group General --key Image 'file:///other/y.png'; wp_ok module::activate 2>/dev/null && exit 1; grep -qxF 'prior_image_1=file:///stock/a.png' \"\$(MARK)\""
assert_status "wallpapers deactivate refuses drift, leaves wallpaper" 0 bash -c "$PRE; wp_seed_single 'file:///stock/a.png'; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate >/dev/null 2>&1; kwriteconfig6 --file \"\$APPLETSRC\" --group Containments --group 1 --group Wallpaper --group org.kde.image --group General --key Image 'file:///other/y.png'; wp_ok module::deactivate 2>/dev/null && exit 1; [ \"\$(wp_cur 1)\" = 'file:///other/y.png' ]"

# --- multi-monitor: two desktops with distinct wallpapers ----------------------
assert_status "wallpapers multi-monitor captures and restores each desktop's own prior" 0 bash -c "$PRE; wp_seed_dual 'file:///scr/a.png' 'file:///scr/b.png'; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate >/dev/null 2>&1; grep -qxF containments='1 3' \"\$(MARK)\"; grep -qxF 'prior_image_1=file:///scr/a.png' \"\$(MARK)\"; grep -qxF 'prior_image_3=file:///scr/b.png' \"\$(MARK)\"; [ \"\$(wp_cur 1)\" = \"\$ATLAS_URL\" ]; [ \"\$(wp_cur 3)\" = \"\$ATLAS_URL\" ]; wp_ok module::deactivate >/dev/null 2>&1; [ \"\$(wp_cur 1)\" = 'file:///scr/a.png' ]; [ \"\$(wp_cur 3)\" = 'file:///scr/b.png' ]"

# --- interrupted activate is write-once (never launder Atlas into the escrow) ---
assert_status "wallpapers interrupted activate reuses recorded prior" 0 bash -c "$PRE; wp_seed_single 'file:///stock/a.png'; wp_ok module::install >/dev/null 2>&1; d=\"\$(dirname \"\$(MARK)\")\"; mkdir -p \"\$d\"; chmod 700 \"\$d\"; printf 'schema=1\nstate=activating\ncontainments=1\nprior_image_1=file:///stock/a.png\n' > \"\$(MARK)\"; chmod 600 \"\$(MARK)\"; kwriteconfig6 --file \"\$APPLETSRC\" --group Containments --group 1 --group Wallpaper --group org.kde.image --group General --key Image \"\$ATLAS_URL\"; wp_ok module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(MARK)\"; grep -qxF 'prior_image_1=file:///stock/a.png' \"\$(MARK)\"; wp_ok module::deactivate >/dev/null 2>&1; [ \"\$(wp_cur 1)\" = 'file:///stock/a.png' ]"

# --- interrupted deactivate finalizes (one desktop already restored) -----------
assert_status "wallpapers interrupted deactivate finishes without misreporting drift" 0 bash -c "$PRE; wp_seed_dual 'file:///scr/a.png' 'file:///scr/b.png'; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate >/dev/null 2>&1; kwriteconfig6 --file \"\$APPLETSRC\" --group Containments --group 1 --group Wallpaper --group org.kde.image --group General --key Image 'file:///scr/a.png'; wp_ok module::deactivate >/dev/null 2>&1; grep -qxF state=inactive \"\$(MARK)\"; [ \"\$(wp_cur 1)\" = 'file:///scr/a.png' ]; [ \"\$(wp_cur 3)\" = 'file:///scr/b.png' ]"

# --- disown then fresh prior ---------------------------------------------------
assert_status "wallpapers disown lets activate record a fresh prior" 0 bash -c "$PRE; wp_seed_single 'file:///stock/a.png'; wp_ok module::install >/dev/null 2>&1; wp_ok module::activate >/dev/null 2>&1; rm -f \"\$(MARK)\"; kwriteconfig6 --file \"\$APPLETSRC\" --group Containments --group 1 --group Wallpaper --group org.kde.image --group General --key Image 'file:///new/z.png'; wp_ok module::activate >/dev/null 2>&1; grep -qxF 'prior_image_1=file:///new/z.png' \"\$(MARK)\"; grep -qxF state=active \"\$(MARK)\""

# --- no-live path (plasma-apply-wallpaperimage absent) -------------------------
assert_status "wallpapers activate works without plasma-apply (applies next login)" 0 bash -c "$PRE; wp_seed_single 'file:///stock/a.png'; wp_ok module::install >/dev/null 2>&1; command() { if [ \"\$1\" = -v ] && [ \"\$2\" = plasma-apply-wallpaperimage ]; then return 1; fi; builtin command \"\$@\"; }; wp_ok module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(MARK)\"; [ \"\$(wp_cur 1)\" = \"\$ATLAS_URL\" ]"

# --- strict parser -------------------------------------------------------------
assert_status "wallpapers load rejects prior_image under inactive" 0 bash -c "$PRE; d=\"\$(dirname \"\$(MARK)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=inactive\nprior_image_1=x\n' > \"\$(MARK)\"; chmod 600 \"\$(MARK)\"; wp_fails _wp_act_load 2>/dev/null"
assert_status "wallpapers load rejects missing prior for a listed containment" 0 bash -c "$PRE; d=\"\$(dirname \"\$(MARK)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=active\ncontainments=1 3\nprior_image_1=x\n' > \"\$(MARK)\"; chmod 600 \"\$(MARK)\"; wp_fails _wp_act_load 2>/dev/null"
assert_status "wallpapers load rejects a non-integer containment id" 0 bash -c "$PRE; d=\"\$(dirname \"\$(MARK)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=active\ncontainments=1\nprior_image_1=x\nprior_image_z=y\n' > \"\$(MARK)\"; chmod 600 \"\$(MARK)\"; wp_fails _wp_act_load 2>/dev/null"
assert_status "wallpapers load rejects an unknown key" 0 bash -c "$PRE; d=\"\$(dirname \"\$(MARK)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=inactive\nbogus=1\n' > \"\$(MARK)\"; chmod 600 \"\$(MARK)\"; wp_fails _wp_act_load 2>/dev/null"

# R1/R2: failures may have successful-looking stdout; none may authorize a write.
for wallpaper_fault in "1 Image" "3 Image" "3 plugin" "3 wallpaperplugin"; do
  for wallpaper_output in empty plausible; do
    for wallpaper_prior_state in absent inactive; do
      assert_status "wallpapers capture refuses $wallpaper_fault failure ($wallpaper_output, $wallpaper_prior_state)" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install || exit 1
if [ "$4" = inactive ]; then
  mkdir -p "$(dirname "$(MARK)")" || exit 1
  printf "schema=1\nstate=inactive\n" > "$(MARK)" || exit 1
  chmod 600 "$(MARK)" || exit 1
fi
wp_snapshot_activation || exit 1
WP_READ_FAIL_ID="$1"; WP_READ_FAIL_KEY="$2"
if [ "$3" = plausible ]; then
  case "$2" in plugin) WP_READ_FAIL_OUTPUT=org.kde.plasma.folder ;;
    wallpaperplugin) WP_READ_FAIL_OUTPUT=org.kde.image ;;
    *) WP_READ_FAIL_OUTPUT=file:///looks-valid.png ;; esac
fi
wp_fails module::activate || exit 1
grep -qxF "$1 $2" "$WP_READ_LOG" || exit 1
wp_activation_unchanged || exit 1
' wallpapers $wallpaper_fault "$wallpaper_output" "$wallpaper_prior_state"
    done
  done
done
assert_status "wallpapers refuses failed discovery even with partial ids" 0 bash -c "$PRE"$'\n''
wp_seed_dual || exit 1
wp_ok module::install || exit 1
wp_snapshot_activation || exit 1
_wp_discover() { printf "1\n"; return 1; }
wp_fails module::activate || exit 1
wp_activation_unchanged || exit 1
'
for wallpaper_hook in activate deactivate; do
  assert_status "wallpapers $wallpaper_hook refuses actual enumeration failure" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install || exit 1
if [ "$1" = deactivate ]; then wp_ok module::activate || exit 1; fi
wp_snapshot_activation || exit 1
grep() {
  if [ "${@: -1}" = "$APPLETSRC" ] && [ "$1" = -oE ]; then
    : > "$HOME/enumeration-fault-hit"
    printf "[Containments][1]\n"
    return 2
  fi
  command grep "$@"
}
wp_fails "module::$1" || exit 1
[ -f "$HOME/enumeration-fault-hit" ] || exit 1
wp_activation_unchanged || exit 1
' wallpapers "$wallpaper_hook"
done

# R3: actual terminal value newlines must survive capture long enough to refuse.
for wallpaper_value in lf terminal-lf cr terminal-cr; do
  assert_status "wallpapers rejects unrepresentable $wallpaper_value prior before writes" 0 bash -c "$PRE"$'\n''
wp_seed_dual || exit 1
wp_ok module::install || exit 1
mkdir -p "$(dirname "$(MARK)")" || exit 1
printf "schema=1\nstate=inactive\n" > "$(MARK)" || exit 1
chmod 600 "$(MARK)" || exit 1
wp_snapshot_activation || exit 1
WP_READ_VALUE_ID=3
case "$1" in
  lf) printf -v WP_READ_VALUE "file:///a\nb.png" ;;
  terminal-lf) printf -v WP_READ_VALUE "file:///a.png\n" ;;
  cr) printf -v WP_READ_VALUE "file:///a\rb.png" ;;
  terminal-cr) printf -v WP_READ_VALUE "file:///a.png\r" ;;
esac
wp_fails module::activate || exit 1
grep -qxF "3 Image" "$WP_READ_LOG" || exit 1
wp_activation_unchanged || exit 1
' wallpapers "$wallpaper_value"
done

# R4: preserve representable values; empty and absent are different states.
for wallpaper_value in "file:///folder/a = b.png" "" __ABSENT_CASE__; do
  assert_status "wallpapers roundtrips representable prior [$wallpaper_value]" 0 bash -c "$PRE"$'\n''
wp_seed_single || exit 1
if [ "$1" = __ABSENT_CASE__ ]; then wp_ok _wp_delete_image 1 || exit 1
else wp_ok _wp_write_image 1 "$1" || exit 1; fi
wp_ok module::install || exit 1
wp_ok module::activate > "$HOME/activate-stdout" || exit 1
[ ! -s "$HOME/activate-stdout" ] || exit 1
wp_ok _wp_act_load || exit 1
if [ "$1" = __ABSENT_CASE__ ]; then [ "${_WP_ACT_PRIOR[1]}" = __ATLAS_ABSENT__ ] || exit 1
else [ "${_WP_ACT_PRIOR[1]}" = "$1" ] || exit 1; fi
wp_ok module::deactivate > "$HOME/deactivate-stdout" || exit 1
[ ! -s "$HOME/deactivate-stdout" ] || exit 1
if [ "$1" = __ABSENT_CASE__ ]; then [ "$(wp_cur 1)" = __NONE__ ] || exit 1
else [ "$(wp_cur 1)" = "$1" ] || exit 1; fi
grep -qxF state=inactive "$(MARK)" || exit 1
' wallpapers "$wallpaper_value"
done

# R5: status must survive normalization on active comparisons and recovery reads.
for wallpaper_case in active:activate active:deactivate activating:deactivate; do
  assert_status "wallpapers $wallpaper_case refuses a failed second image read" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
if [ "${1%%:*}" = activating ]; then sed -i "s/state=active/state=activating/" "$(MARK)" || exit 1; fi
wp_snapshot_activation || exit 1
WP_READ_FAIL_ID=3; WP_READ_FAIL_KEY=Image; WP_READ_FAIL_OUTPUT="$ATLAS_URL"
wp_fails "module::${1#*:}" || exit 1
grep -qxF "3 Image" "$WP_READ_LOG" || exit 1
wp_activation_unchanged || exit 1
' wallpapers "$wallpaper_case"
done

# R6/R7: interrupted activation preserves its original escrow and desktop set.
assert_status "wallpapers dual interrupted activation preserves both priors" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
sed -i "s/state=active/state=activating/" "$(MARK)" || exit 1
wp_ok module::activate || exit 1
grep -qxF prior_image_1=file:///a.png "$(MARK)" || exit 1
grep -qxF prior_image_3=file:///b.png "$(MARK)" || exit 1
wp_ok module::deactivate || exit 1
[ "$(wp_cur 1)" = file:///a.png ] && [ "$(wp_cur 3)" = file:///b.png ] || exit 1
'
for wallpaper_topology in added removed; do
  assert_status "wallpapers interrupted activation refuses $wallpaper_topology desktop" 0 bash -c "$PRE"$'\n''
if [ "$1" = added ]; then wp_seed_single file:///a.png || exit 1
else wp_seed_dual file:///a.png file:///b.png || exit 1; fi
wp_ok module::install && wp_ok module::activate || exit 1
sed -i "s/state=active/state=activating/" "$(MARK)" || exit 1
if [ "$1" = added ]; then wp_seed_dual "$ATLAS_URL" file:///new.png || exit 1
else wp_seed_single "$ATLAS_URL" || exit 1; fi
wp_snapshot_activation || exit 1
wp_fails module::activate || exit 1
wp_activation_unchanged || exit 1
' wallpapers "$wallpaper_topology"
done

# D1/D2: global mock effects make accidental all-monitor restoration observable.
assert_status "wallpapers partial restore keeps restored A while finishing B" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
wp_ok _wp_write_image 1 file:///a.png || exit 1
wp_snapshot_activation || exit 1
wp_ok module::deactivate || exit 1
[ "$(wp_cur 1)" = file:///a.png ] && [ "$(wp_cur 3)" = file:///b.png ] || exit 1
grep -qxF state=inactive "$(MARK)" || exit 1
[ ! -s "$WP_APPLY_LOG" ] || exit 1
! grep -qxF "1 Image" "$WP_WRITE_LOG" || exit 1
'
assert_status "wallpapers failed second restore keeps escrow and retries safely" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
cp "$(MARK)" "$HOME/escrow-before" || exit 1
: > "$WP_APPLY_LOG"
WP_WRITE_FAIL_ID=3
wp_fails module::deactivate || exit 1
[ "$WP_FAILURE_STATUS" -eq 1 ] || exit 1
cmp -s "$HOME/escrow-before" "$(MARK)" || exit 1
[ "$(wp_cur 1)" = file:///a.png ] && [ "$(wp_cur 3)" = "$ATLAS_URL" ] || exit 1
[ ! -s "$WP_APPLY_LOG" ] || exit 1
unset WP_WRITE_FAIL_ID
: > "$WP_WRITE_LOG"
wp_ok module::deactivate || exit 1
[ "$(wp_cur 1)" = file:///a.png ] && [ "$(wp_cur 3)" = file:///b.png ] || exit 1
[ ! -s "$WP_APPLY_LOG" ] || exit 1
! grep -qxF "1 Image" "$WP_WRITE_LOG" || exit 1
grep -qxF state=inactive "$(MARK)" || exit 1
'

# D3: the all-monitor tool also reaches desktops outside the saved escrow.
assert_status "wallpapers restore leaves a new unrecorded desktop untouched" 0 bash -c "$PRE"$'\n''
wp_seed_single file:///a.png || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
wp_seed_dual "$ATLAS_URL" file:///new.png || exit 1
: > "$WP_APPLY_LOG"
wp_ok module::deactivate || exit 1
[ "$(wp_cur 1)" = file:///a.png ] && [ "$(wp_cur 3)" = file:///new.png ] || exit 1
[ ! -s "$WP_APPLY_LOG" ] || exit 1
grep -qxF state=inactive "$(MARK)" || exit 1
'
assert_status "wallpapers restore preserves already-restored absent image" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok _wp_delete_image 1 || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
wp_ok _wp_delete_image 1 || exit 1
: > "$WP_APPLY_LOG"
wp_ok module::deactivate || exit 1
[ "$(wp_cur 1)" = __NONE__ ] && [ "$(wp_cur 3)" = file:///b.png ] || exit 1
[ ! -s "$WP_APPLY_LOG" ] || exit 1
'

# D4: fault the actual atomic marker publication, not the whole restore helper.
assert_status "wallpapers restore retries failed inactive marker publication" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
cp "$(MARK)" "$HOME/escrow-before" || exit 1
: > "$WP_APPLY_LOG"
mv() {
  local target="${@: -1}" source="${@: -2:1}"
  if [ "$target" = "$(MARK)" ] && grep -qxF state=inactive "$source"; then
    : > "$HOME/fault-hit"; return 1
  fi
  command mv "$@"
}
wp_fails module::deactivate || exit 1
[ -f "$HOME/fault-hit" ] || exit 1
cmp -s "$HOME/escrow-before" "$(MARK)" || exit 1
[ "$(wp_cur 1)" = file:///a.png ] && [ "$(wp_cur 3)" = file:///b.png ] || exit 1
unset -f mv
wp_ok module::deactivate || exit 1
grep -qxF state=inactive "$(MARK)" || exit 1
[ "$(wp_cur 1)" = file:///a.png ] && [ "$(wp_cur 3)" = file:///b.png ] || exit 1
[ ! -s "$WP_APPLY_LOG" ] || exit 1
'

# D5/D6: distinguish genuine drift or read failure from a disappeared desktop.
assert_status "wallpapers refuses all restore writes when one desktop drifted" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
wp_ok _wp_write_image 3 file:///user-choice.png || exit 1
wp_snapshot_activation || exit 1
wp_fails module::deactivate || exit 1
wp_activation_unchanged || exit 1
'
assert_status "wallpapers restore skips a genuinely disappeared containment" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
wp_seed_single "$ATLAS_URL" || exit 1
: > "$WP_APPLY_LOG"
wp_ok module::deactivate 2> "$HOME/restore-log" || exit 1
[ "$(wp_cur 1)" = file:///a.png ] || exit 1
! grep -qF "[Containments][3]" "$APPLETSRC" || exit 1
grep -qi warn "$HOME/restore-log" || exit 1
grep -qxF state=inactive "$(MARK)" || exit 1
[ ! -s "$WP_APPLY_LOG" ] || exit 1
'
assert_status "wallpapers restore refuses failed discovery with partial ids" 0 bash -c "$PRE"$'\n''
wp_seed_dual file:///a.png file:///b.png || exit 1
wp_ok module::install && wp_ok module::activate || exit 1
wp_snapshot_activation || exit 1
_wp_discover() { printf "1\n"; return 1; }
wp_fails module::deactivate || exit 1
wp_activation_unchanged || exit 1
'
