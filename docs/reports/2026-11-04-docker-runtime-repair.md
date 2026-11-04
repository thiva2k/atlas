# Docker managed runtime repair — finding 13

Docker repair and detached re-enrollment now accept Atlas's expected active
vendor containerd service while retaining refusal for unowned or conflicting
runtime state. Independent implementation review passed and the full isolated
suite completed with **2,501 passed, 0 failed**, including all 137 Docker
assertions. This supports a scoped local checkpoint for finding 13; separate
repository-ownership defects still prevent Docker closeout.

## Problem and implemented behavior

Docker repair previously rejected any active `containerd.service`, including the
vendor service installed with Atlas's own Docker CE package set. That prevented
repair from installed or interrupted-install state and prevented re-enrollment
after safe detachment, which leaves packages and containerd in place.

The correction permits this active service only when a successfully
loaded Atlas marker records installing, installed or detached Docker provenance,
`containerd.io` is installed, and read-only queries establish all of:

- The effective unit fragment is exactly
  `/usr/lib/systemd/system/containerd.service`.
- Effective `DropInPaths` is empty and `NeedDaemonReload` is exactly `no`.
- The fragment's package-owner query succeeds and identifies exactly
  `containerd.io`, with a single valid RPM identity.

Failed queries, unexpected or multiline output, custom units, effective drop-ins,
pending daemon reload and foreign package owners refuse the exception. An absent
marker cannot qualify even when package and unit evidence match. Foreign
containerd/CRI/Kubernetes packages and active crio/kubelet remain conflicts.
Package provenance does not prove that package-owned bytes are unmodified.

The module-private `_docker_containerd_provenance_valid` predicate is called
from Docker's existing shared runtime-conflict predicate, so managed repair and
detached re-enrollment receive the same narrow handling.
It adds no engine interface, lifecycle hook, package action, daemon reload or
workload operation. RFC-0005 ownership and workload rules, RFC-0028 package-cache
behavior and RFC-0039 platform qualification boundaries remain in force.

## Completed design, test review and RED

Independent design review accepted finding 13 for tests-first implementation.
Independent connected-test and enclosure review accepted the regression tests
and the prepared isolation helpers before root execution. Karpathy's
small-change guidance and Ponytail connected-code review were applied. The
reviewer also applied the scoped gstack critical/informational checklist; this
is not a complete gstack release review or whole-repository milestone audit.

The Docker file contains **137 assertions: 51 existing and 86 new**. The new
matrix exercises installed repair, interrupted install and detached
re-enrollment; absent-marker refusal; missing/foreign packages; competing
services; custom or malformed unit metadata; query errors; and ownership
lookalikes. Refusal assertions check marker bytes and inode, repository
preservation and absence of key import, package installation or service
mutation. Hook invocation uses explicit conditional status capture, matching
the runner's disabled-errexit behavior. Mock installation invalidates the
package-query cache as production does.

Root completed the isolation probe (evidence chunk `cac57a`) and focused RED
session `57116`, terminal exit **1**, final chunk `2c6d2b`. The actual result was
**134 passed, 3 failed**. These were exactly the three expected failures:

- `docker installed repair accepts its active vendor containerd`
- `docker interrupted install accepts its active vendor containerd`
- `docker detached reenrollment accepts its active vendor containerd`

All other focused assertions passed. The reviewed tests ran against unchanged
Docker production from HEAD `34798f531570f9542ace8bd7d5532363bf87ea65`.

| RED evidence | SHA-256 |
| --- | --- |
| Reviewed `tests/test_module_docker.sh` | `91954aca1368472608ece2f8b8a66b8adb1a48c0876e941c2d258f519b8f142a` |
| Frozen 403-file manifest | `a7d2559116e8dd456c48823206f2190aa8843c20b1995099b3ceab44ab40e987` |
| Root's focused RED log | `acbfea987839de9de2db7588177a874b0a2a241a7614c25f46a0973294139011` |

Private design, review, runner, snapshot and execution receipts are retained
under `.local/state/atlas/ponytail-docker-fix-20261104/`. Private artifacts are
not publication content.

## Isolation and evidence limits

