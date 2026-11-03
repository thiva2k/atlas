# GitHub CLI environment-token trace repair

Status: implementation, root source review, independent connected-code review, full-suite GREEN and final receipt reconciliation complete. The [independent review](2026-11-03-gh-trace-review.md) confirms the final source and validation receipts. No publication is authorized by this report.

## Problem and change

The repository audit identified that `_gh_env_token_var` prints only token variable names on stdout but expands secret values in Bash conditions. Under caller `set -x`, these conditions disclose GH_TOKEN or GITHUB_TOKEN in stderr traces, including through install and verification/doctor paths.

The helper now scopes its shell options with `local -` and disables tracing before either secret expansion. Every return restores the caller's options automatically. Precedence, nonempty/absent semantics, return status, name-only stdout, authentication behavior and ownership remain unchanged. The README explicitly includes ATLAS_GH_TOKEN, GH_TOKEN and GITHUB_TOKEN in its existing secrecy guarantee.

This is a module-local RFC-0003 defect repair. It adds no engine change, dependency, package support, ownership, persistence or authentication validation. The audit's separate unmanaged verification finding remains outside this change.

## Review and test design

Karpathy's guidelines were applied to preserve existing behavior and define observable success before implementation. Root and the independent reviewer approved the test matrix before test edits. The tests-only candidate then received source review; reads fail explicitly if inspection captures are unavailable. Root reviewed the production guard and README clarification and reports syntax and `git diff --check` passing. Independent connected-code Ponytail source review also passed without outstanding findings.

The fixture creates private HOME, all XDG paths, GPG/runtime/state/config paths and Git/GitHub configuration paths; it clears desktop/session/agent endpoints. Existing gh and package mocks remain the execution boundary. Root runs validation under the established private namespace enclosure; no test uses real credentials, real gh, a real package transaction or a network service.

The change adds 42 assertions:

- Eight direct helper states check exact stdout/status and caller option preservation in the same shell, plus absence of both synthetic sentinel values. Cases include both token names, precedence, empty fallback, empty/absent values, and caller tracing on/off.
- Six actual runner token/verb combinations cover GH_TOKEN and GITHUB_TOKEN through install, verify and doctor. They check status, reported ephemeral token source, no sentinel in output/trace/argv/Atlas state, and active caller tracing afterward.
- Both install cases also assert no attempted login. They start with gh absent to reach `_gh_authenticate`. Verify and doctor dispatch the actual `module::verify` with a privately provisioned core/git dependency.

## Observed validation

The isolated tests-only RED run completed with **101 passed, 10 failed**, exit 1. The ten failures exactly match the prediction: four direct traced nonempty-token cases and all six runner containment checks. Only synthetic sentinel leaks were exercised. Existing tests and the new stdout/status/option assertions passed.

The full isolated GREEN run completed with **2178 passed, 0 failed**, exit 0. The GitHub CLI section passed all **111 assertions**, including the 42 added for this repair. This single full-suite run includes module and secret-discipline tests; no redundant focused GREEN was run. Execution 45520 completed after starting at `2026-11-03T06:33:52Z`. The isolation probe also exited 0.

The test content was frozen before RED and is unchanged in the production candidate:

| Evidence | SHA256 |
|---|---|
| `tests/test_module_github_cli.sh` | `3137a9f919dc7026864e4b31befd4b8d53a1aa7918bd60dc7dc835d43420b478` |
| `modules/development/github-cli/module.sh` candidate | `08112c9e52d00a57b89af9606bd94b69b195a0b594a8eafa026efb36fd65bd8a` |
| `modules/development/github-cli/README.md` candidate | `074502ffd33eb13f0a481a88338c5f74f5c12e22f3240b8cda002bd6fac5bf3c` |
| Private RED log | `ec0f55ae6607fba1ef40377fe0950b66112f5edd6a5481f6a70e00c10a04993f` |
| Private full-suite GREEN log | `da6b82aadbc205476f0222ddadc713c07a6605d4fc36c07d2401738eed06835f` |
| Private GREEN isolation probe log | `9159ffb28950edaaf47e5f276d6298477acc295e6ad1574bb2414d48fae89b91` |
| GREEN source manifest, 380 files | `399879e1b2a7124fbbbdf143c07029c667e2ecd632e848ff2bda4efc35590711` |

The RED log is retained locally at `.local/state/atlas/ponytail-audit-20261103/gh-trace-fix/red-r1/focused-r1.log` (completed execution 14954). The GREEN log, probe log and source manifest are retained under `.local/state/atlas/ponytail-gh-trace-suite-20261103/` as `full-suite-r1.log`, `probe-r1.log` and `snapshot-r1.sha256`. The production, README and test hashes above remained unchanged through GREEN. Private validation artifacts are excluded from commits.

## Recommendation and remaining scope

Recommend a reviewed local checkpoint. Independent final receipt reconciliation passed; see the [independent review](2026-11-03-gh-trace-review.md). The GitHub portion of audit finding 1 is repaired. Together with the Git/self trace fix in `f831c13`, this completes the fixes for finding 1. Other audit findings, including unmanaged verification finding 20 and native-package work, remain separate outstanding scope. Do not push this checkpoint before the user's milestone review.

This report covers one Bash trace defect. It does not qualify a distro/module tuple or prove real gh authentication. It is not the full repository milestone audit, final user-journey acceptance or Cloudflare security audit. Publication remains pending the user's cross-distro milestone review.
