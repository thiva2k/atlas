# Ubuntu 24.04 Git nonroot and lifecycle validation

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: Atlas installs Git through a narrowly authorized sudo
command while keeping configuration owned by the nonroot user. It preserves
user preferences and handles managed-state repair, removal and recoverable
file-operation failures without changing native packages afterward.

**PASS for the completed Ubuntu 24.04 sudo role. No remaining confirmed finding.**
The five main workers passed **750 assertions across 251 recorded invocations**.
Those invocations include CLI commands, remove hooks and a direct Git fixture
query. The two earlier privilege-refusal cases add **18 assertions and two CLI
calls**, counted separately. The operator executed the workloads; this reviewer
inspected saved evidence and frozen source without executing a runtime workload.

## Identity, isolation and prerequisites

Exact tuple: `ubuntu:24.04:x86_64:mutable`, using official image
`docker.io/library/ubuntu@sha256:78d4744ead1f5b19b04d0df558ab182a5300903900755e515b2ca4d10eb2044d`.
Exact rootless container:
`65f9c7d5a421be3d70c7d470fb899741802d7b18b03c260905d22103d133a062`.
This is the fresh `ubuntu2404-sudo-useradd-v3` role. It uses the accepted
admin-path correction; earlier roles and their evidence remain separate.

Saved inspections match the pinned image, private namespaces, pasta networking
and PID limit 256, with no host mounts, added capabilities, devices or published
ports. No confinement override is present. The frozen worker uses private
HOME/XDG paths, excludes desktop and SSH-agent environment, points the session
bus at an absent fixture path and refuses an available system-bus socket.
The fixture user has UID/GID 1001/1001 and only its own primary group. Every
module worker records that identity; root-only preparation is recorded separately.

All **148 frozen harness hashes** still match. The execution gate binds the
accepted admin-path correction and retains the accepted full-suite and
implementation-review bindings. Each reviewed worker has 22 successful source
checks. The full suite was not rerun by this review.

With sudo absent, installation returned CLI exit 4, reported that prerequisite
and passed nine checks preserving packages, owned-state absence and lock absence.
The actual metadata refresh completed against Ubuntu noble, noble-updates, noble-backports and
noble-security. The reviewed sudo transaction added exactly
`libapparmor1:amd64=4.0.1really4.0.1-0ubuntu0.24.04.9` and
`sudo:amd64=1.9.15p5-3ubuntu5.24.04.4`, taking the
package inventory from 92 to 94 without changing or removing existing packages.
Exact metadata estimates were 1,000,460 archive bytes and 3,678,208 installed bytes.

Before the fixture grant, sudo required a password without a controlling terminal.
Atlas returned CLI exit 4 and passed another nine preservation checks. This tests
the absence of usable noninteractive authorization; it is not a separate test
of an authenticated user being denied by sudo policy. Root package and history
snapshots are unchanged for both refusal cases and authorization.

The validated rule is exactly:

```text
atlasqual ALL=(root) NOPASSWD: /usr/bin/apt-get install -y git
```

The fixture writes mode 440 and `/usr/sbin/visudo` reports `parsed OK`. Resolver
simulation changed the hash of `/var/log/apt/eipp.log.xz`; its package inventory
did not change. This metadata/log effect is allowed by the frozen controller
and is not described as an unchanged complete history receipt.

## Actual native installation

Before each transaction, this reviewer checked the exact additions, all 15
resolver-file hashes, package baseline, metadata fingerprint and resource bound.
The fresh Git resolver selected 46 exact name/architecture/version additions,
matching the accepted Ubuntu 24.04 root transaction, with no upgrades or removals.
Archive and installed estimates were **18,892,596** and **92,694,528 bytes**.
The disk floor was 1,185,328,948 bytes, including a 1 GiB reserve; the memory floor
was 2 GiB. Saved and immediate pretransaction capacities exceeded those floors.

Independent comparison of actual root inventories confirms **94 → 140 packages**,
exactly the reviewed 46 additions with no changed or removed originals. Git is
`/usr/bin/git`, native owner `git`, package version `1:2.43.0-1ubuntu7.4`, runtime
`git version 2.43.0`. The transaction's baseline and fingerprint matched the bound.

