# Ubuntu 24.04 native-policy prerequisite inventory — actual results

The fresh, isolated Ubuntu guest completed normal-user and native `sudo -i`
prerequisite inventories, followed by one graceful powerdown. The original QEMU
supervisor returned exit 0; QEMU, supervisor and shutdown observer were confirmed
absent. This establishes source/trust/APT/policy prerequisites for further design
review. It does **not** qualify Git, approve offline package transport, or establish
Atlas lifecycle compatibility.

## Scope and identity

Execution used the accepted [baseline implementation](2026-10-31-git-ubuntu2404-baseline-implementation.md)
and separately reviewed v2 reporting correction. No production files changed.
The previously acquired, signed-checksum-verified Ubuntu 24.04 Minimal image
(release 20261027) was reused without reacquisition:
`3839f148c5a3b4a736e7dbb0af75594743fa5ebee2a202424ba1a32e5d3b5d2c`.

The fresh branch was `ubuntu2404-baseline-v1`, UUID
`b7e79273-43da-4db0-a5d9-d4d51050879c`. Prepared receipt SHA-256:
`04fe5bd3fac29eaa798afaba8c5b811283f7ab4c03d4ba27724b78c39be44eb7`.
It used one 2-vCPU/2-GiB KVM guest, a 16-GiB private overlay, private firmware,
read-only payload ISO, `-nic none`, and no host filesystem sharing. Fresh host
checks recorded 9,974,353,920 bytes MemAvailable, 121,153,454,080 bytes free disk,
zero competing QEMU processes and usable KVM access, exceeding reviewed floors.
The host commands used private HOME/XDG/runtime/TMPDIR and an explicit environment
without desktop, bus, agent or credential inheritance.

Actual guest identity was Ubuntu 24.04.5 LTS, kernel `6.8.0-147-generic`, amd64.
Normal serial login was `atlasqual`, UID/loginuid 1000, HOME `/home/atlasqual`.
Root observation used native `sudo -i`, UID 0, HOME `/root`, preserving loginuid
1000. The transport preserved bounded framed receipts and redacted the synthetic
console credential. No credentials, raw seed user-data or password hashes are
included here.

## Execution and preserved observations

The initial login probe completed while cloud-init still reported `running`;
provisioning was withheld. A separately authorized, fixed read-only status query
then observed `done`/`done`, exit 0, no errors or recoverable errors, and the same
guest identity. The original running observation remains preserved.

Provisioning mounted the fixture ISO read-only with `nodev,nosuid,noexec`, copied
the exact 26-file source-bound payload with guest-root ownership, and established
the fixture sentinel. Unchanged guest `inspect` completed with
`ACTION_COMPLETED_POLICY_REVIEW_REQUIRED`; its detailed artifacts remain in the
guest overlay and its host transcript records the summary. The lifecycle
`baseline()` action was **not** called: no synthetic Git configuration, Atlas
lifecycle verbs, APT update, package installation or cache transport ran.

Both original prerequisite collectors returned exit 0, but their output filter
incorrectly suppressed the package list because it contained `passwd`, and root
AppArmor JSON because a profile was named `1password`. Their source-origin scan
also counted a commented documentation URL. These were reporting defects in the
ignored harness, not package or policy failures. Original receipts were retained.

The separately reviewed v2 collector validates the exact public package/AppArmor
schemas and parses active source fields, retaining the general secret filter for
unstructured data. Seven focused private/stub regression tests passed before
execution, in addition to the original 15 focused harness tests. One normal and
one root v2 observation ran on the same guest, with distinct source-bound gates
and receipts; provisioning and inspect were not repeated.

## Actual prerequisite findings

| Observation | Result |
| --- | --- |
| Native package inventory | 284 installed packages; Git absent; identical package-output hash in all four collectors |
| Vendor comparison | All package versions match the 284-entry vendor manifest after explicitly mapping optional `:amd64` suffixes to the separate native Architecture field; no collisions or architecture mismatch |
| APT | `2.8.3`, native architecture amd64, no foreign architectures |
| Active sources | HTTP `archive.ubuntu.com/ubuntu` for noble/noble-updates/noble-backports; HTTP `security.ubuntu.com/ubuntu` for noble-security |
| Components | main, universe, restricted, multiverse |
| Source trust | Both stanzas use `/usr/share/keyrings/ubuntu-archive-keyring.gpg`; 3,607 bytes, root-owned, SHA-256 `80a36b0a6de2f69f49d2df75ef473ccde121e9e190b9ea01d20a4f63778d5c31` |
| Source bytes | `ubuntu.sources` SHA-256 `e93b42f6049cd24174273060f4a33416ad165bf3a3b283626c4e2b93b37700d3`; legacy sources.list contains comments only |
| APT configuration | Bounded native dump captured, SHA-256 `9da36b035757838f4e086f359e394fef2a1956b2bb80cf796754cade1865855e`; no collector-detected credential-bearing source/proxy hold |
| Caches | Root inventory contains only empty lists/archive lock files, no package/index payloads; `apt-cache policy git` returned exit 0 with empty output |
| Tools | apt-get, apt-cache, apt-config, dpkg-query, gpgv, sudo, Python 3, ip, mount and aa-status present; Python HTTP/socket modules importable; loopback up |
| Native policy | AppArmor enabled; LSM list lockdown,capability,landlock,yama,apparmor; current observer unconfined |
| Root aa-status | JSON version 2, 112 loaded profiles: 18 enforce, 4 complain, 90 unconfined; no process groups reported at that sample |
| Remaining normal-user gaps | Cache-file access and aa-status permission gap remain explicit; root observation supplies the corresponding privileged inventory |

