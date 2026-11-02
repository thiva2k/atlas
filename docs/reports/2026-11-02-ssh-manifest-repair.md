# SSH live manifest and initialization repair

The whole-code Ponytail audit found that SSH's live manifest parser accepted
paths outside its documented ownership boundary, and that module initialization
could hide failures loading its recovery helpers. This repair addresses those
two findings within the SSH module, preserving the lifecycle and ownership
architecture.

## Change

`modules/core/ssh/module.sh` now applies its existing `_ssh_path_ownable`
predicate to every live key path immediately after checking the record's field
count. An invalid path returns failure before that record is added to the live
arrays. Callers already check the parser's result, so a mixed valid/invalid
manifest stops the whole backup before staging. No new parser or transactional
array mechanism is introduced.

Directory resolution and both module-local helper loads now explicitly return
failure. The engine's existing metadata loaders therefore reject an incomplete
module before executing hooks, including when Bash disables automatic failure
exit in a conditional call.

The archived recovery parser and its stricter bounds remain unchanged. Key
creation, pinned-file writers and other audit findings are separate work.

## Test design and RED

The new `tests/test_ssh_manifest_boundary.sh` contains 14 assertions:

- Five invalid live path forms: traversal, outside `.ssh`, nested, absolute and
  glob-containing paths, including a matching glob decoy in the current directory.
- Valid generated/imported direct-key records with CRLF and an absent manifest.
- A mixed valid/traversal manifest with actual intact synthetic keys; conditional
  backup must refuse before substituted staging/encryption boundaries run and
  must preserve key and manifest bytes.
- Five initialization failures: either helper missing, either helper returning
  an ordinary nonzero status, and failed module-directory resolution. Actual
  dependency/platform metadata loaders and runner dispatch must reject them
  before any hook. A normal copied-module control proves successful dispatch.

Tests were frozen before production changes. Root ran the new file alongside
unchanged `test_module_ssh.sh` and `test_platform_preflight.sh` in the established
private Bubblewrap enclosure after a successful isolation probe. Session 72767
finished with **143 passed, 11 failed**, exit 1. The failures were exactly the
five invalid paths, mixed backup boundary and five initialization cases; all
controls and existing assertions passed.

The enclosure uses private namespaces and tmpfs HOME/XDG/runtime/staging paths,
a reviewed source snapshot and a synthetic Git index. The new tests use no real
package, network, desktop or service operation; their key material is disposable.
The later backup work boundaries are substituted, so the regression does not
create an escaping symlink merely to demonstrate refusal. No crash signal is
used by the new tests.

Private RED evidence is under
`.local/state/atlas/ponytail-audit-20261102/ssh-manifest-fix/`:

| File | SHA-256 |
| --- | --- |
| `focused-red.log` | `4eb16ac9710dfab3c0ac40b6bf8c298336ed36f50025da645f79da6259295af2` |
| `focused-red.exit` | `4355a46b19d348dc2f57c046f8ef63d4538ebb936000f3c9ee954a27460dd865` |
| `focused-red.started` | `5852016ea81f668ce39174f9d86c60dabc2f48d188272866afd53892d0765511` |
| `snapshot-red.sha256` | `c5842195e45eea271f4302698ecc48d2c4ab28dc383d9141b18b1173aeef32f2` |

The unchanged production module at RED was
`b724ed867fd648ac43d30972a37366859a0654744e3bedb29743a34aa1ea5352`.

## Reviewed candidate and completed validation

Karpathy and Ponytail guidance were applied to the design and tests. Independent
review accepted the tests-only candidate before RED. The production change is
four lines of module-local failure handling. Independent and root implementation
reviews found no actionable issue. The isolated full suite is now **GREEN:
2,081 passed, 0 failed**, with all 14 new assertions passing. Root-operated
session 39435 reached terminal exit 0, and the saved log ends with
`FULL_SUITE_EXIT=0`. The isolation probe also returned 0 before the run.

The run used the frozen 371-file source snapshot. All saved snapshot hashes
were rechecked after completion, and the current implementation/test bytes
still exactly match their tested copies. The report's earlier pending-results
version was part of that snapshot; only this evidence documentation is updated
afterward. The preserved RED result remains 143 passed / 11 intended failures.
No implementation or test edits, rerun, commit, native distro qualification or
publication are part of this closeout.

Actual GREEN receipts under
`.local/state/atlas/ponytail-ssh-manifest-suite-20261102/`:

| Saved file | SHA-256 |
| --- | --- |
| `full-suite-r1.log` | `a1436378a290f812c1fb0e3784b944d410f671082ff7f4b0b47265980ca1cf83` |
| `full-suite-r1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |
| `full-suite-r1.started` | `5deb17371214c7eb3a7be1910b58b5764cb0725daed4d5b4b9bf9053ab796927` |
| `probe-r1.log` | `1a0925be7ded85d8fb5f3048adcac155361ebd21bdc046ad35d6fb05eeceefbf` |
| `probe-r1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |
| `snapshot-r1.sha256` | `3cdccd32e51e0ab10615a403b54d699e6e573369dc77667f67c5b8940b8af6b3` |
| `full-suite-bwrap-r1.sh` | `012d6c226023c653d0f5f29a47a4d27a78c28c64c1898bb556e8b9aa068a6893` |
| `worker-r1.sh` | `59377283524897afce69375c68888e200643c83f35e0b35a68a6ee50f894d60d` |


| Frozen file | SHA-256 |
| --- | --- |
| `modules/core/ssh/module.sh` | `b132a9321da4310bc6567576588975179cd21fffd417da76eab9b6272a2ebca9` |
| `tests/test_ssh_manifest_boundary.sh` | `d89f756951a558d1c1525ab8668db7d9e1e9606f2a44de5fa83c62b7dab06ef6` |
