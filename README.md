# Atlas

[![Tests](https://github.com/thiva2k/atlas/actions/workflows/test.yml/badge.svg)](https://github.com/thiva2k/atlas/actions/workflows/test.yml)

**Atlas is a workstation lifecycle manager built to make switching from Windows
to Linux easier.** It installs and configures tools, verifies their health, and
backs up and restores the irreplaceable state it owns. Fedora is the existing
baseline; exact cross-distro qualification is in progress.

Atlas is not a migration script, a dotfiles repo, or a package installer.
Those are *capabilities*, expressed as modules.

## Project status — mid-migration (2026-07)

Atlas is partway through a visual + platform migration, so a few surfaces are
intentionally incomplete right now. If the experience doesn't feel "full" yet,
this is why:

- **Visual identity → black & white, word-only.** Boot (Plymouth), login (SDDM),
  and terminal (fastfetch) now render a monochrome ASCII "ATLAS" masthead; the
  old cyan "starship console" look is being retired.
- **Desktop → Hyprland (built, not yet live).** Plasma 6.7 seals its login
  greeter and lock screen against customization, so Atlas is moving to a full
  Hyprland desktop that runs *alongside* Plasma as a second session. Every
  piece — compositor, hyprlock, waybar, wofi, mako, kitty — is written and
  themed (`modules/desktop/hyprland/`), but **not yet installed**: Fedora 44
  bumped `libdisplay-info` 0.2→0.3 and the Hyprland ecosystem hasn't rebuilt
  `aquamarine` against it yet. Until that upstream rebuild lands, the live
  Hyprland desktop and its `hyprlock` lock screen can't be installed — which is
  why the desktop half doesn't feel complete. A user timer watches for the
  rebuild and notifies when it's installable. See
  [the design spec](docs/superpowers/specs/2026-07-16-atlas-hyprland-desktop-design.md).

Plasma remains the working desktop and a permanent fallback throughout.

## Quick start

Start with the [installation and platform guide](docs/installation.md).
Bootstrap is qualified on mutable x86_64 installations of Fedora 44, Debian 13,
Ubuntu 24.04 and Ubuntu 26.04. Bootstrap and module qualification are separate.

**On Ubuntu 24.04**, start with the [Git guide](modules/core/git/README.md) to
check for Git and install it if needed. Atlas module setup remains unavailable.

To download Atlas, the command below uses the qualified installer from this
feature branch. It checks out the default branch (`main`). Run as your normal
user:

```bash
curl -fsSL https://raw.githubusercontent.com/thiva2k/atlas/a987ff66f027f156dc4477ef78aba8bc3c5fe563/bootstrap.sh | bash
cd "$HOME/atlas"
./atlasctl --help
```

On Ubuntu, stop after `./atlasctl --help` in the downloaded `main` checkout.
Bootstrap has prepared Git and downloaded Atlas. The platform preflight
described in this feature branch's module guides applies to this branch.
See the [installation guide](docs/installation.md) for custom paths and recovery.

## Commands

| Command | Does |
|---|---|
| `atlasctl install` | ensure modules are present & configured |
| `atlasctl update`  | bring modules to their latest desired state |
| `atlasctl verify`  | check modules are healthy |
| `atlasctl backup`  | capture irreplaceable module state |
| `atlasctl restore` | re-apply captured state |
| `atlasctl doctor`  | diagnose the workstation |
| `atlasctl status`  | show what is / isn't installed |
| `atlasctl self-update` | update Atlas itself from a managed checkout |
| `atlasctl self-version` | show Atlas engine version |
| `atlasctl self-verify` | verify Atlas self-management state |

Inside the repository, `./atlasctl <command>` remains supported. The managed global
launcher is `atlasctl` to avoid conflicting with other software that already
uses the `atlas` executable name.

## Documentation

- [Quick Start](docs/quick-start.md) — download Atlas and check the next steps
  for your platform.
- [Installation](docs/installation.md) — bootstrap, PATH, self-management, and
  update details.
- [Architecture Overview](docs/architecture.md) — how the engine, runner,
  modules, markers, and self-management fit together.
- [Module Authoring](docs/module-authoring.md) — the contract for adding a
  production-quality module.
- [Philosophy of Atlas](docs/philosophy.md) — ownership, idempotency, security,
  and why Atlas behaves conservatively.
- [Roadmap](docs/roadmap.md) — planned v1.1, v1.2, and v2.0 direction.
- [RFC Index](docs/rfcs/README.md) — accepted design records.

## Architecture in one minute

Everything is a **module** under `modules/<category>/<name>/`, and every module
implements the same lifecycle hooks. The CLI dispatches a **platform
verb** to those modules through a small engine in `internal/`. Read
[`docs/architecture.md`](docs/architecture.md) for the full picture and
[`docs/module-authoring.md`](docs/module-authoring.md) to add one.

Atlas owns only the state it creates or the state a user explicitly hands to it.
Ownership is marker-based; Atlas does not infer ownership from a package,
binary, config file, or service merely existing on the machine.

## Requirements

- A qualified Linux platform for the selected operation; see the installation guide.
- Bash, GNU core utilities and standard native base utilities.
- Git. On qualified bootstrap targets, bootstrap installs it if needed.

## Status

Atlas v1.0.0 is the first stable release. The module architecture is frozen,
the Core, Development, and current UX workstation modules are implemented, and
Atlas self-management is available for checkouts created by `bootstrap.sh`.
See [`CHANGELOG.md`](CHANGELOG.md).

## License

MIT — see [`LICENSE`](LICENSE).
