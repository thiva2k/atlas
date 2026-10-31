# Test crash notifications and isolation repair

Date: 2026-10-30. The full suite returned 1,938/0, but its execution was not
operationally safe: the user received desktop crash notifications. That passing
count does not excuse the host-visible effects. Broader testing and portability
work were suspended while this narrow repair was reviewed.

## Causes identified

Root inspected crash metadata, not core contents. During the suite it recorded
two `kdialog` SIGABRT events, two `cat` SIGXFSZ events and one `head` SIGXFSZ event.

- The real KConfig round-trip at the end of `tests/test_module_power.sh` supplied
  a temporary target file but retained the operator's HOME and desktop/config
  environment. Its two `kreadconfig6` calls match the two dialogs complaining
  that the operator's `kreadconfig6rc` was not writable. A temporary `--file`
  alone does not isolate a desktop application's own settings.
- Both native-backend oversized-output fixtures ran `cat` under the capture
  helper's file-size limit. Core size zero prevented core bytes for those
  processes, but did not prevent the crash collector recording SIGXFSZ.
- The SSH backup test deliberately set a tiny file-size limit. Its actual
  `head -c 33554433` snapshot copy received SIGXFSZ. The command and timing match
  the user's reported `/usr/bin/head` notification.

No host crash settings, notifications, services or packages were changed by
this repair. No actual SSH keys or backups were read or uploaded. Core contents were not opened or deleted. These findings establish
the identified test faults; they are not a general audit of unrelated services.

## Narrow changes

`internal/os.sh` ignores SIGXFSZ only in the native capture child, with checked
setup. The kernel file-size limit remains active; writes fail instead of killing
the child into the crash collector. The caller's signal disposition is unchanged.
Both output streams are now rejected at or above the ceiling, even if a query
suppresses its write error and returns zero. This conservative strict boundary
prevents accepting a valid-looking truncated inventory. The package API docs
now describe results strictly below 8 MiB, or 64 MiB for the header-file scan.

The SSH exhaustion fixture ignores SIGXFSZ only in its fault-injection subshell,
retains the tiny file limit, requires the hook's ordinary failure status 1 and
still requires empty plaintext staging afterward. It does not change production
SSH code or turn exhaustion into success.

The power integration fixture uses a private HOME and all user/global XDG paths,
clears inherited environment through `env -i`, uses an explicitly nonexistent
session-bus address and selects offscreen Qt. It retains the actual bool/sentinel
round-trip against real KConfig tools when available. Before that optional call,
a recording substitute verifies paths, command target, permissions and absence
of inherited display/configuration variables. This check is a safety gate: its
failure prevents the real integration call rather than merely incrementing a
failure count and continuing.

The existing native oversized fixtures now check the child's ignored signal
before attempting oversized output. A regression in signal handling therefore
fails safely before recreating the crash.

## Test order and observed limited results

Regression definitions were written before the implementation changes. Because
execution was held for the safety review, RED was subsequently executed against
saved original code, not an untouched worktree. Do not describe this as a full
pre-edit suite run. The safe harness loads only the three new native regressions
and the recording-substitute KConfig fixture. It does not source the full native
test file or launch real Qt tools.

Root authorized these four small checks only:

1. Capture-child signal inheritance and unchanged caller trap; no file overflow.
2. stdout exactly at the ceiling; no write exceeds the kernel limit.
3. stderr exactly at the ceiling; no write exceeds the kernel limit.
4. KConfig environment/argument isolation using executable recording substitutes.

Saved original capture and legacy KConfig environment: **0 passed, 4 failed**,
exit 1. Repaired code: **4 passed, 0 failed**, exit 0.

Artifacts are under ignored
`.local/state/atlas/test-crash-isolation-20261030/`: `before/`, `incident.patch`,
`native-safe-regressions.sh`, `safe-regressions.sh`, `safe-red.{log,exit}` and
`safe-green.{log,exit}`. Commands from the repository root were:

