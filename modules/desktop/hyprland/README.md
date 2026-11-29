# desktop/hyprland

The Atlas Hyprland desktop — a full B&W word-only Wayland session that runs
**alongside** Plasma (pick it at the SDDM login), built to unseal the surfaces
Plasma 6.7 locks down (chiefly the lock screen). See
`docs/superpowers/specs/2026-07-16-atlas-hyprland-desktop-design.md`.

## Source: COPR `sdegler/hyprland` (2026-11-29)

The original source, COPR `solopasha/hyprland`, stopped publishing for Fedora 44
(its last good build is Hyprland 0.49 on Fedora 41), which is why Atlas once
carried a local `aquamarine 0.9.5-2.fc44.atlas1` rebuild against
`libdisplay-info.so.3`. COPR `sdegler/hyprland` now ships the whole stack for
Fedora 44 — Hyprland 0.57, aquamarine 0.16 (built against the current
`libdisplay-info`), hyprlock, hypridle, hyprpaper, hyprpolkitagent and
xdg-desktop-portal-hyprland — so the local rebuild and its supersession watcher
are gone. `remove` still cleans up a watcher left by a proven older Atlas-managed
install.

Hyprland 0.57 reads a **Lua** config (`~/.config/hypr/hyprland.lua`, the
`hl.*` API). hyprlock, hypridle and hyprpaper keep their hyprlang `.conf` files.

## Layout

- `config/hypr/` — hyprland.lua (compositor), hyprlock.conf (lock),
  hypridle.conf (idle→lock), hyprpaper.conf (wallpaper)
- `config/waybar/`, `config/wofi/`, `config/mako/` — bar, launcher, notifications
- `assets/generate.sh` — bakes the two B&W masthead PNGs (lock background +
  desktop wallpaper) to `~/.local/share/backgrounds/atlas/` — hyprpaper and hyprlock
  read them via `~/`, so they resolve for whichever user installs
- Terminal: Ghostty — launched by `Super+Return`, installed and themed separately
  (`development/ghostty`); not a module dependency, so this install never touches
  your Ghostty config

## Keys

`Super+Return` Ghostty · `Super+Space`/`Super+D` launcher · `Super+Q` close ·
`Super+L` lock · `Super+F` fullscreen · `Super+V` float · `Super+E` files ·
`Super+M` exit · `Super+arrows` focus · `Super+Shift+arrows` move ·
`Super+1…0` workspace · `Super+Shift+1…0` send window · three-finger swipe
switches workspace · `Print` / `Super+Print` screenshot to clipboard.

## Install

Needs sudo (COPR enable + one additive dnf transaction):

```
./atlasctl install desktop/hyprland
```

The module enables `sdegler/hyprland`, rehearses the transaction and refuses one
that would remove or downgrade anything, installs the stack, records the dnf
transaction id, deploys the four config trees (backing up any pre-existing
unmanaged tree to `*.atlas-bak` on first adoption) and bakes the wallpapers.
Then log out → pick "Hyprland" at the Atlas login. Plasma stays as fallback.

### Upgrading an older Atlas Hyprland install

Configs are replaced only once the installed Hyprland is **0.57 or newer** (the
Lua config needs it); with an older compositor, `install` and `update` stop and
leave your current config untouched, naming the command to run. If Hyprland is
missing or downgraded below `0.57.0` after install, `check` and `verify` also
fail with upgrade guidance even when the deployed Lua files still match, and
`install` reruns package installation and refuses if the compositor remains too
old.

Upgrading on Fedora detects legacy Atlas ownership using the older Atlas aquamarine RPM,
saved state, and your original four-file configuration as evidence, while leaving any
uncertain Kitty config or legacy watcher untouched in place. If an upgrade or
install is interrupted midway, rerun `./atlasctl install desktop/hyprland` to
safely resume and finish converging. If a removal or detach fails partway through
restoring backups, rerun `./atlasctl remove desktop/hyprland` to complete the detach.

- the kitty tree — removed, and your original kitty config restored once from
  `~/.config/kitty.atlas-bak` if Atlas had saved one (an edited kitty tree is
  left alone and the backup location is reported)
- the `atlas-hypr-check` watcher timer, service and script — disabled and
  removed (edited or unrelated files are left alone)

If an old `solopasha/hyprland` repo is still enabled, remove it first — it 404s
on Fedora 44: `sudo dnf copr remove solopasha/hyprland`.

## Remove

`atlasctl` has no remove command yet. The module's `module::remove` hook detaches
the configs (drifted trees are left in place, backups restored) but leaves
packages installed; roll those back with the dnf transaction id recorded in
`~/.local/state/atlas/hypr-install-txn` (`sudo dnf history undo <id>`).
