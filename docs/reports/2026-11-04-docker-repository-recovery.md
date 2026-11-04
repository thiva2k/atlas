# Docker repository ownership and interrupted recovery

Docker now preserves historical repository ownership, refuses edited or
unowned repositories, and recovers interrupted publication through a recorded
candidate witness. Fresh review accepted the source-cleanup correction and the
full isolated suite completed with **2,613 passed, 0 failed**, including all
**249 Docker assertions**. This supports a scoped local checkpoint; it does not
qualify native Fedora behavior or complete the cross-distro milestone.

## Problem and implemented behavior

The runtime checkpoint bound a recorded repository hash to the current
checkout template, so a source update could invalidate intact historical
ownership. Its repair writer could overwrite edited repositories, and state-only
marker rewrites always set `repo_created=1`, incorrectly claiming previously
unowned files.

The correction separates the recorded owned hash from today's desired
source. Verification checks the recorded owned hash and actual live repository
policy. Safe removal uses the recorded ownership hash without requiring the
current template or a policy check. Edited, linked, nonregular and unowned existing paths refuse
repair before marker or repository mutation; matching bytes alone cannot grant
ownership. State-only marker changes preserve `repo_created` and the recorded
hash. Detached verification does not depend on the current source template.

An explicit install may replace a proven owned historical repository. A private
source snapshot is validated before its hash authorizes pending intent. The
same-directory candidate is revalidated before publication. The optional
schema-1 pair `repo_pending_sha256` and `repo_pending_file` records the pending
hash and strictly validated candidate basename; legacy markers remain readable.
Older Atlas code refuses the unknown fields while a transition is pending.

The candidate remains as a hard-link witness through publication. Exclusive
creation refuses any existing destination; replacement retains the witness
while an exact-destination rename publishes its linked candidate. Recovery
requires the candidate and destination to be regular nonsymlink files with the
recorded hash and matching device/inode. An external file with equal bytes
cannot become owned after a known publication collision.

Ownership commits while the pending pair remains recorded. Only then are exact
owned temporary links removed and pending metadata cleared. Failed ownership
commit, failed unlink and failed pending-clear writes retain distinguishable,
recoverable states. Missing witness is accepted only after ownership has
already committed; prepared state with a missing witness refuses. Cleanup
never deletes the published repository as compensation or scans temporary
files with wildcards.

Independent design review accepted this as Docker-private recovery metadata
within RFC-0005's existing installing state and private atomic writer. It adds
no engine interface, lifecycle hook, package authority or generic transaction
framework. One pending target is settled before at most one transition to the
invocation's fixed desired snapshot. The existing runtime-conflict checks,
workload ownership, no-op update and package/service boundaries remain in scope.

## Original regression RED

The original reviewed test file contained **248 assertions: 137 existing and 111 new**.
It covers historical ownership, state-only flag preservation, path/type/parser
refusals, private source binding, privileged writer failures, hard-link
identity, known collisions and ordinary failures before/after publication,
ownership commit, witness cleanup and pending clearing. Fault cases require
proof that the fault occurred, truthful persisted state, no downstream package
or service mutation, and successful recovery where designed.

Root's isolation probe exited **0**, chunk `e613b9`. Focused RED session `79119`
finished with terminal exit **1**, chunk `52573d`: **169 passed, 79 failed**.
The failure labels matched the pre-reviewed prediction exactly; the 137 existing
assertions and 32 new safety controls passed. The report author independently
checked the saved log hash and passing/failing label counts by read-only
inspection. Production was unchanged from runtime checkpoint
`4d2a2b2aa9bf6dc2768e1c45f6b6a0a12f5851b2`.

| RED evidence | SHA-256 |
| --- | --- |
| Reviewed/frozen `tests/test_module_docker.sh` | `a71e5e0e4180df4c6275bf31859c588ebbdecf2ac025a0eab193f0b9612d833f` |
| Frozen 405-file manifest | `68aaf8459239e83cda4b3e70fb6ae0ac1157fb30ea6e5c6bc825a1003dbe5b57` |
| `red-r1/focused-r1.log` | `c826b61b19494b106aa1588f4d357fad3b0194c9147b853b48dcdb00ab03151e` |

Design/review/prediction records remain privately under
`.local/state/atlas/ponytail-docker-fix-20261104/repo-*`; new runner, snapshot
and execution receipts are under
`.local/state/atlas/ponytail-docker-repo-fix-20261104/`. They are private
validation artifacts, excluded from publication.

## Review finding and cleanup regression RED

Independent implementation review found that the private source-stage helper's
EXIT cleanup ignored an `rm` failure. The helper could return success and allow
package/service work even though required temporary cleanup failed. The author
added a regression before correcting this newly found failure boundary; all 248
previous assertions remained intact.

Root ran this second RED against the explicitly pinned repository-recovery
candidate, not the unchanged runtime-checkpoint production used for the original
RED. Module SHA-256 was
`99ef0e6eca294978fd2d280584fbb2013426266e75a63b374eda9d31d5ec696d`;
README SHA-256 was
`8395806e60a1c9aa6075b3ad3083a79dfacf70912d35ab71296224cb201ea856`.
The reviewed enclosure and selected source scope remained unchanged.