The established Bubblewrap enclosure clears ambient environment and separates
user, IPC, PID, network and UTS namespaces. HOME, XDG paths, runtime, GnuPG,
temporary directories and the writable source copy are private. System tools
and the reviewed source snapshot are read-only mounts. Operator HOME,
credentials, desktop/session buses and writable host configuration are not
mounted. The worker checks namespaces, filesystem boundaries and source hashes
before constructing a private Git index with an empty template and no remotes.

The prospective source snapshot excludes `.superpowers`, `.git`, `.local`,
`.codex`, `.agents` and `.aws`; 51 historical files are outside this selected
source scope. Tests that inspect the synthetic index therefore inspect only the
403-file selected snapshot. They do not establish cleanliness or coverage of
the excluded historical files, the real Git index, Git history, hooks, remotes
or operator configuration. The unchanged full-suite entry point ran
against this selected source scope; that is not a claim of full history audit.

Docker, RPM/package, privilege and systemd interactions are substituted in the
fixture. Private proc fixtures prevent accidental host-process inventory, and
faults use ordinary nonzero exits. These tests establish shell lifecycle and
refusal behavior under mocks. They do not validate a native Docker daemon,
real Fedora systemd/package behavior, an exact distro/module tuple or a
newcomer journey on a fresh Linux installation.

## Completed implementation review and GREEN

A fresh independent Ponytail review examined the complete Docker module, tests,
README, both runtime-conflict callers, marker/install/remove lifecycle, package
helpers and runner conditional semantics. It accepted the runtime-only
implementation without new findings before root executed GREEN. That review
retained the separate repository-ownership findings and made no native-platform
or publication claim.

Root's GREEN isolation probe passed (chunk `e3ec60`). Full-suite session `70766`
finished with terminal exit **0**, chunk `b09961`, and saved trailer
`FULL_SUITE_EXIT=0`. Actual result: **2,501 passed, 0 failed**, including **all
137 Docker assertions**. Root counted assertion labels independently; this
report's author also read the saved log and confirmed 2,501 total and 137 Docker
passing labels. No separate focused GREEN run was needed. Root additionally
reported passing CI recursive shell syntax and all **31 module-contract checks**.

| GREEN evidence | SHA-256 |
| --- | --- |
| `green-r1/suite-r1.log` | `b9cd36e81e1febbc84c909c082beca5ce78ffec40df08d8fdb715bd266315e84` |
| Frozen 403-file manifest | `a4004751871818a81e8b8fcdb67a4ae27b9867f57d3049c4aeb9eac34b74b545` |
| `modules/development/docker/module.sh` | `6f127864b93438c9dd833a4c0efc7146cdf0cade97b262f23645e46120bff038` |
| `modules/development/docker/README.md` | `ec53a28a49ffed7e98b2da07bd62a5d6655f4f1aa321585bbdd6f7df55d7c876` |
| Unchanged `tests/test_module_docker.sh` | `91954aca1368472608ece2f8b8a66b8adb1a48c0876e941c2d258f519b8f142a` |

The report author independently checked these log, manifest and implementation
hashes using read-only inspection. The GREEN snapshot differs from RED only in
Docker's module/README and root's plan/progress records; the regression tests
are unchanged. This newly added engineering report is outside the 403-file
frozen source set and was completed after validation. Its documentation update
does not change the tested implementation or tests.

## Remaining scope and recommendation

Separate Docker repository-ownership findings remain open: historical marker
hashes are tied to the current template, repair can overwrite an edited managed
repo, and marker rewrites can change `repo_created=0` into ownership. Their
reviewed follow-up must cover interruption before/after repository replacement,
recorded-hash removal, and preservation of edited, linked and unowned files.
They are not fixed or waived by the active-containerd repair. The recovery
state design remains separate from this report's implementation scope.

Recommendation: accept a scoped local checkpoint for the reviewed runtime
repair and its regression tests. The whole-repository Ponytail audit was
completed earlier; its remaining remediation and final milestone/release review
are still outstanding. Docker repository-ownership follow-up, real distro
qualification, the final Cloudflare security audit and publication remain
outside this scoped completion. This result does not close Docker or the full
cross-distro milestone.
