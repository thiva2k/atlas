What this change does: SSH install and update now share a protected writer for Atlas's pinned `known_hosts`. It validates the destination before directory changes and publishes a complete temporary file by atomic rename, preserving existing permissions and external hardlink aliases. This review assumes one workstation operator and permits benign concurrent pin refreshes.

Independent scoped verdict: **PASS, no actionable findings.** The root-operated isolated full suite completed with **2,097 passed, 0 failed**, terminal exit 0, including all 16 new assertions. Recommend this Part A repair as a reviewed local checkpoint; it does not close the separate key-generation portion of audit finding 2.

## Connected review

Read the complete production/test diff and new regression file, the SSH README and engineering report, relevant architecture/conventions/module-authoring rules, CONTRIBUTING, RFC-0004's pin ownership and lifecycle rules, and RFC-0038's parent and recovery boundaries. Traced both public callers, pin path construction and health checks, the existing cleanup/tracking helpers, and `_ssh_recovery_parents` with its recovery callers. Reviewed connected existing SSH lifecycle, pin, trap, mode and recovery-writer tests.

- `modules/core/ssh/module.sh:449` checks every lexical parent using the existing recovery predicate, then refuses linked/nonregular targets and targets whose current-user ownership cannot be established. The first call at line 468 precedes all directory mutation. The inherited predicate rejects traversal aliases, linked/non-directory parents, foreign owners and unsafe writable ancestors; its deliberate trusted sticky-ancestor exception remains unchanged.
- The writer reads the existing target mode before mutation, creates missing directories under umask `077`, rechecks parents, and then enforces the module directory's `700` mode. This retains the approved safe-`755` compatibility behavior without chmodding a refused destination.
- At line 483, `mktemp` creates a unique candidate beside the destination. Copy and chmod touch only that candidate; `mv -fT` at line 497 replaces the managed name after another complete preflight. The old inode is never truncated or chmodded, so an external hardlink retains its original bytes and mode. Existing `600` permissions remain `600`; fresh pins use `644`.
- Every new fallible mutation has an explicit failure path, including conditional-hook execution where Bash disables automatic exit on failure. Copy, chmod, recheck and rename errors remove only the candidate through checked `_ssh_remove_stage`. The existing module-global tracker supplies the exit backstop; it never tracks the published pin name.
- Both `module::install` and `module::update` call the shared writer and propagate failure. The change leaves key generation, imports, registration, manifest ownership, recovery materialization and engine lifecycle contracts intact. The README explains refusal, publication, modes and interrupted cleanup.

The two helpers separate the repeated destination predicate from publication. Reusing the existing parent and cleanup helpers avoids a new lock, ownership store or transaction framework. No unrelated production cleanup was included.

## Regression evidence

Independently read the frozen test and actual RED log/exit receipt. The old module produced **107 passed, 13 failed**, exit 1: exactly 13 expected pin regressions failed, while the three positive controls and all 104 existing SSH assertions passed. The original production module hash was `b132a9321da4310bc6567576588975179cd21fffd417da76eab9b6272a2ebca9`.

The 16 new assertions exercise public install and update with package, GitHub and key-generation work substituted. Both callers cover linked-target refusal before chmod and fresh creation. Further cases cover a dangling final link, linked directory and higher ancestor, directory target, unsafe writable parent, simulated foreign target owner, hardlink isolation, existing `600`/safe-`755` behavior, and separate copy/chmod/rename/cleanup failures. Refusal snapshots compare disposable filesystem metadata and bytes; later failure cases compare the existing pin and candidate cleanup. Failure injection uses ordinary nonzero exits, not crash signals.

Independently read the root's GREEN log, start, exit and probe receipts. The unchanged full suite started at `2026-11-02T16:28:02Z`, records `2097 passed, 0 failed` and `FULL_SUITE_EXIT=0`, and has a separate exit receipt containing `0`. All 16 new pin assertions are successful. The probe exited 0 and verified the private source copy and synthetic Git index containing 374 files. This reviewer ran no workload and requested no duplicate execution.