The RED-r2 isolation probe exited **0**, chunk `0ee74e`. Focused session `41547`
finished with terminal exit **1**, chunk `6698fd`: **248 passed, 1 failed out of
249**. The sole failure was exactly the new expected assertion:
`docker repo source staging cleanup failure stops downstream work and recovers`.
The report author read the terminal log and verified its hash. The original
169-pass/79-fail result above remains the historical regression baseline.

| Cleanup-regression RED evidence | SHA-256 |
| --- | --- |
| Reviewed/frozen `tests/test_module_docker.sh` | `beb61d7b02a3bd4f460fab81d38347f24eade6a41ca3f6c666d608a0f8253839` |
| RED-r2 frozen 405-file manifest | `2790b2b8cf6d8538c761f3d8ae5ebfb0fc7a72425b4f318690214efe8eac36fd` |
| `red-r2/focused-r1.log` | `5710755d0d1435fba4a335f7fb4f2c39c9e7bf844259d379f8328b950250a9b9` |

The correction now checks source-stage cleanup failure and stops downstream
work instead of returning success. Fresh independent and root review accepted
the correction before the full isolated GREEN run below. This focused RED
remains the preserved evidence of the cleanup defect before that fix.

## Completed review and full isolated GREEN

The corrected implementation passed fresh independent/root review. Root's
GREEN-r2 isolation probe exited **0**, chunk `d7d52f`. Full-suite session `86342`
finished with terminal exit **0**, chunk `46cee9`; the saved trailer is
`FULL_SUITE_EXIT=0`. The actual result was **2,613 passed, 0 failed**, with all
**249 Docker assertions passing**. All validation workloads are terminal.

Root counted the Docker results separately. The report author independently
read the saved log, counted 2,613 overall and 249 Docker passing labels with no
failure labels, and verified the log, manifest and current implementation/test
hashes below. No separate focused GREEN run was needed.

| Final GREEN evidence | SHA-256 |
| --- | --- |
| `green-r2/full-suite-r1.log` | `23f60a2f7f0644c7001bd530fd1ed17fad08d0ca709c2ffaefe070c23212207b` |
| Frozen 405-file manifest | `7803a53084a9f271b4a29ca0c2cc29ec194032623d57a5bf53fef22801f69e7d` |
| `modules/development/docker/module.sh` | `bfdfc8a5eb28bcd129d63d5188988de0232bd98ed01b5ea0c17e2282c5bb09cc` |
| `modules/development/docker/README.md` | `8395806e60a1c9aa6075b3ad3083a79dfacf70912d35ab71296224cb201ea856` |
| Unchanged RED-r2 `tests/test_module_docker.sh` | `beb61d7b02a3bd4f460fab81d38347f24eade6a41ca3f6c666d608a0f8253839` |

Only the Docker module and root's plan/progress records changed between frozen
RED-r2 and GREEN-r2; the README and all regression tests were unchanged. This
engineering report is outside the frozen source set and was finalized after
validation. Its documentation changes do not alter the tested implementation.

## Isolation and limits

The accepted enclosure clears the environment, isolates user/IPC/PID/network/UTS
namespaces, mounts system tools and reviewed source read-only, and provides
private HOME, XDG, runtime, GnuPG, temporary and writable work directories.
Operator HOME, credentials, desktop/session buses and writable host
configuration are not mounted. Docker/package/systemd operations are mocked;
FIFO-read traps and ordinary nonzero faults avoid blocking or intentional
crash signals. Filesystem links and atomic file operations use private fixtures.

The worker checks enclosure and source hashes before creating a synthetic Git
index with an empty template and no remotes. The 405-file source snapshot
excludes `.superpowers`, `.git`, `.local`, `.codex`, `.agents` and `.aws`.
Its inventory checks do not audit excluded historical files, the real Git
index/history, hooks or operator configuration.

The recovery model addresses process interruption and ordinary command/marker
failures. It does **not** establish power-loss durability or guarantee filesystem
persistence ordering across an abrupt machine failure. It assumes one lifecycle
operation and does not claim protection against a malicious root rewriting the
marker and retained witness. Real Docker daemon behavior and native Fedora
installation/recovery are not validated; no exact module/distro tuple is
qualified by these mocks.

## Recommendation and remaining scope

Accept a scoped local checkpoint for the reviewed Docker repository-ownership
and recovery correction, its regression tests and documentation. Karpathy
guidance and scoped Ponytail review support this bounded result; they do not
replace the final milestone or release review. The earlier whole-repository
Ponytail audit is complete, with remaining remediation and final milestone
review still outstanding.

Native Docker/Fedora qualification, the complete newcomer journey, final
Cloudflare security audit and publication require their own evidence. This
checkpoint is not Docker native closeout or cross-distro milestone completion.
