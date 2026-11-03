# GitHub environment-token trace repair review

What this change does: Atlas checks whether GitHub CLI uses an environment token without exposing that token in an operator's shell trace. The helper now saves its caller's shell options and disables tracing before inspecting either value. Its existing variable-name output, return status and preference for `GH_TOKEN` remain unchanged.

Independent source review and final receipt reconciliation: **PASS**. The isolated full-suite GREEN gate completed with **2178 passed, 0 failed**. This is not a release or cross-distribution qualification result.

## Scope and review method

Applied Ponytail Review to the complete candidate diff and connected source/tests, with Karpathy's smallest-complete-change guidance and the gstack review checklist's security, caller consistency, test completeness and gate-integrity checks. This is a scoped checklist application, not the full gstack release workflow.

The repository audit baseline is [the whole-code audit](2026-11-02-ponytail-whole-code-audit.md). This review covers only finding 1's remaining GitHub environment-token path. It does not re-audit the entire repository or resolve finding 20's separate unmanaged-health behavior.

Assumed load: one local operator invoking Atlas lifecycle commands. The change adds no persistent state, privileged operation, package action, network request or shared mutable resource.

Read the architecture, conventions, module-authoring guide, contributing guide, RFC index and accepted RFC-0003. Connected-code coverage includes:

- `modules/development/github-cli/module.sh`, every hook, `_gh_env_token_var`, `_gh_authenticate`, `_gh_authenticated` and both name-only consumers.
- The module README and `tests/test_module_github_cli.sh`, including existing authentication, configuration-ownership and runner coverage.
- `internal/env.sh`, runner dispatch and conditional hook invocation, the assertion library, test harness and secret-discipline checks.
- The root executor's isolated RED and GREEN enclosure/worker source, resulting receipts, candidate source bindings and final [engineering report](2026-11-03-gh-trace-repair.md). The reviewer ran no test workload, package command, real `gh` operation or external service request.

## Candidate reviewed

Base: `dfae291` (`fix: safely publish generated SSH identities`). Exact SHA-256 fingerprints:

| File | SHA-256 |
|---|---|
| `modules/development/github-cli/module.sh` | `08112c9e52d00a57b89af9606bd94b69b195a0b594a8eafa026efb36fd65bd8a` |
| `modules/development/github-cli/README.md` | `074502ffd33eb13f0a481a88338c5f74f5c12e22f3240b8cda002bd6fac5bf3c` |
| `tests/test_module_github_cli.sh` | `3137a9f919dc7026864e4b31befd4b8d53a1aa7918bd60dc7dc835d43420b478` |

The production edit is a comment and `local -; set +x` at the beginning of `_gh_env_token_var`. No secret is expanded before the guard. Function-local options cover the two successful returns and the final absent-token return without extra cleanup branches. Both existing callers capture only `GH_TOKEN` or `GITHUB_TOKEN`; their log messages cannot expose either value through this helper. Authentication precedence, empty-value behavior, ownership and lifecycle semantics remain unchanged. No new RFC or engine change is needed.

The README explicitly names all three protected token variables. The tests add 42 assertions: eight direct helper cases and six runner cases covering each token name through install, verify and doctor. Direct calls compare options in the same shell, preventing command-substitution isolation from hiding an option-restoration defect. Runner install begins with the mocked package absent, so it reaches authentication rather than skipping installation. Tests also assert no repeated login, name-only reporting, continued caller tracing and no token in output, trace, recorded arguments or Atlas state.

## Findings and evidence

No unresolved scoped findings.

Before execution, review found that failed temporary-directory creation or failed capture/log collection could hide a test-fixture failure. The author added explicit checks for capture creation, stdout/stderr reads and runner argument/state collection. The private Atlas state directory is created before inspection. These corrections preserve the planned 42 assertions and do not remove or weaken existing gates.

Root executed the frozen tests against unchanged production code. The reviewer read and reconciled the complete result: **101 passed, 10 failed**, exactly the predicted four direct-helper and six runner token-containment failures. Name selection, return values, shell options and existing behavior checks passed. This proves the new tests detect the original defect.

RED log: private `gh-trace-fix/red-r1/focused-r1.log`, SHA-256 `ec0f55ae6607fba1ef40377fe0950b66112f5edd6a5481f6a70e00c10a04993f`. Raw trace captures and synthetic secrets remain outside this tracked report.

Root then ran the unchanged full suite on the repaired candidate, starting at `2026-11-03T06:33:52Z` (completed execution 45520). The reviewer independently checked the terminal receipt and log summary: **2178 passed, 0 failed**, `FULL_SUITE_EXIT=0`. The GitHub CLI section contains **111 passed, 0 failed**, including all 42 new assertions. The complete GitHub section was read; the full log was inspected for failure records and its final result. Secret-discipline coverage is included in the full suite. The reviewer did not rerun it.

GREEN evidence is retained privately under `.local/state/atlas/ponytail-gh-trace-suite-20261103/`:

| Evidence | Verified result / SHA-256 |
|---|---|
| `full-suite-r1.log` | `da6b82aadbc205476f0222ddadc713c07a6605d4fc36c07d2401738eed06835f` |
| `full-suite-r1.exit` | `0` |
| `probe-r1.log` | `9159ffb28950edaaf47e5f276d6298477acc295e6ad1574bb2414d48fae89b91` |
| `probe-r1.exit` | `0` |
| `snapshot-r1.sha256` | 380 files; `399879e1b2a7124fbbbdf143c07029c667e2ecd632e848ff2bda4efc35590711` |

The module, README and test bytes in the GREEN snapshot, their manifest entries and the live candidate all match the reviewed fingerprints above. The worker verifies the source manifest before copying and again before testing, with an isolated synthetic Git index. Final report edits describe these receipts; production and test bytes remain unchanged. The engineering report's counts, bindings, scope and recommendation agree with the inspected evidence. Its final closeout wording was re-read and bound to SHA-256 `79754bc7392ef1c31f1a262662f3a25dc5595a88a900166f61dcc2356c80b691`.

The enclosure clears inherited environment, separates network/PID/user and other namespaces, mounts source and system tools read-only, and provides private tmpfs home, runtime, temporary and working directories. It excludes the host home, desktop/session buses, credentials and real Git metadata. Fixtures additionally clear desktop and agent endpoints, use private HOME/XDG/Atlas/Git/GitHub/GPG paths, and substitute GitHub/package commands. No real Fedora package or GitHub authentication behavior was tested.

## Recommendation and remaining scope

Verdict: Ship. Recommend a reviewed local checkpoint containing this scoped repair and its reports. No further implementation change is recommended. Do not push before the user's milestone review.

This repairs the GitHub portion of audit finding 1. Together with the separately reviewed Git/self repair in `f831c13`, it completes the recorded fixes for finding 1. Finding 20, other audit findings and native-package work remain separate outstanding scope.

Not checked: real GitHub authentication, real Fedora lifecycle behavior, exact distro/module qualification, the final Cloudflare audit and full milestone release review are outside this slice. Publication remains pending the user's milestone review.