Rehashed the current working-tree files and executed `source-r1` copies; each pair matches the frozen reviewed candidate:

| File | SHA-256 |
| --- | --- |
| `modules/core/ssh/module.sh` | `ad7d968fe8537915d9d16539eb54e7df2bfb28edd6d873e7849f4dc334bbbca8` |
| `modules/core/ssh/README.md` | `dd627f57ae096160377d2a9761ea1de42c13b3c55c6bef324e823f7c94f3dddd` |
| `tests/test_ssh_pin_writer.sh` | `b2b35e912c16f5206afcb6ac0facc948bbb0811584232ea7d2aa3f30b97187c0` |

Also reviewed the finalized engineering report at SHA-256 `446ecaff3ae71542348282039912a916b5d6e7a600b2a9d3d3b7142ad36a4c57`. Its later changes record completed receipts and limits; they do not change executed source or tests. Its syntax-check statement is attributed to the preparation record, not to a new reviewer-run check.

RED receipts remain private under `.local/state/atlas/ponytail-audit-20261102/ssh-pin-fix/`:

| Receipt | SHA-256 |
| --- | --- |
| `focused-red.log` | `9266fcef0d0629df53491fd19552bf8a4661790ee00d18da5ed6f134d243952d` |
| `focused-red.exit` | `4355a46b19d348dc2f57c046f8ef63d4538ebb936000f3c9ee954a27460dd865` |

GREEN receipts remain private under `.local/state/atlas/ponytail-ssh-pin-suite-20261102/`:

| Receipt | SHA-256 |
| --- | --- |
| `snapshot-r1.sha256` | `ff3ad0b2a30c5b0918451cfcd6c3b8c50e3a26070d4c8538b9ece5de1320233a` |
| `full-suite-r1.log` | `21757f1174869f66c45b5dba931956f6556e4013054df5f433535afb1c01cafc` |
| `full-suite-r1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |
| `full-suite-r1.started` | `54ed819db21e163648de32fc2a7e7752c46c05e1c984264a21a54109bd9c538e` |
| `probe-r1.log` | `b389eed7f7bc941a26ebae496c897288d0a62dfb424a5c183eb4808d8b4952ae` |
| `probe-r1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |

## Method, isolation and limits

Applied Ponytail Review and Audit's connected-code, concrete-case and smallest-complete-change rules to this repair, using the [whole-code audit](2026-11-02-ponytail-whole-code-audit.md) as the finding baseline. Applied Karpathy's scope discipline and the gstack critical/informational review checklist to data writes, races, shell boundaries, failure propagation, caller completeness and test validity. This is a scoped checklist review, not a new whole-repository audit or the full gstack prelanding/release workflow. No gstack runtime, telemetry, remote review or network call ran in this review.

Read the executed enclosure wrapper and worker. They clear the environment, isolate network/process namespaces, mount system/source files read-only, provide private tmpfs HOME/XDG/runtime/temp paths, and copy source into a private writable workspace with a synthetic Git index. Operator credentials and the desktop/session bus remain outside the boundary. The normal full suite runs unchanged inside that enclosure. The new pin fixtures use only synthetic files and substituted external commands.

The implementation follows the approved shell preflight/recheck boundary; it does not promise immunity to malicious same-UID path races or power-loss durability. Separate candidates permit benign concurrent refreshes, but natural concurrency stress was not run. A crash before rename may leave a private candidate; cleanup errors are reported for inspection.

Verdict: Ship this scoped Part A repair as a reviewed local checkpoint. Key-generation/publication defects, other audit findings, native qualification and the final Cloudflare/security release work remain open. Publication still requires the user's milestone review. See the [engineering report](2026-11-02-ssh-pin-repair.md) for closeout.

Not checked: real distro lifecycle qualification, native filesystem security labels, live SSH/GitHub behavior, operator credentials, malicious same-user races, crash/power-loss recovery, natural concurrent stress or complete release readiness. This reviewer changed only this report and performed no production edits, test execution, staging, commit or push.
