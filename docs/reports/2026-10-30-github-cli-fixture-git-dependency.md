# GitHub CLI fixture correction after Git portability

Date: 2026-10-30. Scope: **test fixture only**. Recommendation: independently
review this narrow correction before root repeats the isolated full suite.
Production modules, architecture, platform declarations and the reviewed Git
r19 code/tests/README/template remain unchanged. No commit or publication occurred.

## Failure and correction

Root's `full-git-r1` execution finished with 2029 passed, one failed, exit 1.
The sole failure was `runner: update exits 0` in
`tests/test_module_github_cli.sh`: its loop invoked update on a fresh fixture,
although `development/github-cli` depends on `core/git`. Git correctly refused
update without recorded ownership. This is a missing lifecycle prerequisite in
the test, not a reason to let Git adopt unmanaged files.

The update case now uses the existing dependency-install setup before invoking
the real runner update. Setup explicitly propagates failure, including in the
existing verify/doctor scenarios; the assertion cannot pass after ignored setup
failure. Backup and restore remain separate fresh-state no-op cases. The update
assertion and production runner path remain intact.

The fixture also sets private per-case XDG config/data/state/cache/runtime paths,
`GIT_CONFIG_GLOBAL` under its private HOME and `GIT_CONFIG_SYSTEM=/dev/null`.
Native Git presence/owner calls are deterministic stubs for Fedora's `git-core`
and `/usr/bin/git` owner `git-core.x86_64`. Any native install attempt records an
unexpected call and returns failure. Existing dnf and gh mocks remain in place.
No fixture invokes a real package transaction or real gh authentication.

## Isolation and RED/GREEN evidence

Evidence directory: `.local/state/atlas/test-crash-isolation-20261030/`.
The wrapper retains the reviewed full-suite-r3 Bubblewrap mounts, namespaces,
private HOME/XDG/tmp/runtime/work areas, read-only /usr and source, synthetic
account files, no session bus/network and synthetic Git index. The worker changes
only its focused test list to `test_module_github_cli.sh` and `test_module_git.sh`;
the full-suite branch is unchanged and was **not executed** by this task.
Only approved source snapshot/manifest/worker path names change in the wrapper.

| Run | Source snapshot | Result |
| --- | --- | --- |
| Root's full-suite RED | full-git-source-r1 | 2029 passed, 1 failed; exit 1 |
| Focused RED, after native/privacy fixture isolation but before dependency setup fix | github-git-source-red-r1 | 211 passed, 1 failed; exit 1 |
| Focused GREEN, with checked setup | github-git-source-green-r1 | **212 passed, 0 failed; exit 0** |

Focused logs and terminal receipts are `github-git-red-r1.log/.exit` and
`github-git-green-r1.log/.exit`. The original full-suite evidence is
`full-git-r1.log/.exit`. The focused RED's only failure is still update expected
0 versus actual 4. This establishes the prerequisite defect independently of the
new package mocks and private paths. All 143 unchanged Git checks pass in GREEN.
Bash syntax for the fixture and repository `git diff --check` passed.

The captured focused logs contain no crash diagnostic; desktop notifications were
not independently monitored. Root separately reported no coredumps since its
16:35:30 UTC observation boundary, with a bus warning; that audit was not repeated
by this task. No containers, real packages or host desktop operations were run.
There are no live test handles at handoff.

## Frozen artifacts

| Artifact | SHA-256 |
| --- | --- |
| tests/test_module_github_cli.sh | fb76bb878124420e2fdc77bcf4796535fabf0e1a5fca04c00b8c4ce199ede1c0 |
| github-git-snapshot-green-r1.sha256 | 3a5dc8522d37d2665fadab0624c09aaf1f9d3930e5f1f51d5f46316f8b8f118f |
| github-git-bwrap-green-r1.sh | 07548b608b83bc2e6cfda6f779c3ef59fb02c05ea2be2e5adb11ec77ee15e2ae |
| github-git-bwrap-worker-r1.sh | d80ae62a2906eaa14b9fc885f8bcd765f6493955dffe8276011021d5ce1f6fb7 |

Both focused snapshots contain the prior complete 326-file full-git-r1 source
selection, refreshed only for this test file. This new report was written after
the run and is not in that snapshot. The original r19 five-file Git hash manifest
was rechecked successfully after the fixture change. Root owns tracker updates,
independent review, any fresh full-suite snapshot and subsequent execution.
