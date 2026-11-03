# Independent inventory completeness review

What this change does: The private validation collector now reports skipped or
unreadable paths as incomplete observations. Its existing consumers therefore
refuse partial inventories instead of treating them as proof that native state
was unchanged.

Scope: the inventory-completeness finding in the November 2 Ponytail audit's
[detailed supplement](2026-11-02-ponytail-whole-code-audit-details.md). Assumption:
one trusted local validation operator, ordinary filesystem failures and no
concurrent adversarial path replacement. This is a private tooling correction,
not an Atlas runtime/module change or a complete release review.

## Source and connected-code review

The v3 candidate changes only `inventory()` in the frozen v2 collector, adding
14 net lines. `lstat` distinguishes an absent root from a symlink, non-directory
or stat failure. Directory links are refused without traversal. Any child
directory omitted at depth three, including a possibly empty one, yields an
explicit `inventory_limit` row instead of silent pruning. Child metadata failures
and `os.walk` errors yield fixed exception-type rows; exception messages are not
exported. The walk stops on its first error, so callbacks cannot accumulate an
unbounded diagnostic list without yielding a loop iteration.

The scanned prefix stays bounded to 512 rows plus one terminal marker. The
64 MiB aggregate file-size budget, per-file bounded reads, credential-name
refusal and file-record loop remain unchanged. Existing file-record failures
retain their prior continuation behavior; only newly exposed traversal
incompleteness stops early. A fully scanned empty directory remains `[]` and a
genuinely absent root remains explicitly absent. This is not a promise of a
global 512-entry filesystem-visit limit.

Both connected consumers already reject the emitted fields: `collect()` records
an incomplete-inventory hold, while `cache_prep-v2.py:file_projection()` raises.
The request path compares fresh projections before its native request command;
the correction introduces no new projection schema or command behavior. No
generic framework, dependency, engine branch or ownership mechanism was added.

Read the complete original collector and changed inventory flow, the projection,
snapshot, baseline-projection and request flows, existing connected tests, the
original audit reproduction and active adapter dependency/embedded-source pins.
Read all new tests and their design/handoff, including the final subtest and
synthetic-baseline corrections. Every actual caller retains the same function
signature and return-list shape; incomplete rows use existing refusal fields.
No unresolved source finding remains in this scoped candidate.

## Exact reviewed inputs

Private candidate and test files are under
`.local/state/atlas/ponytail-inventory-fix-20261103/`; frozen sources remain under
`.local/state/atlas/git-native-policy-20261031/`.

| Input | SHA-256 |
| --- | --- |
| `baseline_collect-v3.py` | `5676b7f39d8a250665fc840788b79eddbe1fe5cefb01542d68ddddfed6ff8969` |
| Frozen `host-draft/baseline_collect-v2.py` | `a9fc1aee4ce4e93f56955e5e5d80404c4ab5c8b317f60b1c98fdffd513c32144` |
| Frozen `cache-draft/cache_prep-v2.py` | `c4da1fb2d83766e4a7a73f2a2fa8860d3d2e52aaa67ba5d69ed795d4d0352756` |
| `test_inventory.py` | `a8ab3d615327ccd6144e6368e1a78ad05207f656eb9faee6ff8d3bab3d3a787f` |
| `test-design.md` | `8b4c7f8d8765033a85ddb6fd86101741ad6f6fbcac6b28c73795bff6e5a80e06` |
| `tests-only-handoff.md` | `e7317ba40db7df0b0a5b14fa928e24e9180ff0222d7cdd1279a00d2e35bfcdbc` |

## Independently reconciled RED

Root operated the isolated probe and focused v2 run. The probe receipt is 0;
the run started `2026-11-03T10:02:45Z` and its terminal receipt is 1. This reviewer
read the entire log and every method/subtest label, and independently rehashed
all three frozen inputs, the manifest, wrapper and worker.

The result exactly matches the reviewed prediction: **21 methods, ten passing
controls, eleven failing methods and twelve failure events**. Both regular-file
and FIFO root subtests failed separately. There were no unexpected errors.
`NATIVE_COMMANDS=0` and `FORBIDDEN_NATIVE_ATTEMPTS=0` are present; the log ends
with `INVENTORY_TEST_EXIT=1`.

