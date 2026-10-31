# Test crash isolation — independent review

What this change does: Native package queries keep their file-size bound but
turn limit exhaustion into a write error in the query child. Fault-injection
and optional KConfig tests isolate their signal handling and desktop environment
so test failures do not intentionally crash helpers or inherit user settings.

Reviewed 2026-10-30 with `ponytail-review`. Expected use is one workstation owner
running Atlas or its contributor tests. This review performed no test, package,
container, KDE or GUI execution. Root separately authorized the author's four
limited regression checks, whose saved output is reviewed below. It makes no
claim about every service failure reported on the workstation.

## Scope and result

Read the incident-only patch, the native capture callers and return-code/cache
paths, the SSH recovery fixture and resource test, the power module's KConfig
helpers, and the isolated test helper. No blocking correctness or safety finding
remains in this narrow patch:

- `trap '' XFSZ` is inside `_os_native_capture`'s child subshell. The caller's
  signal disposition, file-size limit and module EXIT traps remain untouched.
  The existing timeout and private capture cleanup remain in place.
- Both stdout and stderr must be strictly smaller than the configured ceiling.
  A query that suppresses its write error and returns success cannot make a
  ceiling-sized truncated result look valid. Capture errors still become native
  query status 2; they are not cached as absence or presence. The documented
  8-MiB and 64-MiB boundaries now describe this conservative rejection.
- The existing oversized native fixture first checks that the capture child
  inherits ignored `SIGXFSZ`; it stops before the oversized operation otherwise.
  It additionally checks that the failed query populated no presence cache.
- The SSH resource-exhaustion fixture ignores the signal only inside its
  fault-injection subshell. It requires ordinary hook failure status 1 and
  empty plaintext staging afterward, rather than accepting any crash status.
  The production SSH recovery path is unchanged.
- The KConfig integration helper uses `env -i`, a private HOME and all relevant
  XDG directories, a nonexistent session-bus address and an offscreen Qt
  platform. Display, KDE and caller configuration overrides are not inherited.
  The real-tool branch is behind an actual successful recording-stub isolation
  gate, rather than a nonfatal assertion followed by unconditional tool use.
  No host desktop configuration or crash-reporting policy is changed.

## Limited validation inspected

Artifacts are under ignored
`.local/state/atlas/test-crash-isolation-20261030/`. Read the exact safe harness,
its extracted native fixture bodies, RED/GREEN logs and terminal exit receipts.
Confirmed the extracted fixture text is verbatim in `tests/test_os_native.sh`.
The harness does not source that complete test file or run its oversized cases.
It uses only three native checks and the power recording substitute; it never
calls the real KConfig tools.

- Saved pre-change native capture and former power environment boundary:
  **0 passed, 4 failed**, terminal exit 1.
- Current capture and isolated helper: **4 passed, 0 failed**, terminal exit 0.

The native checks inspect child and parent signal dispositions and write exactly
8 MiB to stdout or stderr. They do not exceed the file-size limit, including on
the old implementation. The power substitute verifies private paths, discarded
desktop variables, the runtime directory's mode, the nonexistent session bus,
the expected three calls and an unchanged synthetic operator-config sentinel.

Reviewed patch SHA-256:
`f17100f8df1973445d31817309f79055dc0bf9893b337c16a962f84a112be4c9`.
Current production `internal/os.sh` SHA-256:
`ac01eab7a6c8b2b81c11e1d12ebbeade9420441e34cf4cee99e32073e7fe0c18`.

**Verdict: Ship this scoped repair to further controlled validation.** The
implementation and limited safe regressions pass review; this is not a full
suite, real-KConfig, fault-recovery or cross-distribution qualification verdict.
Root retains the decision to resume any broader testing after the incident.

Not checked: actual post-fix over-limit writes, SSH resource fault execution,
real KConfig round-trip, full suite, absence of new crash notifications or
causality of unrelated service failures.

## Independent closeout — 2026-10-30

The preceding verdict and unchecked list describe the initial safe-check
checkpoint. A subsequent read-only review inspected the controlled-fault and
real-KConfig wrappers/receipts, the frozen full-suite wrapper and worker, the
three fixture changes, manifest hashes, current source bytes and terminal logs.
This reviewer executed no tests, desktop helpers, containers or package commands.

The controlled fault cases completed **4/0, exit 0**. The separately isolated
real KConfig run passed its namespace/filesystem checks, recording-substitute
gate and actual bool/sentinel round-trip, exit 0. The full-suite boundary uses
mandatory user/PID/network/IPC/UTS namespaces, read-only system and snapshot
mounts, private writable HOME/XDG/runtime/tmpfs source copy and a synthetic Git
index. It mounts neither operator home nor the real repository Git metadata,
and provides no session bus or unsandboxed fallback. Namespace isolation alone
does not suppress the host crash collector; the signal/configuration repair
remains necessary.

The original isolated run is preserved as **1,918/24, exit 1**. Its 24 failures
are accounted for by exactly three test-only changes in r3: a missing Starship
command substitute, a private SSH symlink target with a saved-byte comparison,
and a path-specific filesystem-type substitute for the non-tmpfs rejection
case. No production code, assertion removal or runner change is hidden in this
delta. The symlink assertion now checks an independent pre-restore copy; the
staging fixture requires both the type-query sentinel and no decrypt call.

Independently counted the r3 log assertion lines and matched the terminal
receipts: focused **188/0, exit 0**; full suite **1,942/0, exit 0**, with
`FULL_SUITE_EXIT=0`. The normal full runner and its module-contract checks ran.
The real KConfig branch passed in this suite. The existing ordinary-SSH
disk-staging warning case explicitly reports a tmpfs-dependent skip; neither
that branch nor the substituted staging-rejection case proves physical-disk
behavior. The wrapper adds no test selection or skips in suite mode.

All 320 frozen file hashes match the r3 manifest. Before these closeout report
edits, 315 current files matched; only `AGENTS.md`, `CONTRIBUTING.md`, the incident
report, `plan.md` and `progress.md` differed, all documentation/tracking changes.
All current production and test bytes therefore match the exercised snapshot.
The independently computed r3 wrapper, worker and manifest hashes are:

```text
3ae7d0f5f9e1eea1e8b867e46cccd48d404b0145505d852b62cf16bb4204baf7  full-suite-bwrap-r3.sh
59377283524897afce69375c68888e200643c83f35e0b35a68a6ee50f894d60d  full-suite-bwrap-worker-r3.sh
7ee536551115316a5ee7771c5535208a26f5c34d91901b5ded3f38d6f4e9f71e  full-suite-snapshot-r3.sha256
```

Receipts remain under `.local/state/atlas/test-crash-isolation-20261030/`,
including `controlled-four-cases.{log,exit}`, `kconfig-bwrap-roundtrip.{log,exit}`,
`focused-r3.{log,exit}` and `full-suite-r3.{log,exit}`. Root independently confirmed
terminal session exit 0 and reported no coredumps in its metadata query since
20:16, retaining the same bus-access warning as earlier queries. This reviewer
did not repeat the journal query or inspect the user's desktop; that observation
is attributed to root, not claimed as independent desktop monitoring.

**Closeout verdict: PASS for the scoped isolation repair and reviewed local
validation.** No blocking finding remains in this scope. The earlier unsafe
1,938/0 run remains historical and does not serve as safe validation. This
closeout does not qualify another distribution/module, certify unrelated host
services, authorize publication or complete the newcomer/security milestone.
