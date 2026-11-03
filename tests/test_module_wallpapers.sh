#!/usr/bin/env bash
# desktop/wallpapers - RFC-0021

PRE='
set -euo pipefail
source "$ATLAS_ROOT/tests/lib/wallpapers_fixture.sh"
wp_test_home || exit 1
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/modules/desktop/wallpapers/module.sh"
os::is_fedora() { [ "${FEDORA_OK:-1}" = 1 ]; }
'
PRE="${PRE%$'\n'}"

assert_status "wallpapers verify passes before install" 0 bash -c "$PRE; module::verify"
assert_status "wallpapers install refuses existing directory before mutation" 0 bash -c "$PRE; mkdir -p \"\$(_wallpapers_dir)\" || exit 1; printf user > \"\$(_wallpapers_dir)/mine.svg\" || exit 1; wp_fails module::install || exit 1; [ ! -e \"\$(_wallpapers_marker)\" ] || exit 1; [ \"\$(cat \"\$(_wallpapers_dir)/mine.svg\")\" = user ] || exit 1"
assert_status "wallpapers install writes marker and collection" 0 bash -c "$PRE; wp_ok module::install >/dev/null 2>&1; grep -qxF state=installed \"\$(_wallpapers_marker)\"; [ -r \"\$(_wallpapers_dir)/atlas-gradient.svg\" ]; [ -r \"\$(_wallpapers_dir)/atlas-grid.svg\" ]; [ -r \"\$(_wallpapers_dir)/atlas-orbit.svg\" ]"
assert_status "wallpapers verify passes after install" 0 bash -c "$PRE; wp_ok module::install >/dev/null 2>&1; module::verify"
assert_status "wallpapers repeated install is idempotent" 0 bash -c "$PRE; wp_ok module::install >/dev/null 2>&1; find \"\$(_wallpapers_dir)\" -type f -print | sort | xargs sha256sum > \"\$HOME/s1\"; wp_ok module::install >/dev/null 2>&1; find \"\$(_wallpapers_dir)\" -type f -print | sort | xargs sha256sum > \"\$HOME/s2\"; cmp -s \"\$HOME/s1\" \"\$HOME/s2\""
assert_status "wallpapers verify fails on drift" 0 bash -c "$PRE; wp_ok module::install >/dev/null 2>&1; printf drift >> \"\$(_wallpapers_dir)/atlas-gradient.svg\"; wp_fails module::verify"
assert_status "wallpapers update restores drift" 0 bash -c "$PRE; wp_ok module::install >/dev/null 2>&1; printf drift >> \"\$(_wallpapers_dir)/atlas-gradient.svg\"; wp_ok module::update >/dev/null 2>&1; module::verify"
assert_status "wallpapers remove detaches and deletes collection" 0 bash -c "$PRE; wp_ok module::install >/dev/null 2>&1; wp_ok module::remove >/dev/null 2>&1; grep -qxF state=detached \"\$(_wallpapers_marker)\"; [ ! -e \"\$(_wallpapers_dir)\" ]; wp_ok module::verify"
assert_status "wallpapers backup no-op" 0 bash -c "$PRE; module::backup"
assert_status "wallpapers restore no-op" 0 bash -c "$PRE; module::restore"

# A1: exercise both real file-only installers, never login-canvas activation.
assert_status "wallpapers removal preserves installed login-canvas" 0 bash -c "$PRE"$'\n''
wp_ok module::install || exit 1
(
  source "$ATLAS_ROOT/modules/desktop/login-canvas/module.sh" || exit 1
  wp_ok module::install || exit 1
  wp_ok module::verify || exit 1
) || exit 1
dest="$(_wallpapers_dir)"
cp "$dest/atlas-login-canvas.png" "$HOME/login-before" || exit 1
cp "$ATLAS_STATE_DIR/installed/desktop-login-canvas" "$HOME/login-marker-before" || exit 1
wp_ok module::remove || exit 1
cmp -s "$HOME/login-before" "$dest/atlas-login-canvas.png" || exit 1
cmp -s "$HOME/login-marker-before" "$ATLAS_STATE_DIR/installed/desktop-login-canvas" || exit 1
for name in atlas-gradient atlas-grid atlas-orbit; do [ ! -e "$dest/$name.svg" ] || exit 1; done
grep -qxF state=detached "$(_wallpapers_marker)" || exit 1
(
  source "$ATLAS_ROOT/modules/desktop/login-canvas/module.sh" || exit 1
  wp_ok module::verify || exit 1
) || exit 1
'

