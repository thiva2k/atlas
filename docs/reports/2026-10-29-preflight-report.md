# Portability preflight engineering report

Date: 2026-10-29. Status: implementation, repository validation and scoped independent review complete.
Authority and planned matrix: [implementation brief](2026-10-29-preflight-brief.md).

## Implementation

`internal/module.sh` reads dependencies with explicit source status, clears
inherited metadata in its isolated reader, validates indexed dependency data,
and propagates recursive errors rather than losing process-substitution status.
`module::supports_platform` validates the full optional indexed declaration
before exact matching; absent metadata permits only detected mutable Fedora
legacy behavior, without release qualification. Both readers suppress source
stdout to protect their data channels.

`internal/runner.sh` resolves the complete selection, detects a platform once
for gated verbs, and reports each unsupported module before any hook with exit
5. Verify, doctor, status, backup, restore and backup-verify remain independent
of installation metadata. Hook source failures are explicitly checked even
under a caller's conditional context. Default discovery errors propagate.

Tests use synthetic platform detection exclusively inside fixture contexts.
No production environment override or weaker Fedora fallback was added.

## Evidence so far

- RED: new `tests/test_platform_preflight.sh` against unchanged production
  files: **7 passed, 26 failed** (`/tmp/atlas-preflight-red.log`).
- GREEN: new preflight tests after implementation: **36 passed, 0 failed** after review regressions for traversal, invalid IDs and indexed array attributes.
- First full-suite run exposed existing host-dependent runner/CLI/git/GitHub
  fixture assumptions. Those fixture contexts now provide a scoped synthetic
  detected mutable Fedora identity. Final scoped suite: **194 passed, 0 failed**, including all 31 module contracts. Final full suite: **1427 passed, 0 failed** (exit 0; `/tmp/atlas-preflight-final-full.log`).

Scoped command:

```bash
ATLAS_ROOT="$PWD" ATLAS_STATE_DIR="$PWD/.local/state/atlas" bash -c '
  source tests/lib/assert.sh
  ATLAS_TESTS_PASS=0 ATLAS_TESTS_FAIL=0
  source tests/test_platform_preflight.sh
  printf "== %s passed, %s failed ==\n" "$ATLAS_TESTS_PASS" "$ATLAS_TESTS_FAIL"
  [ "$ATLAS_TESTS_FAIL" = 0 ]'
```

## Changed paths, limits and recommendation

Changed paths for this task:

- `internal/module.sh`
- `internal/runner.sh` (preserves pre-existing RFC-0038 backup-verify changes)
- `tests/test_platform_preflight.sh` (new)
- `tests/test_runner.sh` (preserves pre-existing RFC-0038 tests)
- `tests/test_cli.sh` (preserves pre-existing RFC-0038 tests)
- `tests/test_module_git.sh`
- `tests/test_module_github_cli.sh`
- `docs/reports/2026-10-29-preflight-brief.md` (new)
- `docs/reports/2026-10-29-preflight-report.md` (new)

Additional validation already complete: `bash -n` on all seven changed shell
files and `git diff --check`, both exit 0. Final full-suite exec session `22382` completed with exit 0; no live process
handle remains. Log: `/tmp/atlas-preflight-final-full.log`.
Initial full run completed **1411 passed, 13 failed** before fixture assumptions
were corrected (`/tmp/atlas-preflight-full.log`).

Metadata is trusted Bash initialization. Top-level initialization must have no
side effects and must explicitly propagate failure. Checking `source` cannot
reliably catch an arbitrary ignored `false` followed by success in Bash's
conditional context; this change intentionally adds no execution framework.
Package queries remain hook-local, and metadata readers never populate the
runner-parent package cache.

After Codex restart, independent Ponytail and scoped gstack reviews found no
runtime defects. Their documentation finding was fixed in architecture and module
authoring, then independently rechecked by both reviewers. Root reviewed the
code, fixtures, reports and documentation. Root and Ponytail separately reran
the focused tests: **36 passed, 0 failed** each. See the
[Ponytail review](2026-10-29-preflight-ponytail-review.md) and
[scoped gstack review](2026-10-29-preflight-gstack-review.md); the latter explicitly
does not claim the full gstack pre-landing workflow was completed.

No module compatibility tuples were enabled, no ownership semantics changed,
and no actual OS release was qualified. Real Fedora and other distribution
lifecycle validation remains required before support claims. The preflight
increment is accepted for continued native-adapter implementation; publication
still awaits the user's review of the completed milestone.
The repository checks are green; actual platform qualification remains open.
No commits or pushes were made.
