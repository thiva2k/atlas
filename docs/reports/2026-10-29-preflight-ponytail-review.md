# Independent Ponytail review: compatibility preflight

Date: 2026-10-29. Reviewer: independent agent
`/root/preflight_ponytail_review`; not the implementation author.
Method: `~/.codex/skills/ponytail-review/SKILL.md`.

What this change does: Atlas checks the complete selected module set, including
dependencies, before starting an install, update, activation or deactivation.
It rejects unsupported selections before any lifecycle hook and keeps health
checks and recovery verbs independent of installation qualification.

Looks good. Ship.

This verdict applies to the preflight implementation increment, not the whole
cross-distribution milestone or permission to publish it. No concrete must-fix,
should-fix or lean finding was established in the reviewed code. Continue to
native package adapters after the other required review gates pass.

## Scope and evidence

Reviewed the complete diff for `internal/module.sh` and `internal/runner.sh`,
the new `tests/test_platform_preflight.sh`, and fixture changes in
`tests/test_runner.sh`, `tests/test_cli.sh`, `tests/test_module_git.sh` and
`tests/test_module_github_cli.sh`. Read connected CLI dispatch, dependency
tests, platform detection and the relevant fixture setup. Traced callers of
the changed metadata and runner functions across the repository.

The review used `AGENTS.md`, architecture, conventions, module authoring,
`CONTRIBUTING.md`, accepted RFC-0039, the RFC-0028 cache contract, the activation
dispatch contract, README and the preflight implementation brief/report.
Expected load is one user's workstation invocation across the current module
set. The extra isolated metadata reads are bounded by that set; no persistent
cache, shared mutable store or new runtime dependency was introduced.

| Contract | Evidence inspected |
| --- | --- |
| Resolve the whole closure before hooks | `runner::run` resolves before `_runner_platform_preflight`, then enters its hook loop only on success (`internal/runner.sh:110`). Dependency traversal captures reader status and propagates recursive failures (`internal/module.sh:99`). |
| Every unsupported member reported, exit 5, no hooks | `_runner_platform_preflight` checks every resolved ID and returns `ATLAS_EXIT_UNSUPPORTED` after the loop (`internal/runner.sh:81`). Tests exercise mixed, dependent and default selections and assert an empty hook log. |
| Strict, exact compatibility metadata | `module::supports_platform` requires an indexed array and validates every entry before returning a match (`internal/module.sh:48`). Tests cover exact/wrong fields, absent versus empty, scalar/associative data, a malformed entry alongside a matching entry, and exported sparse arrays. |
| No inherited metadata or parent cache leakage | Both metadata readers clear inherited declarations inside subshells; detector output is captured in a child. Tests cover inherited declarations, sibling metadata and sibling package-cache isolation. |
| Dependency failures cannot become partial execution | The dependency reader checks source status, validates IDs and returns failure; recursive traversal propagates it. Explicit IDs are validated before constructing a source path (`internal/module.sh:79`). Tests cover partial output with failure, source failure, invalid IDs and traversal. |
| One detector call and no weaker fallback | Preflight accepts only a successful four-field detector result (`internal/runner.sh:75`). Tests count calls and reject failed output, malformed output and a stale `os::is_fedora` predicate. |
| Independent health and recovery dispatch | Only the four mutating verbs enter the preflight case (`internal/runner.sh:112`). All six independent verbs have fixture tests showing execution despite invalid installation metadata. |

I independently ran the focused preflight tests in the existing harness with
`ATLAS_STATE_DIR` pointing to a fresh `/tmp` directory: **36 passed, 0 failed**,
exit 0. All synthetic test directories were removed. `git diff --check` passed.
I inspected the existing full-suite log at
`/tmp/atlas-preflight-final-full.log`, whose terminal summary is **1,427 passed,
0 failed**; I did not rerun that suite or represent it as my independent run.

## Documentation follow-up review

The planned documentation gap is now closed. I independently reviewed the new
preflight/platform prose in `docs/architecture.md` and
`docs/module-authoring.md` against the current implementation and RFC-0039.
It accurately covers exact indexed tuples, missing versus empty declarations,
malformed-entry rejection, trusted side-effect-free initialization and explicit
failure propagation, whole-selection preflight before all hooks, the four gated
verbs and six independent verbs. It preserves module-local ownership and
recovery checks and requires real qualification before enabling a tuple.

The documentation explicitly leaves native adapters, bootstrap portability and
module qualification unfinished. The illustrative Debian tuple is commented
and labeled as syntax, not support. The existing SSH text was preserved.
The two-document whitespace check passed; this prose-only follow-up required no
new tests or test rerun. No review findings remain for this documentation change.

## Remaining milestone work

The source-status check intentionally cannot detect an ignored failure followed
by successful trusted Bash initialization. This limitation is explicit in the
implementation brief/report, and the change does not add a new execution model
or claim to sandbox module code. No production compatibility tuple is enabled.

Not checked: real distro lifecycle qualification, package adapters, bootstrap,
desktop behavior and the final security audit; these remain separate gates.
No production/test code was changed, no real credentials were read, no host
package transaction ran, and nothing was committed, pushed or uploaded.