# A2: unrelated SVGs are as unowned as PNGs or nested contents.
for wallpaper_hook in update install; do
  assert_status "wallpapers $wallpaper_hook preserves every shared sibling" 0 bash -c "$PRE"$'\n''
wp_ok module::install || exit 1
dest="$(_wallpapers_dir)"
mkdir "$dest/user-dir" || exit 1
printf user > "$dest/mine.svg" || exit 1
printf login > "$dest/atlas-login-canvas.png" || exit 1
printf lock > "$dest/atlas-lock-bg.png" || exit 1
printf wall > "$dest/atlas-wall-bw.png" || exit 1
printf nested > "$dest/user-dir/keep" || exit 1
ln -s "$HOME/nonexistent" "$dest/user-link" || exit 1
chmod 750 "$dest"; chmod 640 "$dest/mine.svg"
siblings() {
  sha256sum "$dest/mine.svg" "$dest/atlas-login-canvas.png" "$dest/atlas-lock-bg.png" "$dest/atlas-wall-bw.png" "$dest/user-dir/keep" || return 1
  stat -c "%a %F" "$dest" "$dest/mine.svg" "$dest/user-dir" "$dest/user-link" || return 1
  readlink "$dest/user-link"
}
siblings > "$HOME/siblings-before" || exit 1
wp_ok "module::$1" || exit 1
wp_ok module::check || exit 1
wp_ok module::verify || exit 1
siblings > "$HOME/siblings-after" || exit 1
cmp -s "$HOME/siblings-before" "$HOME/siblings-after" || exit 1
' wallpapers "$wallpaper_hook"
done

