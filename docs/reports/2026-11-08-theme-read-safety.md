# Theme color-scheme read safety

Status: reviewed. The focused GREEN run and the full isolated suite passed.
Recommended: a scoped local checkpoint.
Date: 2026-11-08. Committed baseline: `23abacb`.

This report covers the theme module's part of whole-audit finding 6: reads that
were not checked before activation and deactivation. The runner calls hooks
inside a conditional, so errexit is off, and both theme hooks ignored
`kreadconfig6`'s exit status. As a result:

- A failed or malformed read could be stored as the prior scheme before Atlas was
  applied.
- A failed read that printed `Atlas` could pass an active repeat.
- A failed read that printed the prior could consume an active record through
  the already-restored finalize path.
- An interrupted deactivation could restore despite a failed read.
- Command substitution also dropped trailing newlines, and a literal
  `__ATLAS_ABSENT__` value was indistinguishable from an absent key.

## Repair

The repair enforces the accepted RFC-0017 install/activation separation and
RFC-0029 rev 2 (write-once prior, exact restore, refuse drift, no terminal record
before success). The engine, marker schema, ownership model and install/update
behaviour are unchanged. Changes are limited to `modules/desktop/theme/module.sh`,
its README, `tests/test_activation.sh` and reporting.

- **Checked capture.** The raw read is framed with `\034`, which is appended only
  when the read succeeds. Exactly one output newline is removed, then the value is
  validated. Both hooks stop on failure before any decision or write.
- **Distinct absence confirmation.** A `__ATLAS_ABSENT__` result is reread with the
  default `__ATLAS_THEME_CONFIRM_ABSENT__`. Absence is accepted only if exactly
  that default comes back. A literal sentinel, a changed value, a malformed
  result or a failed confirmation is refused. The confirmation string is not
  reserved; it is a valid scheme name.
- **Shared scheme-name predicate.** The same check covers the live read and the
  saved prior. It rejects empty values, CR/LF, `/` (the apply tool reduces paths
  to a basename) and a leading `-` (it would become an option). Spaces, Unicode
  and punctuation are kept exactly. Invalid saved records are refused intact: no
  migration, rewrite or deletion.
- **Bounded ordinary-access preflight**, run before every capture:
  - **Files checked:** `kdeglobals` and `system.kdeglobals` in each config root,
    plus `/etc/kde5rc` when `KDE_SKIP_KDERC` is unset.
  - **Config home:** an absolute `XDG_CONFIG_HOME` is used raw. Only when it is
    unset, empty or relative does the check fall back to `$HOME/.config`, and
    only that fallback requires an absolute HOME.
  - **Config dirs:** absolute `XDG_CONFIG_DIRS` entries are cleaned lexically with
    `realpath -ms`, otherwise `/etc/xdg`.
  - **Parent walk:** an existing component must be a searchable directory. A
    missing component is allowed as fresh absence, except before `..`.
  - **Candidate file:** it must be a readable regular file, or absent and not a
    dangling link.
  - **No repair:** nothing is chmodded, created or repaired.
- **README** separates installation from explicit activation, explains each
  refusal, and gives retry, disown and recovery guidance.

The preflight is needed because KConfig returns success with a default or a
lower-priority value after an unreadable source. The exit status alone cannot
show what was read.

## Native reader evidence

Root ran the independently reviewed r2 native probe in private namespaces. It
completed **28 cases / 56 reads**, exit 0, with every read returning 0, no stderr
and no timeout. The result log SHA-256 is
`8043aac3959064755b33aa79c4c57b86fa9b8923d3510d7d6cbe62aebdf5c05f`. Reviewed
pins: wrapper `b1eb130ce9d7c367d07850cac8b723b22f3d571853d1da8bb5a74fb749cded8a`,
worker `6f0eea17ad257a94e4a3b70d9c8426e914b3df82fecbeca069a0ea18358beebf`.

The probe established:

- an empty value differs from an absent one, and literal sentinels stay literal;
- reads fall back successfully to a default or a named global value after an
  unreadable file or ancestor;
- `system.kdeglobals` and `/etc/kde5rc` are both consulted;
- relative roots fall back;
- **most importantly,** a symlink/`..` `XDG_CONFIG_HOME` is read physically, and a
  missing component before `..` returns absence.

That last result rejected an earlier blanket-normalization draft. The raw-HOME
versus lexical-DIRS rule above follows from it.

Limits of the probe:

- `kdialog` was masked and each read was time-bounded. The r1 attempt stopped
  when an inaccessible-parent case spawned an offscreen dialog, and root ended
  that attempt with a pidfd-directed TERM.
- r2 is evidence about the read API only. It does not show normal dialog
  behaviour, the module lifecycle or live Plasma.
- It did not test a DIRS entry combining a symlink with `..`.

## Tests-first evidence

- **Original assertions:** all 17 original activation assertions and the 13
  `test_module_theme.sh` lifecycle assertions are kept.
- **Strengthened first assertion:** "activate fails when theme not installed"
  passed even when activate succeeded. It now observes hook failure under an
  expected exit of 0, and requires no marker, mutation or read.
- **New cases:** real hooks are called conditionally, with faults at the raw
  mocked reader (exact status and output, plus distinct confirmation outcomes).
  Each case compares the setting, marker bytes, mode and inode. It logs every
  apply, delete and real marker-writer call, including same-byte rewrites.
- **Scenarios covered:**
  - failed reads in every lifecycle state, and malformed values;
  - literal sentinel and confirmation faults;
  - 20 activate and 4 deactivate access-guard kinds, including the fallback-HOME
    refusals;
  - lookup acceptance cases;
  - invalid saved priors;
  - exact valid names, including the confirmation literal;
  - retries, install/update independence and inactive no-ops.
