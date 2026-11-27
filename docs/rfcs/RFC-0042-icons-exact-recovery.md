# RFC-0042: Icons exact recovery and headless-safe apply

Status: Accepted (2026-11-08; maintainer approval after root and independent review)

Date: 2026-11-08

Amends: RFC-0030 §5.1 (icons apply and restore), §8 (icons cases), §9 decision 3

Reuses: RFC-0029 (activation lifecycle), RFC-0030 §5.2 (next-login restore precedent)

## 1. Problem and scope

RFC-0030 §5.1 says that `plasma-changeicons` writes any name verbatim, so a
restore through it "always succeeds". The upstream sources for the installed
releases show otherwise:

- plasma-workspace v6.7.5 [`changeicons.cpp`](https://invent.kde.org/plasma/plasma-workspace/-/blob/v6.7.5/kcms/icons/changeicons.cpp)
  and [`iconssettings.cpp`](https://invent.kde.org/plasma/plasma-workspace/-/blob/v6.7.5/kcms/icons/iconssettings.cpp);
- KConfig v6.31.0 [`kcoreconfigskeleton.cpp`](https://invent.kde.org/frameworks/kconfig/-/blob/v6.31.0/src/core/kcoreconfigskeleton.cpp);
- Qt v6.11.2 [`qguiapplication.cpp`](https://code.qt.io/cgit/qt/qtbase.git/tree/src/gui/kernel/qguiapplication.cpp?h=v6.11.2)
  and [`qoffscreenintegration.cpp`](https://code.qt.io/cgit/qt/qtbase.git/tree/src/plugins/platforms/offscreen/qoffscreenintegration.cpp?h=v6.11.2).

They show five failures:

1. **`/` in a name.** The tool keeps only the text after the last `/`: it saves
   `a/b` as `b` and exits 0.
2. **Option-like names.** `QApplication` processes Qt startup options such as
   `-style=…` before the tool checks its arguments. A name that looks like an
   option can therefore change startup, or crash the tool, before it exits 1.
3. **The default `breeze`.** When the name equals the kcfg default `breeze` and
   no lower layer sets the key, KConfig removes the user key instead of writing
   it.
   - Today, Atlas then falsely reports "restored breeze".
   - A strict readback alone would refuse that restore, and the next
     deactivate would then report false user drift.
4. **Ignored save result.** The tool exits 0 on a failed save, and when the
   theme is already set. Atlas trusts that exit status.
5. **No display platform.** Without a usable Qt platform, Qt calls `qFatal`. That
   is a crash, not an ordinary failure. A set `DISPLAY` or `WAYLAND_DISPLAY`
   does not prove a display is usable.

**Separate read defect.** The module also reads `[Icons] Theme` without a
status check or access preflight. That repair falls under the existing contract,
not this RFC.

**Identifiers.** RFC-0030 §5.1 names identifiers that never matched the code.
The correct names are `prior_icontheme`, `_icons_read` and `_ICONS_ACT_VALUE`.

**Scope.** Only `desktop/icons` activation and deactivation change.

## 2. Unchanged

These stay as they are:

- the RFC-0029 schema, states and engine;
- the marker key `prior_icontheme`, the target `Papirus-Dark`, and
  `__ATLAS_ABSENT__`;
- ownership: Atlas owns only the transition and its record;
- install, update, verify and remove;
- the `ATLAS_ICONS_CHANGEICONS` indirection.

Existing records stay valid. A record with a prior that §5 refuses is left
byte-identical, and the user gets guidance.

## 3. Checked reads

Atlas reads the effective value once before any change, and once after every
write, using the reviewed cursor pattern. Each read:

- first checks the files that the lookup may consult: `kdeglobals`,
  `system.kdeglobals` and `/etc/kde5rc` (the last skipped when `KDE_SKIP_KDERC`
  is set). KConfig silently skips unreadable files, so this check comes first;
- checks the read's exit status;
- strips only KConfig's trailing newline;
- applies the §5 name rules;
- confirms absence with a second read that uses a different default.

**When a read fails.**

- **Before the write:** Atlas refuses, and nothing changes.
- **After the write:** Atlas also refuses, but the setting may already have
  changed. Atlas says so and keeps the record in its current state (§6).

## 4. Apply and restore

**Activation.** Atlas runs
`QT_QPA_PLATFORM=offscreen QT_QPA_OFFSCREEN_NO_GLX=1 "$_ICONS_CHANGEICONS" Papirus-Dark`.

- **Scope.** Both settings apply to that command only, and nothing is exported.
  The caller's session bus, runtime directory, display variables, platform
  theme and input-method selections are inherited.
- **What each setting avoids.** `offscreen` avoids the no-platform abort and
  the X11 and Wayland plugins. `NO_GLX` avoids the installed X11/GLX offscreen
  variant, which can open `DISPLAY` lazily.
- **Bus signals are unaffected.** A live session may update immediately;
  otherwise the change applies at next login.
- **Limits.** This does not guarantee against crashes or GPU access:
  - libX11 and libGLX still load;
  - inherited platform-theme and input-method plugins still load, and they are
    outside this guarantee;
  - a crash is reported as an apply failure.

**Deactivation.** Atlas never runs the tool, and needs only `kreadconfig6` and
`kwriteconfig6`.

- **Absent prior:** `kwriteconfig6 --file kdeglobals --group Icons --key Theme --delete ""`.
- **Named prior:** `kwriteconfig6 --file kdeglobals --group Icons --key Theme -- "$prior"`.
  `kwriteconfig6` has no kcfg default, so it writes `breeze` as `breeze`. The
  `--` keeps names that start with `-` literal.
- **Timing.** The restore applies at **next login**, as cursor's does (RFC-0030
  §5.2). Running applications may show Papirus-Dark until then.
- **No live refresh.** Atlas sends no `--notify` and does not clear the icon
  cache.

**Exact verification.** After each write, one checked read must equal the
expected value byte for byte.

- Confirmed absence counts only when the expected value is the absent
  sentinel. A named prior that reads back as absent, or as any other value, is
  refused.
- The terminal record is written only after the check passes.

## 5. Recordable names

When capturing a value and when loading a record, Atlas refuses a name that is:

- empty;
- contains LF or CR;
- starts with `-qmljsdebugger=` or `--qmljsdebugger=`, which `kwriteconfig6`
  drops even after `--`.

Every other name is restored verbatim. That includes names containing `/` and
other names starting with `-`.

**Limits.**

- One read at one moment gives no durability or atomicity guarantee.
- A prior read from a system file is restored as an explicit user key: the
  same value, but from a different source.

## 6. State-specific retries

| Hook, state | Current value | Result |
| --- | --- | --- |
| any | pre-write read fails | refuse; nothing changes |
| any | post-write read fails or differs | refuse; the setting may have changed; the record stays `activating` or `active` |
| activate, absent/inactive | read succeeds | set `activating`, apply, verify, set `active` |
| activate, activating | any | reuse the recorded prior (never the current value); apply, verify |
| activate, active | `Papirus-Dark` / other | no-op / drift refusal |
| deactivate, active | the prior | set `inactive` with no write |
| deactivate, active | `Papirus-Dark` | restore, verify, set `inactive` |
| deactivate, active | another value | drift refusal |
| deactivate, activating | any valid value | restore, verify, set `inactive` |

On the next run:

- **Silent write.** The value still reads `Papirus-Dark`, so Atlas restores
  again.
- **Wrong write.** Atlas reported it, and under `active` it is refused as
  drift.
- **Absent prior shadowed by a new system value.** Atlas refuses, because it
  cannot remove that layer.

## 7. Validation gate and qualification

Before any code, the test author binds the exact test rows. Mocked, isolated
tests cover:

- read, confirmation, name and preflight faults;
- silent, wrong, failed and post-read-failure writes, for apply, named restore
  and absent delete;
- every §6 retry;
- exact restores of `breeze`, `a/b`, `-dash` and `--help`;
- no tool call during deactivate, including when the tool is missing;
- both QPA settings present on the tool call only, with the caller's variables
  unchanged.

The test `deactivate restores prior via the tool` is renamed; its body is
unchanged.

**Optional native validation** uses the existing enclosure: a cleared
environment, a synthetic `/etc`, private XDG directories and bus, and no
display. It asserts both QPA settings before every tool row. It has apply and
restore rows only, with no theme-name or Qt-option rows. Afterwards, the run's
crash records are checked and reported.

**No qualification is claimed until these gates pass.**

- The tool behaviour above comes from upstream sources at the release tags.
- Fedora's `qt6-qtbase` patches do not touch these paths.
- The Fedora `plasma-workspace` and `kf6-kconfig` patches were not checked.

## 8. Alternatives and trade-offs

- **Keep the tool restore, with strict verification.** It is safe for state,
  but `breeze` stays a dead end with false drift. It is kept only as the
  fallback if this RFC is rejected, and that fallback must also refuse names
  containing `/` or starting with `-`.
- **Drop the tool entirely.** This loses live activation and RFC-0030's
  indirection.
- **Guard on `DISPLAY` or `WAYLAND_DISPLAY`.** A set variable proves nothing.
- **Unset the display, theme and input-method variables.** This changes the
  caller's preferences beyond the known failure.
- **`offscreen` without `NO_GLX`.** This keeps the lazy X11/GLX path.
- **`--notify` on restore.** It has no established live effect, and adds a bus
  send.

**Trade-off.** Live restore is lost: the theme returns at next login. In
exchange, every recordable name is restored exactly.

## 9. Decisions requiring maintainer acceptance

1. Restore named priors through `kwriteconfig6 --`, applying at next login.
2. Apply with command-scoped `QT_QPA_PLATFORM=offscreen
   QT_QPA_OFFSCREEN_NO_GLX=1`, accepting the §4 limits.
3. Adopt exact post-write verification, the §5 name rules and the §6 retries,
   with no schema change.
4. Correct RFC-0030 §5.1's identifiers to `prior_icontheme`, `_icons_read` and
   `_ICONS_ACT_VALUE`.
