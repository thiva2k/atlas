# Git native-policy booted harness design

Date: 2026-10-31. Design and official-document research only. No media or
package was downloaded to the workspace, no virtualization binary was executed,
and no host probe, guest launch or production change was performed by this
author. Readiness observations below belong to the separate sole operator's
[report](2026-10-31-git-native-policy-readiness.md). This document is a reviewable
design, not a successful run or tuple-promotion decision.

## Recommendation and immediate boundary

Implement a small offline QEMU controller first: one 2-vCPU/2-GiB headless guest,
no virtual NIC, a verified immutable base, a dedicated qcow2 overlay, private
QMP/serial UNIX sockets and copied read-only source/NoCloud media. Boot the
target's own kernel and enter through its serial getty and PAM login. Complete
identity, absent-Git and native-policy baseline collection before attempting any
package transaction. Root and nonroot native installs use independent clean
branches. Preserve verified base media for later sequential module work.

Package acquisition is a second, separately reviewed preparation gate. An
offline guest can consume authenticated repository metadata and complete native
package caches delivered on read-only media, but a working cache-hydration
procedure has not yet been demonstrated for these exact releases. Do not claim
the install phase is executable merely because the boot phase is implementable.
This uncertainty does not block building and reviewing the offline controller
and normal-login observer now. No production engine or module change is needed.

The [native-policy plan](2026-10-31-git-native-policy-validation-plan.md) defines
acceptance. The [headless closeout](2026-10-31-git-headless-qualification-closeout.md)
already supplies the broad behavioral matrix. This harness adds the normal
kernel, login, package-policy and file-label evidence; it does not repeat all
synthetic marker permutations. AGENTS.md, architecture, conventions,
module-authoring, CONTRIBUTING and RFC-0039/RFC-0001 remain normative.

## Official media candidates and trust

These are current published metadata observations, not downloaded-file
verification. Re-fetch exact metadata, verify it, pin the final artifact and
record the receipt before QEMU reads any image. A filename or webpage hash is
not a completed cryptographic verification.

