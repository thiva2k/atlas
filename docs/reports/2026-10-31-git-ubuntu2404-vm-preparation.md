# Ubuntu 24.04 offline VM preparation

Date: 2026-10-31. **Preparation completed with controller exit 0**, using the
accepted Ubuntu 24.04 Minimal media. The private firmware copies, 16 GiB disk
overlay and read-only NoCloud/payload ISO are ready for independent artifact
review. **No guest was launched or provisioned.** Bootability, guest policy and
native Git installation remain unproved.

The sole runtime operator executed only the `prepare` stage accepted in the
[harness review](2026-10-31-git-native-policy-harness-review.md), reviewed-file
SHA-256 `4be01a3e7952ea8baed55ab01fdd0272eb145de386c0773df235e19e4dd34c6c`.
The prior [acquisition report](2026-10-31-git-ubuntu2404-media-acquisition.md)
and independent receipt acceptance remain the media authentication baseline.

## Execution and source binding

| Input | SHA-256 |
| --- | --- |
| `host-draft/host.py` | `dce4ebacbfae46f158717e38e797696679f2c52c26d54a134124f7eb573b23cf` |
| `host-draft/setup_guest.py` | `7b8020cf43adfbed784080571e4a3d92981bb60849634b886ca31e2d2f7c1793` |
| `host-draft/source-pins.json` | `226080b37d40091da48fa2813b81c40dedfeeb2e3df8a7ae081ccd4eca97ff2d` |
| Canonical specification | `b991ee4ac22ae28787942305fef392c3023e3cfa7a844928c04455a6192dda58` |
| Mode-0600 `execution-gates/prepare-v1.json` | `5c8acfb7fd885fc61004b8349f585bc0c90e569d289424337a9f3d914f6de2c7` |

The technical gate binds controller, specification, setup script, action and
the exact existing acquisition root. This was one attempt; its process and
execution session are terminal, with exit 0 and empty stdout/stderr. No retry
or cleanup occurred. The controller rehashed the previously authenticated
acquisition artifacts; OpenPGP verification was not redundantly rerun.

Fresh preparation readings were **7,357,407,232 bytes MemAvailable** and
**121,208,365,056 bytes disk free**, passing the reviewed 6.5 GiB/90 GiB floors.
Memory-pressure `some` and `full` averages were all 0.00. Later launch requires
fresh checks; these readings reserve no resources.

## Prepared artifacts and read-only verification

| Artifact | File bytes | Mode | SHA-256 |
| --- | ---: | --- | --- |
| Private OVMF code | 1,966,080 | 0400 | `904bfa3e0d966372b43b804c4fe323ae63751566687c2bfdf52ca947f47eb13a` |
| Private OVMF vars | 131,072 | 0600 | `6ed987af3a3c155be71665f510eae3e007eda9b8b94afd59d45e91c4a11565cc` |
| New `root.qcow2` overlay | 196,864 | 0600 | `83b032853a3b7b93b33fd92f81d7ebf65646c81c930d17a75bf6ab63cd973e75` |
| `seed.iso` | 651,264 | 0400 | `106f3bd4ac0814d5b9af5469ed016100e142a633d2d6dc152c2132d54256fd2e` |

All four hashes match `prepared.json`. The overlay currently occupies 200,704
allocated bytes; its **16 GiB virtual capacity** is not a storage reservation.
Read-only `qemu-img info --backing-chain --output=json -f qcow2` identifies
exactly two qcow2 nodes: the new 16 GiB overlay and the pinned vendor image
with 3.5 GiB virtual capacity. The overlay explicitly records qcow2 backing
format and the exact owned vendor-image path. Both report `dirty-flag=false`
and `corrupt=false`; the base has no backing/data-file/encryption entry.
This is image metadata evidence, not a filesystem integrity or boot test.

The base image's complete SHA-256 remains
`3839f148c5a3b4a736e7dbb0af75594743fa5ebee2a202424ba1a32e5d3b5d2c`.
Copied firmware bytes match the installed templates. The selected descriptor,
`51-edk2-ovmf-2m-raw-x64-nosb.json`, binds the exact raw OVMF code/vars pairing;
its SHA-256 is
`29f5dcb73c1838d911bba25eb8ef9973d2c7827ffe5d3771502e7314b277f194`.
This is ordinary non-Secure-Boot firmware scope. The preparation controller's
QEMU machine-help check accepted `pc-q35-10.2`; no boot command was executed.

The ISO contains the full **26-file allowlisted payload**, its manifest and
the bound guest setup script, plus the three NoCloud seed files. All 26 staged
payload hashes and modes match the reviewed manifest:
`d70a083076d6b987aa1cc178a0f1f9b1990eb7bdef89657f4ecb8e1d984e13c1`.
Its `source.json` binding remains
`55c27d848170ffc78540e8c28657f6af2c75fe4461a5750f2fb53c5cb97f11f8`.
The production/candidate source copies remain the frozen inputs; copying the
setup script does not execute it.

Read-only xorriso recursive comparison checked the ISO against the complete
owned staging tree. It reported only Rock Ridge `-r` normalization: 45 mode,
46 UID and 46 GID differences, making ISO objects root-owned and read-only.
Every comparison-result line was checked against those three allowed metadata
categories. There were **no reported content or missing-object differences**;
the `Differences detected` summary is retained rather than relabeled an exact
metadata match. The volume identifier is `cidata`. No ISO mount or extraction
was performed.

## Isolation and next gate

Execution used explicit private HOME/XDG/TMPDIR paths and no inherited desktop,
session-bus, agent, proxy or credential variables. The preparation creates a
new synthetic console credential privately, sends it to hashing on stdin and
stores it mode 0600. Neither that credential, its password hash nor raw seed
user-data appears in this report. Sanitized seed checks confirm only the
dedicated fixture account, disabled SSH password/root login, disabled package
update/upgrade/reboot, no boot commands or imported keys, and empty network
configuration.

The prepared argv binds two vCPUs, 2 GiB RAM, the selected machine and UUID,
private firmware/overlay/ISO, no default devices, no display and `-nic none`.
The private socket directory contains its ownership receipt; no serial/QMP
socket, QEMU PID file or guest launch/terminal receipt exists. No launch/control,
guest setup, policy command or native package action was performed. Existing
host firmware/configuration and production source were unchanged.

Evidence remains under
`.local/state/atlas/git-native-policy-20261031/ubuntu2404-media-v1/`:

| Receipt | SHA-256 |
| --- | --- |
| `prepared.json` | `1ca2038855a0dfcf533eda000e3eeeb8ee16108a0ee40c9d440cdc02c8eaf7be` |
| `preparation-inspection-v1/operator-check.json` | `ccf964a26ef38c683948d790bc5a61a8d6a390451fa8683bc5b1f6dd33223763` |

The operator check binds 15 inspection/execution receipts, all prepared
artifact fingerprints and the 26 payload entries. Raw backing-chain and ISO
comparison output, a copy of the firmware descriptor, and the separate
`host-draft/execution-gates/prepare-v1*` records are retained. No full suite,
native-policy acceptance, compatibility promotion, commit or push is claimed.
Independent preparation receipt review and separately approved launch/control
remain the next gates.
