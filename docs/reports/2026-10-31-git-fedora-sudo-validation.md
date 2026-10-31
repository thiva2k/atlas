# Fedora Git nonroot and lifecycle validation

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: Atlas installs Git through a narrowly authorized sudo
command while keeping configuration owned by the nonroot user. It then handles
user preferences, managed-state repair, lifecycle operations and recoverable
file-operation failures without changing native packages.

**PASS for the completed Fedora sudo role. No remaining confirmed finding.**
The five main workers passed **798 assertions across 265 recorded invocations**.
These invocations include CLI commands, remove hooks and a direct Git fixture
query; they are not 265 separate CLI installations. Root/operator executed the
workloads; this reviewer independently checked their saved evidence and source.

## Source, privilege and actual native installation

Exact tuple: `fedora:44:x86_64:mutable`, using official image
`registry.fedoraproject.org/fedora@sha256:351d714a39c16fda7f3d266c0e41b4f34b51e8dfc62f12ae83b8169d7a3c5c64`.
Exact rootless container:
`e9057253d153b68afc5ad6a0d26f95b271171fe97b3ea3e01a447d1cb198945c`.
Saved inspections show the expected image/confinement, no host mounts or desktop
session, and private HOME/XDG paths. The fixture `atlasqual` is UID/GID 1000,
with only its own primary group. Worker contexts and a captured live process
table confirm Atlas ran as that user; sudo and DNF alone ran as container root.

All 91 terminal-v2 harness hashes remain exact, with unchanged production and
inside source. Each worker's 22 source checks passed. Sudo was already installed:
its preparation stage made no package changes. Before authorization, the actual
nonroot install returned CLI exit 4, left Git absent and created no owned state
or leftover locks; all nine refusal assertions passed. The subsequently checked
rule grants only `atlasqual ALL=(root) NOPASSWD: /usr/bin/dnf install -y git`.
`visudo` accepted it. Root package/history receipts remained unchanged through
those privilege-preparation stages.

The fresh native-install bound reviewed 91 exact name/architecture/full-epoch-
version additions, with native rounded estimates of 37 MiB archives and 142 MiB
installed size. The actual root package comparison independently confirms
**147 → 238 packages**, exactly those 91 additions, no changed/removed original
packages, and Git/git-core `0:2.56.0-1.fc44`. Actual Git is `/usr/bin/git`, native
owner `git-core.x86_64`, runtime `git version 2.56.0`. Native defaults and trust
checks were retained. The bound's pretransaction fingerprint and capacities
passed unchanged controller checks.

The nonroot native worker passed 29 assertions and nine CLI calls: unmanaged
verify/doctor/status, install, immediate verify, managed verify/doctor/status and
repeat install. Config, fragment and ready marker are mode 600, UID/GID 1000.
Unset identity produces guidance. Repeat preserves their bytes, modes, ownership
and device/inode identities, with unchanged packages. User-readable package
history is explicitly nonauthoritative and is not counted as an assertion.

## Completed matrix

| Worker | Passing assertions | Recorded invocations | Controller exit |
| --- | ---: | ---: | ---: |
| Native installation | 29 | 9 | 0 |
| Lifecycle | 28 | 12 | 0 |
| Configuration | 154 | 45 | 0 |
| State and recovery records | 346 | 132 | 0 |
| File-operation faults and writer interactions | 241 | 67 | 0 |

Lifecycle verifies native reuse, user precedence, customized ready state,
update/repeat, successful no-op backup/restore, hook-level remove/repeat and
healthy never-installed reads afterward. Removing Atlas restores the preserved
user configuration and keeps the native package set unchanged.

Configuration covers 20 cases: relative and active conditional includes, spaces,
supported global symlinks, existing/empty/missing identity, XDG-only globals,
two-global-file refusal, symlink-relative refusal, populated/empty/absent config
locks, malformed user config, markerless remnants and unsupported owned-include
spellings. An external-path case copies the real Git executable to the user's
tools directory; Atlas records external provenance, refuses an unexpected source
change, recovers when the source returns and preserves the executable on remove.
A deliberately broken external executable is refused.

State cases deliberately seed malformed/foreign markers, unsafe symlinks,
foreign-owned global config and damaged owned defaults. They verify unchanged
refusals, read-only behavior and permitted repair. Pending installing/updating/
removing records, before/after publication positions, template change/divergence,
cancellation and five genuine empty Fedora legacy-marker forms are **constructed
fixtures**, not claims of a process crash or power-loss rehearsal.

The separate fault worker executes real module operations while narrow command
shims return ordinary exit 73 at eight install/update publication boundaries,
three remove boundaries and identity write/query points. Receipts prove each
fault was reached and the subsequent retry succeeded. Other cases replace a
lock and verify preservation, run a competing Atlas install that returns 4 at
the module lock, and run actual Git as a competing writer that returns 255 with
`could not lock config file ... File exists`. No intentional crash signal or
package interruption is used.

For all four post-install workers, complete controller-root package inventories
and package-history fingerprints are byte-identical before/after. All contexts
are UID/GID 1000. The reviewer matched every numbered invocation to the worker's
expected status and independently compared 68 stored before/after equality
pairs, alongside the frozen assertions involving live fixture files.

## Cleanup and evidence

The four post-install workers ran from **09:42:56Z to 09:45:29Z**. Each final
process receipt contains only PID 1's sleep keepalive. Stop session 90154 and
`stop.exit` are 0; final inspection at **09:45:51Z** confirms the exact container
exited with PID 0. Its separate keepalive exit 137 is not a package or worker
failure. No live workload is claimed at this handoff.

Paths below are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/fedora44-sudo/`.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/native-install.json` | `6aca6b5bc20cc9dda2c9c08f8356991c2dd75485279248285755f397ba4cf5e6` |
| `native-install.log` | `1e4c2fcb1d4db0ce64ae7773164fc0f7c622a1bdc1b3a51ab09ca54a481e5f92` |
| `lifecycle.log` | `4150e860341912fef345e10a29120e977798cd0ad4ffb0d0c60e2139123d9b76` |
| `configuration.log` | `c0879b0e7edf33af9a866bfe50ff1519ffaf52315f269620fc1171a44d1959d1` |
| `states.log` | `a97dcdc1501342ea668b77209367ec84c06fdbba3ba32d19d2dadd8ae0aee324` |
| `file-faults.log` | `3c7f88be1b579cb2543d0124f72ffc7aae82b6862eba3eb85514fb9b5563dacb` |
| `stopped.inspect.json` | `8b68f7cafa0bf85a4e58b3c091743aa0d1abf82b9176c743b0cbbccb9a3f7cc2` |

**Verdict: Accept the Fedora sudo/lifecycle evidence and continue qualification.**
Not checked here: the separate Fedora native-package-failure/git-core-only role,
other distros' nonroot/lifecycle matrices, actual power loss or process crashes,
booted native-security policy, desktop/newcomer behavior or host crash
notifications. No full Git qualification or tuple promotion follows yet.
