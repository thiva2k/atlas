# Ubuntu 26.04 Git partial native failure and recovery

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: Atlas reports an APT error even when the native packages
have already installed, without publishing owned Git configuration or state.
After the container-only fault hook is removed, retry reuses the installed
runtime and completes configuration in the same private HOME.

**PASS for the scoped Ubuntu 26.04 failure role. No remaining confirmed finding.**
The failure worker passes **10 assertions** with expected CLI exit 4; recovery
passes **26 assertions across 10 invocations**, all exit 0. Both workers run as
container root. This evidence is separate from the previously reviewed Ubuntu 26.04
nonroot matrix.

## Identity and boundary

Exact tuple: `ubuntu:26.04:x86_64:mutable`, using official image
`docker.io/library/ubuntu@sha256:157dc3d6e4a3e4f2c68d12df9df9ed6e808b59af6d4c3757b432b4f519916725`.
Exact rootless container:
`4b604b08813781691c7147c78340d98ebf23e0a775d04a276035731fdcd98fe2`.
Role: `ubuntu2604-failure-useradd-v3`.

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
parsed all **53** selected package name/architecture/full-version rows and their
archive metadata. They match the exact bound and accepted Ubuntu 26.04 root set, with
no upgrades or removals. All 15 resolver-file hashes, the 87-package baseline
and metadata/configuration fingerprint match. Git's selected package version is
`1:2.53.0-1ubuntu1.1`.

This fresh role has no sudo preparation. Its 53-package set includes the five
dependencies already present before the separate sudo role's 48-package Git
transaction. The complete 53 rows match the earlier root role exactly.

Exact archive/installed estimates are **22,595,876 / 106,575,872 bytes**. The disk
floor is 1,202,913,572 bytes, including a 1 GiB reserve; the available-memory
floor is 2 GiB. Saved and immediate execution capacities exceed the bound.
Expected additions are the complete 53-package set, despite the deliberately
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
inventory comparison confirms **87 → 140 packages**, exactly the reviewed 53
additions and no changed or removed originals. `/usr/bin/git` works, its native
owner is `git`, and its runtime version is **2.53.0**.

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
Install creates a ready Ubuntu 26.04 marker, verify/doctor/status succeed, repeated
install skips, update succeeds, remove succeeds twice and final unmanaged verify
succeeds. No package repair, extra fixture installation or package removal is
needed between failure and retry.

All **10 numbered recovery invocations** match their expected exit 0: eight
public CLI calls and two remove-hook calls. The reviewer independently compared
the worker's saved package/history pairs and the complete controller-root
inventories and history fingerprints. They are byte-identical before/after
recovery; all **140 packages** remain. This proves configuration retry preserves
native state, rather than silently rerunning a native transaction.

The two module workers total **36 assertions and 11 invocations**, including
the initial expected failure. Arm/disarm and extra read-only checks are separate
from these counts.

## Cleanup and evidence

Failure runs **11:15:49Z–11:16:15Z** and recovery **11:17:07Z–11:17:13Z**.
Terminal receipts contain PID 1's sleep keepalive and exited orphan process 1198;
the recovery receipt also contains exited orphan 4151. Both have PPID 1/state Z
and are correctly accepted by the reviewed terminal guard. All controllers
complete normally. Stop session **24146** and `stop.exit` are 0. Final inspection
at **11:17:46Z** confirms the exact container is exited, not running, with PID 0.
The keepalive's exit 137 is distinct from the worker and stop results. The final
collected evidence has no armed-fault marker.

Paths below are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/ubuntu2604-failure-useradd-v3/`.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/package-failure.json` | `82e82cc07e2d515b8a800fe99c2bd79bdd42804a7dc3ed426b068c90c5c9f460` |
| `package-failure.log` | `32c29c485c2f1b3d8ff6c7360c420e4d93c31a43e819cde41d2ba3046b8560a9` |
| `collected/fault-arm/armed.sha256` | `5e38e793812821380455eab9928428adf4ea0d0da934c092cd9bffa228b1201d` |
| `collected/fault-disarm/restored.txt` | `4bbdb7ae613979cdf7785136b9793e87ed09dc4d90d40f75aa26082ad0f9d7b5` |
| `post-failure-restoration-check.json` | `28097a48da0449ed9819abc8647c2efd44edcacc53a0c7ab8c036b6363fa4d10` |
| `package-recovery.log` | `4956ba2ece71033c973e895c1612b9516d0fa059d8a113e7d8502e12cc7ff038` |
| `stopped.inspect.json` | `e0f34952d23530dcdb75edb807565075720d5d968339395781e8f3269b24cc67` |

**Verdict: Accept this Ubuntu 26.04 F1–F3 evidence and continue qualification.**
Not checked here: arbitrary APT failures or interrupted package installation,
power loss/process crashes, booted native-security policy, desktop/newcomer
behavior or host crash notifications. No complete Git
compatibility tuple is promoted by this report.
