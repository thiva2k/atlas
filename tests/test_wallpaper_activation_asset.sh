#!/usr/bin/env bash
# RFC-0033 requires an installed, present asset before borrowing desktop settings.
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
'
for wallpaper_asset_fault in missing changed symlink; do
  assert_status "wallpapers activation refuses $wallpaper_asset_fault primary asset" 0 bash -c "$PRE"$'\n''
wp_seed_single file:///prior.png || exit 1
wp_ok module::install || exit 1
asset="$(_wp_atlas_image)"
case "$1" in
  missing) rm -- "$asset" || exit 1 ;;
  changed) printf modified >> "$asset" || exit 1 ;;
  symlink)
    cp -- "$asset" "$HOME/link-target.svg" || exit 1
    rm -- "$asset" || exit 1
    ln -s "$HOME/link-target.svg" "$asset" || exit 1 ;;
esac
# A healthy inactive record is also protected; missing asset starts never-active.
if [ "$1" != missing ]; then
  mkdir -p "$(dirname "$(_wp_act_marker)")" || exit 1
  printf "schema=1\nstate=inactive\n" > "$(_wp_act_marker)" || exit 1
  chmod 600 "$(_wp_act_marker)" || exit 1
fi
wp_snapshot_activation || exit 1
cp -p "$(_wallpapers_marker)" "$HOME/install-before" || exit 1
if [ "$1" != missing ]; then cp -p -- "$asset" "$HOME/asset-before" || exit 1; fi
wp_fails module::activate || exit 1
wp_activation_unchanged || exit 1
cmp -s "$HOME/install-before" "$(_wallpapers_marker)" || exit 1
case "$1" in
  missing) [ ! -e "$asset" ] && [ ! -L "$asset" ] || exit 1 ;;
  changed) cmp -s "$HOME/asset-before" "$asset" || exit 1 ;;
  symlink)
    [ -L "$asset" ] && [ "$(readlink "$asset")" = "$HOME/link-target.svg" ] || exit 1
    cmp -s "$HOME/asset-before" "$HOME/link-target.svg" || exit 1 ;;
esac
' wallpapers "$wallpaper_asset_fault"
done
