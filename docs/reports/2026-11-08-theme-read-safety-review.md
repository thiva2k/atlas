# Theme color-scheme read safety: review record

Date: 2026-11-08. Baseline: `23abacb`.

This file records the review chain for the theme read-safety repair. It was
compiled by the implementer from the review artifacts and root's reported
results. It is **not** a fresh independent review.

What this change does: activation and deactivation now stop before changing the
KDE color scheme or the activation record when the current scheme cannot be read
reliably. That covers a failed read, an unsafe name, an unconfirmed absence, and
a configuration file KDE may have silently skipped. Saved prior names get the
same name check before use.

## Review chain

1. **Design review.** One must-fix: the draft applied lexical cleaning to every
   config root. Root's native r2 probe showed that `XDG_CONFIG_HOME` is resolved
   physically and that a missing component before `..` reads as absence. The
   corrected design keeps that root raw, cleans only `XDG_CONFIG_DIRS` entries
   lexically, and refuses unresolved `..`. Accepted with no new RFC.
2. **Native probe review.** The r2 helpers were independently pinned (wrapper
   `b1eb130c…`, worker `6f0eea17…`). The observations review checked all 56 rows
   and the log SHA-256
   `8043aac3959064755b33aa79c4c57b86fa9b8923d3510d7d6cbe62aebdf5c05f`. Its scope
   was limited to the read API, with the dialog masked.
3. **Enclosure review.** The adapted Plymouth enclosure was accepted:
   - private namespaces and read-only source/system;
   - GREEN may differ from RED only in the theme module, its README and the
     trackers;
   - the synthetic Git index does not prove the real index is clean.

   The tests later needed one authorized exception (item 7).
4. **Root test review r1.** Two must-fixes:
   - add the confirmation-default literal as an ordinary valid name;
   - add relative and empty fallback-HOME refusals, with observations anchored
     to the original fixture.

   Both were added in r2. Gemini separately reviewed the frozen r1 snapshot.
5. **RED.** The frozen r2 tests (`eb46ae4a…`) against unchanged production gave
   **52 passed / 68 failed**, exit 1 (session 34795). All 120 assertions
   completed, and the 52/68 split matched the expected counts. The isolation
   probe passed.
6. **Composed-command precheck (deviation).** The precheck of the composed
   `PRE`/`READ_PRE` strings that the test author requested was not run before
   RED; only the outer `bash -n` and `git diff --check` were. Actual RED and
   GREEN executions completed every assertion with the expected counts, so no
   parse failure affected the results. The skipped step is recorded, not
   excused.
7. **Implementation review: root/Argon finding.** The first module used a
   value test for `KDE_SKIP_KDERC`. KConfig's primary source (`kconfig.cpp`
   lines 107-110, `!qEnvironmentVariableIsSet`) skips `/etc/kde5rc` whenever the
   variable is present, even if empty. Fixed with `${KDE_SKIP_KDERC+set}`, plus
   one authorized regression assertion (`kde5rc-skipped-empty`). The 120 existing
   assertions are unchanged.
8. **Acceptance.** Argon independently accepted module r2 and tests r3.

## Connected checks recorded

- **Capture.** Both hooks capture before any decision or write. The status-framed
  capture keeps trailing newlines until validation. The absence confirmation uses
  a distinct default, and the confirmation literal is still a valid name.
- **Write-once and recovery paths.** The write-once prior, the active-repeat
  no-op, refuse-drift, already-restored finalize and the absent/inactive
  deactivate no-op are preserved. Each now acts on a verified current value.
- **Install independence.** Install, update and verify never read or change the
  active scheme.
- **Untrusted input.** External scheme text is handled as data; it is validated
  before any state write and never evaluated. The test spies evaluate only
  locally sourced function definitions.
- **Pinned helper.** The `/etc` candidate spy depends on the helper name
  `_theme_config_candidate_ok`, which is tracked as a limitation. Against the
  baseline the `/etc` cases failed because the hooks mutated, not because the
  helper was missing.

## GREEN verification

Root's frozen GREEN focused run gave **121 passed / 0 failed**, exit 0 (session
11660, terminal `243d29`). The source and test pins are in the main report
(`2026-11-08-theme-read-safety.md`); the GREEN manifest is `3e9ef328…`.

**Full isolated suite (root receipt):** **2,780 passed / 0 failed**,
`FULL_SUITE_EXIT=0` (session 56426, terminal `3aabd3`). The module contract
check, `bash -n` on all 134 tracked shell files and the scoped
`git diff --check` all pass. All validation processes are terminal.

## Verdict

Recommend a scoped local checkpoint. The focused and full-suite evidence and
Argon's independent acceptance support closing the theme portion of whole-audit
finding 6 within the tested activation/read boundary. Commit locally as thiva2k
and do not push. Remaining whole-audit findings and the milestone are separate
work.

Not checked:

- No workload was run by the author of this record. The results above are
  root's receipts.
- Native Plasma activation and deactivation were not exercised.
- Distro or module qualification is not claimed.
- There is no atomic snapshot or protection against concurrent edits.
- Permission-fault fixtures are qualified only under the unprivileged, isolated
  test identity, not for every privilege context. Capabilities, ACLs and
  directory-search behaviour can change access results.
- An old `__ATLAS_ABSENT__` record may hide an earlier literal-sentinel
  collision; this is unknowable.

Publication remains pending the user's milestone review.
