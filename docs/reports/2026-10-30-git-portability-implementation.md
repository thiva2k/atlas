# Git portability implementation report

Date: 2026-10-30. Recommendation: **ready for independent implementation review**
after focused validation. Full-suite validation and real module qualification
remain gated. No exact platform tuple is enabled, and nothing was committed or
published. Root owns plan.md and progress.md.

## Result and scope

Changes are confined to `modules/core/git/module.sh`, its new module-local
`state.sh`, README, `tests/test_module_git.sh` and this report. The configuration
fragment is unchanged. The implementation follows the reviewed portability brief
and its independent design PASS; it does not change the engine, architecture,
lifecycle hooks or native package API.

Git executable provenance and Atlas configuration ownership are separate. Native
Git is validated against the exact candidate tuple and expected owner; working
external Git is recorded as user-managed. Fedora probes runtime package `git-core`
and accepts owner `git-core.x86_64` without requiring the `git` metapackage. Only
established absence permits the direct native install request `git`; query errors,
hidden or broken executables and source conflicts stop. Failed transactions do
not remove packages or publish configuration ownership.

The strict bounded v1 marker records installing, updating, removing or ready,
platform/source/path bindings and before/after fragment hashes. It rejects unknown,
duplicate, missing, oversized, control/NUL, unterminated and incompatible records;
nonregular/symlink/foreign-owned markers and unsafe parent directories are refused.
New records are atomically published with mode 600. An empty Fedora legacy marker
retains repair authority. Markerless remnants retain health inspection but never
authorize overwrite or deletion. Ready hashes describe transition bookkeeping,
not permanent ownership pins on editable defaults.

Every mutation locks module state and the selected global target, including empty
and absent files, then rechecks source, paths and transition authority. Candidate
construction and validation precede pending-state publication. The staged include
points at staged defaults so identity reads inspect the intended resulting
configuration; the canonical live include is restored before publication. Identity
writes are set-if-unset, including present-empty and included values, while the
real target remains locked. Failed requested queries or writes leave live files
and the prior marker unchanged. Update never writes identity or upgrades packages.

Retry recognizes either recorded side of its own fragment publication. A changed
template can rebind a valid transition, but unrelated bytes cannot be adopted.
Removal retains state until its include, fragment and marker steps finish; retries
accept completed steps and refuse divergent replacement bytes. Cleanup checks lock
inode identity and never deletes a replacement lock. User modes, supported global
symlinks, ordinary spaces, foreign includes, includeIf sections, overrides and
absence of a final newline are preserved. Backup/restore remain explicit no-ops.

## Supported and refused configuration layouts

Git's documented write target is used: explicit `GIT_CONFIG_GLOBAL`; otherwise
existing `~/.gitconfig`; otherwise existing XDG `git/config`; otherwise a new
`~/.gitconfig`. XDG-only identity, present-empty values, preferences, modes and
repeat-install stability are exercised. Two implicit global files are refused
before mutation with guidance to review settings and explicitly select the target.
This keeps one target and one global lock; no dual-file transaction was added.

An owned include in a spelling the existing textual stripper does not handle
(for example a trailing comment or uppercase PATH) is detected through Git's
parsed candidate and refused before pending/live publication. It cannot silently
become a duplicate bottom include or survive removal as a dangling directive.
Foreign include bytes remain unchanged. Normalize the owned directive to the
README block before retrying.

A global symlink whose target is in another directory refuses relative include
paths: the live logical pathname and staged target directory can resolve those
paths differently. Absolute include paths remain supported, including an active
relative-gitdir includeIf condition with an absolute identity include. Controls,
quotes and backslashes in managed paths remain unsupported. These are explicit
module limitations, not claims of complete Git syntax support.