# A3/A4: retain existing ownership and explicit repair semantics.
assert_status "wallpapers refuses changed owned removal then repairs on update" 0 bash -c "$PRE"$'\n''
wp_ok module::install || exit 1
dest="$(_wallpapers_dir)"
printf edited >> "$dest/atlas-gradient.svg" || exit 1
sha256sum "$dest"/*.svg > "$HOME/owned-before" || exit 1
cp "$(_wallpapers_marker)" "$HOME/marker-before" || exit 1
wp_fails module::verify || exit 1
wp_fails module::remove || exit 1
sha256sum "$dest"/*.svg > "$HOME/owned-after" || exit 1
cmp -s "$HOME/owned-before" "$HOME/owned-after" || exit 1
cmp -s "$HOME/marker-before" "$(_wallpapers_marker)" || exit 1
wp_ok module::update || exit 1
wp_ok module::verify || exit 1
'
for wallpaper_state in absent detached; do
  assert_status "wallpapers $wallpaper_state refuses a preexisting shared directory" 0 bash -c "$PRE"$'\n''
if [ "$1" = detached ]; then wp_ok module::install && wp_ok module::remove || exit 1; fi
dest="$(_wallpapers_dir)"
mkdir -p "$dest" || exit 1
printf user > "$dest/mine.svg" || exit 1
printf shared > "$dest/atlas-login-canvas.png" || exit 1
sha256sum "$dest"/* > "$HOME/shared-before" || exit 1
if [ -e "$(_wallpapers_marker)" ]; then cp "$(_wallpapers_marker)" "$HOME/marker-before" || exit 1; fi
wp_fails module::install || exit 1
sha256sum "$dest"/* > "$HOME/shared-after" || exit 1
cmp -s "$HOME/shared-before" "$HOME/shared-after" || exit 1
if [ -e "$HOME/marker-before" ]; then cmp -s "$HOME/marker-before" "$(_wallpapers_marker)" || exit 1
else [ ! -e "$(_wallpapers_marker)" ] || exit 1; fi
' wallpapers "$wallpaper_state"
done

# A5: exact owned substitutions and linked shared paths must fail before writes.
for wallpaper_kind in symlink dangling directory collection-link parent-link; do
  for wallpaper_hook in install update remove; do
    assert_status "wallpapers $wallpaper_hook refuses $wallpaper_kind without mutation" 0 bash -c "$PRE"$'\n''
wp_ok module::install || exit 1
dest="$(_wallpapers_dir)"
case "$1" in
  symlink|dangling)
    cp "$dest/atlas-grid.svg" "$HOME/outside.svg" || exit 1
    rm "$dest/atlas-grid.svg" || exit 1
    if [ "$1" = dangling ]; then rm "$HOME/outside.svg" || exit 1; fi
    ln -s "$HOME/outside.svg" "$dest/atlas-grid.svg" || exit 1 ;;
  directory) rm "$dest/atlas-grid.svg" && mkdir "$dest/atlas-grid.svg" || exit 1 ;;
  collection-link) mv "$dest" "$HOME/outside-dir" && ln -s "$HOME/outside-dir" "$dest" || exit 1 ;;
  parent-link) mv "$(dirname "$dest")" "$HOME/outside-dir" && ln -s "$HOME/outside-dir" "$(dirname "$dest")" || exit 1 ;;
esac
cp "$(_wallpapers_marker)" "$HOME/marker-before" || exit 1
# Snapshot contents and link metadata without following links during traversal.
# Optional outside paths are omitted explicitly rather than accepting tar errors.
paths=(.local/share)
[ ! -e "$HOME/outside.svg" ] || paths+=(outside.svg)
[ ! -e "$HOME/outside-dir" ] || paths+=(outside-dir)
tar -cf "$HOME/tree-before" -C "$HOME" "${paths[@]}" || exit 1
wp_fails "module::$2" || exit 1
tar -cf "$HOME/tree-after" -C "$HOME" "${paths[@]}" || exit 1
cmp -s "$HOME/tree-before" "$HOME/tree-after" || exit 1
cmp -s "$HOME/marker-before" "$(_wallpapers_marker)" || exit 1
' wallpapers "$wallpaper_kind" "$wallpaper_hook"
  done
done

# A5b: replacements must not chmod or truncate another name for the old inode.
assert_status "wallpapers repair preserves an external hardlink inode" 0 bash -c "$PRE"$'\n''
wp_ok module::install || exit 1
dest="$(_wallpapers_dir)"
printf edited >> "$dest/atlas-grid.svg" || exit 1
chmod 640 "$dest/atlas-grid.svg" || exit 1
ln "$dest/atlas-grid.svg" "$HOME/hardlink.svg" || exit 1
cp -p "$HOME/hardlink.svg" "$HOME/hardlink-before" || exit 1
wp_ok module::update || exit 1
cmp -s "$HOME/hardlink-before" "$HOME/hardlink.svg" || exit 1
[ "$(stat -c %a "$HOME/hardlink.svg")" = 640 ] || exit 1
wp_ok module::verify || exit 1
'
assert_status "wallpapers comparison errors cannot make files match" 0 bash -c "$PRE"$'\n''
wp_ok module::install || exit 1
dest="$(_wallpapers_dir)"
cp "$(_wallpapers_marker)" "$HOME/marker-before" || exit 1
tar -cf "$HOME/tree-before" -C "$dest" . || exit 1
real_cmp="$(command -v cmp)"
mkdir "$HOME/bin" || exit 1
printf "#!/bin/sh\nprintf hit >> \"\$HOME/read-fault-log\"\nexit 1\n" > "$HOME/bin/sha256sum" || exit 1
printf "#!/bin/sh\nprintf hit >> \"\$HOME/read-fault-log\"\nexit 2\n" > "$HOME/bin/cmp" || exit 1
chmod 755 "$HOME/bin/sha256sum" "$HOME/bin/cmp" || exit 1
export PATH="$HOME/bin:$PATH"
wp_fails module::check || exit 1
wp_fails module::verify || exit 1
wp_fails module::remove || exit 1
[ -s "$HOME/read-fault-log" ] || exit 1
tar -cf "$HOME/tree-after" -C "$dest" . || exit 1
"$real_cmp" -s "$HOME/tree-before" "$HOME/tree-after" || exit 1
"$real_cmp" -s "$HOME/marker-before" "$(_wallpapers_marker)" || exit 1
'

# A6/A7: ordinary failures, explicit evidence of the injected boundary, then retry.
assert_status "wallpapers staging failure preserves old collection and retries" 0 bash -c "$PRE"$'\n''
wp_ok module::install || exit 1
dest="$(_wallpapers_dir)"; src="$(_wallpapers_source_dir)"
printf edited >> "$dest/atlas-gradient.svg" || exit 1
printf shared > "$dest/keep.png" || exit 1
sha256sum "$dest"/* > "$HOME/before" || exit 1
cp() {
  local arg
  for arg in "$@"; do
    if [ "$arg" = "$src/atlas-grid.svg" ]; then : > "$HOME/fault-hit"; return 1; fi
  done
  command cp "$@"
}
wp_fails module::update || exit 1
[ -f "$HOME/fault-hit" ] || exit 1
sha256sum "$dest"/* > "$HOME/after" || exit 1
cmp -s "$HOME/before" "$HOME/after" || exit 1
wp_fails module::verify || exit 1
unset -f cp
wp_ok module::update && wp_ok module::verify || exit 1
[ "$(cat "$dest/keep.png")" = shared ] || exit 1
'
assert_status "wallpapers partial publication retains ownership and retries" 0 bash -c "$PRE"$'\n''
wp_ok module::install || exit 1
dest="$(_wallpapers_dir)"
printf edited >> "$dest/atlas-gradient.svg" || exit 1
printf shared > "$dest/keep.png" || exit 1
mv() {
  local target="${@: -1}" source="${@: -2:1}"
  if [ "$target" = "$dest/atlas-grid.svg" ] || { [ "$target" = "$dest/" ] && [ "${source##*/}" = atlas-grid.svg ]; }; then
    : > "$HOME/fault-hit"; return 1
  fi
  command mv "$@"
}
wp_fails module::update || exit 1
[ -f "$HOME/fault-hit" ] || exit 1
grep -qxF state=installing "$(_wallpapers_marker)" || exit 1
wp_fails module::verify || exit 1
cmp -s "$(_wallpapers_source_dir)/atlas-gradient.svg" "$dest/atlas-gradient.svg" || exit 1
[ "$(cat "$dest/keep.png")" = shared ] || exit 1
unset -f mv
wp_ok module::install && wp_ok module::verify || exit 1
[ "$(cat "$dest/keep.png")" = shared ] || exit 1
'
assert_status "wallpapers partial removal retains ownership and retries" 0 bash -c "$PRE"$'\n''
wp_ok module::install || exit 1
dest="$(_wallpapers_dir)"
printf shared > "$dest/keep.png" || exit 1
rm() {
  local arg
  for arg in "$@"; do
    if [ "$arg" = "$dest/atlas-grid.svg" ]; then : > "$HOME/fault-hit"; return 1; fi
    if [ "$arg" = "$dest/atlas-gradient.svg" ]; then command rm -f -- "$arg" || return 1; fi
  done
  command rm "$@"
}
wp_fails module::remove || exit 1
[ -f "$HOME/fault-hit" ] && [ ! -e "$dest/atlas-gradient.svg" ] || exit 1
! grep -qxF state=detached "$(_wallpapers_marker)" || exit 1
[ "$(cat "$dest/keep.png")" = shared ] || exit 1
unset -f rm
wp_ok module::remove || exit 1
grep -qxF state=detached "$(_wallpapers_marker)" || exit 1
wp_ok module::verify || exit 1
[ "$(cat "$dest/keep.png")" = shared ] || exit 1
'
