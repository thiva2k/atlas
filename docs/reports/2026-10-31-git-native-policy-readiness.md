# Git native-policy host readiness

Date: 2026-10-31. Read-only host observation at approximately 11:30–11:31 UTC.
The sole runtime operator performed this assessment against the accepted
[native-policy plan](2026-10-31-git-native-policy-validation-plan.md), SHA-256
`159ddf0273df994a767dcf63fb377cdcd2840d65b4e713efe116de01062fe2a2`.

**Recommendation: proceed to media selection and isolated harness review.
Do not infer execution readiness or promote Git tuples.** Actual host KVM
metadata is promising, but a bootable, trusted target image and working guest
execution remain unproved. The conservative memory floor proposed below was
not met by this snapshot. No VM, container, service, package operation or test
was started or stopped during this assessment.

## Current qualification state

Targeted local Podman inspection of only the 19 exact CIDs recorded in the
[headless closeout](2026-10-31-git-headless-qualification-closeout.md) succeeded
as UID/EUID 1000. All 19 images match their saved IDs; every container remains
`exited`, `Running=false`, PID 0. The shared `.controller-active` path is absent.
Thus none of these recorded containers has a live in-container worker. This
does not inventory unrelated containers or prove the absence of arbitrary host
controllers. Historical controller failures and exit receipts remain unchanged.

Inspection explicitly selected local mode, the existing operator HOME and
rootless runtime directory. It did not connect to a Podman service, inspect
other containers, execute container commands or start a runtime workload.

## Actual host metadata

The host observations used narrowly approved unsandboxed read-only commands,
still as the ordinary operator. The earlier sandbox view lacked `/dev/kvm`;
the actual host does not. No elevated UID, `sudo`, device open/ioctl, hardware
validator, module operation, group change or libvirt connection was used.

| Observation | Result and limit |
| --- | --- |
| CPU | Intel Core i7-10510U; 4 physical cores, 8 logical CPUs; affinity and online CPUs 0–7. VMX and EPT flags present. |
| Kernel | `7.2.11-200.fc44.x86_64`, x86_64. |
| KVM | `kvm` and `kvm_intel` loaded. `/dev/kvm` is character device 10:232, UID 0/GID 36, mode 0666. Current-user read/write access predicates return true. This does not prove device-open, ioctl, host-policy or VM-launch success. |
| Memory | MemTotal 15.35 GiB; MemAvailable 7.00 GiB. Swap total 8.00 GiB, nearly all free; swap is not counted as guest capacity. |
| Cgroups | Current execution cgroup and inspected ancestors have no finite memory or CPU quota; effective CPU set at applicable ancestors is 0–7. Missing per-level controller files are recorded, not treated as numeric limits. |
| Disk | Workspace filesystem reports 113.06 GiB available. `/var/lib/libvirt/images` reports the same capacity; it is not counted as additional storage. `/tmp` reports about 7.59 GiB and is excluded from VM-disk budgeting. |
| Competing QEMU processes | No process with a `qemu*` or `kvm*` comm name was observed. Only PID, UID and comm were inspected; no argv, environment or credentials were read. Renamed processes are outside this narrow inventory. |

Resource readings are point-in-time observations, not reservations. Desktop and
other ordinary host work remain active. The operator's lack of membership in
the KVM device group does not negate the observed mode/access result; no
permission change is proposed.

## Installed tools and firmware

Read-only RPM file-owner/header queries identify the following installed
packages. All report Fedora Project as vendor and packager. This is installed
database provenance, not a new signature check, binary integrity verification
or execution test.

| Observed component | Installed owner/version |
| --- | --- |
| QEMU x86_64 and `qemu-kvm` symlink | `qemu-system-x86-core-10.2.2-1.fc44.x86_64` |
| qemu-img | `qemu-img-10.2.2-1.fc44.x86_64` |
| virt-install | `virt-install-5.1.0-4.fc44.noarch` |
| virsh | `libvirt-client-12.0.0-5.fc44.x86_64` |
| virt-host-validate | `libvirt-daemon-common-12.0.0-5.fc44.x86_64` |
| xorriso | `xorriso-1.5.8-2.fc44.x86_64` |
| OVMF | `edk2-ovmf-20260812-8.fc44.noarch` |
| SeaBIOS | `seabios-bin-1.17.0-10.fc44.noarch` |

