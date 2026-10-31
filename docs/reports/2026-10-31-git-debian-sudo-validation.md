# Debian Git nonroot and lifecycle validation

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: Atlas installs Git through a narrowly authorized sudo
command while keeping configuration owned by the nonroot user. It preserves
user preferences and handles managed-state repair, removal and recoverable
file-operation failures without changing native packages afterward.

**PASS for the completed Debian sudo role. No remaining confirmed finding.**
The five main workers passed **750 assertions across 251 recorded invocations**.
Those invocations include CLI commands, remove hooks and a direct Git fixture
query. The two earlier privilege-refusal cases add **18 assertions and two CLI
calls**, counted separately. The operator executed the workloads; this reviewer
inspected saved evidence and frozen source without executing a runtime workload.

## Identity, isolation and prerequisites

Exact tuple: `debian:13:x86_64:mutable`, using official image
`docker.io/library/debian@sha256:e2914ec98e08b24b4cee3cefcb9f90dfb5519f8d215a2ccf0c9a49b10b6e43de`.
Exact rootless container:
`b191729d2e8893377ca1a9a36366b1e72a8e35b11bca15c7017f86370ca9f731`.
This is the fresh `debian13-sudo-useradd-v3` role. The earlier failed account
preparation and its stopped container remain separate historical evidence.

Saved inspections match the pinned image, private namespaces, pasta networking
and PID limit 256, with no host mounts, added capabilities, devices or published
ports. No confinement override is present. The frozen worker uses private
HOME/XDG paths, excludes desktop and SSH-agent environment, points the session
bus at an absent fixture path and refuses an available system-bus socket.
The fixture user has UID/GID 1000/1000 and only its own primary group. Every
module worker records that identity; root-only preparation is recorded separately.

All **148 frozen harness hashes** still match. The execution gate binds the
accepted admin-path correction and retains the accepted full-suite and
implementation-review bindings. Each reviewed worker has 22 successful source
checks. The full suite was not rerun by this review.

With sudo absent, installation returned CLI exit 4, reported that prerequisite
and passed nine checks preserving packages, owned-state absence and lock absence.
The actual metadata refresh completed against Debian trixie, trixie-updates and
trixie-security. The reviewed sudo transaction added exactly
`libapparmor1:amd64=4.1.0-1` and `sudo:amd64=1.9.16p2-3+deb13u2`, taking the
package inventory from 78 to 80 without changing or removing existing packages.
Exact metadata estimates were 2,130,144 archive bytes and 6,983,680 installed bytes.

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
The fresh Git resolver selected 55 exact name/architecture/version additions,
matching the accepted Debian root transaction, with no upgrades or removals.
Archive and installed estimates were **29,061,260** and **134,767,616 bytes**.
The disk floor was 1,237,570,700 bytes, including a 1 GiB reserve; the memory floor
was 2 GiB. Saved and immediate pretransaction capacities exceeded those floors.

Independent comparison of actual root inventories confirms **80 → 135 packages**,
exactly the reviewed 55 additions with no changed or removed originals. Git is
`/usr/bin/git`, native owner `git`, package version `1:2.47.3-0+deb13u1`, runtime
`git version 2.47.3`. The transaction's baseline and fingerprint matched the bound.

The nonroot worker passed 29 assertions and nine CLI calls: unmanaged
verify/doctor/status, install, immediate verify, managed verify/doctor/status and
repeat install. Unset identity produces guidance. Config, fragment and ready
marker are mode 600 and owned by UID/GID 1000. Repeat preserves their bytes,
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
power-loss rehearsals. Debian refuses an empty Fedora legacy marker without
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

The four post-install workers ran from **10:21:16Z to 10:23:42Z**. Their terminal
receipts contain PID 1's sleep keepalive and exited orphan processes 937/2557
with PPID 1 and state Z. The reviewed terminal guard correctly accepts these
exited processes; all controllers completed normally. Stop session 16595 and
`stop.exit` are 0. Final inspection at **10:24:17Z** confirms the exact container
is exited, not running, with PID 0. Its keepalive exit 137 is separate from the
successful worker and stop receipts.

Paths below are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/debian13-sudo-useradd-v3/`.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/install-sudo.json` | `9bdee9cf26bfae49f31faf56902fadf88cdea6ce79188f5d0884b9d21de72698` |
| `bounds/native-install.json` | `2050cb2ce5ae58940a87905bac6f51fddbe73e8f1c0d94417970a9d6b48fe7cf` |
| `native-install.log` | `ecc0f24a369314bf0755c294eea9b714e13ab632700c59da50b2ab9a0b19c49b` |
| `lifecycle.log` | `ff372b1c6fe4cd4dff9af326ed2efa0f16aa5c9d2a830fe039e078070529a99a` |
| `configuration.log` | `f0c2116c9a38b31b5d0d35ac6d4df3eb4f2ebd88eb84abbd822af4f44d4c2546` |
| `states.log` | `c703c772f47b7b9bd1f8554d04a346e07645e88aaa039b02fd21379e9576b4c0` |
| `file-faults.log` | `71a7983f7c17bb0b600e9eb0027a3eac09eca7dd0b953d5d861f6f40bfb98c9f` |
| `stopped.inspect.json` | `68cbb42c67f0349b84fc74d4aa51bd66f9514da2677079d0aec76b839d570f85` |

**Verdict: Accept the Debian sudo/lifecycle evidence and continue qualification.**
Not checked here: separate native-package-failure roles, remaining distro
matrices, actual power loss or process crashes, booted native-security policy,
desktop/newcomer behavior or host crash notifications. No full Git qualification
or compatibility-tuple promotion follows from this role alone.
