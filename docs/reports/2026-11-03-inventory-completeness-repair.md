# Private inventory completeness repair

Date: 2026-11-03. Scope: the private validation-tooling completeness finding in
the [whole-code audit supplement](2026-11-02-ponytail-whole-code-audit-details.md).
The tests-first RED is accepted. The v3 candidate passed independent source
review and all 21 isolated filesystem test methods. Final independent evidence
reconciliation and root review accepted the scoped local checkpoint. No native
integration or new distro qualification is claimed.

What this change does: The candidate reports when a bounded inventory cannot
inspect part of a tree. Existing consumers then hold instead of mistaking the
remaining files, or an empty list, for a complete unchanged inventory.

## Problem and resulting behavior

The frozen collector silently removed directory symlinks and descendants below
the depth limit from its walk. Ordinary directory-walk errors were also ignored.
A root symlink could be followed, and an existing regular-file root appeared to
be an empty directory. The consumer rejects explicit incomplete records, but
those omissions produced none.

Only `inventory()` changes in the new private `baseline_collect-v3.py` candidate:

- Root `lstat` distinguishes real absence, a symlink, another non-directory type
  and an ordinary access/stat error. Symlinks are refused; files/FIFOs return the
  existing error record with `NotADirectoryError`, without opening their contents.
- A skipped directory link returns the existing `not_regular` record. A child
  directory beyond depth three returns `inventory_limit`, even if it might be
  empty. No deeper scan is used to prove emptiness.
- The first walk error stops traversal and returns the scanned prefix plus one
  existing error row. Only the exception type is reported, not its private text.
- The 512-record bound plus one terminal marker, 64 MiB total file-size budget,
  per-file read bounds, credential-name refusal and existing per-file error
  handling remain intact. The record limit is not a global bound on filesystem
  entries visited by `os.walk`.

An entirely scanned empty directory remains valid. The change preserves the
collector/consumer schema: `collect()` already adds holds for these records and
`file_projection()` already refuses them. No engine, module, dependency, native
command, marker or platform-support change is introduced.

## Tests-first evidence

Root ran the independently reviewed filesystem suite against the frozen v2
collector in the approved enclosure. Probe exit was 0. The focused run started
at `2026-11-03T10:02:45Z`, tool chunk `075cf2`, and terminated with exit 1.
There were **21 test methods: 10 passing controls and 11 failing methods**, with
**12 failure events** because both regular-file and FIFO root subtests failed.
All results matched the preregistered prediction. Both native-call counters were
zero. The completed run is regression evidence, not a passing repair.

The test suite covers deep and empty pruned subtrees, directory/root symlinks,
dangling roots, regular/FIFO roots, root stat and root/nested walk failures,
callback error floods, empty/shallow successful inventories, byte/file-count
limits, no credential-file reads and both existing consumers. The hold tests use
a fully synthetic healthy baseline before checking each incomplete group.
Some v2 failures precede the proposed new boundary; GREEN must satisfy the
explicit fault-hit and stop assertions, without weakening the frozen tests.

| Artifact | SHA-256 |
| --- | --- |
| Test design | `8b4c7f8d8765033a85ddb6fd86101741ad6f6fbcac6b28c73795bff6e5a80e06` |
| Frozen `test_inventory.py` | `a8ab3d615327ccd6144e6368e1a78ad05207f656eb9faee6ff8d3bab3d3a787f` |
| Original v2 collector | `a9fc1aee4ce4e93f56955e5e5d80404c4ab5c8b317f60b1c98fdffd513c32144` |
| Unchanged `cache_prep-v2.py` consumer | `c4da1fb2d83766e4a7a73f2a2fa8860d3d2e52aaa67ba5d69ed795d4d0352756` |
| RED three-input manifest | `00a9ae9293ce5e877c9d5ac5c2d39a27ad152bd190e2f8782daba7c501f9f1a4` |
| RED focused log | `951cb730c7b0faec0cf2ec95b5c3c570e1ac8b8e95c82988b97a541fcb3ce16c` |
| New v3 candidate | `5676b7f39d8a250665fc840788b79eddbe1fe5cefb01542d68ddddfed6ff8969` |
| GREEN three-input manifest | `c1584618f1b220a2cfef3758290f34fa8f6143c62a1a7d6c0f5fa6ef1896324e` |
| GREEN focused log | `335332f407f5d58534758ec48a6babcda4434df940406611019d8f189d0b30f2` |

After fresh connected source review, root ran GREEN with the new collector and
the exact frozen test and consumer files. Probe exit was 0. The run started at
`2026-11-03T10:05:02Z`, tool chunk `ffeb93`, and terminated with exit 0:
**21 methods passed, zero failures or errors**. Both native-call counters remained
zero. The log ends with `INVENTORY_TEST_EXIT=0`. The formerly missed root-stat,
walk-error and callback-stop boundaries now satisfy their explicit fault-hit and
rejection assertions. The regular-file and FIFO subtests both pass. No test or
assertion was weakened between RED and GREEN. Both workloads are terminal, with
no live execution handle.

Private artifacts live under
`.local/state/atlas/ponytail-inventory-fix-20261103/`. Original collector, consumer,
pins and historical receipts remain unchanged. Tests import only the supplied
collector and consumer under non-main names; they do not import native adapters
or saved baselines. Root's enclosure exposes only the reviewed inputs and runtime,
with private HOME/XDG/GPG/runtime/temp, no operator session/credentials or network.
Faults are ordinary Python exceptions. No desktop, service, package or native
collector entrypoint is run by this suite.

## Remaining review and integration

Fresh connected Ponytail/source review and root-operated isolated GREEN passed;
final independent evidence reconciliation and root review accepted the candidate
and its results. See the [independent review](2026-11-03-inventory-completeness-review.md).
The local documentation commit is next. No broad Atlas suite is needed solely for this private filesystem
helper change; it does not change Atlas production code. This completed run
establishes only the bounded filesystem behavior tested here, not native
integration. Candidate source, tests and raw evidence remain
ignored private validation artifacts, excluded from the documentation checkpoint.

The historical request adapter/helper/pins still bind v2. Before further native
trust/unchanged-state claims, future integration must bind the reviewed v3 source
in a separately reviewed adapter/helper/pin set and obtain new complete
prerequisite evidence. Old receipts must not be rewritten or relabeled. This
candidate does not authorize a VM restart, acquisition or package operation.
RFC-0040 remains Proposed awaiting maintainer approval; its wallpaper work and
the broader native qualification, newcomer journey and final security audit
remain separate milestone work.
