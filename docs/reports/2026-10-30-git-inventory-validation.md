# Git native inventory validation

Date: 2026-10-30. **All four r3 metadata/dry-run inventory roles completed with
create, inventory and stop exit 0. No package was installed.** This establishes
current native resolver evidence, not Git module qualification or permission to
enable platform tuples. Root executed Fedora; the delegated inventory author
executed Debian and both Ubuntu targets sequentially under root's nine-command
clearance. No root-install, sudo-install, failure or user-configuration role ran.

## Exact artifacts and boundary

Execution used the independently reviewed r3 harness without edits:

| Artifact | SHA-256 |
| --- | --- |
| 82-file harness manifest | `1e0ff8aa278007bc86fe450a958234d36f4a4e379f3b102be2f1cd94b084cf25` |
| Inside bundle manifest | `6b4d7e28fe2948ca785a68101e542563eab2448618ad5c71d1052294c5212cb9` |
| Private candidate Git module | `ffe9edba5e3ca1de2bf6eeaef36489768f6d5125072e72147b203b2954c75fc2` |
| Accepted full-git-r2 source manifest | `ea341f1ec0e6377b3c15aa04a7009e1f57e5456e02009fb271ce4248413ca736` |
| New inventory evidence manifest, 231 files | `dad244f85b73b342f90f0f90e8c431fa0ea14fa5e1d69b91ce78e55d0f9a420a` |
| New inventory summary JSON | `09b47cfc3bd5bf5c55e64953382e1769a3c5880f8ec3534e5655fb9bf1510d59` |

Durable raw artifacts are under ignored
`.local/state/atlas/git-qualification-20261030-r3/`: `inventory-evidence.sha256`,
`inventory-summary.json`, `inventory-author-preflight/` and each
`roles/<target>-inventory/`. The summary retains exact APT package/version/
architecture/archive metadata, not just totals. All 22 production/candidate
source hash checks passed in each worker; the source copies remain unchanged.
The candidate's four-tuple declaration was not exercised as a module install.

Each role used a fresh rootless container with no host mounts, credentials,
desktop/session sockets, privileged mode or host networking. Inspected settings
show isolated pasta networking, PID limit 256 and no-new-privileges for inventory.
The worker used a private HOME/XDG environment and ran as **container UID/GID
0/0**. This does not exercise the later real non-root sudo path. Source was copied
through the reviewed allowlist; no published checkout or operator configuration
was mounted. Native repository/signature/recommendation defaults were retained.

The author checked at least 2 GiB MemAvailable and 2 GiB free on both actual
Podman storage and the evidence filesystem before each delegated target.
Recorded memory was 8,934,899,712 / 8,849,895,424 / 8,938,770,432 bytes for
Debian / Ubuntu 24.04 / Ubuntu 26.04; respective storage/evidence free space was
125,091,319,808 / 125,068,554,240 / 125,025,538,048 bytes. Fedora's root preflight
and creation resource receipts remain with its role. These are pre-start checks,
not continuous resource guarantees. No metadata or resolver job was killed or
time-limited.

## Pinned official userspaces

The four existing pins were used with `--pull=never`; no image was pulled or
substituted. Full image configuration IDs, os-release, shared kernel and effective
container settings are retained in the inspected receipts and summary.

| Exact tuple | Immutable official image pin |
| --- | --- |
| `fedora:44:x86_64:mutable` | `registry.fedoraproject.org/fedora@sha256:351d714a39c16fda7f3d266c0e41b4f34b51e8dfc62f12ae83b8169d7a3c5c64` |
| `debian:13:x86_64:mutable` | `docker.io/library/debian@sha256:e2914ec98e08b24b4cee3cefcb9f90dfb5519f8d215a2ccf0c9a49b10b6e43de` |
| `ubuntu:24.04:x86_64:mutable` | `docker.io/library/ubuntu@sha256:78d4744ead1f5b19b04d0df558ab182a5300903900755e515b2ca4d10eb2044d` |
| `ubuntu:26.04:x86_64:mutable` | `docker.io/library/ubuntu@sha256:157dc3d6e4a3e4f2c68d12df9df9ed6e808b59af6d4c3757b432b4f519916725` |

## Unchanged installed state

Each worker established actual native Git absence before and after inventory.
Root-side installed package receipts are byte-identical before/after. RPM records
include full epoch/version/release; dpkg records include native version and
installed status. All recorded dpkg entries are installed/ok (`ii `).

| Target | Unchanged package count | Before = after package-receipt SHA-256 |
| --- | ---: | --- |
| Fedora 44 | 147 | `28dfc6b8e832341ccf82296bdc7633510247951b2a142a951e7ba502746384f4` |
| Debian 13 | 78 | `db2bcf097e8e0c65b213805eb18d0182bf8eb19e4abc24df6d4a013c5abe771f` |
| Ubuntu 24.04 | 92 | `5a27e995da0e1436a05f9ed59bb56f0dd2ee81da45e2414ecdb522d8f41bd2df` |
| Ubuntu 26.04 | 87 | `cbfdc0601857201b1142e6398982a34231ef36b4078b46b390a07bad1c60993c` |

