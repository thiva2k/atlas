# Portability preflight implementation brief

Date: 2026-10-29. Authority: accepted RFC-0039, architecture, conventions,
module authoring contract, RFC-0028 cache boundary and RFC-0029 activation.

## Requirements and decisions

- Resolve the entire dependency closure before any lifecycle hook. Propagate
  dependency metadata/source failures explicitly, including conditional callers.
- Gate install, update, activate and deactivate before all hooks with exit 5;
  report every unsupported closure member for explicit and default selections.
- Call `os::platform_detect` once per gated run and require a valid successful
  tab-separated identity. No `os::is_fedora` fallback on invalid identity.
- Optional `MODULE_PLATFORMS` is an indexed Bash array of exact lowercase
  `id:version:arch:flavor` tokens. Empty means unsupported, missing preserves
  only detected mutable Fedora legacy behavior and does not qualify a release.
  Wrong type and malformed entries fail closed, even beside a valid entry.
- Metadata is read in isolated subshells after clearing inherited metadata;
  source stdout cannot corrupt dependency or compatibility control data.
  Trusted module top-level code must be side-effect-free and explicitly return
  a failure status for a failed initialization. The engine does not invent a
  fresh Bash execution framework to trap arbitrary ignored top-level failures.
- Verify, doctor, status, backup, restore and backup-verify keep their existing
  hook and ownership contracts, independently of installation metadata.
- Preserve module-subshell package-cache isolation; never probe packages in the
  runner parent. No os adapter, bootstrap, module implementation or ownership
  changes belong to this work.

## Test matrix (before implementation)

| Area | Cases | Expected |
| --- | --- | --- |
| Exact matching | exact tuple, other ID/release/arch/flavor | only exact passes |
| Declaration | absent, empty, scalar, associative, malformed, valid+malformed | mutable Fedora legacy only; invalid fails closed |
| Identity | detector failure, malformed output, immutable, stale Fedora predicate | exit 5, no hooks, one detector call |
| Selection | unsupported dependency, mixed/default selection | every unsupported module named, zero hooks |
| Verbs | four gated; six independent | gated exit 5; independent hooks execute |
| Isolation | inherited declarations, sibling declarations, source stdout | no metadata leakage or control corruption |
| Failures | explicit source failure, dependency reader failure, conditional invocation, invalid IDs and traversal outside the module tree | dependency failure before all hooks or outside source |
| Cache | metadata and hooks inspect parent cache | no parent population; sibling hook isolation |
| Regression | existing runner fixtures, dependency resolution, full suite | unchanged outcomes using fixture detector mocks |

## Planned validation

Run the new test file against unchanged production code (RED), implement, then
run scoped tests (GREEN), `bash -n` for every changed shell file,
`git diff --check`, repository module validation and the full test suite.
Synthetic platform fixtures establish behavior, not real release qualification.
Real Fedora and other OS qualification remains a separate milestone gate.