Current Git global-write selection, include precedence and configuration query
semantics were checked via Context7 `/git/htmldocs` against the
[official Git configuration documentation](https://github.com/git/htmldocs/blob/gh-pages/git-config.adoc).

## Isolation and executed evidence

All test execution used the independently reviewed full-suite-r3 Bubblewrap
boundary, with the worker limited to the normal assertion harness and Git test
file. `/usr` and approved source are read-only; HOME/XDG, `/tmp`, `/run`, `/dev/shm`
and `/work` are private. PID/network/IPC/UTS namespaces, synthetic account files,
no desktop/session bus, no host credentials or writable source mount and a
synthetic Git index remain unchanged. Each test also sets private HOME/XDG paths.
Native package boundaries are mocked; real Git touches only disposable fixtures.
Faults return ordinary nonzero statuses, not crash signals. The outer sandbox
required the same narrow namespace-launch escalation; no host fallback was used.
The captured test logs contain no crash diagnostic; desktop notifications were not
independently monitored. This report does not claim a separate host coredump audit; root retains that observation boundary.

Evidence directory: `.local/state/atlas/test-crash-isolation-20261030/`.
Every listed run has a `git-<run>.log` and terminal `git-<run>.exit` receipt.

| Run | Result | Purpose |
| --- | --- | --- |
| red | 54 passed, 7 failed; exit 1 | Initial regressions before production edits. |
| r1 | 58 passed, 3 failed; exit 1 | First implementation; refusal status compatibility still failed. |
| r2 | 102 passed, 9 failed; exit 1 | Expanded state, source and recovery matrix. |
| r3 | 110 passed, 12 failed; exit 1 | Native git-core, identity and dangling-marker regressions. |
| r4 | 121 passed, 1 failed; exit 1 | Remaining competing-writer observation was a fixture error. |
| r5 | 123 passed, 3 failed; exit 1 | Replacement-lock, missing-final-newline and malformed-owned-fragment RED. |
| r7 | 126 passed, 0 failed; exit 0 | Those repairs passed. |
| r8 | 127 passed, 1 failed; exit 1 | Unsafe marker-parent verification RED; concurrent process serialization passed. |
| r9 | 127 passed, 3 failed; exit 1 | Appended unterminated unknown/duplicate marker records also RED. |
| r10 | 131 passed, 0 failed; exit 0 | Parser/parent repairs and module contract check passed. |
| r13 | 132 passed, 10 failed; exit 1 | Owned include spelling, XDG selection and symlink-relative identity RED. |
| r14 | 142 passed, 0 failed; exit 0 | All confirmed interaction fixes passed. |
| r15–r18 | 142 passed, 1 failed each; exit 1 | Conditional-include fixture diagnostics; see correction below. |
| **r19** | **143 passed, 0 failed; exit 0** | **Final complete Git-focused file and module contract.** |

Snapshots r6, r11 and r12 were prepared only, not executed. Intermediate fixture
corrections also fixed a native-owner stub shadowed by a local variable, a read-only
assertion that mistook normal engine logs for ownership state, and the competing
writer observation accidentally re-running its fault after the lock was released.
These are not counted as production defects.

The proposed includeIf-origin case in r15–r18 had an invalid precondition: real Git
did not activate `gitdir:./repo/` for the fixture's logical HOME/repo. A bare query
assignment initially hid that fact under fixture errexit; r18 explicitly reported
`<unset>`. The speculative blanket includeIf refusal was removed. The corrected
r19 fixture creates the active repository under the actual config target directory,
asserts existing identity before installation and requires successful preservation.
This is a passing interaction check, not a demonstrated production regression.
The separate unconditional relative-include identity bug was demonstrated in
r13 and fixed in r14.

Focused coverage includes all four candidate mappings, unknown tuples, native
presence/absence/query/partial-failure states, external/source conflicts, strict
marker rejection, legacy repair, markerless refusal, all four install/update
publication boundaries, three removal boundaries, cancellation/rebinding/divergence,
identity failure between requested writes, real competing Git and Atlas processes,
read-only unmanaged behavior, runner install/verify/doctor/status/update/repeat,
mode/symlink/byte preservation and no-op hooks. These are mocked module tests,
not native platform qualification, package authenticity proof or multi-user attack
qualification.

Final Bash syntax checks for module.sh, state.sh and test_module_git.sh and the
repository `git diff --check` passed. The isolated file asserts required metadata
and hooks, with no MODULE_PLATFORMS declaration, and runs the real runner seam.
No new full suite was run: root must clear that after implementation review.

## Frozen review candidate

`git-candidate-r19.sha256` records the exact files below. The versioned
`git-source-r19/`, `git-snapshot-r19.sha256`, `git-bwrap-r19.sh`,
`git-bwrap-worker.sh`, `git-r19.log` and `git-r19.exit` preserve execution evidence.
There are no live validation handles at handoff.

| File | SHA-256 |
| --- | --- |
| modules/core/git/module.sh | 745d651f4e7886515f77b7d6fbd4640e8eab85a043f976f124ded24cd4c92b60 |
| modules/core/git/state.sh | 0c4856b2e8c53417ac4f99995a5ec9247786ba495876403fb2e98714eead1ee1 |
| modules/core/git/config/gitconfig (unchanged) | bae1502f863780958abed54a6004c0f55f73018cc6bed9f02e4540aa5dfcb3e4 |
| modules/core/git/README.md | fb8374d4998ef20191dda8103627b99ed603c926684a511e530297b8c4f525b0 |
| tests/test_module_git.sh | e5a22c5294110ff3d57e91346dcb9709c3fb872602ed3fd0a8f5dfea86a782f6 |

Next: independent source/evidence review, then the reviewed isolated full suite.
Only afterward may the private candidate declaration enter the real qualification
matrix. Preserve native security defaults and qualify actual releases before any
production compatibility entry. Bootstrap evidence alone does not qualify Git or
the complete Windows-to-Linux newcomer journey.
