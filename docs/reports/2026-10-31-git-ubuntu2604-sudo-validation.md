# Ubuntu 26.04 Git nonroot and lifecycle validation

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: Atlas installs Git through a narrowly authorized sudo
command while keeping configuration owned by the nonroot user. It preserves
user preferences and handles managed-state repair, removal and recoverable
file-operation failures without changing native packages afterward.

**PASS for the completed Ubuntu 26.04 sudo role. No remaining confirmed finding.**
The five main workers passed **750 assertions across 251 recorded invocations**.
Those invocations include CLI commands, remove hooks and a direct Git fixture
query. The two earlier privilege-refusal cases add **18 assertions and two CLI
calls**, counted separately. The operator executed the workloads; this reviewer
inspected saved evidence and frozen source without executing a runtime workload.

## Identity, isolation and prerequisites

Exact tuple: `ubuntu:26.04:x86_64:mutable`, using official image
`docker.io/library/ubuntu@sha256:157dc3d6e4a3e4f2c68d12df9df9ed6e808b59af6d4c3757b432b4f519916725`.
Exact rootless container:
`9c855f22b577f396b7467972e4976ee7eb4f344b620f47a0faf9f9d665fd8c31`.
This is the fresh `ubuntu2604-sudo-useradd-v3` role. It uses the accepted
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
The actual metadata refresh completed against Ubuntu resolute, resolute-updates,
resolute-backports and resolute-security. The reviewed sudo transaction added
exactly 21 packages, taking the inventory from **87 to 108**, without changing or
removing existing packages. These include `sudo:amd64=1.9.17p2-1ubuntu3.2`,
`sudo-common:all=1.2ubuntu` and `sudo-rs:amd64=0.2.13-0ubuntu1.2`. Native package
recommendations remain enabled: sudo recommends sudo-rs, whose Python dependency
brings the recorded Python 3.14 chain. Exact metadata estimates were **11,093,596
archive bytes** and **38,524,928 installed bytes**. This dependency installation
is not qualification of Atlas's Python module.

The package transaction selects `/usr/lib/cargo/bin/sudo` through the native
alternatives mechanism. Recorded `sudo --version` is `sudo-rs 0.2.13-0ubuntu1.2`.
Before the fixture grant, the actual diagnostic was
`sudo: I'm sorry atlasqual. I'm afraid I can't do that`. Atlas returned CLI exit 4
and passed nine preservation checks. This establishes the observed pre-grant
refusal for the fixture user; no separately authenticated policy-denial test is
claimed. Root package and history snapshots are unchanged for both refusal
cases and authorization.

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
The fresh Git resolver selected 48 exact name/architecture/version additions,
with no upgrades or removals. The prior root role needed 53 additions. Five of
those exact versions are already installed by sudo preparation here:
`ca-certificates`, `libexpat1`, `libffi8`, `netbase` and `openssl`. The remaining
48 rows match the prior root set exactly; none is an unexplained omission or
extra package.
Archive and installed estimates were **21,076,792** and **103,099,392 bytes**.
The disk floor was 1,197,918,008 bytes, including a 1 GiB reserve; the memory floor
was 2 GiB. Saved and immediate pretransaction capacities exceeded those floors.

Independent comparison of actual root inventories confirms **108 → 156 packages**,
exactly the reviewed 48 additions with no changed or removed originals. Git is
`/usr/bin/git`, native owner `git`, package version `1:2.53.0-1ubuntu1.1`, runtime
`git version 2.53.0`. The transaction's baseline and fingerprint matched the bound.

The installation uses the native sudo-rs selection and the exact fixture grant.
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
power-loss rehearsals. Ubuntu 26.04 refuses an empty Fedora legacy marker without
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

The four post-install workers ran from **10:43:54Z to 10:47:14Z**. Their terminal
receipts contain PID 1's sleep keepalive and exited orphan processes 1332/5595
with PPID 1 and state Z. The reviewed terminal guard correctly accepts these
exited processes; all controllers completed normally. Stop session 82215 and
`stop.exit` are 0. Final inspection at **10:47:41Z** confirms the exact container
is exited, not running, with PID 0. Its keepalive exit 137 is separate from the
successful worker and stop receipts.

Paths below are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/ubuntu2604-sudo-useradd-v3/`.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/install-sudo.json` | `da8073bcee191cf98b9df5c43f5000470367691cb9fd7bbb6ce407df0a044431` |
| `bounds/native-install.json` | `e4ec96c4eb2f604626fe0c8e1c11115db13edaab228c85b4f5376f12c64fed17` |
| `native-install.log` | `1e4ac47d7e7790b909c3d121ceeefde2d226d00ab170b9ece1a34462cd2b4855` |
| `lifecycle.log` | `d95fb305ee1960a1f3735c76fcbe48c79d31b799f39a5cc60fe96ebefa943b8c` |
| `configuration.log` | `c9e94fad0f9e234e6a78ba656ca631de6be6dbbc3eb66fcd1d30b6edae0f7e26` |
| `states.log` | `dfaaf5a1e6efdbde5a900f5f8b7aeda680263d922661e6e80fac70392f900141` |
| `file-faults.log` | `64905e6b039c133ce89ab01f2cc838263cac1cb9bd0a22e987f3dbaf511f6ebe` |
| `stopped.inspect.json` | `ef047fc8652f65ef1c01d8bd185f8bd5f0897d670a0bca4c1e40f930532b16f7` |

**Verdict: Accept the Ubuntu 26.04 sudo/lifecycle evidence and continue qualification.**
Not checked here: separate native-package-failure roles, remaining distro
matrices, actual power loss or process crashes, booted native-security policy,
desktop/newcomer behavior or host crash notifications. No full Git qualification
or compatibility-tuple promotion follows from this role alone.
