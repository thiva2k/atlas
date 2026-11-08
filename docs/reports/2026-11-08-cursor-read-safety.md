# Cursor theme read safety

Status: reviewed. The focused GREEN run and the full isolated suite passed.
Recommended: a scoped local checkpoint.
Date: 2026-11-08. Committed baseline: `a14665e`.

This report covers the cursor module's part of whole-audit finding 6. The runner
calls hooks inside a conditional, so errexit is off, and both cursor activation
hooks ignored `kreadconfig6`'s exit status. Before this repair:

- A failed or malformed read could be recorded as the prior before `Adwaita` was
  written.
- A present-but-empty key was recorded as an empty prior. The module's own
  loader then rejected that record, leaving the user stuck.
- A literal `__ATLAS_ABSENT__` value was indistinguishable from an absent key.
- An unreadable user `kcminputrc` read successfully as the default or as a
  system value, so the prior was wrong. The following write then failed with
  exit 2, and the wrong prior stayed in the `activating` record.
- The restore passed the prior to `kwriteconfig6` as a plain argument, so
  option-like values behaved as options:
  - a prior of `--delete` deleted the key and exited 0;
  - a prior of `-h` or `--help` wrote nothing and exited 0;
  - in both cases the record was then marked inactive.

## Repair

The repair enforces accepted RFC-0029 rev 2 and RFC-0030 §5.2: write-once prior,
exact restore, refuse drift, no terminal record before success. The engine,
marker schema (`prior_cursortheme`), ownership model, next-login semantics and
install/update/verify/remove behaviour are unchanged. Production changes are
limited to `modules/desktop/cursor/module.sh` and its README. The approach is
module-local; no shared helper was extracted.

- **Checked capture.** The read is framed with `\034` only when it succeeds.
  Exactly one trailing newline is removed, then the value is validated. Both
  hooks stop before any decision or write. Deactivate still never reads when
  there is no record or the record is inactive.
- **Distinct absence confirmation.** A `__ATLAS_ABSENT__` result is read again
  with the default `__ATLAS_CURSOR_CONFIRM_ABSENT__`. Absence is accepted only
  if exactly that default comes back. The confirmation string is not reserved.
- **One value predicate for live and saved values.** It rejects:
  - empty values;
  - CR and LF;
  - `-qmljsdebugger=…` and `--qmljsdebugger=…`, which Qt removes from
    `kwriteconfig6`'s arguments even after `--`.
  It keeps `/`, `=`, leading hyphens, spaces and UTF-8. The loader applies the
  predicate to saved priors before any read or write. CRLF records and the
  legacy absence sentinel still parse. Invalid records are refused untouched.
- **Restore after `--`.** The named-prior restore is now
  `kwriteconfig6 … --key cursorTheme -- "$prior"`. The `Adwaita` write and the
  `--delete ""` absent restore are unchanged.
- **Ordinary-access preflight on `kcminputrc` only.**
  - **Roots:** theme's reviewed rules (raw absolute `XDG_CONFIG_HOME`,
    otherwise an absolute `$HOME/.config`; absolute `XDG_CONFIG_DIRS` entries
    cleaned with `realpath -ms`, otherwise `/etc/xdg`).
  - **Parent walk:** the same as theme.
  - **Excluded:** `kdeglobals`, `system.kdeglobals` and `/etc/kde5rc`, because
    `kreadconfig6` opens a named file without the global files.
  - **No repair:** nothing is chmodded, created or repaired.
- **README.** It separates installation from activation and states the
  prerequisites: Fedora-only installation scope, and `kreadconfig6` and
  `kwriteconfig6` for activation. It explains each refusal and its recovery,
  and lists the limits.

## Source and native evidence

The design used primary sources: KDE/kconfig `kreadconfig.cpp`,
`kwriteconfig.cpp`, `kconfig.cpp` and `kconfigini.cpp`, and qt/qtbase
`qcommandlineparser.cpp` and `qcoreapplication.cpp`. Their pins are in the
private design §4.

