# SSH pinned-file repair — validated checkpoint

## Scope and recommendation

Part A of the approved SSH writer repair replaces the duplicated install/update
pin copies with one module-local writer. It uses the existing recovery parent
predicate, refuses unsafe parents and targets before directory changes, preserves
regular drift refresh and file permissions, and atomically publishes a unique
same-directory candidate. External hardlink aliases retain their original bytes
and mode. Candidate cleanup is checked and failures are reported.

The lifecycle architecture and ownership manifest are unchanged. Key generation
and publication (Part B) remain deferred; this report does not close the complete
SSH writer audit finding. No distro/module support claim follows from this repair.

Recommendation: accept this scoped Part A checkpoint. Independent connected-code
Ponytail review passed with no actionable findings, and the coordinator's isolated
full suite passed. Publication remains pending the user's full milestone review.

## Regression evidence

The coordinator accepted the isolated RED run of the frozen 16-assertion test
file against the unchanged production module. It finished with 107 passing and
13 expected failing assertions: the three positive controls and 104 existing
assertions passed. This establishes the regression before implementation.

- Frozen test: `tests/test_ssh_pin_writer.sh`, SHA-256
  `b2b35e912c16f5206afcb6ac0facc948bbb0811584232ea7d2aa3f30b97187c0`.
- Original module SHA-256:
  `b132a9321da4310bc6567576588975179cd21fffd417da76eab9b6272a2ebca9`.
- RED log SHA-256:
  `9266fcef0d0629df53491fd19552bf8a4661790ee00d18da5ed6f134d243952d`.
- Local receipt directory:
  `.local/state/atlas/ponytail-audit-20261102/ssh-pin-fix/`
  (`focused-red.log`, `focused-red.exit`).

The pin regressions exercise public install/update under conditional hook
semantics, with package, GitHub and generation commands substituted. They cover
link/ancestor/type/owner refusal, hardlink isolation, fresh and preserved modes,
and ordinary copy/chmod/rename/cleanup errors. Fixtures use private HOME, XDG,
runtime and temporary directories inside the coordinator's isolated enclosure;
no operator credentials, desktop session, network or host package mutation is
part of this evidence. Failure fixtures return ordinary nonzero statuses.

## GREEN validation and source binding

The coordinator ran the prepared isolation probe and then the unchanged full
suite against the 374-file frozen source snapshot. The probe exited `0` and
confirmed private writable source, isolated namespaces and a synthetic Git index.
The suite started at `2026-11-02T16:28:02Z` and finished with **2,097 passed,
0 failed**, `FULL_SUITE_EXIT=0` and a separately saved exit status of `0`.
All 16 new SSH pin assertions are explicitly `ok` at log lines 2182–2197,
including both public callers, all unsafe-path cases, hardlink preservation,
mode controls and each ordinary failure/cleanup case.

Receipts are under
`.local/state/atlas/ponytail-ssh-pin-suite-20261102/`:

| Receipt | SHA-256 or recorded value |
| --- | --- |
| `snapshot-r1.sha256` | `ff3ad0b2a30c5b0918451cfcd6c3b8c50e3a26070d4c8538b9ece5de1320233a` |
| `full-suite-r1.log` | `21757f1174869f66c45b5dba931956f6556e4013054df5f433535afb1c01cafc` |
| `full-suite-r1.exit` | `0` |
| `full-suite-r1.started` | `2026-11-02T16:28:02Z` |
| `probe-r1.log` | `b389eed7f7bc941a26ebae496c897288d0a62dfb424a5c183eb4808d8b4952ae` |
| `probe-r1.exit` | `0` |

The current source, frozen `source-r1/` copy and snapshot manifest agree for
each executed candidate file:

| File | SHA-256 |
| --- | --- |
| `modules/core/ssh/module.sh` | `ad7d968fe8537915d9d16539eb54e7df2bfb28edd6d873e7849f4dc334bbbca8` |
| `modules/core/ssh/README.md` | `dd627f57ae096160377d2a9761ea1de42c13b3c55c6bef324e823f7c94f3dddd` |
| `tests/test_ssh_pin_writer.sh` | `b2b35e912c16f5206afcb6ac0facc948bbb0811584232ea7d2aa3f30b97187c0` |

The preparation record also reports successful syntax checks for the wrapper,
worker, module and new test. Its `PREPARED_NOT_EXECUTED` state describes preparation
time; the terminal receipts above establish subsequent execution. The wrapper
verified snapshot hashes before entering the enclosure, and the worker verified
both the read-only source and its private writable copy before running the suite.

The enclosure used separate user, PID, network, IPC and UTS namespaces, read-only
`/usr` and source mounts, and private tmpfs HOME, XDG, runtime, work, temporary and
shared-memory paths. It provided no writable host mount, operator home,
credentials or desktop/session bus. A synthetic Git index included only approved
source files, excluding real `.git`, `.local` and `.superpowers` trees. Native
package, service and network operations remain substituted; isolated synthetic
SSH/encryption fixtures do not qualify a real workstation or distribution.

Only the coordinator launched workloads. This final report update reads the
existing evidence; it does not rerun validation or change the executed code,
README or frozen tests. The earlier RED receipt remains unchanged. This report's
executed snapshot version recorded GREEN as pending; the current version adds
the completed receipts.

## Limits

This change reuses the established shell preflight/recheck boundary. It does not
promise protection against malicious same-UID path races, filesystem-wide
transactions or power-loss durability. A crash before rename can leave the old
pin and a private candidate; after rename the published pin is complete.
Concurrent refreshes use separate candidates and either complete pin can win.
Native distro qualification and final Cloudflare security audit remain separate
milestone work.