The stage refreshed native metadata, resolved Git, sudo and their combined set,
and additionally resolved Fedora git-core alone. DNF's `--assumeno` returned its
expected cancellation status 1 for transaction plans, while already-present sudo
returned 0. Those are checked native results inside a successful inventory stage,
not ignored backend failures. APT simulations returned normally. No simulation
proposed an upgrade or removal; Debian reported one package not upgraded, which
was left untouched.

## Resolver additions and estimates

Fedora figures are native rounded estimates. APT archive bytes and Installed-Size
KiB are sums of the selected signed-index metadata records. They are not measured
download traffic or post-install disk usage. Metadata downloads themselves are
recorded separately in refresh logs. No package archive was installed or examined
by this inventory.

| Target / request | Proposed additions | Archive estimate | Installed-size estimate |
| --- | ---: | ---: | ---: |
| Fedora 44 / git | 91 | 37 MiB | 142 MiB |
| Fedora 44 / sudo | 0; already installed | 0 | 0 |
| Fedora 44 / git + sudo | 91 | 37 MiB | 142 MiB |
| Fedora 44 / git-core fixture | 17 | 22 MiB | 86 MiB |
| Debian 13 / git | 55 | 29,061,260 bytes | 131,609 KiB |
| Debian 13 / sudo | 2 | 2,130,144 bytes | 6,820 KiB |
| Debian 13 / combined | 57 | 31,191,404 bytes | 138,429 KiB |
| Ubuntu 24.04 / git | 46 | 18,892,596 bytes | 90,522 KiB |
| Ubuntu 24.04 / sudo | 2 | 1,000,460 bytes | 3,592 KiB |
| Ubuntu 24.04 / combined | 48 | 19,893,056 bytes | 94,114 KiB |
| Ubuntu 26.04 / git | 53 | 22,595,876 bytes | 104,078 KiB |
| Ubuntu 26.04 / sudo | 21 | 11,093,596 bytes | 37,622 KiB |
| Ubuntu 26.04 / combined | 69 | 32,170,388 bytes | 138,305 KiB |

Ubuntu 26.04 has five shared additions between the separately resolved Git and
sudo sets; their combined count is 69, not 74. Defaults were not reduced to make
the dependency set smaller. The separate Fedora git-core plan is later fixture
preparation evidence, not a replacement of the module's `git` install request.

Git candidates were Fedora `0:2.56.0-1.fc44` (`git` and `git-core`, updates),
Debian `1:2.47.3-0+deb13u1` (trixie/main), Ubuntu 24.04
`1:2.43.0-1ubuntu7.4` (noble updates/security), and Ubuntu 26.04
`1:2.53.0-1ubuntu1.1` (resolute updates/security). These are resolver candidates;
there is still no installed Git executable/path/owner qualification from this
stage.

Fedora retained its official metalinks and package `gpgcheck=1`; its existing
`repo_gpgcheck=0` was not changed. Do not describe that as signed-repository-
metadata verification. Debian/Ubuntu retained official sources with native
Signed-By keyrings and disallowed insecure/weak/downgraded repositories; refresh
used `apt-get --error-on=any update`. Native metadata acceptance and recorded
archive checksum fields are not proof that an un-downloaded package archive was
verified. No repository/key/trust bypass was introduced.

## Cleanup, failed attempts and limits

Final saved inspection shows every r3 role `exited`, PID 0. Each controller stop
returned 0 after a process receipt showed only the keepalive. Keepalive exit 137
is recorded separately from successful worker exit 0; stopping sleep is not a
package interruption or a crash-injection fixture.

| Role under `atlas-git-20261030-r3-` | Exact stopped container ID |
| --- | --- |
| fedora44-inventory | `fe03edacd22dff7b2e0dfc0851e76ff519b086784cb5b10bc5425e7fe4cf3c7a` |
| debian13-inventory | `bd87f3ff510809c3b412b8b518c9094336a79ca2f472424e263c10fa6ead4ba7` |
| ubuntu2404-inventory | `e218e1091881ce7b994109af2b7f9c381f9f9e1ccc7c5567b7d076c3d7494400` |
| ubuntu2604-inventory | `0d9ef00c660e31576237f3ccb3437d8127fd1c4136518048de900d551d661afd` |

Delegated inventory sessions 71691, 74968 and 48163 terminated 0. Their stop
sessions 85653, 16183 and 24396 also terminated 0. No author-owned live session
or metadata/package worker remains at handoff. Containers and receipts were
preserved; no broad removal or prune ran.

The [original format failures](2026-10-30-git-qualification-harness-r2.md) and
[r2 missing-cmp failure](2026-10-30-git-qualification-harness-r3.md) retain their
failed statuses, exact artifacts and root cleanup receipts. They are not counted
as r3 successes. The successful Fedora inventory here was a fresh r3 role after
those repairs; it does not overwrite the earlier results.

**Recommendation:** independently review these complete inventory receipts, then
prepare only the next explicitly selected role. Every actual transaction still
needs its own fresh role-local resolver, exact reviewed additions, resource bounds
and root stage clearance; this inventory is not blanket transaction approval.
Actual installs, non-root sudo, native/external source reuse, public module
lifecycle, ownership/recovery and booted-policy/newcomer checks remain open under
the [qualification plan](2026-10-30-git-real-qualification-plan.md). Shared-kernel
userspaces do not establish desktop or native SELinux/AppArmor behavior. No tuple
is qualified or enabled, and the overall goal is not complete.
