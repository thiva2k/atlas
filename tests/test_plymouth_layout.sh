#!/usr/bin/env bash
# Source-coordinate checks only. Native Plymouth callback/render validation is
# separate; this narrow adapter does not interpret the complete theme language.

plymouth_layout_check() (
  set -uo pipefail
  local asset="$1" height="$2" mode="${3:-matrix}" fixture
  fixture=$(mktemp -d) || return 1
  _PLYMOUTH_LAYOUT_FIXTURE="$fixture"
  trap 'rm -rf -- "$_PLYMOUTH_LAYOUT_FIXTURE"' EXIT
  export HOME="$fixture/home" XDG_CONFIG_HOME="$fixture/config" XDG_CONFIG_DIRS="$fixture/config-dirs"
  export XDG_DATA_HOME="$fixture/data" XDG_DATA_DIRS="$fixture/data-dirs" XDG_CACHE_HOME="$fixture/cache"
  export XDG_STATE_HOME="$fixture/state" XDG_RUNTIME_DIR="$fixture/runtime" TMPDIR="$fixture/tmp" GNUPGHOME="$fixture/gnupg"
  export ATLAS_CONFIG_HOME="$fixture/config/atlas" ATLAS_STATE_DIR="$fixture/state/atlas"
  unset DBUS_SYSTEM_BUS_ADDRESS DBUS_STARTER_ADDRESS DBUS_STARTER_BUS_TYPE DISPLAY WAYLAND_DISPLAY XAUTHORITY SESSION_MANAGER SSH_AUTH_SOCK
  export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/no-session-bus"
  mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_CONFIG_DIRS" "$XDG_DATA_HOME" "$XDG_DATA_DIRS" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR" "$GNUPGHOME" || return 1
  chmod 700 "$fixture" "$XDG_RUNTIME_DIR" "$GNUPGHOME" || return 1
  awk -f "$ATLAS_ROOT/tests/lib/plymouth_layout_extract.awk" "$asset" > "$fixture/layout.awk" || return 1
  cat >> "$fixture/layout.awk" <<'LAYOUT_CHECK'
function record_prompt(y) { actual["prompt"]=y }
function record_bullet(y) { actual["bullet"]=y }
function record_message(y) { actual["message"]=y }
function check_sprite(name, visible, image_height, bottom_margin, y) {
    y=actual[name]
    if (!visible) { if (y != -1) error="hidden sprite positioned"; return }
    if (y < 0 || y + image_height > frame_height) error="text outside framebuffer"
    if (bottom_margin && frame_height-y-image_height != 16) error="lower row not bottom-aligned"
}
function check_case(ph, bh, mh, show_prompt, show_bullet, show_message, lower) {
    lower=bh; if (show_message && mh > lower) lower=mh
    if (ph+lower+36 > frame_height) return
    prompt_height=show_prompt ? ph : 0; bullet_height=show_bullet ? bh : 0
    msg_height=show_message ? mh : 0; entry_line_height=bh
    prompt_sprite=show_prompt; bullet_sprite=show_bullet; msg_sprite=show_message
    actual["prompt"]=-1; actual["bullet"]=-1; actual["message"]=-1
    error=""
    layout_entry()
    check_sprite("prompt", show_prompt, ph, 0)
    check_sprite("bullet", show_bullet, bh, 1)
    check_sprite("message", show_message, mh, 1)
    if (show_prompt && show_bullet && actual["prompt"]+ph+20 > actual["bullet"]) error="prompt overlaps lower row"
    if (show_prompt && show_message && actual["prompt"]+ph+20 > actual["message"]) error="prompt overlaps message row"
    if (error != "") {
        printf "layout bounds: H=%d prompt=%d bullet=%d message=%d: %s\n", frame_height, ph, bh, mh, error > "/dev/stderr"
        exit 1
    }
    checked++
}
BEGIN {
    if (mode == "reference") {
        check_case(20,20,20,1,1,0)
        if (actual["prompt"] != 1004 || actual["bullet"] != 1044) exit 1
        exit 0
    }
    if (mode == "clamp") {
        prompt_height=64; bullet_height=64; msg_height=0; entry_line_height=64
        prompt_sprite=1; bullet_sprite=1; msg_sprite=0
        actual["prompt"]=-1; actual["bullet"]=-1
        layout_entry()
        # This checks the origin clamp only: 64px text cannot fit a 40px screen.
        if (actual["prompt"] != 0 || actual["bullet"] != 0) exit 1
        exit 0
    }
    split("12 20 32 64 128", heights, " ")
    for (pi=1; pi<=5; pi++) for (bi=1; bi<=5; bi++) for (mi=1; mi<=5; mi++) {
        ph=heights[pi]; bh=heights[bi]; mh=heights[mi]
        check_case(ph,bh,mh,1,0,0); blank_y=actual["prompt"]
        check_case(ph,bh,mh,1,1,0)
        if (actual["prompt"] != blank_y) { print "layout bounds: first bullet moves prompt" > "/dev/stderr"; exit 1 }
        check_case(ph,bh,mh,1,1,1)
        check_case(ph,bh,mh,0,0,1)
    }
    if (checked != 500) { print "layout bounds: incomplete matrix" > "/dev/stderr"; exit 1 }
}
LAYOUT_CHECK
  awk -v frame_height="$height" -v mode="$mode" -f "$fixture/layout.awk"
)