Firmware metadata includes ordinary and Secure Boot OVMF code/variable files,
4 MiB variants and QEMU firmware descriptors. Their presence does not select a
firmware configuration or prove the guest's boot/security defaults. Existing
firmware variable templates must never become writable shared guest state.
`/usr/bin/cloud-localds` and `/usr/bin/genisoimage` are absent; no installation
is proposed by this observation. None of the virtualization tools was executed.

## Available media and access gaps

The bounded metadata walk of repository `.local/state` found no common VM-disk
or installer-image filename candidates. It traversed 3,646 directories, without
following directory symlinks, to a maximum depth of 12 and a 20,000-directory
ceiling; the ceiling was not reached. This is not a whole-machine media search
and does not rule out extensionless or differently located images.

The conventional user libvirt image directory is absent. Metadata for the
system libvirt image directory is readable, but listing it returns permission
denied. Its contents are unknown; no privileged listing, ownership adoption,
disk-content read, mount or libvirt activation was attempted. This access gap
does not block selecting new independently verified official media later.

Saved Atlas `targets.tsv`, `image-pin` paths and prior runtime inventory describe
OCI userspace images for the headless checks. Those records are not bootable VM
media provenance. No usable booted-target image, checksum/signature-verification
record or trusted baseline disk was established by this assessment. The OVMF
UEFI shell ISO is firmware tooling, not an OS acceptance target.

## Proposed conservative bounds for later harness review

These are planning limits, **not launch or download authorization**. Exact
official-media requirements must fit them or trigger a reviewed resource change.

- Run one guest at a time, with 2 vCPUs and an initial 2 GiB RAM ceiling for a
  suitable headless image. Require at least 8 GiB MemAvailable before launch:
  2 GiB guest RAM, 1 GiB host-side overhead allowance, 4 GiB host reserve and
  1 GiB margin. This snapshot's 7.00 GiB does not meet that conservative floor.
  An installer requiring more RAM needs a separately recalculated floor.
- Allow at most 32 GiB virtual capacity per disposable root/nonroot branch and
  64 GiB combined allocated branch storage. Budget at most 8 GiB for shared
  bases/media and 4 GiB retained evidence, for a 76 GiB total incremental cap.
  Include backing files, overlays, snapshots and firmware state in those caps;
  sparse-file logical sizes are not a reservation or proof of bounded growth.
- Preserve at least 32 GiB free workspace space, giving a fresh-start floor of
  108 GiB available for the full 76 GiB budget. The observed 113.06 GiB passes
  this arithmetic with a modest margin; recheck before allocation and every
  package stage. Reuse the budget sequentially across targets only after
  reviewed evidence retention and cleanup of explicitly owned artifacts.
- Recheck available memory, storage and competing workloads at execution gates.
  A failed floor prevents new work; it must not trigger killing an active
  package transaction, VM or unrelated process. No workload is authorized now.

The next concrete work is selection of exact official media with trusted
verification records, then review of a source-bound harness covering the four
targets' normal boot/kernel/policy and root/nonroot journeys. The accepted
plan's private accounts/disks, copied source, no host credential/session mounts,
no shared folders or device passthrough, and isolated outbound package access
remain mandatory. Default policy and final labels must be observed inside each
target; host KVM readiness supplies none of that acceptance evidence.

## Evidence and method

Compact local evidence is retained under
`.local/state/atlas/git-native-policy-20261031/`. The `evidence-index.json`
binds collector scripts, JSON observations and the accepted source reports.
Raw host paths, CIDs and process metadata remain in that ignored evidence area.

| Receipt | SHA-256 |
| --- | --- |
| `container-inspect.json` | `da32c173084963a9cd4276ea492312a037ca950c1a24d69792d49c73e54e2d6c` |
| `host-metadata.json` | `e964a2e42727466f280257b3b30a3a790c52894f9255cf93ec0663631517701b` |
| `package-metadata.json` | `bb41c0664430b8eaf0b9959e240ec31bba902547b86cce2bc85817b4655c7002` |

The Context7 workflow supplied current
[Podman inspect documentation](https://docs.podman.io/en/latest/markdown/podman-container-inspect.1.html)
and RPM's primary [query-format documentation](https://github.com/rpm-software-management/rpm/blob/master/docs/man/rpm-queryformat.7.scd)
and [tag definitions](https://github.com/rpm-software-management/rpm/blob/master/docs/manual/tags.md).
These informed read-only CLI selection; the observations above come from the
saved host receipts. No production source, trackers, credentials, guest disks,
host configuration or security defaults were changed. No tests, media download,
commit or push occurred.