Root ran the reviewed native probe in private namespaces:

- **Run:** session 72928, exit 0. Log SHA-256
  `025ddbcc2909839faba3889e4bf3fe25ce1f01aefb95d6cb37a986c4f6fbaf9c`.
- **Scope:** 62 cases, 95 reads and 27 writes, with no timeout and empty
  stderr.
- **Build:** KConfig 6.31.0 and Qt 6.11.2, with `kdialog` masked and no
  session bus.
- **Review:** Argon accepted the observations.

The probe showed:

- **Values:** empty, absent and literal sentinel values are distinguishable.
  INI escapes decode to a real CR, a real LF and leading spaces.
- **Silent fallback:** an unreadable user file returns the default or the DIRS
  value with exit 0. An inaccessible parent, a directory in place of the file,
  and a dangling symlink also return the DIRS value.
- **Globals:** in the observed cases, a `[Mouse] cursorTheme` entry in
  `kdeglobals`, `system.kdeglobals` or `/etc/kde5rc` did not affect the cursor
  result, and neither did making those files unreadable. The named
  `kcminputrc` query excludes them. The reader's unrelated
  `KSharedConfig::openConfig()` call may still read the global files.
- **Restore with `--`:** 16 accepted names round-trip exactly, including
  `--delete`, `-h`, `--help`, `--help-all` and bare `-qmljsdebugger`.
  `-qmljsdebugger=…` and `--qmljsdebugger=…` exit 1 without writing. Without `--`, `--delete`
  deletes the key and help skips the write, both with exit 0.
- **Writer and unreadable files:** the writer exits 2 with the bytes unchanged
  on an unreadable user file or parent.
- **Root rules:** `XDG_CONFIG_HOME` resolves physically, and `XDG_CONFIG_DIRS`
  is cleaned lexically, including the symlink-plus-`..` case.

The private native observations SHA-256 is
`f06bd593364cf05f9f0465801ec6788c07b440ce4480fc3c5709e6a08a3157af`.
This is tool-level evidence only, not Atlas lifecycle or live Plasma evidence.

## Tests-first evidence

Tests are in the cursor block of `tests/test_activation_look.sh`; the icons and
fonts blocks are byte-identical to HEAD. `tests/test_module_cursor.sh` is
unchanged.

- **Existing assertions:** all 13 original cursor activation assertions and
  the 8 lifecycle assertions are kept. `cursor: activate fails when not
  installed` passed even when activation succeeded. It now runs the hook
  conditionally and requires no marker, write or read.
- **New assertions:** 104. Real hooks run inside `if`, with faults injected at
  the mocked raw reader. The writer mock follows native argument parsing and
  logs each call's argv NUL-delimited, so restore argv bytes are compared
  exactly. Marker writes are logged through the real writer, including
  same-byte rewrites.
- **Cases covered:**
  - read failures in every lifecycle state;
  - malformed values and both debugger forms;
  - sentinel and confirmation faults;
  - 20 activate and 4 deactivate access refusals;
  - 8 lookup acceptances, including DIRS symlink-plus-`..` and unreadable
    global files;
  - invalid and accepted saved priors;
  - exact names restored after `--`;
  - retries and install independence.
- **Isolation:**
  - private HOME, every XDG directory, GPG, the runtime directory and temp;
  - no session bus or display;
  - `FIXTURE`-anchored paths and cleanup that restores permissions;
  - host `/etc` exercised only through a spy on the pinned candidate helper;
  - ordinary nonzero faults only.

**RED:** root observed **65 passed / 88 failed**, exit 1 (session 53304). This
exactly matches the author's expected labels. The focused log SHA-256 is
`426acc97…172fc1`. A new syntax mode ran `bash -n` on every assembled assertion
body without executing it: **153 / 0**, exit 0 (session 63840). This closes
the composed-string precheck that the theme work omitted. The isolation probe
passed. The RED manifest is
`abee0c561be340c42853c3a8a2a6d08b1168b47d1843b11dfeb037a8e97cf852`.