All four per-collector package/status/history before/after records match.
Original and corrected root observations also have identical source, keyring,
cache, state, policy-file and policy inventories. Root v2 reports no collector
holds; that is a bounded observation result, not automatic package-work clearance.
No Git candidate version or dependency closure was resolved. No trust signature
for future repository requests has yet been verified. Keyring byte hashes bind
the observed trust files; they are not a new key-fingerprint trust decision.

## Graceful cleanup

After both corrected commands were terminal, the updated cleanup gate bound
original and v2 terminal receipts. Fresh idle checks observed cloud-init success,
no held native package locks and no unexpected package workers. The native
persistent unattended-upgrades shutdown participant was bound dynamically to
unit/PID 614/start 12544, exact root-owned package script/hash and arguments,
two matching samples, no children and `InstallOnShutdown=false`. Its executable
symlink remained inaccessible to the normal UID and that evidence limit was
retained; the reviewed narrow helper predicate did not broadly exempt processes
by name.

Exactly one `system_powerdown` request was acknowledged; no forced quit, kill,
restart, service change or package action was used. Original launch session
50781 and shutdown observer session 91532 both completed exit 0. Actual host
checks confirmed QEMU PID 543047, supervisor PID 543036 and observer PID 546655
absent. The durable QEMU terminal receipt records exit 0.

The prior firstboot global claim was verified closed and renamed intact from
`vm-active` to `vm-active-closed-firstboot` before this launch. Historical
[firstboot](2026-10-31-git-ubuntu2404-firstboot.md) references to that old
`vm-active/terminal.json` now resolve through `claim-archive.json` to
`vm-active-closed-firstboot/terminal.json`, with original SHA-256
`ef3974a5d94f7905f7d53b1bcdec48a927c59c573b25a76fb0ea203bbcda8e7e`.
The current `vm-active/terminal.json` belongs to the closed baseline guest.
Neither claim nor its receipts were deleted.

## Evidence bindings and remaining work

Evidence root: `.local/state/atlas/git-native-policy-20261031/ubuntu2404-baseline-v1/`.
The private `baseline-final-checkpoint.json` binds 60 source, gate, observation,
exit and terminal artifacts, SHA-256
`7debf8d6e91b8932d8c8f22cf2bd4c55c178bbc796b5c5e3d8c9e8bbdbb659ab`.

| Evidence | SHA-256 |
| --- | --- |
| `normal-inventory-v2.json` | `3f21dd71b15fe75f8553fab0913ed1063b5daee9ac570b57ab2a47d01c89b088` |
| `root-inventory-v2.json` | `3cb5296f283938fb3d25c1a67c84aab5112fa8968c29941fad86ec99bb4a1b98` |
| `result-comparison.json` | `ff6fd4f086b704fc81e83e9cad08c098660ef98f4fc09174735fe9e4f8c346a4` |
| `boot/terminal.json` | `76acc4cf75d6aa4425714c1b4ac8867f309bdd859f1ce3583bb6465a3f5d1587` |
| `host-terminal.json` | `613c7bb8bb82065ff4dfd077967ec6079e76fc20de5945c673fad1c3bf308a70` |

The original adapter/collector/control hashes remain `cd48204f…`, `a0c97338…`
and `5b8cfd35…`; the v2 adapter/collector/pins are `dd441613…`, `a9fc1aee…`
and `a7c0d445…`. Full hashes and paths are bound in the checkpoint, with original
receipts and test evidence preserved under `host-draft/`.

Recommendation: accept the bounded prerequisite inventory and clean shutdown,
then review native request capture and authenticated offline transport as a
separate concrete stage. Full Git install/lifecycle/policy validation, clean
independent root/nonroot branches and cross-distro qualification remain pending.
No production/full-suite rerun or media reacquisition was needed for this stage;
private parser/stub tests and the explicitly authorized isolated guest observation
were the actual validation scope.