```bash
bash .local/state/atlas/test-crash-isolation-20261030/safe-regressions.sh before
bash .local/state/atlas/test-crash-isolation-20261030/safe-regressions.sh after
```

No broader suite, real KConfig round-trip, oversized native write or SSH fault
fixture has been rerun by this repair task. Root reported that syntax and
whitespace checks passed, and a read-only `coredumpctl` query since 20:04 found
no new coredumps using the same journal access as the initial investigation
(the bus-access warning remained). This is evidence for the four safe checks,
not the still-unrun fault fixtures. Independent review passed for the scoped
repair and these four safe checks; see
[the independent review](2026-10-30-test-crash-isolation-review.md).
After safety review, validate the
scoped failure fixtures and optional real KConfig integration separately, check
that no new crash records appear, then decide whether the full suite can resume.
The prior 1,938/0 result predates this repair and does not validate its changes.

## Controlled failure validation after review

Root subsequently reviewed and authorized one frozen four-case harness execution.
It clears inherited environment, uses private HOME/XDG paths and a nonexistent
session-bus address, and runs extracted existing fixtures rather than entire
source test files. Two native oversized-output cases first require the captured
child's ignored SIGXFSZ disposition; they then assert query failure and no cache
entry. The SSH case generates only disposable tmpfs material and requires an
ordinary resource-failure result plus empty staging. The fourth case uses only
KConfig recording substitutes.

This distinct run began at **2026-10-30T20:13:08+05:30** and completed **4 passed,
0 failed, terminal exit 0**. It is additional to the earlier four non-overflow
safe checks. Receipts are `controlled-four-cases.{started,log,exit}` under the
same ignored artifact directory. Root read the receipts and reported no new
coredumps in its metadata query since 20:12 (the same bus-access warning was
present). No real KDE helper, full suite, package transaction or container ran.

A proposed `kconfig-bwrap.sh`/`kconfig-bwrap-worker.sh` pair now separates a
harmless namespace/filesystem probe from a later single real KConfig round-trip.
It is **prepared, not executed**: explicit user/PID/network/IPC/UTS namespaces,
read-only system libraries and five source files, private tmpfs home/temp/runtime,
synthetic account lookup and no host home or desktop socket mounts. Namespace
failure has no unsandboxed fallback. Real-helper mode remains separately gated
on successful boundary checks and the recording substitute. This protects the
selected filesystem/session boundary; it does not guarantee that an arbitrary
Qt abort cannot reach the host crash collector. The known cause is addressed
with private writable configuration. Full-suite validation remains outstanding.

## Isolated real KConfig validation

Root reviewed the frozen Bubblewrap wrapper and worker. The first harmless
probe failed before its workload because the outer execution sandbox denied
creation of the NETLINK_ROUTE socket. Root obtained narrow escalation approval
for the unchanged probe, which then passed. This was an execution-environment
restriction; the runner retained its mandatory namespace isolation and had no
unsandboxed fallback.

Root subsequently ran the separately authorized `roundtrip` mode beginning
**2026-10-30T20:16:55+05:30**. Its three printed checks passed: private filesystem
and PID/network/session boundaries, substituted KConfig isolation gate, and the
real isolated bool/sentinel round-trip. Terminal exit was 0. Receipts are
`kconfig-bwrap-{probe,probe-reviewed,roundtrip}.{log,exit}` and the round-trip
start timestamp under the ignored artifact directory. Root reported no new
coredumps in the journal query since 20:12, with the previously noted bus warning.
The source/host home stayed outside writable mounts and no desktop settings or
crash-reporting policy changed. This is one real KConfig fixture, not a full
suite or desktop-module qualification.

The next prepared full-suite wrapper copies an approved 320-file source snapshot
into private writable tmpfs and creates a synthetic Git index of that prospective
source set. It excludes the real `.git`, ignored/private scratch and unrelated
`.superpowers` files. The Git index is required by secret-discipline ignore-rule
checks; history/remotes/hooks are not required, and self-update tests substitute
Git. All normal assertions remain in `tests/run.sh`; none are skipped or edited
by the wrapper. Its `probe` and `suite` modes are **not executed by this preparation**.

