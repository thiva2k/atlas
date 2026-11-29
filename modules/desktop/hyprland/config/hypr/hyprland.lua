-- =============================================================================
--  ATLAS — Hyprland compositor config (Hyprland 0.57+ Lua API)
--  B&W word-only identity (see docs/superpowers/specs/2026-07-16-atlas-hyprland-*).
--  Tiling-first with full mouse support. Window chrome per Fable's spec:
--  1px hairline borders (active #f2f2f2 / inactive #2a2a2a), 0px rounding,
--  6/12 gaps, no blur, no shadows, sub-150ms ambient motion.
-- =============================================================================

-- ---- monitors ---------------------------------------------------------------
-- Auto-detect; native panel is 1920x1080. `preferred` keeps it safe on any panel.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- ---- programs ---------------------------------------------------------------
local terminal = "ghostty"
local menu     = "wofi --show drun"
local lock     = "hyprlock"

-- ---- autostart --------------------------------------------------------------
hl.on("hyprland.start", function()
    hl.exec_cmd("waybar")
    hl.exec_cmd("mako")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("hypridle")
    -- Hyprland's own polkit agent (sudo-style prompts for GUI apps).
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    -- Keep the clipboard usable across the session.
    hl.exec_cmd("wl-paste --watch cliphist store")
end)

-- ---- environment ------------------------------------------------------------
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- Qt apps (our SDDM greeter's cousins, KDE apps) render cleanly on Wayland.
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")

-- ---- look & feel ------------------------------------------------------------
hl.config({
    general = {
        border_size = 1,
        gaps_in     = 6,
        gaps_out    = 12,
        col = {
            active_border   = "rgb(f2f2f2)",
            inactive_border = "rgb(2a2a2a)",
        },
        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding         = 0,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        blur   = { enabled = false },
        shadow = { enabled = false },
    },

    animations = { enabled = true },

    dwindle = {
        pseudotile     = true,
        preserve_split = true,
    },

    master = { new_status = "master" },

    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        background_color         = "rgb(070707)",
        vfr                      = true,
    },

    -- ---- input --------------------------------------------------------------
    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            disable_while_typing = true,
        },
    },
})

-- Ambient motion only — everything under 150ms, ease-out, nothing overshoots.
hl.curve("atlasOut", { type = "bezier", points = { {0.2, 0.0}, {0.0, 1.0} } })
hl.animation({ leaf = "windows",    enabled = true, speed = 1.2, bezier = "atlasOut" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.2, bezier = "atlasOut", style = "popin 80%" })
hl.animation({ leaf = "fadeIn",     enabled = true, speed = 1.2, bezier = "atlasOut" })
hl.animation({ leaf = "fadeOut",    enabled = true, speed = 1.2, bezier = "atlasOut" })
hl.animation({ leaf = "border",     enabled = true, speed = 1.0, bezier = "atlasOut" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1.5, bezier = "atlasOut", style = "slide" })

-- Three-finger horizontal swipe switches workspace.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- ---- keybindings ------------------------------------------------------------
local mainMod = "SUPER"

-- Core
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q",      hl.dsp.window.close())
hl.bind(mainMod .. " + M",      hl.dsp.exit())
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd("dolphin"))
hl.bind(mainMod .. " + V",      hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + Space",  hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + D",      hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + P",      hl.dsp.window.pseudo())          -- dwindle
hl.bind(mainMod .. " + J",      hl.dsp.layout("togglesplit"))    -- dwindle
hl.bind(mainMod .. " + F",      hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + L",      hl.dsp.exec_cmd(lock))

-- Focus with arrow keys (Super+L stays reserved for Lock, above)
-- Move windows with Super+Shift+arrows
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mainMod .. " + " .. dir,           hl.dsp.focus({ direction = dir }))
    hl.bind(mainMod .. " + SHIFT + " .. dir,   hl.dsp.window.move({ direction = dir }))
end

-- Workspaces 1-10; Super+Shift moves the active window there
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Mouse drag to move/resize (the "sane mouse support")
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Screenshots (grim + slurp): full screen / region to clipboard
hl.bind("Print",                 hl.dsp.exec_cmd("grim - | wl-copy"))
hl.bind(mainMod .. " + Print",   hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy'))

-- Media / brightness keys (work on the lock screen too)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- ---- window rules -----------------------------------------------------------
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
-- Fix occasional dragging issues with some XWayland windows
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})
-- Common dialogs float
hl.window_rule({ match = { class = "^(hyprpolkitagent)$" }, float = true })
hl.window_rule({ match = { title = "^(Open File)$" },       float = true })
hl.window_rule({ match = { title = "^(Save File)$" },       float = true })
hl.window_rule({ match = { class = "^(pavucontrol)$" },     float = true })