plymouth_layout_negative_control() (
  local kind="$1" fixture source="$ATLAS_ROOT/modules/desktop/plymouth/assets/atlas.script"
  fixture=$(mktemp -d) || return 1
  _PLYMOUTH_LAYOUT_NEGATIVE_FIXTURE="$fixture"
  trap 'rm -rf -- "$_PLYMOUTH_LAYOUT_NEGATIVE_FIXTURE"' EXIT
  case "$kind" in
    offsets)
      awk '
        /^[[:space:]]*prompt_y[[:space:]]*=/ { print "prompt_y = (Window.GetHeight() - 1080) / 2 + 1004;"; changed++; next }
        /^[[:space:]]*(bullet_y|msg_y)[[:space:]]*=/ { name=$1; print name " = (Window.GetHeight() - 1080) / 2 + 1044;"; changed++; next }
        { print }
        END { if (changed != 3) exit 1 }
      ' "$source" > "$fixture/theme.script" || return 1
      if plymouth_layout_check "$fixture/theme.script" 768 reference > "$fixture/result" 2>&1; then return 1; fi
      grep -q '^layout bounds:' "$fixture/result"
      ;;
    wiring)
      awk '
        /^fun layout_entry\(/ { shared=1 }
        shared && /global\.prompt_height[[:space:]]*=[[:space:]]*pimg\.GetHeight\(\)/ { changed++; next }
        !shared && /global\.prompt_sprite\.SetY\(global\.prompt_y\)/ { changed++; next }
        { print }
        END { if (changed != 1) exit 1 }
      ' "$source" > "$fixture/theme.script" || return 1
      if plymouth_layout_check "$fixture/theme.script" 1080 reference > "$fixture/result" 2>&1; then return 1; fi
      grep -Eq '^layout source: (password height wiring missing|missing prompt SetY sink)$' "$fixture/result"
      ;;
    *) return 2 ;;
  esac
)

assert_status 'plymouth layout preserves the 1080p reference text placement' 0 \
  plymouth_layout_check "$ATLAS_ROOT/modules/desktop/plymouth/assets/atlas.script" 1080 reference
for plymouth_height in 480 600 768 1080 1440 2160; do
  assert_status "plymouth layout keeps measured text inside ${plymouth_height}px framebuffer" 0 \
    plymouth_layout_check "$ATLAS_ROOT/modules/desktop/plymouth/assets/atlas.script" "$plymouth_height"
done
assert_status 'plymouth layout clamps negative origins without claiming oversized text fits' 0 \
  plymouth_layout_check "$ATLAS_ROOT/modules/desktop/plymouth/assets/atlas.script" 40 clamp
assert_status 'plymouth layout check detects the old artwork-offset regression' 0 plymouth_layout_negative_control offsets
assert_status 'plymouth layout check rejects missing callback wiring' 0 plymouth_layout_negative_control wiring
