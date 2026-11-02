What this change does: SSH now generates requested identities in a private staging directory inside `.ssh` and publishes each final filename exclusively. Failed publication removes only this invocation's matching private inode; a complete pair survives later cleanup or ownership-recording failure. The review assumes one workstation operator and benign concurrent generation attempts.

Independent scoped verdict: **PASS, no remaining actionable findings.** After correcting the fixture defect described below, the root-operated full suite completed with **2,136 passed, 0 failed**, terminal exit `0`, including all 39 new assertions. Recommend this Part B repair as a reviewed local checkpoint. This verdict does not clear all SSH behavior or release readiness.

## Connected review

Read the complete production/README diff and frozen 39-assertion test file. Traced the new generation helpers through `module::install`, the unchanged `check` predicate, and `verify`/doctor through the actual runner. Read the connected parent predicate, inode identity helper, module cleanup/tracking mechanism, key recording/manifest path and existing generation, passphrase, pin, trap and recovery tests. Checked the relevant architecture, conventions, module-authoring and CONTRIBUTING contracts, RFC-0004 ownership/lifecycle rules and RFC-0038 recovery boundaries.

- `modules/core/ssh/module.sh:285` rejects either occupied final name, including dangling links, and validates lexical parents before any generation. `_ssh_ensure_dot_ssh` checks parents before creation and again afterward; new directories use umask `077`, and an existing user directory is not chmodded.
- `_ssh_generate` at line 378 creates a unique mode-700 stage directly inside `.ssh` and tracks only that stage. `_ssh_generate_staged` checks both regular nonsymlink outputs, requires a public fingerprint, applies private `600`/public `644` modes and preserves the encrypted-key empty-passphrase rejection check before publication. The askpass helper still contains resolver code rather than a passphrase; no new secret assignment or argument was introduced.
- `_ssh_publish_generated` at line 350 rechecks both names and parents, then reserves the private filename with `ln -T` without force. An unsuccessful reservation returns without removing either final name. The public filename uses the same exclusive operation after another parent check. Unsupported hardlinks fail without an overwrite fallback.
- Public publication failure compares the final private file's device/inode with the still-existing staged private inode before unlinking. It rejects symlinks and preserves a replacement. The staged inode remains present until this rollback decision finishes. This does not reuse the restore writer's mutable tracking arrays.
- After both links succeed, both final names must still identify the staged files. The wrapper then removes only its stage through checked cleanup. Cleanup failure reports an unclaimed pair and prevents recording; recording failure likewise preserves the pair and gives explicit import guidance. The unchanged global cleanup backstop tracks the stage, never the final key names.
- RFC-0004 rows 9/11 convergence is preserved: `check` still treats an existing default private identity as external state. Direct install leaves a regular private-only identity alone, so a stale pin or missing pin with prior install evidence can be repaired successfully. Missing-public guidance in verify/doctor remains informational; it does not turn that external identity into owned broken state.

The implementation separates staging/validation, exclusive publication/rollback and invocation cleanup because each has a distinct ownership boundary. No lock, reservation database, engine change, recovery format change or general cleanup redesign was added. The README explains same-filesystem staging, hardlink requirements and interrupted/unclaimed state.

## Test-design and regression review

The final approved matrix is SHA-256 `b90b906ee989789f01ea7e8938823fb7a6e1bac365dfc3e1f976aab4b8008710`. Its last change reduced redundant K3 combinations without changing behavior. Review corrected two earlier design choices before tests: private-only identities retain successful direct install during pin repair, and K13 models only a controlled parent-permission change rather than promising cleanup after malicious path redirection.

Reviewed all 39 assertions before production changed. They cover seven unsafe existing-name states; two direct generation guards; complete-pair convergence; six private-only runner/direct/doctor paths; four parent cases; eight staged-generation cases; and eleven publication/rollback cases. Missing-pin runner coverage uses a header-only manifest as prior install evidence. A separate never-installed/no-manifest control correctly remains a skip.

The synchronous contender fixture pauses the first invocation at the private-link boundary, runs the real runner for a second invocation, then resumes the loser. Module re-sourcing and the on-disk recursion guard were traced. Failure fixtures record that the intended link or chmod boundary was reached, so old code bypassing that boundary cannot pass accidentally. Shell shims use exported fixture bindings to avoid production-local variable shadowing. Cleanup cases also snapshot an unrelated `.ssh` key and sibling `.atlas-key.*` stage; directory inspection errors do not count as successful cleanup.