The nonroot worker passed 29 assertions and nine CLI calls: unmanaged
verify/doctor/status, install, immediate verify, managed verify/doctor/status and
repeat install. Unset identity produces guidance. Config, fragment and ready
marker are mode 600 and owned by UID/GID 1001. Repeat preserves their bytes,
modes, ownership and device/inode identities, with unchanged package inventory
and no remaining locks. User-readable package history is explicitly
nonauthoritative; root controller receipts are used for history comparisons.

## Completed matrix

| Worker | Passing assertions | Recorded invocations | Controller exit |
| --- | ---: | ---: | ---: |
| Native installation | 29 | 9 | 0 |
| Lifecycle | 28 | 12 | 0 |
| Configuration | 154 | 45 | 0 |
| State and recovery records | 298 | 118 | 0 |
| File-operation faults and writer interactions | 241 | 67 | 0 |

Lifecycle covers native reuse, user precedence, customized ready state,
update/repeat, successful no-op backup/restore, hook-level remove/repeat and
healthy never-installed reads afterward. Removal restores preserved user
configuration and leaves native packages installed.

Configuration covers 20 cases, including relative and active conditional
includes, spaces, supported global symlinks, existing/empty/missing identity,
XDG-only globals, conflicting globals, unsafe relative symlink interpretation,
existing config locks, malformed user config and markerless remnants. External
Git uses a copy of the real executable: provenance changes are refused, recovery
works when the source returns, and removal preserves the external executable.

State cases cover malformed/foreign markers, unsafe symlinks, foreign-owned
global configuration, damaged owned defaults and permitted repair. Pending
installing/updating/removing records, publication positions, template changes,
divergence and cancellation are constructed fixtures, not process-crash or
power-loss rehearsals. Ubuntu 24.04 refuses an empty Fedora legacy marker without
modifying it; the five Fedora-specific migration cases do not run here.

File faults use narrow command shims returning ordinary exit 73 at eight
install/update publication boundaries, three remove boundaries and identity
write/query points. Saved receipts show each fault was reached and retries
succeeded. Other cases preserve a replacement writer lock, refuse a competing
Atlas invocation with exit 4, and observe real Git refusing a competing write
with exit 255. No intentional crash signal or package interruption is used.

For all four post-install workers, complete controller-root package inventories
and history fingerprints are byte-identical before/after. The reviewer matched
all 251 numbered main invocations to the expected exit sequence, checked each
worker's identity/source receipts and independently compared 64 stored equality
pairs across the post-install matrix, plus two native-repeat pairs. Assertions
involving live fixture paths were reviewed against the frozen worker and its log.

## Cleanup and evidence

The four post-install workers ran from **10:32:13Z to 10:34:39Z**. Their terminal
receipts contain only PID 1's sleep keepalive; no orphan zombies appear in these
receipts. All controllers completed normally. Stop session 42297 and `stop.exit`
are 0. Final inspection at **10:35:09Z** confirms the exact container is exited,
not running, with PID 0. Its keepalive exit 137 is separate from the successful
worker and stop receipts.

Paths below are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/ubuntu2404-sudo-useradd-v3/`.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/install-sudo.json` | `4251a4170a83b1c1b27057fbab96ca16fb3f816269e853290c9b064256a1f19d` |
| `bounds/native-install.json` | `e5098c855ac0334c6e4b850bf6dc20188ab378085de9c4b783f52c8066746ff8` |
| `native-install.log` | `88df3626eea9d2162f234b880ef47d7e2e59da6209815b0908177b16b04fada3` |
| `lifecycle.log` | `432d7d2c1456a272738d0cd1074ef6edc743d78155b10882995f31f767f82a26` |
| `configuration.log` | `36b0b8c265d860b3ca10a4a36bb5d9da89f8aa335a1805dccbaa3dc188864f6e` |
| `states.log` | `28c88d39ea385d1e09e7ab0ec713f41d68ae1e13932af372361b290090831a4f` |
| `file-faults.log` | `0f241329300c756686afad31b608c9b02a91cfc9bf4ce6ff6ff7b02c77b3d854` |
| `stopped.inspect.json` | `3808e89af5ee812df4745f66bfa27ead9b50622219d765065750b08f28dbdd2b` |

**Verdict: Accept the Ubuntu 24.04 sudo/lifecycle evidence and continue qualification.**
Not checked here: separate native-package-failure roles, remaining distro
matrices, actual power loss or process crashes, booted native-security policy,
desktop/newcomer behavior or host crash notifications. No full Git qualification
or compatibility-tuple promotion follows from this role alone.