## GREEN

The independent implementation review accepted the module. Root accepted one
README correction: the Fedora prerequisites sentence.

Root's frozen GREEN focused run completed **153 passed / 0 failed**, exit 0
(session 1617). The tests are byte-identical to RED. The focused log SHA-256 is
`1fe04dd7de85c2da7c17fc5be923c0198be58b0b8473fc39560c1aa4c4861a2f`.

GREEN preparation receipt (`green-r1/preparation.json`):

| Item | SHA-256 |
| --- | --- |
| Manifest (415 files) | `5b19b8462744686885ad5506232e7992e8b3f1fea1f75d6a8cb9fe004eb6ef17` |
| `modules/desktop/cursor/module.sh` | `7a0bb47b823dd9375dd1208baf22476ab7fb5c34837f47f5085a7b005352cf5a` |
| `modules/desktop/cursor/README.md` | `63e6ef17b3bac7369bcb11e90b910a48b18625275b371cd275499df24d522cf0` |
| `tests/test_activation_look.sh` | `93ba1e2b2bcec1c9f439e9279abdc232d9428b23e916119d2dd181a7cc3e4db8` |
| `tests/test_module_cursor.sh` (unchanged) | `2601ab5ab2ebbebac829315bf77914a399c1795e960a6d3472d7eecf1466535e` |
| Wrapper / worker | `4b79fff4…d5d1` / `7fe27503…2aa0` |

Files changed from RED: the cursor module, its README, `plan.md` and
`progress.md`.

**Full suite.** Root's isolated full-suite run against the same frozen GREEN
sources completed **2,884 passed / 0 failed**, `FULL_SUITE_EXIT=0` (session
6865, terminal `911624`). Its log is `green-r1/full-suite.log`, SHA-256
`2ec83c573f7f2386f1c703823349e924fc218f2f664b4f84d5f43201e6cb4dfa`. The module
contract check passed within the suite. The result receipt is
`green-r1/root-result.json`.

Root's static checks also passed:

- `bash -n` on all 134 shell entry points (133 tracked `*.sh` files plus
  `atlasctl`);
- the scoped `git diff --check`.

No validation process is live.

## Limitations

- **Ordinary access only.** The preflight checks ordinary access at one
  moment. It is not an atomic snapshot, KConfig parser validation or a defence
  against concurrent edits.
- **Unverified writes.** `kwriteconfig6` ignores the result of `sync()`
  (upstream source). A failed save can still report success. This was neither
  reproduced nor fixed, and remains a separate open concern.
- **Effective value.** The recorded prior is the effective value, which can
  come from a system `kcminputrc`. Restore writes that name into the user
  file; this is existing semantics.
- **Privilege context.** The mode-000 fault fixtures are qualified only under
  the unprivileged, isolated test identity.
- **Old sentinel ambiguity.** An existing `__ATLAS_ABSENT__` record keeps its
  documented meaning. An earlier literal collision cannot be detected now.
- **Helper-pinned `/etc` spy.** The `/etc/xdg` fallback test depends on the
  helper name `_cursor_config_candidate_ok`.
- **Mock scope.** Lifecycle evidence uses mocked KConfig tools. Equivalence
  with native behaviour rests on the primary sources and the native probe.
- **Not observed:** `[$e]` expansion entries, invalid UTF-8, and normal
  (unmasked) dialog behaviour.

No live Plasma activation or next-login check was run. No distro or module tuple
is qualified. No commit is recorded here, and nothing has been pushed.

## Recommendation

Close the cursor portion of whole-audit finding 6 within the tested activation
and read boundary.

Create a scoped, reviewed local checkpoint as thiva2k. It should cover the
module, the README, the cursor activation tests, these reports and the
trackers. Do not push.

This repair is read safety only. The `kwriteconfig6` `sync()` concern remains
open as separate work. Other finding-6 modules and the milestone are also
separate. This does not qualify any distro or module tuple and does not
complete the milestone.