Independently read the original root-operated RED log and exit receipt: **108 passed, 35 failed**, exit `1`. The 35 predicted assertions failed; the four new controls and all 104 existing SSH assertions passed. The four controls were complete external pair, private-only healthy pin, private-only never-installed pin, and safe existing `755` directory. The separate probe exited `0` and reported a private source copy and synthetic Git index containing 376 files. These are observed results, but later validation exposed that one assertion failed at the wrong fixture boundary; the original RED is not accepted proof for that corrected case.

RED evidence remains private under `.local/state/atlas/ponytail-audit-20261102/ssh-key-fix/`:

| Evidence | SHA-256 or value |
| --- | --- |
| `focused-red.log` | `5c32b17f1003c8511cdd939998cf27039f2bde0f7f28dca4ff8ce1ffd61fdce6` |
| `focused-red.exit` | `1` |
| `probe-red.log` | `4ea564b05b37cc85e6b8ec06384804db3f5e4c6732a284f33f8425dcafa98d67` |
| `probe-red.exit` | `0` |
| Production module during RED | `ad7d968fe8537915d9d16539eb54e7df2bfb28edd6d873e7849f4dc334bbbca8` |

## Initial full-suite failure and fixture correction

The first candidate full suite completed with **2,135 passed, 1 failed**, terminal exit `1`. The sole failure was `SSH key publication private_link_fail preserves ownership boundaries`; the other 38 new assertions and all existing assertions passed. This is a failed validation checkpoint, not GREEN.

Source tracing found a fixture classification error: the `private_*` alternative in the keygen-forbidden setup also matched `private_link_fail`. The keygen shim therefore returned `97` before the private-link fault could run. The assertion correctly required an injection marker and failed because that marker was absent. I missed this overlap when reviewing the fixture groups; the original RED failure for this case occurred before its intended publication boundary. No production change was justified by this result.

Reviewed the exact one-line correction independently against the executed `source-r1` test. It replaces `private_*` with the six explicit external-private state cases. The 39 assertions, failure injection and marker requirement are unchanged. Repaired test SHA-256: `0f13367086646fc1b9dc2c295727368d241d1ef70d57b7b523d52c1bddf62634`. Production and README hashes remained unchanged. The coordinator then ran corrected RED and the final full suite, as recorded below; this reviewer performed no workloads.

Initial failed full-suite receipts remain private under `.local/state/atlas/ponytail-ssh-key-suite-20261102/`; their preservation is required alongside the later corrected receipts.

| Initial full-suite receipt | SHA-256 or value |
| --- | --- |
| `full-suite-r1.log` | `a4f15dc3752b690ff9850e58b962cc9a75bb2223d59b90b464951aa79394af35` |
| `full-suite-r1.exit` | `1` |
| `full-suite-r1.started` | `2026-11-02T17:18:20Z` |
| `snapshot-r1.sha256` | `1ba2703e0db46aea968dd228588e23951cc95ae5fb907445cdf48ecc70127793` |

## Corrected RED and final GREEN

Independently read corrected RED's log, exit and probe receipts and reconciled all 39 assertion names. Against the old module, the corrected test produced **4 passed, 35 failed**, exit `1`, with the same four controls passing. The 104 existing assertions were not repeated in this focused rerun. The probe exited `0` and verified 376 files. Rehashed the executed old module (`ad7d968f…`) and corrected test (`0f133670…`); both match the intended counterfactual source set. The original wrong-boundary result and failed full suite remain preserved above.

Corrected RED receipts remain private under `.local/state/atlas/ponytail-audit-20261102/ssh-key-fix/r2/`:

| Corrected RED receipt | SHA-256 or value |
| --- | --- |
| `focused-red.log` | `ccf9c34a532efd497c21b1159d458579644ac18116837538cb4b2dbc3f07063e` |
| `focused-red.exit` | `1` |
| `probe-red.exit` | `0` |
| `snapshot-red.sha256` | `e4c74f6c4b62fdbc8eff7a644155d92ece89d98c4b81f1de93d982d8c6e24b84` |

Independently read the final full-suite log, start, exit and probe receipts. The suite started at `2026-11-02T17:29:46Z` and completed with **2,136 passed, 0 failed**, `FULL_SUITE_EXIT=0`, and separate exit receipt `0`. All 39 new assertions are individually successful at log lines 2166–2204, including the corrected private-link failure case. The separate probe exited `0` and verified the 378-file private copy and synthetic Git index.

