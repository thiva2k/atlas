# Cursor theme read safety: review record

Date: 2026-11-08. Baseline: `a14665e`.

This file records the review chain for the cursor read-safety repair. It was
compiled by the implementer from saved review transcripts and root's receipts.
It is **not** a fresh independent review.

What this change does: cursor activation and deactivation now stop before
changing `kcminputrc [Mouse] cursorTheme` or the activation record when the
current value cannot be read reliably. That covers a failed read, an
unrestorable name, an unconfirmed absence, and a `kcminputrc` that KDE may have
silently skipped. Saved priors get the same name check. Restores now pass the
recorded name after `--`.

## Review chain

1. **Design r1.** Root review produced two must-fixes:
   - apply the value predicate to loaded saved priors, keeping CRLF records and
     the legacy sentinel valid;
   - treat native N2 outcomes as observations, not pass criteria.

   Argon independently confirmed the saved-prior blocker and added two
   findings:
   - the test writer mock must stop parsing options at `--`, and the tests
     must compare exact argv bytes;
   - every observation and cleanup path must be anchored to `FIXTURE`, with
     permissions restored before cleanup, and both `qmljsdebugger` spellings
     must be tested.

   Argon endorsed the module-local shape (saved transcript
   `design-review-r1-terminal.txt`, `fb64a285…627b`).
2. **Design r2.** All of the above were incorporated. Argon accepted the
   direction with no blocker, pending native evidence (`e93cfc05…d5d8f`).
   No new RFC was needed.
3. **Native probe.** Root reviewed and ran it (session 72928, exit 0, log
   `025ddbcc…baf9c`). Argon accepted the N1–N6 observations. Result: no design
   change and no fallback; the candidate set, root rules, `--` restore and
   predicate were confirmed.
4. **Tests and helpers.** Root reviewed both. The syntax mode parsed every
   assembled assertion body: 153 / 0 (session 63840).
5. **RED.** Frozen RED gave 65 passed / 88 failed, exit 1 (session 53304).
   This exactly matches the author's expected labels. Manifest `abee0c56…f852`.
6. **Implementation review.** An independent Ponytail review accepted the
   module and README (saved transcript `implementation-review-r1-terminal.txt`,
   `11af13bf…b77e`). It found no blockers and said the code is ready for GREEN
   freeze. It reviewed the candidate README before the README correction below.
7. **README correction.** Root found that the README lacked the Fedora-only
   install scope. The prerequisites sentence was added
   (`d995d446…` → `63e6ef17…`), and root accepted it. The module is unchanged
   (`7a0bb47b…`).
8. **GREEN.** The focused run gave 153 / 0, exit 0 (session 1617), with tests
   unchanged from RED.

## Connected checks recorded

- **Capture:** both hooks run the preflight and the checked, framed read before
  any decision or write. Deactivate still never reads for an absent or
  inactive record.
- **Predicate:** live values and saved priors share one predicate. CRLF records
  and the legacy sentinel stay valid, and refused records are left untouched.
- **Restore:** the restore uses `-- "$prior"`. The `Adwaita` write and the
  absent delete are unchanged.
- **Candidate set:** `kcminputrc` only. Root rules follow theme and native N6.
- **Lifecycle:** install, update, verify, remove, backup and restore are
  unchanged and independent of reader faults.
- **Messages:** every refusal says what failed, that nothing changed, and how
  to recover.

## Process and boundaries

- **Author skills:**
  - Invoked: `andrej-karpathy-skills:karpathy-guidelines`,
    `superpowers:test-driven-development` and
    `superpowers:verification-before-completion`.
  - Read as instructions from the Codex install: `ponytail`, `ponytail-review`
    (author self-check only) and `gstack-plan-eng-review` (design stage). Its
    scripts were not run.
- **Boundaries:**
  - the author ran no tests, probes or suites;
  - root alone froze and executed;
  - every validation ran in private namespaces, with no network, session bus
    or display, a private HOME and XDG directories, and no host `/etc` writes;
  - the native probe masked `kdialog`.

## GREEN verification

| Item | Value |
| --- | --- |
| Focused GREEN | **153 passed / 0 failed**, exit 0, session 1617 (log `1fe04dd7…1a2f`) |
| GREEN manifest | `5b19b846…ef17` (415 files) |
| Module / README | `7a0bb47b…cf5a` / `63e6ef17…f0` |
| Tests | `93ba1e2b…db8` / `2601ab5a…35e`, both unchanged from RED |
| Full isolated suite | **2,884 passed / 0 failed**, `FULL_SUITE_EXIT=0`, session 6865, terminal `911624` (log `2ec83c57…4dfa`) |
| Module contract check | passed within the full suite |
| `bash -n` (134 shell entry points: 133 tracked `*.sh` files plus `atlasctl`) and the scoped `git diff --check` | passed (root) |
| Receipt | `green-r1/root-result.json`; no validation process is live |

## Verdict

Recommend a scoped local checkpoint. The focused and full-suite results and the
independent implementation acceptance support closing the cursor portion of
whole-audit finding 6 within the tested activation and read boundary. Commit
locally as thiva2k and do not push. The `kwriteconfig6` `sync()` concern, the
other finding-6 modules and the milestone are separate work.

Not checked:

- No workload was run by the author of this record; the results above are
  root's receipts.
- Native Plasma activation, deactivation and the next-login effect were not
  exercised.
- No distro or module qualification is claimed.
- There is no atomic snapshot or protection against concurrent edits.
- The `kwriteconfig6` `sync()` failure path is unresolved.
- Permission faults are qualified only under the unprivileged, isolated test
  identity.

Publication remains pending the user's milestone review.
