#!/usr/bin/env bash
# desktop/hyprland configs — Hyprland 0.57 reads Lua (hyprland.lua); the hypr*
# helpers (hyprlock/hypridle/hyprpaper) stay on hyprlang. Static checks only.
HYPR="$ATLAS_ROOT/modules/desktop/hyprland/config/hypr"

assert_status "hyprland config is the 0.57 Lua file" 0 test -s "$HYPR/hyprland.lua"
assert_status "legacy hyprland.conf is gone" 1 test -e "$HYPR/hyprland.conf"
assert_status "hyprland.lua has no legacy hyprlang keywords" 1 \
  bash -c "grep -qE '^[[:space:]]*(exec-once|windowrulev2|bind[a-z]* *=|\\\$[A-Za-z]+ *=)|workspace_swipe' \"$HYPR/hyprland.lua\""
assert_status "Super+Return opens Ghostty" 0 \
  bash -c "grep -qE '^local terminal += \"ghostty\"' \"$HYPR/hyprland.lua\" && grep -qE 'Return\", hl\.dsp\.exec_cmd\(terminal\)' \"$HYPR/hyprland.lua\""
assert_status "polkit agent is hyprpolkitagent, not the KDE one" 0 \
  bash -c "grep -q 'hyprpolkitagent' \"$HYPR/hyprland.lua\" && ! grep -q 'polkit-kde' \"$HYPR/hyprland.lua\""
assert_status "three-finger swipe switches workspace" 0 \
  bash -c "grep -qE 'hl\.gesture\(\{ *fingers = 3, *direction = \"horizontal\", *action = \"workspace\"' \"$HYPR/hyprland.lua\""
assert_status "hyprpaper uses a wallpaper block, not preload" 0 \
  bash -c "grep -q '^wallpaper {' \"$HYPR/hyprpaper.conf\" && ! grep -q '^preload' \"$HYPR/hyprpaper.conf\""
assert_status "hypridle dpms uses the Lua dispatcher" 0 \
  bash -c "grep -q \"hl.dsp.dpms\" \"$HYPR/hypridle.conf\" && ! grep -qE 'dispatch dpms (on|off)' \"$HYPR/hypridle.conf\""
assert_status "no kitty config tree remains" 1 test -e "$ATLAS_ROOT/modules/desktop/hyprland/config/kitty"
assert_status "hyprland.lua sets no options Hyprland 0.57.2 does not register" 1 \
  bash -c "grep -qE '\\b(pseudotile|vfr)\\b' \"$HYPR/hyprland.lua\""
assert_status "no config hard-codes a user's home directory" 1 \
  bash -c "grep -rqE '/home/[^/]+/' \"$ATLAS_ROOT/modules/desktop/hyprland/config\""
