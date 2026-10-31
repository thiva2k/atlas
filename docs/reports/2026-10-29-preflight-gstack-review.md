# Compatibility preflight: independent gstack review

Date: 2026-10-29. Reviewer: independent `preflight_gstack_review` agent.

Scoped review: **PASS; no unresolved findings**. The one documentation finding
was fixed by the original author and independently rechecked below.
Full gstack pre-landing workflow: **INCOMPLETE**, deliberately not represented
as a review of the entire branch or as permission to publish.

## Scope and method

Reviewed the complete current `internal/module.sh` and `internal/runner.sh`,
their working-tree diffs against HEAD, the new
`tests/test_platform_preflight.sh`, and the preflight fixture changes in
`tests/test_runner.sh`, `tests/test_cli.sh`, `tests/test_module_git.sh` and
`tests/test_module_github_cli.sh`. Traced production dispatch through `atlasctl`,
error handling, logging and candidate platform detection. Searched all callers
of the changed APIs. Read the accepted RFC-0039, preflight brief/report and
normative architecture, conventions, authoring and contribution contracts.

Applied the installed gstack `/review` critical and informational checklist:
input/return-value consumers, shell boundaries, failure propagation, isolation,
gate integrity, completeness and documentation. Load assumption: one local
workstation invocation with the repository's small discovered module set.
Metadata remains trusted, side-effect-free Bash, not hostile input sandboxing.

The scoped implementation agrees with RFC-0039: complete dependency resolution
precedes detection and all hooks; detection has no weaker fallback; every
unsupported member is reported; declarations are isolated and fully validated;
read-only and recovery verbs retain independent dispatch. The new preflight
does not populate the parent's package cache, write ownership records or enable
module tuples. No unnecessary shared abstraction was identified.

## Finding

1. **FIXED: INFORMATIONAL, confidence 10/10: document the new authoring and
   dispatch contract before closing the foundation stage.**
   `docs/module-authoring.md:41` documents only the three old metadata fields;
   `docs/architecture.md:305` still moves directly from dependency resolution to
   hooks. Neither describes `MODULE_PLATFORMS`, missing versus empty metadata,
   whole-selection rejection, or initialization's explicit failure requirement.
   Contributors following these documents cannot correctly declare a new target
   or understand why a valid module selection is rejected before hooks. Add the
   accepted RFC-0039 contract and qualification caveat to those sections, and
   document side-effect-free, explicitly checked initialization. This is already
   planned foundation work; no architecture redesign is needed.

No production change was made by this reviewer. Follow-up source review confirms
the author fixed this finding: `docs/module-authoring.md:53` now states explicit,
side-effect-free initialization; its new platform section at line 61 defines
the full declaration, rejection and independent-dispatch contract.
`docs/architecture.md:204` documents the metadata and initialization boundary,
and line 328 inserts whole-closure preflight before hooks. The runtime-policy
and authoring qualification notes accurately leave adapters, bootstrap and real
module qualification unfinished. These changes agree with RFC-0039 and the
reviewed implementation. No new finding was identified.

## Gate integrity and skill execution

The gstack preamble executed with an invocation-local state root at
`/tmp/atlas-gstack-preflight-review/state`. It confirmed telemetry and artifact
sync off, updates off and a spawned session. Outside-provider review was
disabled for this scoped run; no source was uploaded or message published.
The runtime emitted a nonfatal `RUNTIME_BELOW_MINIMUM` warning: Bun 1.3.14 is
below this workflow's 1.4.2 minimum. No runtime installation was attempted.

Ran the installed `gstack-gate-diff HEAD` with the same scratch state. It listed
19 gate hunks, six eligible/read-level hunks, no tags, and no truncated hunks.
The two eligible hunks in this increment are the CLI and runner fixture changes;
both were read in full. They supply synthetic identities to existing fixture
tests and preserve their behavioral assertions. The new preflight tests
separately exercise rejection and zero-hook outcomes. No unjustified gate
relaxation was found in this increment. Other listed CI/SSH hunks belong to
earlier increments and are not certified by this report.

Gate edits: partial for the entire branch (2 of 6 eligible hunks reviewed within
this increment); zero gate findings in this scope. The scanner could not create
its working-tree fingerprint because `.git` is read-only and reported
`candidate=e08945e43603+nowtree`. Its inventory remains useful, but it is not a
trusted candidate-binding receipt. Output is saved in
`/tmp/atlas-gstack-preflight-review/gates.txt`. No escalation or staging retry
was attempted.

## Exploratory QA and verification results

| Item | Evidence and outcome |
| --- | --- |
| Current source review | Static review completed for the scoped paths and connected production flow. No runtime defect confirmed. |
| Focused preflight behavior | Test source inspected: 36 cases covering exact matching, declaration errors, all four gated verbs, all six independent verbs, dependency failure, traversal and isolation. Root separately reported a fresh 36/0 run during this review; this agent did not execute it and does not claim independent behavioral reproduction. |
| Prior suite | Implementer report records 1,427/0. Reused as historical context only, not rerun by this reviewer. |
| gstack exploratory captures | Not run in this child review. No smoke or plan-check completion is claimed. |
| In-host nested adversarial pass | Not dispatched; root requested this bounded independent reviewer and all available slots were in use. This report does not claim that extra gstack gate. |
| Outside-provider, PR and remote-base review | Not run. No publishing or outside-provider transfer was authorized for this increment. Local HEAD is the increment base; remote main was not refreshed. |
| Real distro/module qualification | Not run; remains a separate required milestone gate. |

Snapshot before the documentation fix: HEAD
`e08945e436032c6176bf46a1c87db95d299bd1da`, with uncommitted changes.
SHA-256 values for the reviewed production files and principal new test:

```text
cc94e36c3983170652ab2a156922d86499dd31b1334be6e612b34dd0655df3c8  internal/module.sh
4fe30e6c12aebb1b42e5d8b0209533909b9b3c04517e4f70bc215cd757403a90  internal/runner.sh
393d0730423416c20e9773916e955791a5bd7e4af4883c0cea21857150eab2c0  tests/test_platform_preflight.sh
```

Follow-up recheck confirmed those three production/test hashes unchanged. Final
documentation hashes after the fix:

```text
bc0ca0826d591caed462d8ad8c7fd24116634cf6222736408f7f973bba603061  docs/architecture.md
58912be1dcd1b01288720ffbf5fdb0b3cb9d0764799d9f06647def2b70b9b686  docs/module-authoring.md
```

No additional tests or broader skill steps ran for this prose-only follow-up.
The full-workflow limitations above remain unchanged.

Recommendation: accept the scoped implementation review and continue native
package adapters and actual module
qualification. Do not treat this as a completed full gstack pre-landing review,
Cloudflare security audit or completed cross-distro milestone.

Durable operational learning: gstack's gate inventory can still succeed when
its working-tree fingerprint fails under a read-only `.git`; `+nowtree` must be
reported as missing candidate-binding coverage, never silently treated as a
verified snapshot. Scratch skill state and gate artifacts are retained for the
parent; no workload or test process remains running.
