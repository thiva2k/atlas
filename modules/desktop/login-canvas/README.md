# desktop/login-canvas

Installs the Atlas login canvas — a premium Atlas-branded wallpaper for the
STOCK `plasma-login-greeter` — at
`$XDG_DATA_HOME/backgrounds/atlas/atlas-login-canvas.png` (user scope, no
root). Installing does **not** change the greeter's wallpaper; Atlas never
touches `/etc/plasmalogin.conf` on `install`.

The `plasma-login-manager` greeter UI is compiled-in and not themeable — the
only Atlas-brandable surface is the wallpaper it renders via its
`WallpaperPluginId` setting (default `org.kde.image`).

## Activating

`atlas activate desktop/login-canvas` reversibly switches the greeter's
wallpaper config in `/etc/plasmalogin.conf`:

- `[Greeter] WallpaperPluginId` → `org.kde.image`
- `[Greeter][Wallpaper][org.kde.image][General] Image` → the Atlas canvas

recording whatever plugin/image were set before (write-once escrow, per
RFC-0029). Because this file is system-scoped, activation requires root —
run with `sudo`, or as root directly:

```
sudo atlas activate desktop/login-canvas
```

The change takes effect at the **next login screen**, not live —
`plasma-login-wallpaper` reads these keys only when it spawns for a fresh
greeter session.

## Reverting

```
sudo atlas deactivate desktop/login-canvas
```

restores the prior plugin/image exactly (or removes the keys if neither was
set before Atlas).

## Reading settings safely

Activation requires a healthy installed Atlas image. If its source or installed
copy is missing, unreadable, linked or changed, repair the installation before
activating. Deactivation does not require the installed image to remain present.

Both actions check access to the greeter configuration using the same privilege
as the settings reader. A missing config file is valid; an unreadable file,
inaccessible parent, dangling link or non-regular target is refused. A readable
config symlink remains supported. Failed reads leave settings and activation
state unchanged.

The existing restore record accepts nonempty single-line values. Empty values,
carriage returns, line breaks and the literal reserved value
`__ATLAS_ABSENT__` are refused before writes. Ordinary spaces, equals signs and
backslashes are preserved. Keys that are genuinely absent are still recorded
and removed again on deactivation.

## Safety

The greeter wallpaper is purely cosmetic and read by a separate process from
the authentication path. A missing, malformed, or unreadable value only ever
falls back to the `org.kde.image` plugin's own built-in default — it can
never block login.

See `docs/rfcs/RFC-0036-login-canvas.md` for the full research into the
config mechanism and the activation design.