| Target | Candidate and observed publication | Suitability and remaining gate |
| --- | --- | --- |
| Fedora 44 | [Fedora Cloud Base 44 QEMU qcow2](https://fedoraproject.org/cloud/download/), release 44-1.7, 556.7 MiB, published 2026-04-28. The page gives SHA-256 `28680fe5b371a5a82ebf43a31926e086a168e59949d03969c5093e7071f90b7f`. | Mutable cloud candidate, not CoreOS/Atomic/UKI. The exact image basename was not exposed in the fetched page and directory retrieval failed; do not invent it. Resolve the matching entry from the signed CHECKSUM. Git absence and installed policy inventory remain boot-time gates. |
| Debian 13 | [Debian Cloud Image Finder](https://cloud-image-finder.debian.net/i/debian-13-genericcloud-amd64-20261001-2618) identifies official `debian-13-genericcloud-amd64-20261001-2618.qcow2`, build `20261001-2618`, 322-package inventory, AppArmor 4.1.0-1 and cloud kernel 6.12.111-1. No `git` package appears in that inventory. | Official genericcloud is a reduced-driver variant of generic. It boots a real target kernel; the observed profile set and image flavor must remain explicit. Git absence must also be verified live. Direct official checksum retrieval was unavailable through the research tool. |
| Ubuntu 24.04 | [Minimal release 20261027](https://cloud-images.ubuntu.com/minimal/releases/noble/release-20261027/), `ubuntu-24.04-minimal-cloudimg-amd64.img`, 248M listing size, QCow2 UEFI/GPT image. | [Published manifest](https://cloud-images.ubuntu.com/minimal/releases/noble/release/ubuntu-24.04-minimal-cloudimg-amd64.manifest) has AppArmor 4.0.1really4.0.1-0ubuntu0.24.04.9 and no Git. Bind the date-specific manifest before use; loaded policy remains unobserved. |
| Ubuntu 26.04 | [Minimal release 20261024](https://cloud-images.ubuntu.com/minimal/releases/resolute/release-20261024/), `ubuntu-26.04-minimal-cloudimg-amd64.img`, 401M listing size, QCow2 UEFI/GPT image. | [Published manifest](https://cloud-images.ubuntu.com/minimal/releases/resolute/release/ubuntu-26.04-minimal-cloudimg-amd64.manifest) has AppArmor 5.0.2-0ubuntu1~26.04.1 and no Git. Choose ordinary amd64, not amd64v3. Date-specific checksum/manifest fetch returned a cache miss; rebind before use. |

Exact proposed Ubuntu artifact URLs are:

```
https://cloud-images.ubuntu.com/minimal/releases/noble/release-20261027/ubuntu-24.04-minimal-cloudimg-amd64.img
https://cloud-images.ubuntu.com/minimal/releases/resolute/release-20261024/ubuntu-26.04-minimal-cloudimg-amd64.img
```

The [date-specific Noble SHA256SUMS](https://cloud-images.ubuntu.com/minimal/releases/noble/release-20261027/SHA256SUMS)
gives image `3839f148c5a3b4a736e7dbb0af75594743fa5ebee2a202424ba1a32e5d3b5d2c`
and manifest `02308c6c8a3bbabb48e9ae1e1d75ef36f217d69f6ad71a8dd4b51b51b0d337e6`.
The [Resolute release-alias SHA256SUMS](https://cloud-images.ubuntu.com/minimal/releases/resolute/release/SHA256SUMS)
gives image `6c083e6bea1573aab619c1dfa8d17bb7e3a8618fbd6cb57fa39d517b20062aa4`
and manifest `730e030e947f4a87462532fd845e4aaca9e6a7aae51b6e08d702dc60f0e95bfc`.
Its alias advertised 20261024 during research; require agreement with the pinned
directory and authenticated manifest at acquisition. Never silently follow a
new `release`/`latest` build when an expected digest differs.

Ubuntu's ordinary server-cloud images are unsuitable for the absent-Git role:
the [24.04 build 20261017 manifest](https://cloud-images.ubuntu.com/releases/noble/release-20261017/ubuntu-24.04-server-cloudimg-amd64.manifest)
contains Git 2.43.0, and the [26.04 build 20261016 manifest](https://cloud-images.ubuntu.com/releases/resolute/release-20261016/ubuntu-26.04-server-cloudimg-amd64.manifest)
contains Git 2.53.0. They could supply reuse evidence only. Do not uninstall Git
to manufacture a clean installation. Minimal image results establish the
observed minimal image's policy surface; they do not establish every desktop
profile, session, firmware or credential-helper behavior.

Fedora's exact official checksum URL is
`https://dl.fedoraproject.org/pub/fedora/linux/releases/44/Cloud/x86_64/images/Fedora-Cloud-44-1.7-x86_64-CHECKSUM`.
It was linked by the download page but its content fetch failed. Verify the
clear-signed checksum using a private keyring from Fedora's published key bundle;
pin the full Fedora 44 fingerprint
`36F612DCF27F7D1A48A835E4DBFCF71C6D9F90A6` from the
[official security page](https://fedoraproject.org/security/). Then select exactly
one expected x86_64 Base qcow2 entry and compare the downloaded bytes. Check both
signature status and checksum status independently; a pipeline that ignores a
failed signature or ignores every missing file must never pass.

For Ubuntu, fetch `SHA256SUMS` and `SHA256SUMS.gpg` from the pinned image directory.
The [Ubuntu security FAQ](https://wiki.ubuntu.com/SecurityTeam/FAQ) identifies cloud
image signing fingerprint `D2EB44626FDDC30B513D5BB71A5D6C4C7DB87C81`.
Use this cloud-image identity, not an assumed CD-image key. Verify with a private
keyring and retain status, signer/subkey binding, checksum bytes and their own
hashes. [Canonical's artifact reference](https://ubuntu.com/docs/public-images/public-images-reference/artifacts/)
documents the cloud-image keyring and detached checksum signature workflow.

Debian's finder links the exact artifact at
`https://cloud.debian.org/cdimage/cloud/trixie/20261001-2618/debian-13-genericcloud-amd64-20261001-2618.qcow2`.
It publishes the QCOW2 SHA-512 digest in base64 form:
`9G8GcablvexSkauJcrri8Q5UCML2SnQHjxHvwvBqQ2qdAxPtUOBHJULuq/eA6ffHkqwKMUxsIFB/zZ/YG0aMPQ`.
Treat that as discovery metadata until checked against official directory
`SHA512SUMS` and actual downloaded bytes. Do not confuse the separate RAW digest
with the qcow2 digest. The [Debian Cloud Team directory explanation](https://cloudfront.debian.net/cdimage/cloud/)
explicitly recommends TLS retrieval of current cloud images/checksums from
`cloud.debian.org` or `cdimage.debian.org`; it distinguishes legacy signed
OpenStack images and says signatures for current images are not provided.
Record the authentic HTTPS source, redirects, strong checksum and this weaker
publisher-authentication boundary honestly. Do not invent a missing `.sign`
file or impose a new mandatory OpenPGP gate that upstream does not offer.
If review needs independent signatures, the separately signed installer route
exists, but its installation recipe and resources require a distinct review.

## Offline VM controller and normal login

1. Use a mode-0700 owned workspace subtree with explicit run UUID and artifact
   manifest. Never reuse an unrelated socket, pidfile, firmware-vars file or
   disk. Host environment is an explicit minimal allowlist with private
   HOME/XDG/tmp paths; omit agents, desktop/session buses, proxy credentials,
   cloud credentials and inherited application configuration.
2. Use installed `qemu-system-x86_64`, `qemu-img` and `xorriso`; readiness identifies
   QEMU 10.2.2, xorriso 1.5.8, SeaBIOS and OVMF. `cloud-localds` and `genisoimage`
   are absent, but xorriso's ISO compatibility mode avoids that dependency.
   No libvirt daemon, bridge, host package installation or system service is
   required. Host/guest Python3 stdlib availability is a preflight prerequisite
   for the proposed controllers, not an automatic-install permission.
3. Inspect image metadata with explicit expected format before use. Reject
   unexpected external backing/data files, encryption, huge virtual size and
   path escapes. Verified vendor base is read-only. Every writable role has a
   named qcow2 overlay with explicit qcow2 backing format and validated backing
   chain, not `-snapshot` hidden temporary storage. Never commit an overlay
   into the base. Record virtual and allocated sizes separately.
4. Use KVM, 2 vCPUs, 2048 MiB RAM, a pinned supported machine type, `-nodefaults`,
   `-no-user-config`, `-display none`, `-monitor none` and **`-nic none`**.
   Add only the owned virtio root disk, read-only seed/source CD device, serial
   console and private QMP socket. No shared filesystem, USB/device passthrough,
   audio, clipboard, guest agent, host forwarding, TFTP or SMB. `/dev/kvm` is
   the host accelerator resource, not a device exposed as guest storage.
5. Select firmware per image requirements. Ubuntu minimal advertises UEFI/GPT;
   use read-only OVMF code with a separately copied writable vars file per role.
   Record Secure Boot state rather than imply it is enabled. Enabling Secure
   Boot needs a supported enrolled-key template and verification; do not add
   `selinux=0`, `enforcing=0`, `apparmor=0`, alternate LSM flags or policy overrides.
   A basic non-Secure-Boot native-policy result is explicitly limited to that
   boot configuration and does not qualify Secure Boot/lockdown behavior.
6. NoCloud ISO label `cidata` carries allowlisted `user-data`/`meta-data` plus
   explicitly selected network configuration; the separate source payload is
   copied from the frozen 22 production/candidate files and reviewed workers,
   without `.git`, workspace state, credentials or arbitrary symlinks. Set a
   unique instance ID. Provision only a synthetic local `atlasqual` account with
   its normal `/home/atlasqual`, Bash and the distro's normal admin group.
   Set a synthetic console password hash privately, keep SSH password login
   disabled, import no keys, and perform no package update/upgrade/install.
   Omit custom SELinux user mappings and custom sudo rules when native group
   policy suffices. If ordinary admin group access is absent, report the setup
   gap and review the smallest guest-local provisioning change.
7. Cloud-init may create the account and bounded provisioning files; it must
   never run acceptance through `runcmd`, a boot service, `su` or an autologin
   replacement. Wait for first-boot work to complete, then authenticate on the
   serial getty. Preserve guest PAM/systemd login behavior and record login
   session, audit login UID, real/effective UID, parent chain and LSM attributes.
   For the root role enter `sudo -i` from this normal account and record that
   transition; do not unlock a vendor-locked root account merely to get root.
   Root's real HOME is `/root`; nonroot remains `/home/atlasqual`.
8. Copy source into root-owned `/opt/atlas-policy/bundle/{production,candidate}`
   through explicit guest provisioning, create normal guest files instead of
   importing host xattrs/owners, and verify copied hashes. Capture resulting
   labels before worker execution; never relabel after a failure to force a
   pass. Do not execute acceptance directly off an ISO filesystem with unusual
   execution labeling. Guest XDG config/state/runtime remain private to the
   disposable login account; no host desktop environment enters the guest.

The controller speaks QMP through a mode-0600 UNIX socket in the private run
directory, negotiates capabilities and uses query/status operations plus orderly
shutdown after a terminal guest result. Serial has a different private UNIX
socket. A bounded stdlib socket reader can authenticate and deliver fixed,
reviewed commands, then parse run-ID/sequence/exit-code framed results; do not
parse shell prompts as success or execute guest output on the host. Store raw
output separately from parsed receipts. Evidence transfer uses bounded encoded
data over serial, decoded only as data with byte count and SHA-256 validation;
no host-mounted guest filesystem or shared directory is needed.

Bind guest `/etc/atlas-native-policy.json` schema1 to run_id, exact target, role,
effective UID, login account/UID, real HOME, measured machine_id, QEMU DMI
product_uuid, image_sha256 and source_manifest_sha256. Bind action receipts to
that identity and fresh package/policy baseline hashes. The worker's root-owned
per-action approval file names the exact action/scenario and approved package
set. Controller stages are provisioning, inspect/baseline, reviewed cache
preparation, nativeinstall, postlife, evidence, clean shutdown and independent
review. Unexpected state fails before the next mutation.

## Network and native-cache gate

Default user/slirp networking is **not acceptable** here. QEMU's
[network documentation](https://www.qemu.org/docs/master/system/devices/net.html)
shows the host at 10.0.2.2. The
[invocation reference](https://www.qemu.org/docs/master/system/invocation.html)
states that `restrict=on` blocks both host access and outward routing, while
explicit forwarding remains an exception. Leaving out `hostfwd` prevents neither
guest-to-host connections nor LAN access. IPv6 is a separate exposure unless
disabled or controlled. The selected design has no NIC, so none of these routes
exists. It requires no host firewall or routing changes.

Only the reviewed host acquisition helper may make outbound requests, for
approved official media, signed native index metadata and exact resolver-selected
package URLs. It receives no guest arbitrary-command capability: accept a bounded
data manifest, parse URLs, require approved HTTPS origins/paths, reject userinfo,
nonpublic/loopback/link-local/private/multicast addresses and host addresses,
revalidate every redirect and DNS result, and avoid proxy/environment credentials.
Pin the approved resolved address for each request to avoid DNS rebinding.
No arbitrary CONNECT proxy or listening host port is introduced. Record final
URLs, lengths, digests and authenticity chain. This is proposed helper behavior,
not a claim that an existing downloader already enforces it.

Cache preparation must use the actual booted baseline's package database,
repository definitions, architecture, package-manager version and default
recommendations. Container transaction lists are useful comparisons but cannot
be copied as the new resolver truth. Deliver files on a new read-only ISO and
place them in native cache locations through bounded guest setup. Retain original
repositories, keys, TLS/signature settings, recommendations and package-manager
argv. No `trusted=yes`, local re-signed repository, direct `dpkg -i`/`rpm -i`,
package-manager shim or unsigned install is acceptance evidence.

For APT, `--print-uris` can enumerate index/package requests without fetching;
it does **not** authenticate copied indexes. Use original InRelease or detached
Release signatures and target keyrings, enforce Release validity times, verify
index and package strong hashes, preserve exact native cache filenames and
re-run the target resolver against that authenticated cache. A native update
using a reviewed offline acquisition method must produce its usual trust state;
manually putting arbitrary files into `/var/lib/apt/lists` is insufficient.
The final unchanged `apt-get install -y git` must consume already cached
archives with its normal checks. See the primary
[APT implementation](https://github.com/debian/apt/blob/main/apt-private/private-update.cc)
and [install request handling](https://github.com/debian/apt/blob/main/apt-private/private-install.cc).

For DNF5, cache entries include repository identity, native metadata/cache state,
packages and freshness timestamps. Preserve target defaults and trusted package
signatures; do not assume Fedora enables repository-metadata signatures if its
default repository does not. Primary [DNF5 caching documentation](https://github.com/rpm-software-management/dnf5/blob/main/doc/misc/caching.7.rst)
describes package retention and cache-only operation. `--cacheonly` would change
Atlas's actual command, and allowing expired metadata would change the evidence
scope: neither is silently added. Demonstrate normal `dnf install -y git` can
resolve and use the prepared fresh cache under native trust before accepting
this route. Package deletion after a successful transaction is a native cache
behavior, not justification for reusing a dirty installed branch.

**Open implementation gate:** exact APT authenticated offline update and DNF5
fresh-cache hydration are not yet specified as tested commands. Prototype these
only in an owned preparation branch; retain failed setup receipts. If the cache
cannot support the unchanged native install, stop that phase and review a
strict external namespace/egress transport. Do not fall back to unrestricted
slirp, weaken trust, or present file-policy-only evidence as package acceptance.

## Resource, baseline and terminality bounds

The following replaces the earlier provisional 8-GiB floor with a reasoned
smaller proposal for independent review, not a measured performance result.

- One guest at a time, 2 vCPUs and 2 GiB guest RAM. Require fresh MemAvailable
  of at least **6.5 GiB**: 2 guest + 1 QEMU/controller/I/O allowance + 3 host
  reserve + 0.5 margin. Check pressure/swap activity and competing workload at
  launch and stage boundaries; persistent pressure or insufficient memory means
  defer the next stage. Do not close user apps, change swap or balloon a live
  package transaction to squeeze into the budget. The point-in-time 7-GiB
  reading makes this proposal plausible, not reserved or proven.
- Initial role root disk virtual capacity **16 GiB**, reject oversized vendor
  bases before launch and grow only an owned overlay where necessary. Budget
  8 GiB cumulative retained vendor media, 12 GiB cumulative prepared clean
  baseline allocations, two 16-GiB role overlays, 4 GiB total staging/ISOs and
  2 GiB evidence: **58 GiB incremental allocation cap**. Preserve **32 GiB host
  free space**: a fresh-start worst-case floor is 90 GiB. This fits the reported
  113 GiB without relying on sparse-file optimism. Metadata overhead counts
  inside budgets; stop new work before a budget is exhausted. Do not treat a
  filesystem-full crash as a useful fault fixture.
- Media <=1.5 GiB each; aggregate media above includes any retained fallback.
  Cache metadata/packages <=1.5 GiB per target initially; source/seed <=128 MiB;
  one evidence bundle <=128 MiB, serial log <=256 MiB per role. First dry resolver
  records exact download/install byte bounds; a larger genuine dependency set
  requires a reviewed budget change before download or transaction. Never
  truncate required evidence and then call the run complete.
- Keep pristine verified vendor media immutable. After account/source setup and
  a clean shutdown with Git still absent, preserve a hashed clean baseline;
  preparation snapshots have separate names. Root and nonroot overlays fork
  from the same absent-Git baseline and never from each other's installed state.
  Do not clone a running disk. Branch IDs/UUIDs are distinct even where the
  inherited machine-id matches; record both instead of pretending it is unique.
  Future modules may reuse verified media and independently qualified clean
  provisioning; no other module executes during this Git phase.
- Poll bounded operations without blocking user communication. A startup or
  collection deadline marks a stage stalled; it does not kill an active package
  transaction. Record PID plus start time, QMP endpoint, UUID, overlay chain and
  guest stage before launch. QMP identity/status, terminal guest receipts and
  controller exit are separate facts. Unexpected controller loss leaves a
  resumable handle, not an automatic cleanup trap that kills QEMU.
- Shutdown through the guest after all native package work is terminal, verify
  QMP/host process termination and final disk/evidence hashes, then close the
  run. Delete only manifest-owned completed role overlays after independent
  evidence acceptance; keep failed artifacts and immutable bases within budget.
  Stop and review any desktop crash notification without disabling reporting.

## Native-policy observations and test delta

At first normal login and after every relevant phase, retain exact OS release,
kernel/cmdline, active LSM list, enforcement, policy package versions, loaded
profiles/modes, repository/key configuration, package inventory and native
history, account HOME/parents, execution-path labels/attributes and available
audit/journal coverage. Inventory the normal-login Bash, Git, sudo, native
package manager and package-script lineage. Missing process observations are
explicit gaps; a short process disappearing before a sample is not proof it
was unconfined. Do not introduce tracing wrappers and then call their process
attachment the ordinary path.

Fedora requires actual and policy-expected contexts for the home, `.gitconfig`,
XDG-only global, explicit/symlink target, managed fragment, marker, logs, native
temporary files and same-directory staging/publication paths. Capture labels
before and after install, identity publication, update, recovery and removal,
alongside bytes/mode/ownership. Check retained custom contexts separately from
pathname-default expectations. Do not automatically run restorecon/chcon,
change SELinux mappings, generate allow rules or force enforcing/permissive
settings as a fixture repair.

Debian/Ubuntu require the actually loaded AppArmor profile inventory and task
attributes across the normal parent and exec paths, including inherited and
helper profiles. A default unconfined Git path can be reported if established;
it does not waive package/helper policy or prove desktop-session coverage.
SELinux per-file checks are N/A only after proving that the target's observed
active policy makes them inapplicable. Absence of denial messages alone never
proves policy applicability, healthy labels or successful logging.

Both clean branches perform never-installed reads, actual native acquisition,
health/status/doctor and repeat install. The nonroot branch adds synthetic user
identity/preferences, repeated update, local `git init`, no-op backup/restore,
remove twice, XDG/symlink/explicit-path and reviewed external-executable cases.
Add held-lock refusal/retry, owned missing-fragment failure/update repair and
one reviewed ordinary publication failure/pending recovery. Label any fault shim
that changes executable attachment as fault-only evidence. Preserve package and
history state wherever no transaction is intended. No remote Git, live secret,
daemon, signing, crash signal or power-loss test is needed.

## Review and next concrete work

Read-only dependencies already established: KVM access metadata, installed QEMU,
xorriso and firmware; no host installation is presently justified. Still needed:
verified media receipts, Fedora exact filename/absent-Git inventory, offline
boot and ordinary-login smoke result, actual policy/tool inventory, bounded
cache hydration and transaction resolver evidence, implementation tests/review,
then sequential acceptance runs and independent result review.

Develop and test controller parsing/identity/cleanup guards with synthetic local
receipts before a guest launch. Review the concrete command arrays, source
allowlist, seed, firmware selection and download manifest. The earliest useful
runtime milestone is one offline Ubuntu 24.04 Minimal inventory/login boot with
the exact artifact below verified; a cache gate may remain open without invalidating that
bounded observation. No tuple is promoted by this design or by merely booting.

Documentation was queried through Context7 first for QEMU, cloud-init, DNF5 and
APT. Primary references also include QEMU's
[QMP/block operation examples](https://www.qemu.org/docs/master/interop/live-block-operations.html),
[image tools](https://www.qemu.org/docs/master/tools/qemu-img.html), and cloud-init's
[NoCloud datasource](https://cloudinit.readthedocs.io/en/latest/reference/datasources/nocloud.html)
and [user/password settings](https://cloudinit.readthedocs.io/en/latest/reference/modules.html).
These describe interfaces; actual installed-version capability checks remain
part of the future controller preflight.

## Concrete first-boot review target

Select **Ubuntu 24.04 Minimal release 20261027 amd64**, using the exact image,
SHA256SUMS and SHA256SUMS.gpg URLs above and the pinned cloud-signing fingerprint.
Only fixed reviewed artifact/key endpoints are needed for this first acquisition;
the generic request-manifest downloader in the cache section is deferred.
Acquire and authenticate before preparation. The date-specific signed manifest
must match the observed hash and confirm Git absence. No package preparation,
nativeinstall approval or profile customization belongs to this milestone.

Saved operator metadata lists `/usr/share/edk2/ovmf/OVMF_CODE.fd` and
`/usr/share/edk2/ovmf/OVMF_VARS.fd`. Read the installed raw/non-Secure-Boot firmware
descriptor before use to confirm this pairing, bind both files' hashes and copy
them into the owned run. Code is read-only; only the private vars copy is writable.
The first boot uses ordinary OVMF without Secure Boot and makes no Secure Boot
claim. Keep the vendor kernel/LSM defaults. Failure to boot is a setup finding,
not permission to disable native policy.

Reviewed argv template, with only validated owned absolute paths and a canonical
UUID substituted by the controller through a list, never shell evaluation:

```text
/usr/bin/qemu-system-x86_64
  -name AtlasGitPolicy-UUID
  -machine pc-q35-10.2,accel=kvm -cpu host -smp 2 -m 2048
  -nodefaults -no-user-config -display none -monitor none -nic none
  -uuid UUID -smbios type=1,product=AtlasGitPolicy-UUID
  -drive if=pflash,unit=0,format=raw,readonly=on,file=OWNED_OVMF_CODE
  -drive if=pflash,unit=1,format=raw,file=OWNED_OVMF_VARS
  -drive if=none,id=osdisk,format=qcow2,file=OWNED_OVERLAY
  -device virtio-blk-pci,drive=osdisk
  -device virtio-scsi-pci,id=scsi
  -drive if=none,id=seed,format=raw,media=cdrom,readonly=on,file=OWNED_SEED_ISO
  -device scsi-cd,drive=seed,bus=scsi.0
  -chardev socket,id=console,path=OWNED_SERIAL_SOCKET,server=on,wait=off
  -serial chardev:console
  -qmp unix:OWNED_QMP_SOCKET,server=on,wait=off
  -pidfile OWNED_PIDFILE
```

Fail preflight if the installed machine type is unavailable; never silently
switch accelerator or machine. Sockets must fit UNIX path-length limits.
Preserve subprocess PID/start time and exit receipt through a resumable
supervisor; no timeout kills. SMBIOS product_name binds the UUID for nonroot
observation, with actual product_uuid additionally recorded by root. A nonroot
sysfs permission failure is logged, not repaired by changing sysfs permissions.

Seed semantics (placeholders are replaced privately before schema validation):

```yaml
#cloud-config
users:
  - name: atlasqual
    gecos: Atlas disposable policy fixture
    groups: [adm, sudo]
    shell: /bin/bash
    lock_passwd: false
    hashed_passwd: SYNTHETIC_PASSWORD_HASH
ssh_pwauth: false
disable_root: true
chpasswd:
  expire: false
package_update: false
package_upgrade: false
package_reboot_if_required: false
```

Meta-data sets unique instance-id and hostname. Network-config is version2 with
an empty ethernet map; no NIC exists. Omit runcmd/bootcmd, packages, imported or
authorized keys, custom sudo grants and SELinux settings. ISO root contains only
these seed files and allowlisted source. Use xorriso mkisofs compatibility mode
with `-V cidata -r -J -o OWNED_SEED_ISO OWNED_INPUT_DIRECTORY`, after checking
the installed CLI. Synthetic password/hash and seed stay in the mode0700 run;
never emit credentials in argv, shared output or committed files.

After boot, authenticate through serial getty, record normal PAM/login context,
wait for cloud-init completion, and run only reviewed inspect/baseline actions.
Root collection uses native sudo from that login and preserves login-UID
provenance. No autologin or boot-service acceptance fallback is allowed.
Missing Python, sudo, getty, active policy or source/observer capability is an
explicit setup gap. This initial milestone proves no native Git transaction.
