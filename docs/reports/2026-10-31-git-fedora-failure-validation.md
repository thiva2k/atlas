# Fedora Git resolver failure and manual-prerequisite recovery

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: Atlas reports a native Git resolver refusal without
publishing owned configuration or state. After separate administrator preparation
of the Git runtime, a real nonroot user can configure, verify, update and remove
Atlas's Git configuration while preserving the native package installation.

**PASS for the scoped Fedora failure role. No remaining confirmed finding.**
This completes the Fedora F1–F3 path defined in the qualification plan: exclusion
refusal, exact configuration restoration, explicit git-core fixture preparation
and nonroot configuration recovery. It does **not** prove an actual DNF
post-transaction partial failure or candidate-driven runtime repair.

## Identity and isolation

Exact tuple: `fedora:44:x86_64:mutable`, official image
`registry.fedoraproject.org/fedora@sha256:351d714a39c16fda7f3d266c0e41b4f34b51e8dfc62f12ae83b8169d7a3c5c64`.
Exact rootless container:
`224da75ab2137147ca2aad17964e2783774585ea1b02ae42b1a63bbcd393d251`.
Role: `fedora44-failure-useradd-v3`.

Saved inspections match the pinned image, private namespaces, pasta networking
and PID limit 256. There are no host mounts, added capabilities, host devices,
published ports or confinement overrides. Frozen workers use private HOME/XDG
directories, exclude desktop and SSH-agent environment, disable interactive Git
credential paths and use an absent session-bus endpoint. The fixture user is
UID/GID 1000/1000 with only its own primary group. Native failure and manual
runtime preparation execute as container root; recovery executes as UID 1000.

The reviewer rechecked all **148 frozen harness hashes** and each relevant
worker's 22 source checks. Execution gates retain the accepted implementation,
full-suite and harness-review bindings. No runtime workload or full-suite run
was executed by this reviewer; only the new report was written.

## Native refusal and checked restoration

Before arming the fault, the fresh normal Git resolver proposed 91 exact
name/architecture/full-epoch-version additions, matching the accepted Fedora
root set, with no upgrades or removals. Its rounded native estimates were
37 MiB of archives and 142 MiB installed. The separately reviewed failure bound
expects **zero additions** because of the controlled exclusion, while retaining
conservative capacity estimates of 64 MiB archives and 256 MiB installed. Disk
and available-memory floors are each 2 GiB; saved and execution capacities pass.
All 13 resolver-file hashes, the 147-package baseline and the unarmed
metadata/configuration fingerprint match the bound.

The root-only fixture copies `/etc/dnf/dnf.conf` with `cp -a`, checks its bytes,
records its hash and appends exactly `\nexcludepkgs=git*\n`. The reviewer matched
the original hash to the pre-arm fingerprint and independently calculated that
the armed hash represents only that exact append. No repository, key or signature
policy was changed.

The actual candidate install returns CLI exit **4**, with DNF reporting that
`git` matches only excluded packages. Its worker passes **10 assertions**:
Git is absent before and afterward, no owned marker or fragment is published,
no Atlas/config locks remain, and native packages are unchanged. The complete
root inventory remains **147 packages**, with zero additions, changes or removals.
The controller's stage exit is **0**, because this ordinary failure is expected.

Fault-arm and fault-disarm both return 0. After terminal worker confirmation,
disarm validates the saved backup hash, restores with `cp -a`, checks byte
equality and removes the armed-path marker. Original and restored configuration
bytes both hash to:

`925151c8e1f2b1dd097877f3b53c9a8e236fe5b391ca091e2da3164305b30faf`.

The collected backup check, restored-hash receipt and an additional saved
read-only check against the exact container independently confirm byte equality
and an absent armed marker. The next resolver fingerprint also contains the
restored original hash. Package-manager logs can change during resolver failure;
this stage is not described as having unchanged complete history.

## Explicit git-core preparation

After restoration, a fresh `git-core` resolver proposed exactly **17 additions**
and no `git` metapackage, upgrades or removals. Native weak dependencies remain
enabled. The set includes `git-core:x86_64=0:2.56.0-1.fc44`; its rounded estimates
are 22 MiB archives and 86 MiB installed. The new bound uses conservative
32 MiB/128 MiB estimates and 2 GiB disk/memory floors. The reviewer checked every
row, all 13 resolver hashes, the unchanged 147-package baseline and the restored
configuration fingerprint before root authorized this transaction.

