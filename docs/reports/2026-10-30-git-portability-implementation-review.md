What this change does: The Git module separates Atlas configuration ownership from
the provenance of the Git executable. It adds recoverable installation, update and
removal records, uses the native package boundary, and stages configuration and
optional identity under locks before publication.

Date: 2026-10-30. **Independent implementation review: PASS for the next validation
gate.** No unresolved implementation finding remains in the frozen candidate below.
This is not platform qualification, a full-suite result or permission to enable
compatibility tuples. Root retains the final review and release decisions.

This review applied `ponytail-review` and read AGENTS.md, architecture, conventions,
module-authoring, CONTRIBUTING, the RFC index, RFC-0001 including both errata,
RFC-0039, RFC-0028, the native package API, the approved implementation brief and
its design review. It inspected the complete Git module, state helper, fragment,
tests and README, the earlier implementation, and connected runner, metadata,
native adapter and identity resolver code. The expected load is one workstation
user, including competing Atlas invocations and ordinary Git configuration writers.

This was a file-only review. The reviewer ran no tests, package transactions,
containers, services or GUI actions, and did not source shell code. Only this
report was written. Existing execution logs and manifests were read; Git include
semantics were checked through Context7 `/git/htmldocs` against the
[Git configuration documentation](https://github.com/git/htmldocs/blob/gh-pages/git-config.adoc).

**Reviewed behavior**

- Native presence, absence and query failure remain distinct. Only established
  absence reaches a direct `os::native_pkg_install git` call. The caller preserves
  the adapter's cache invalidation boundary and validates the executable and owner
  afterward. Working external Git remains user-managed; changed source bindings
  refuse without adopting a package or replacement configuration.
- Marker parsing never executes data. Size, fields, duplicates, NULs, controls,
  unterminated records, ownership, mode, parent safety, platform and bound paths
  are checked. Legacy Fedora markers retain repair authority without inventing
  old native provenance. Markerless remnants permit health inspection but cannot
  authorize overwrites or deletion. Never-installed verification returns success
  without creating ownership state.
- Pending installation and update accept only their recorded before or after
  fragment bytes. Retry validates that transition before rebinding a changed
  template. Ready hashes do not revoke ownership of user-editable defaults.
  Removal records intent before removing the include, keeps evidence until the
  fragment and marker steps finish, accepts completed steps, and does not remove
  Git or user identity. Install/update do not reverse pending removal.
- Both locks are acquired in fixed order, including empty and absent global
  files. Source and destination are rechecked under the locks. Cleanup compares
  lock inode identity and leaves a replacement lock alone. Candidates preserve
  user bytes, final-newline state and mode; supported global symlinks remain links.
  Identity queries distinguish present-empty values, absence and error, and both
  requested identity writes finish in the candidate before live publication.
- The runner still knows only lifecycle hooks. Metadata initialization is
  side-effect-free and propagates source failure. There is no engine change,
  package adapter duplication or enabled `MODULE_PLATFORMS` declaration.

**Findings resolved before this PASS**

1. A legacy owned include with a trailing comment or uppercase `PATH` survived
   the textual stripper. Installation could leave a second bottom include that
   overrode the user's earlier settings; removal could leave a dangling include.
   The final candidate asks Git to parse the staged file and refuses if the old
   owned include remains, before pending-state or live publication. Both forms
   have install/remove regressions and unchanged-byte assertions.
2. The staged identity query initially ignored an existing XDG global file when
   `GIT_CONFIG_GLOBAL` was unset. The final implementation selects the existing
   XDG-only file as the single locked destination, preserving identity, explicitly
   empty values, preferences and mode. Two implicit global files refuse before
   mutation with explicit-selection guidance. Root identified this regression;
   this reviewer independently confirmed its old/new data flow.
3. A relative identity include through a global symlink into another directory
   could resolve differently in the staged candidate and be overwritten by a
   supplied identity. The final guard refuses that layout before publication
   with absolute-path guidance. Ordinary symlinks and absolute includes remain
   supported. This interaction has a demonstrated failing fixture and passing
   unchanged-state regression.
4. Root's appended unterminated marker finding and the unsafe marker-parent
   regression are resolved by explicit trailing-record rejection and parent
   validation. The review checked their implementation and existing RED/GREEN
   evidence rather than claiming them as new discoveries.

The suspected relative `includeIf gitdir:./...` origin issue was **retracted**.
The proposed fixture did not have an active identity before installation. Its
early diagnostic was hidden by fixture `errexit`; r18 explicitly showed an unset
precondition. No production defect follows from that case. The speculative
blanket conditional-include refusal was removed. The final fixture activates the
condition from the real target directory and requires successful installation
and identity preservation. The README does not claim that conditional includes
are generally refused.

**Evidence inspected**

The reviewer read the final r19 focused log and terminal exit receipt, its wrapper
and shared worker, the candidate hash list and relevant snapshot entries. The
log records **143 passed, 0 failed**, and `git-r19.exit` contains `0`. Source,
state helper, tests, README and unchanged fragment hashes match both the frozen
candidate list and the r19 snapshot. Tests exercise real Git only on disposable
files and stub native package operations; the wrapper provides private writable
HOME/XDG, runtime and temporary paths, isolated namespaces, read-only source and
`/usr`, no host credentials/session bus, and a synthetic Git index.

The reviewer also inspected r9/r10 parser-parent evidence, r13/r14 confirmed
include/XDG/symlink regressions and r17/r18 conditional-fixture diagnostics.
The r15–r18 failures are not counted as demonstrated production bugs. Syntax and
`git diff --check` success are recorded by the implementation author; this
reviewer did not independently execute those checks. The earlier full-suite
1942/0 result predates this Git change and supplies no final-candidate full-suite
evidence.

Evidence lives under `.local/state/atlas/test-crash-isolation-20261030/`:

| Evidence | SHA-256 |
| --- | --- |
| git-snapshot-r19.sha256 | f362d8f098c8eb793533e6cca51d29b73fcb58d44026d44ec51d44fa4b04bff1 |
| git-r19.log | 002b7cfc9aeb75ecf35c7f19e1f14cf422c97c05f93937a4afc0b20416d944d4 |
| git-bwrap-r19.sh | 974233cd00af168672842e30126e8620f351714557f6dff40aa539d3456b9f9f |
| git-bwrap-worker.sh | c8fde512206c767eea5236bb669944b7fed78d917f08c83f10a60e328b98bc2a |

**Exact reviewed candidate**

| File | SHA-256 |
| --- | --- |
| modules/core/git/module.sh | 745d651f4e7886515f77b7d6fbd4640e8eab85a043f976f124ded24cd4c92b60 |
| modules/core/git/state.sh | 0c4856b2e8c53417ac4f99995a5ec9247786ba495876403fb2e98714eead1ee1 |
| modules/core/git/config/gitconfig | bae1502f863780958abed54a6004c0f55f73018cc6bed9f02e4540aa5dfcb3e4 |
| modules/core/git/README.md | fb8374d4998ef20191dda8103627b99ed603c926684a511e530297b8c4f525b0 |
| tests/test_module_git.sh | e5a22c5294110ff3d57e91346dcb9709c3fb872602ed3fd0a8f5dfea86a782f6 |
| docs/reports/2026-10-30-git-portability-implementation.md | d68f17a39940caf2ed9c2b56d071c2492a24c0aa64744c84d4ee54b32bbf3d3c |

Connected code inspected: `internal/runner.sh`
(`4fe30e6c12aebb1b42e5d8b0209533909b9b3c04517e4f70bc215cd757403a90`),
`internal/module.sh`
(`cc94e36c3983170652ab2a156922d86499dd31b1334be6e612b34dd0655df3c8`),
`internal/os.sh`
(`ac01eab7a6c8b2b81c11e1d12ebbeade9420441e34cf4cee99e32073e7fe0c18`),
and `internal/env.sh`
(`7309686a9da992a47c6103e317b33315c085a9dbcacd33cd9f7499ac2a264aa0`).

Verdict: Ship to the isolated full-suite validation gate. Implementation review
PASS applies only to the exact candidate above. No open must-fix or should-fix
finding remains.

Not checked: execution by this reviewer, final-candidate full suite, real Fedora
44/Debian 13/Ubuntu 24.04/Ubuntu 26.04 qualification, native privilege/security
behavior, host crash reporting or the complete newcomer workstation journey.
Those gates remain open; no platform tuple may be enabled from this review.

**Related GitHub CLI fixture review — 2026-10-30**

PASS for the narrow test correction in `tests/test_module_github_cli.sh`, SHA-256
`fb76bb878124420e2fdc77bcf4796535fabf0e1a5fca04c00b8c4ce199ede1c0`.
Root's subsequent full-suite run recorded 2029/1; its sole failure was update on
an unprovisioned dependency. This addendum does not claim the full suite has
passed after the correction.

The reviewer read the complete fixture and GitHub CLI module, the precise diff
against the full-git-r1 tested source, both focused logs and terminal receipts,
the worker/wrapper changes and candidate snapshot entries. The update assertion
still calls the real runner and expects success, now after checked dependency
installation. Setup failures propagate instead of being ignored. Existing
verify/doctor setup receives the same check; backup/restore retain fresh-state
no-op coverage. Per-case XDG/Git paths are private, native presence/owner queries
are deterministic stubs, and an unexpected native install records a sentinel
and fails. No production behavior or assertion was weakened.

The inspected focused RED has 211/1 with update returning 4 instead of 0; GREEN
has 212/0 and terminal exit 0, including all 143 unchanged Git assertions. The
worker's only change is adding the complete GitHub CLI test file to its focused
list. The namespace/mount/session boundary and full-suite branch are unchanged.
All five frozen Git candidate hashes above still match the GREEN snapshot.

Evidence under the same ignored directory: `github-git-{red,green}-r1.log/.exit`,
`github-git-fixture-r1.diff` and `github-git-snapshot-green-r1.sha256`
(`3a5dc8522d37d2665fadab0624c09aaf1f9d3930e5f1f51d5f46316f8b8f118f`).
The reviewed author report is
`docs/reports/2026-10-30-github-cli-fixture-git-dependency.md`, hash
`245f25a37ad62357165d903914a3e638393550297fa05eb0047159b4744e4e8f`.
This review ran no workloads and made no source/test edits. Root may proceed to
the separately controlled full-suite rerun; qualification remains open.

**Final-candidate full-suite closeout — 2026-10-30**

The isolated full-suite gate now passes. The reviewer independently counted
**2030 passing assertion lines and no failures** in `full-git-r2.log`, read its
`FULL_SUITE_EXIT=0` terminator and terminal `full-git-r2.exit` value `0`, and
checked all **327 frozen file hashes** against `full-git-snapshot-r2.sha256`.
All snapshot files match. Before this report addendum, every current file also
matched except the subsequently updated `plan.md` and `progress.md`; all runtime
and test bytes therefore match the exercised source.

The wrapper still uses the reviewed private namespaces, read-only system/source
mounts, private HOME/XDG/runtime/temp/source copy and synthetic Git index. Its
worker's suite branch invokes the normal complete `tests/run.sh` without added
selection or skips. The existing ordinary-SSH disk-staging warning test reports
its tmpfs-dependent skip; this run does not prove physical-disk behavior.

| Artifact | SHA-256 |
| --- | --- |
| full-git-r2.log | ada42e67742dabd7292ac57d2ed6a6c0d86f13035f74dc22d8ed9c92ddd66424 |
| full-git-snapshot-r2.sha256 | ea341f1ec0e6377b3c15aa04a7009e1f57e5456e02009fb271ce4248413ca736 |
| full-git-bwrap-r2.sh | 8bf3865327d78657ebcf47911c85d3d5128dfeb20518f6c2df8b0b70ee966895 |
| full-git-bwrap-worker-r1.sh | 59377283524897afce69375c68888e200643c83f35e0b35a68a6ee50f894d60d |

Root separately reported no coredumps since 16:35:30 UTC, with a bus-access
warning. That observation is attributed to root; the reviewer did not inspect
the desktop or repeat the host query. No test or qualification workload was
launched by this review.

Closeout verdict: **PASS for the exact implementation, related fixture correction
and isolated full-suite gate.** The earlier pending full-suite statements describe
their checkpoints and are superseded here. Real four-target package/user-file
qualification, its concrete harness review, applicable native-security evidence
and newcomer-workstation validation remain open. No tuple is enabled by this
closeout.
