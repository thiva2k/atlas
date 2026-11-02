What this change does: SSH now refuses live ownership records whose paths violate its existing direct-`.ssh` ownership rule. Module loading also stops if resolving its directory or loading either recovery helper fails. This review assumes one operator managing a Linux workstation.

Independent scoped verdict: **PASS, no actionable findings.** The root-operated isolated full suite completed with **2,081 passed, 0 failed**, terminal exit 0. Recommend the reviewed local checkpoint for these two audit findings.

## Connected review

Read the complete production and test changes, the SSH README, relevant RFC-0004 ownership/backup rules and errata, RFC-0038, and the architecture, conventions and module-authoring contracts. Traced the live parser through `check`, `install`, `verify` and backup, plus the separate recovery parser and live restore guard. Read the engine's dependency and platform metadata readers, dependency resolution and runner dispatch.

- At `modules/core/ssh/module.sh:171`, the existing `_ssh_path_ownable` predicate checks the HOME-expanded field immediately after the six-field check. A rejected path never enters the arrays. Every live loader caller consumes failure, so an earlier valid record cannot allow a later malformed record to proceed into backup staging. Existing CRLF handling, absence semantics, globbing restoration and integrity checks remain intact.
- At `modules/core/ssh/module.sh:16`, directory resolution and both helper sources explicitly propagate failure. Loading cannot return success merely because later declarations succeed. The existing engine then refuses the module before hooks; no engine change or fallback helper is introduced.
- The stricter RFC-0038 recovery grammar, archive bounds and destination protections are unchanged. The repair does not alter key generation, pinned-file writers, registration, ownership adoption, encryption or restore materialization.

The implementation adds one path check and three explicit failure guards. Reusing the established predicate is sufficient for the demonstrated live-path defect; replacing both parsers or adding transactional arrays would broaden this repair without helping these callers.

## Regression review and actual results

Reviewed all 14 new assertions in `tests/test_ssh_manifest_boundary.sh` before production changed. Five malformed path forms cover traversal, paths outside `.ssh`, nested paths, an absolute field and a glob with a matching directory decoy. Two controls retain valid direct-key CRLF records and absent-manifest behavior. A mixed valid/traversal manifest uses intact synthetic files and calls backup conditionally, proving refusal before substituted staging/encryption boundaries and preserving key/manifest bytes. Five source-initialization failures exercise actual dependency/platform metadata readers and runner resolution, with a successful copied-module control.

Independently read the root's RED log and terminal receipt: **143 passed, 11 failed**, exit 1. The failures are exactly the five malformed paths, mixed backup boundary and five loading failures. All three controls and existing companion assertions passed. RED ran the new test with the unchanged SSH module and platform-preflight tests; no unrelated failure is credited as evidence.

Independently read the GREEN log, exit, start and probe receipts. The full suite started at `2026-11-02T10:20:45Z`, records `2081 passed, 0 failed` and `FULL_SUITE_EXIT=0`, and has a separate exit receipt containing `0`. All 14 new assertions are successful. The probe exited 0 and verified the 371-file private source copy and synthetic Git index. This reviewer ran no tests and requested no duplicate workload.

Rehashed both reviewed files in the current working tree and the executed `source-r1` snapshot; both pairs match the frozen candidate:

| File | SHA-256 |
| --- | --- |
| `modules/core/ssh/module.sh` | `b132a9321da4310bc6567576588975179cd21fffd417da76eab9b6272a2ebca9` |
| `tests/test_ssh_manifest_boundary.sh` | `d89f756951a558d1c1525ab8668db7d9e1e9606f2a44de5fa83c62b7dab06ef6` |

RED receipts remain private under `.local/state/atlas/ponytail-audit-20261102/ssh-manifest-fix/`:

| Receipt | SHA-256 |
| --- | --- |
| `focused-red.log` | `4eb16ac9710dfab3c0ac40b6bf8c298336ed36f50025da645f79da6259295af2` |
| `focused-red.exit` | `4355a46b19d348dc2f57c046f8ef63d4538ebb936000f3c9ee954a27460dd865` |
| `focused-red.started` | `5852016ea81f668ce39174f9d86c60dabc2f48d188272866afd53892d0765511` |
| `snapshot-red.sha256` | `c5842195e45eea271f4302698ecc48d2c4ab28dc383d9141b18b1173aeef32f2` |

GREEN receipts remain private under `.local/state/atlas/ponytail-ssh-manifest-suite-20261102/`:

| Receipt | SHA-256 |
| --- | --- |
| `snapshot-r1.sha256` | `3cdccd32e51e0ab10615a403b54d699e6e573369dc77667f67c5b8940b8af6b3` |
| `full-suite-r1.log` | `a1436378a290f812c1fb0e3784b944d410f671082ff7f4b0b47265980ca1cf83` |
| `full-suite-r1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |
| `full-suite-r1.started` | `5deb17371214c7eb3a7be1910b58b5764cb0725daed4d5b4b9bf9053ab796927` |
| `probe-r1.log` | `1a0925be7ded85d8fb5f3048adcac155361ebd21bdc046ad35d6fb05eeceefbf` |
| `probe-r1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |

## Method, isolation and limits

Applied Ponytail Review and Audit's connected-code, concrete-case and smallest-complete-fix checks to these two findings. Applied the previously read gstack review skill and full critical/informational checklist to trust boundaries, error propagation, caller completeness, test validity and scope. This is a scoped checklist review, not the complete gstack prelanding or release workflow. No gstack runtime, telemetry, artifact synchronization, outside-provider review or network call was performed.

Read the executed enclosure wrapper and worker. They clear the environment, isolate network/process namespaces, mount system/source files read-only, create private tmpfs HOME/XDG/runtime paths and copy source into a private writable workspace with a synthetic Git index. Operator credentials and desktop/session bus are outside the boundary. The new regression uses disposable synthetic keys and ordinary nonzero failures, with later backup work substituted; it does not create an escaping link to reproduce the old bug.

Verdict: Ship this scoped repair as a reviewed local checkpoint. Other findings from the [whole-code audit](2026-11-02-ponytail-whole-code-audit.md), including SSH key/pinned-file writers, remain separate work. This reviewer wrote the review only; no production edits, test execution, staging, commit or push occurred.

Not checked: native distro qualification, live SSH/GitHub behavior, actual operator-key backup or complete release readiness. Passing these regressions does not establish those claims. See the [engineering report](2026-11-02-ssh-manifest-repair.md) for implementation closeout.