- **Fixture isolation:** private HOME/XDG/GPG/runtime/temp, no session or display,
  `KDE_SKIP_KDERC=1` by default, ordinary nonzero faults only, and no host `/etc`
  writes.

**Original RED:** root observed **52 passed / 68 failed**, exit 1, session 34795
(terminal `b8346f`). All 120 assertions completed, and the 52/68 split matched
the expected counts. The isolation probe passed (413 files). The frozen r2 tests SHA-256 is
`eb46ae4af748d7dbced91453f1de95688c3f833cee77928a3ae93a5909385d38`. The RED
manifest is `12bf4f33de0722ce77b739ac34721a7cbd5db458fc37dc9002b649dca1c79b0d`.

**Composed-command precheck deviation.** The test author asked for the
single-quoted `PRE`/`READ_PRE` command strings to be syntax-checked before
execution. Root's r1 test review ran only the outer `bash -n` and a scoped
`git diff --check`. The composed-string precheck was omitted before RED was
frozen and run. In the actual executions every assertion ran to completion: all
120 RED assertions with the expected 52/68 counts, and 121 GREEN assertions with
none failing. The skipped step is recorded here as a procedural deviation.

## Review finding fixed before GREEN

Root and Argon review found that the first implementation used
`[ -z "${KDE_SKIP_KDERC:-}" ]`. That wrongly checked `/etc/kde5rc` when the
variable was exported but empty. The primary KConfig source
([kconfig.cpp](https://raw.githubusercontent.com/KDE/kconfig/master/src/core/kconfig.cpp),
lines 107-110) uses `!qEnvironmentVariableIsSet("KDE_SKIP_KDERC")`, so a variable
that is present skips the file even when empty. Production now tests for
presence with `${KDE_SKIP_KDERC+set}`. Root authorized a narrow test exception
that added one assertion, `theme lookup accepts kde5rc-skipped-empty and
completes lifecycle`. All 120 existing assertions are unchanged.

## GREEN

Argon independently accepted module r2 and tests r3. Root's frozen GREEN focused
run completed exit 0 (session 11660, terminal `243d29`) with **121 passed / 0
failed**: 108 activation and 13 lifecycle assertions.

GREEN preparation receipt (`green-r1/preparation.json`):

| Item | SHA-256 |
| --- | --- |
| Manifest (413 files) | `3e9ef3289770d16421790b6c51c971b19fad329726a7ecc04a458ff96fcf69f6` |
| `modules/desktop/theme/module.sh` | `356b524a3ae179b51c7dbfa834bb7b15d512bb5785efec7f3a12a9e3416ac0eb` |
| `modules/desktop/theme/README.md` | `0412dd10d5308418f4ea2fd6e207ddd53f2ce9f2481701652104950703b7736e` |
| `tests/test_activation.sh` (r3) | `41cf5ab23c4105439f717595ed69c30a0096131cfc948fa7fb23f7fb7ad55d08` |
| `tests/test_module_theme.sh` (unchanged) | `f61b1c728b8bc689f13dfb830d3da1c2404be1ea6b944f6f98f9808325305b1a` |

The receipt also pins the GREEN wrapper, the worker and the unchanged
`Atlas.colors` asset.

Files changed from RED: the theme module, its README, `tests/test_activation.sh`
(the authorized single-assertion exception), `plan.md` and `progress.md`.

**Full suite.** Root's isolated full-suite run against the same frozen GREEN
sources completed **2,780 passed / 0 failed**, `FULL_SUITE_EXIT=0` (session 56426,
terminal `3aabd3`, log `green-r1/full-suite.log`). Root also confirmed that:

- the module contract check passes;
- all 134 tracked shell files pass `bash -n`;
- the scoped `git diff --check` passes.

All validation processes are terminal.

## Limitations

- **Ordinary access only.** The preflight checks ordinary access at one moment.
  It is not an atomic filesystem snapshot, KConfig parser validation or a defence
  against concurrent edits. A file can change between the check and the read.
- **Privilege context.** The permission-fault fixtures (mode 000 files and
  directories) are qualified only under the unprivileged, isolated test
  identity. They are not qualified for every privilege context. Capabilities,
  ACLs and directory-search behaviour can make access results differ elsewhere.
- **Old sentinel ambiguity.** An existing `prior_colorscheme=__ATLAS_ABSENT__`
  record keeps its documented "key was absent" meaning. If an earlier buggy run
  captured a literal `__ATLAS_ABSENT__` value, that is unknowable now and has not
  been repaired or migrated.
- **Helper-pinned `/etc` mocks (tracked).** The `/etc/kde5rc` and `/etc/xdg`
  fallback cases rely on a test spy around the pinned helper
  `_theme_config_candidate_ok <absolute path>`. The spy fakes `/etc` results so
  host `/etc` is never inspected. Renaming the helper would break those cases'
  coverage. Real `/etc/kde5rc` semantics come only from the native probe.
- **Mock scope.** All lifecycle evidence uses mocked KConfig and apply tools. The
  equivalence of the lookup rules with native Qt/KConfig rests on primary sources
  and the r2 probe, not on these tests.
- **Not covered:** a DIRS entry combining a symlink with `..`; normal (unmasked)
  dialog behaviour.

No native Plasma activation lifecycle was run. No distro or module tuple is
qualified. No commit is recorded here, and nothing has been pushed; publication
remains pending the user's milestone review.

## Recommendation

Close the theme portion of whole-audit finding 6 within the tested
activation/read boundary. Create a scoped, reviewed local checkpoint as thiva2k
covering the module, README, activation tests, these reports and the trackers.
Do not push. Then continue the remaining whole-audit findings. This does not
qualify any distro or module tuple and does not complete the milestone.