- RED manifest: `00a9ae9293ce5e877c9d5ac5c2d39a27ad152bd190e2f8782daba7c501f9f1a4`.
- RED focused log: `951cb730c7b0faec0cf2ec95b5c3c570e1ac8b8e95c82988b97a541fcb3ce16c`.
- RED wrapper: `966d5c0f4e46ed4a7ed54679e3f8672bed047e007e671f889ffb0ea5c0efe8d2`.
- Identical stage worker: `6e516999492234e298fbc2ccff3193f8a73c5ca4716b318d135658411bad9350`.

The root-stat and callback-stop regressions fail because v2 does not reach their
proposed boundary or stop when required. RED alone is not evidence that the new
injection boundary worked; GREEN must satisfy the tests' explicit hit/stop checks.

## Independently reconciled GREEN

Root then operated the exact reviewed v3 candidate with the same frozen tests,
consumer and worker. Probe and focused receipts are both 0; the run started
`2026-11-03T10:05:02Z`. This reviewer read every label and both receipts, and
independently rehashed all three snapshot inputs, the manifest, log, wrapper and
worker. The candidate's live hash still matches the validated snapshot.

All **21 test methods passed**, including both non-directory root subcases and
the new root-stat/walk-error hit and callback-stop assertions.
`NATIVE_COMMANDS=0`, `FORBIDDEN_NATIVE_ATTEMPTS=0` and
`INVENTORY_TEST_EXIT=0` are present. Tests and assertions were not weakened between
RED and GREEN. The existing count, aggregate/per-file byte and credential-no-read
controls remain passing, as do all five inventory-group hold checks and the
healthy synthetic baseline control.

- GREEN manifest: `c1584618f1b220a2cfef3758290f34fa8f6143c62a1a7d6c0f5fa6ef1896324e`.
- GREEN focused log: `335332f407f5d58534758ec48a6babcda4434df940406611019d8f189d0b30f2`.
- GREEN wrapper: `9c122a9c67a51479453478c9902d7d131ebf7bc3548a1b56b4b6b502788ab30d`.

The GREEN wrapper differs only in its stage directory; its worker is byte-identical
to RED. Root reported both workloads terminal; this reviewer read their completed
receipts and did not operate or poll the processes. No full Atlas suite was
repeated for this private helper change, which leaves production/modules intact.

## Test quality and isolation

Incomplete fixtures require a recognized bounded marker, actual projection
refusal and the exact `collect()` inventory hold. The synthetic collect fixture
substitutes every native/context/fixed-file boundary, asserts Git absence and
first proves the healthy synthetic baseline has no holds. An unrelated unhealthy
fixture cannot satisfy the required inventory-group result.

Coverage includes complete shallow/empty trees, changed bytes, depth pruning,
directory/root links, dangling roots, non-directory roots, stat/root/nested walk
failures, error and directory floods, ordinary file-read failure, count/aggregate/
per-file bounds, credential-name no-read behavior and all inventory hold groups.
Sparse oversized fixtures are never read. Test failures use ordinary exceptions.

The reviewed wrappers expose exactly three read-only Python inputs and read-only
runtime, with private HOME, all XDG roots, GPG/runtime/temp storage and separate
process/network namespaces. Operator files, session bus and network are absent.
The worker installs process/network audit guards before importing tests; a caught
forbidden attempt still forces failure. Native CLI entrypoints, actual baseline
files, adapters and controllers are not needed by these tests. This reviewer ran
no probe, test, native command, package, service, desktop or network workload.

## Verdict and remaining boundary

Verdict: accept the scoped candidate and completed evidence as a local checkpoint.
Source review and independent RED/GREEN reconciliation pass with no unresolved
finding in the reviewed change.
Ponytail Review/Audit and Karpathy checks were applied, with relevant gstack
architecture, data-safety, failure-boundary and test-integrity questions as a
scoped checklist; no full gstack release workflow is claimed.

The active historical adapter/helper/pins still bind v2. Future native work must
review the new collector's adapter/helper/pin integration and obtain complete
fresh prerequisite evidence. Frozen old sources and receipts are unchanged;
passing filesystem tests cannot retroactively qualify them or establish that
the new candidate is deployed. No distro/module qualification, whole newcomer
journey or milestone completion is claimed. Those and the final Cloudflare
security audit remain separate work.