Final GREEN receipts remain private under `.local/state/atlas/ponytail-ssh-key-suite-20261102/r2/`:

| Final GREEN receipt | SHA-256 or value |
| --- | --- |
| `full-suite-r1.log` | `81fdcc84dc1d855a2c6c4cae101e2df0894f02551c382d7cbedc348cb7e8c210` |
| `full-suite-r1.exit` | `0` |
| `full-suite-r1.started` | `2026-11-02T17:29:46Z` |
| `probe-r1.log` | `7783c263ad5821b8105e42089cd06d98f20da83a56799f9f185bf7bcf3fe3ca9` |
| `probe-r1.exit` | `0` |
| `snapshot-r1.sha256` | `7e8caba0dcc1acd584b3469ddb303490ce6aa99e6432f09df2c0c220369ec4b9` |

## Validated source binding

Rehashed both current reviewed files and their final executed `source-r1` copies; each pair matches:

| File | SHA-256 |
| --- | --- |
| `modules/core/ssh/module.sh` | `67cdfbfec86c732f0520e647bc4eca3f0c935ab3a330fd70efc569347bd3e7a8` |
| `modules/core/ssh/README.md` | `1ea608c374290febf3ff2cd10c695b25bbb5e16be125c5f2dd1218e5555710d7` |
| `tests/test_ssh_key_writer.sh` | `0f13367086646fc1b9dc2c295727368d241d1ef70d57b7b523d52c1bddf62634` |

Read the finalized engineering report at SHA-256 `924c325b2b267c4b2bd6f0404987b5befd2672c16eed906a303db60bb9cc8bf2`. Its receipt-only updates preserve the original failure history and distinguish the scoped repair from remaining audit work. The earlier full-suite test snapshot was SHA-256 `701a26abf439f7d7c12f1f9bef4616b18ef0360c0f417c63437fbdd858473564`; the table above binds the reviewed correction. Production and README bytes did not change between the failed first suite and final GREEN.

## Method and limits

Applied Ponytail Review and Audit's connected-code, concrete-case and smallest-complete-change rules, together with Karpathy's scope discipline. Applied the gstack critical/informational checklist to data writes, race boundaries, failure handling, caller completeness, test validity and gate preservation. This is a scoped checklist review, not a full gstack prelanding/release workflow or a new whole-repository audit. No telemetry, outside-provider review or network call was made.

Read the actual final enclosure wrapper and worker. They clear the environment, separate user/PID/network/IPC/UTS namespaces, mount `/usr` and source read-only, and provide private tmpfs HOME/XDG/runtime/work/temp paths. The worker verifies source hashes before and after copying, creates a synthetic Git index without real repository history/configuration, and invokes the unchanged `tests/run.sh`. Operator home, credentials and desktop/session bus are outside the boundary. This validates the isolated synthetic cases, not a native workstation installation.

K13 changes only permissions on the original fixture directory after private publication. Its required result is that the second parent check blocks public publication and the existing matching reservation/stage are cleaned. It does not replace an ancestor or prove safety against a malicious same-UID actor changing paths between shell checks. The unchanged global cleanup mechanism is not a descriptor-based defense against that excluded actor.

The two names are separate filesystem operations. Abrupt termination can leave an unclaimed half, pair or stage; power-loss durability is not promised. Hardlink support and native filesystem security labels still require real platform qualification. Deterministic interleaving is not natural concurrency stress, and arbitrary concurrent manifest import/registration is outside this repair.

The [whole-code audit](2026-11-02-ponytail-whole-code-audit.md) remains the wider finding baseline. In particular, **finding 14 (GitHub key lookup/JSON handling) and finding 20 (unmanaged verification behavior) remain open**. The informational missing-public guidance here does not repair finding 20's existing tool or directory-permission checks. No blanket SSH clearance, distro support, newcomer-journey completion, final Cloudflare audit or release approval follows from this review. Publication remains pending the user's milestone review.

Verdict: Ship this scoped Part B repair as a reviewed local checkpoint. Together with the separately reviewed pin checkpoint `92df6f7`, it completes the scoped writer repair for audit finding 2. See the [engineering report](2026-11-02-ssh-key-repair.md) for implementation closeout. Publication remains pending milestone review.

Not checked: native distro/home-filesystem qualification, live SSH/GitHub authentication, operator credentials, natural concurrency stress, malicious same-user ancestor replacement, crash/power-loss recovery or full release readiness. This reviewer changed only this report and performed no production edits, test execution, staging, commit or push.