Container root then runs the explicit fixture command `dnf install -y git-core`.
The actual transaction succeeds and independent inventory comparison confirms
**147 → 164 packages**, exactly the 17 reviewed additions with no changes or
removals. The log records package-file verification and a successful transaction;
one download mirror returned HTTP 503 before the native download completed.

The preparation worker records **three passing assertions**, native runtime
`/usr/bin/git`, owner `git-core.x86_64`, and `git version 2.56.0`. Its separate
RPM query proves the `git` metapackage is absent. A saved read-only check also
confirms no Atlas marker or fragment exists in the private homes, the metapackage
is absent and the fault marker is absent. The log explicitly labels this as
fixture preparation, not candidate installation. Python and other native
dependencies in this set do not qualify their Atlas modules.

## Nonroot configuration recovery

The recovery worker uses a new private HOME owned by UID/GID 1000. It confirms
the runtime works while the `git` metapackage is absent, then reuses that runtime
without installing packages. The module creates a ready Fedora marker, verifies
and reports healthy status, repeats installation, updates, removes twice and
verifies healthy never-installed state afterward. Missing optional commit
identity produces guidance; repeated installation reports already satisfied.

The worker passes **23 assertions across 10 numbered invocations**, all exit 0.
Eight invocations use the public CLI; two invoke the remove hook. The reviewer
matched every numbered exit to the frozen worker's expected sequence. Complete
controller-root package inventories **and history fingerprints** are byte-identical
before/after recovery. All 164 packages remain, including git-core, and the `git`
metapackage remains absent. The fixture user's partial history view is not used
as the authoritative history assertion.

| Stage | Assertions | Recorded module invocations | Expected result |
| --- | ---: | ---: | --- |
| Exclusion failure | 10 | 1 CLI | CLI 4; controller 0; no package/config publication |
| Explicit runtime preparation | 3 | 0 | Root fixture transaction 0; exact 17 additions |
| Nonroot configuration recovery | 23 | 10 | All invocation/controller exits 0; package/history preserved |

Arm/disarm checks and extra read-only evidence are separate from these counts.
The two module workers total 33 assertions and 11 invocations; manual preparation
is deliberately not counted as successful candidate-driven installation.

## Cleanup and evidence

Exclusion failure ran **10:52:22Z–10:52:25Z**, explicit runtime preparation
**10:54:42Z–10:55:18Z**, and recovery **10:56:13Z–10:56:20Z**. Arm, worker,
disarm and subsequent terminal receipts contain only PID 1's sleep keepalive.
Stop session **32740** and `stop.exit` are 0. Final inspection at **10:56:54Z**
confirms the exact container is exited, not running, with PID 0. The keepalive's
exit 137 is distinct from the successful worker and stop results. The final
collected evidence has no armed-fault marker.

Paths below are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/fedora44-failure-useradd-v3/`.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/package-failure.json` | `c938c2bb9cd0fc996a0489d3b9d722d8a8716a8a13fb53f4f5629fde7e20f66f` |
| `package-failure.log` | `779659eaf2938851f4f76faf514cff43c8ea31805360f6e6b7dd76b74be73b62` |
| `collected/dnf-original` | `925151c8e1f2b1dd097877f3b53c9a8e236fe5b391ca091e2da3164305b30faf` |
| `collected/fault-disarm/restored.txt` | `98a2a3cc53292966614a3033c241fa532d7e77b601b2ca997d8645cd2fc2589f` |
| `bounds/git-core-fixture.json` | `5be8837aaea295550c438f47be781010f95a895f0002bdd1d121c71ee391f5e3` |
| `git-core-fixture.log` | `530a32a2bbae79710b05d403e3a49a5f25b80421b958aefd13459f762d1d91a7` |
| `package-recovery.log` | `68646cb6ff9f63b43fb7910154c36eabe8fc44106ddaf86fea469a6a21fa4fb3` |
| `stopped.inspect.json` | `a0e3300cfc333e406b2a4e89dfc88078c2d077aeb77a913cc489cfc4c2c51ad5` |

**Verdict: Accept this Fedora F1–F3 evidence and continue qualification.**
Not checked here: actual DNF post-transaction partial mutation, candidate-driven
runtime repair after this fault, APT partial-failure roles, power loss or process
crashes, booted native-security policy, desktop/newcomer behavior or host crash
notifications. No complete Git compatibility tuple is promoted by this report.