## Clean-PATH fixture failure exposed by the isolated suite

The first unchanged full-suite snapshot exposed 22 failing assertions in
`tests/test_activation_starship.sh`. That fixture claimed to mock Starship but
only made an empty executable marker and overrode `os::has_cmd`. During install,
`_starship_validate_if_present` still ran plain `starship prompt`; the fixture
therefore depended on a real Starship in the operator PATH. The separate module
fixture already provided a shell command substitute. The restricted system-only
PATH exposed this missing activation-test substitute rather than a production
or read-only-system failure.

A test-only repair adds the missing `starship` shell function, accepting exactly
its expected `prompt` argument. All activation assertions, the explicit
binary-absence toggle and production validation remain unchanged. The original
frozen snapshot/failure log are preserved. A versioned r2 snapshot differs in
only this test file and has separate wrapper/worker/manifests. Its targeted
`starship-before`/`starship` and full `suite` modes are prepared, not executed by
this repair task. Bash parsing of the changed test and the new wrappers passed;
actual targeted/full results remain pending root clearance.

## Complete isolated RED result and three fixture repairs

The first frozen full-suite run completed **1,918 passed, 24 failed, exit 1**.
The retained `full-suite-bwrap.log` ends with that assertion count and
`FULL_SUITE_EXIT=1`; root reported no new coredumps in its metadata query since
20:16. Besides the 22 Starship assertions described above, two fixtures depended
on host filesystem details:

- The SSH restore symlink case used `/etc/hostname`, absent from the sandbox.
  Its old target comparison also read the same file through two paths, so it
  could miss a write. The repaired fixture seeds a private target, saves its
  bytes before restore, then checks the unchanged bytes with `cmp`, alongside
  the existing refusal and preserved-symlink assertions.
- The backup-verification staging case assumed `/tmp` was disk-backed, whereas
  the isolated runner deliberately provides tmpfs. The repaired unit case
  substitutes only `stat -f -c %T -- "$ATLAS_SSH_STAGING_DIR"` for its chosen
  fixture path, reporting `ext4`; every other stat query stays real. A sentinel
  proves that branch ran, and the assertion still requires refusal before any
  decrypt call. This tests the reported non-tmpfs rejection condition, not
  qualification on a physical disk filesystem.

The original RED snapshot and receipts remain intact. The unrun Starship-only
r2 draft is superseded by **r3**, whose 320-file snapshot differs from r1 only
in those three test files. Production code and `tests/run.sh` are unchanged by
these repairs. The r3 `focused` mode sources all assertions in the three
affected test files; `suite` invokes the unchanged full runner. Both use the
previously reviewed mandatory namespace, read-only host system and private
writable source-copy boundary. Their syntax and all snapshot file hashes were
checked; execution remains pending root review at this preparation point.

The r3 wrapper SHA256 is
`3ae7d0f5f9e1eea1e8b867e46cccd48d404b0145505d852b62cf16bb4204baf7`,
worker SHA256 is
`59377283524897afce69375c68888e200643c83f35e0b35a68a6ee50f894d60d`,
and source-manifest SHA256 is
`7ee536551115316a5ee7771c5535208a26f5c34d91901b5ded3f38d6f4e9f71e`.
The reviewable commands, from the repository root, are:

```bash
bash .local/state/atlas/test-crash-isolation-20261030/full-suite-bwrap-r3.sh focused
bash .local/state/atlas/test-crash-isolation-20261030/full-suite-bwrap-r3.sh suite
```

Each requires separate execution clearance and durable log/exit receipts. The
scratch harness is local validation evidence, not a shipped test runner.
`AGENTS.md` now records the validation safety rule, with a pointer from
`CONTRIBUTING.md`; these documentation changes postdate the frozen r3 snapshot.
