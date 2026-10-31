# Debian Git partial native failure and recovery

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: Atlas reports an APT error even when the native packages
have already installed, without publishing owned Git configuration or state.
After the container-only fault hook is removed, retry reuses the installed
runtime and completes configuration in the same private HOME.

**PASS for the scoped Debian failure role. No remaining confirmed finding.**
The failure worker passes **10 assertions** with expected CLI exit 4; recovery
passes **26 assertions across 10 invocations**, all exit 0. Both workers run as
container root. This evidence is separate from the previously reviewed Debian
nonroot matrix.

## Identity and boundary

Exact tuple: `debian:13:x86_64:mutable`, using official image
`docker.io/library/debian@sha256:e2914ec98e08b24b4cee3cefcb9f90dfb5519f8d215a2ccf0c9a49b10b6e43de`.
Exact rootless container:
`dd6dc6cbec9f8a4daebba11879b40e6cf3b75831ba1e07b9f902654e214f63c5`.
Role: `debian13-failure-useradd-v3`.

Saved inspections match the pinned image, private namespaces, pasta networking
and PID limit 256, with no host mounts, added capabilities, host devices,
published ports or confinement overrides. The frozen workers use private
HOME/XDG paths, exclude desktop and agent environment, disable interactive Git
credential paths and use an absent session-bus endpoint. Context receipts confirm
UID/GID 0/0 inside this rootless container; no user credentials are required.

All **148 frozen harness hashes** match. Every reviewed worker, including fault
arm/disarm, has 22 successful source checks. The accepted implementation,
full-suite and harness-review gates remain bound. This reviewer executed no
runtime workload or full suite and changed no product or harness code.

## Reviewed transaction and actual partial outcome

The fresh strict APT metadata refresh completes before resolution. The reviewer
parsed all **55** selected package name/architecture/full-version rows and their
archive metadata. They match the exact bound and accepted Debian root set, with
no upgrades or removals. All 15 resolver-file hashes, the 78-package baseline
and metadata/configuration fingerprint match. Git's selected package version is
`1:2.47.3-0+deb13u1`.

Exact archive/installed estimates are **29,061,260 / 134,767,616 bytes**. The disk
floor is 1,237,570,700 bytes, including a 1 GiB reserve; the available-memory
floor is 2 GiB. Saved and immediate execution capacities exceed the bound.
Expected additions are the complete 55-package set, despite the deliberately
failing final backend result.

Fault-arm refuses an existing file or symlink at the unique container path
`/etc/apt/apt.conf.d/99atlas-git-qualification-20261030`, records ownership of
that path and writes exactly:

```text
DPkg::Post-Invoke { "/bin/false"; };
```

The reviewer independently matched the armed hash to these exact bytes. This
ordinary failing hook does not interrupt or kill the package process. Repository,
signature and package recommendation settings remain unchanged.

The actual install log shows Git and dependencies installed, followed by
`Problem executing scripts DPkg::Post-Invoke '/bin/false'` and a backend error.
Atlas reports package failure and returns CLI exit **4**. Independent root
inventory comparison confirms **78 → 133 packages**, exactly the reviewed 55
additions and no changed or removed originals. `/usr/bin/git` works, its native
owner is `git`, and its runtime version is **2.47.3**.

The worker's ten assertions confirm initial Git absence, expected CLI failure,
no owned marker or fragment, no Atlas/config locks, working native Git afterward
and the actual post-invoke diagnostic. This is a real partial-success outcome:
native packages exist while Atlas has not published owned configuration. It is
not a claim that package installation itself was interrupted halfway through.
The expected-failure controller stage returns **0**.

## Hook removal and retry

Fault-arm and fault-disarm both return 0. After the terminal worker check,
disarm validates the exact owned hook path, removes it, confirms its absence and
removes the armed-path marker. The collected removal receipt and an additional
saved read-only check against the exact container confirm both are absent. That
check also confirms no Atlas managed Git marker, fragment or locks exist.

Recovery binds the **same failed private HOME**:
`/qualification-home/root/cases/package-failure-native-failure`.
It first checks the absence of owned state, then reuses the working native Git.
Install creates a ready Debian marker, verify/doctor/status succeed, repeated
install skips, update succeeds, remove succeeds twice and final unmanaged verify
succeeds. No package repair, extra fixture installation or package removal is
needed between failure and retry.

All **10 numbered recovery invocations** match their expected exit 0: eight
public CLI calls and two remove-hook calls. The reviewer independently compared
the worker's saved package/history pairs and the complete controller-root
inventories and history fingerprints. They are byte-identical before/after
recovery; all **133 packages** remain. This proves configuration retry preserves
native state, rather than silently rerunning a native transaction.

The two module workers total **36 assertions and 11 invocations**, including
the initial expected failure. Arm/disarm and extra read-only checks are separate
from these counts.

## Cleanup and evidence

Failure runs **11:01:54Z–11:02:18Z** and recovery **11:03:20Z–11:03:28Z**.
Terminal receipts contain PID 1's sleep keepalive and exited orphan process 978;
the recovery receipt also contains exited orphan 4494. Both have PPID 1/state Z
and are correctly accepted by the reviewed terminal guard. All controllers
complete normally. Stop session **46041** and `stop.exit` are 0. Final inspection
at **11:04:16Z** confirms the exact container is exited, not running, with PID 0.
The keepalive's exit 137 is distinct from the worker and stop results. The final
collected evidence has no armed-fault marker.

Paths below are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/debian13-failure-useradd-v3/`.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/package-failure.json` | `d84ebc3f1457a28d68fb34707448ad592c41e38f89122538809a83bc826db0fb` |
| `package-failure.log` | `32c29c485c2f1b3d8ff6c7360c420e4d93c31a43e819cde41d2ba3046b8560a9` |
| `collected/fault-arm/armed.sha256` | `5e38e793812821380455eab9928428adf4ea0d0da934c092cd9bffa228b1201d` |
| `collected/fault-disarm/restored.txt` | `4bbdb7ae613979cdf7785136b9793e87ed09dc4d90d40f75aa26082ad0f9d7b5` |
| `post-failure-restoration-check.json` | `3af308e0db027eb7d9b33fe36760301d86903a32757f10b1e3b4110066107a55` |
| `package-recovery.log` | `f347b6cd4a4aabf03e0d966d8cff6486df1d392dfd6f24ead8483de056fca8ef` |
| `stopped.inspect.json` | `dcc3c8b845c04f05e181078f36a4537fcf73698865c2aa144baebb0347d9a509` |

**Verdict: Accept this Debian F1–F3 evidence and continue qualification.**
Not checked here: arbitrary APT failures or interrupted package installation,
power loss/process crashes, remaining failure-role targets, booted native-security
policy, desktop/newcomer behavior or host crash notifications. No complete Git
compatibility tuple is promoted by this report.
