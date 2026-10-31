# Ubuntu 24.04 Minimal media acquisition

Date: 2026-10-31. Sole acquisition operator; approximately 11:50:57–11:53:03
UTC. **Acquisition completed successfully with controller exit 0.** The exact
Ubuntu 24.04 Minimal amd64 image was downloaded and matched its authenticated,
reviewed SHA-256. Image preparation, VM boot and native-policy validation were
not performed and remain separate gates.

The root orchestrator authorized only `spec` and `acquire` from the frozen
controller after accepting the acquisition-only executable addendum in the
[harness review](2026-10-31-git-native-policy-harness-review.md). Its later guest
addendum changed the review-file hash; root explicitly acknowledged the new
`cde72ad2c44879355a85e273a3c4b2acb95ded09f2d0b6588fae8022fb5a8b69`
binding before this run. Acquisition code and source pins remained unchanged.

## Exact execution binding

| Input | SHA-256 |
| --- | --- |
| `host-draft/host-acquire-v1.py` | `3af9311327c12a6449fd69d9e5b0ec7eef282408aa574577a5881ff38f8a93e2` |
| `host-draft/source-pins.json` | `226080b37d40091da48fa2813b81c40dedfeeb2e3df8a7ae081ccd4eca97ff2d` |
| Canonical specification | `b991ee4ac22ae28787942305fef392c3023e3cfa7a844928c04455a6192dda58` |
| Mode-0600 `execution-gates/acquire-v1.json` | `dd467f53c7df90d3126a90947333e8a27402118606c5e42f48aae8ae54a4d5d2` |

The technical gate binds the action, exact controller/specification and new
private destination. The saved `spec` output was checked before gate creation;
controller, pins and gate were rehashed immediately before the single execution.
The controller exited 0; its stdout and stderr files are empty. This was one
attempt, observed through the same process handle until completion, with no
retry or replacement run. The execution session and child process are terminal.

## Authentication and downloaded bytes

All requests used the five fixed public HTTPS endpoints in the reviewed spec:
the [Ubuntu cloud signing key](https://keyserver.ubuntu.com/pks/lookup?op=get&search=0xD2EB44626FDDC30B513D5BB71A5D6C4C7DB87C81),
and `SHA256SUMS`, `SHA256SUMS.gpg`, the manifest and image under the
[dated Ubuntu release directory](https://cloud-images.ubuntu.com/minimal/releases/noble/release-20261027/).
The controller permits no redirects or inherited proxies.

Actual `gpgv` output contains one `GOODSIG` and one `VALIDSIG` for the pinned
primary fingerprint **D2EB44626FDDC30B513D5BB71A5D6C4C7DB87C81**, identified as
the UEC Image Automatic Signing Key. The signature was made on 2026-10-27.
Verification succeeded with the private downloaded keyring; the signature
status contains none of the controller's rejected bad/expired/revoked/error
statuses. The actual signing fingerprint equals the primary fingerprint in this
receipt; no distinct signing-subkey attribution is required for this signature.

The signed checksum file's unique image and manifest entries equal the two
reviewed pins. The manifest bytes were checked before the image request; the
image was accepted only after its complete downloaded bytes matched the image
pin. The operator then independently rehashed all five saved downloads and the
signature-status receipt against `acquisition.json`.

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| `ubuntu-24.04-minimal-cloudimg-amd64.img` | 260,177,920 | `3839f148c5a3b4a736e7dbb0af75594743fa5ebee2a202424ba1a32e5d3b5d2c` |
| `ubuntu-24.04-minimal-cloudimg-amd64.manifest` | 9,145 | `02308c6c8a3bbabb48e9ae1e1d75ef36f217d69f6ad71a8dd4b51b51b0d337e6` |
| `SHA256SUMS` | 2,174 | `af4f8f09b8b6567fe03a2e5c0dbe4621d3742bd99dfc2c3531b8874e65c577e7` |
| `SHA256SUMS.gpg` | 833 | `b442abd7411a7c7663a44cd6a2e6e4ffa9b51faacd1b2435f87801d4ec3542ab` |
| Public `key.asc` | 3,325 | `374cae024346b247f19e2829bbcf557ef9c2dfc52cb47793a9adfd51d70869a5` |

All five artifacts are retained mode 0400 inside the private mode-0700
acquisition root. The image is well below the reviewed 1.5-GiB download cap.
Authenticating and hashing these bytes does not validate the image container
format, backing-file properties, guest filesystem or bootability; no image
parser or virtualization executable was run.

The authenticated publisher manifest has 284 entries, contains neither `git`
nor `git-core`, and lists the required prerequisites:

| Manifest package | Published version |
| --- | --- |
| AppArmor | `4.0.1really4.0.1-0ubuntu0.24.04.9` |
| cloud-init | `26.2-0ubuntu1~24.04.2` |
| Python 3 | `3.12.3-0ubuntu2.1` |
| sudo | `1.9.15p5-3ubuntu5.24.04.4` |
| linux-image-6.8.0-147-generic | `6.8.0-147.147` |

These are publisher-manifest facts, not a package inventory or policy observation
from a booted guest. Actual Git absence, boot kernel, loaded profiles and normal
login behavior still require guest verification.

## Isolation and resources

The controller ran as the ordinary operator with an explicitly constructed
environment, private HOME/XDG configuration/state/data/cache/runtime and TMPDIR,
and no inherited desktop/session bus, SSH-agent, proxy or SSL credential
variables. Its GPG dearmor/verifier used a fresh private home/keyring. Only the
public signing key was downloaded; no actual credentials, user keys, backups
or files were uploaded or inspected. No host package or configuration changed.

Immediately before downloads, the controller recorded MemAvailable
**7,158,566,912 bytes (6.67 GiB)** and disk free **121,450,242,048 bytes
(113.11 GiB)**, passing the reviewed 6.5-GiB/90-GiB floors. Memory pressure
`some` and `full` averages for 10, 60 and 300 seconds were all 0.00 at that
snapshot. These were acquisition preflight readings, not a resource reservation
or permission to boot later without fresh checks.

## Retained evidence and next gate

Evidence root: `.local/state/atlas/git-native-policy-20261031/ubuntu2404-media-v1/`.
Execution/gate receipts are in the sibling `host-draft/execution-gates/`.

| Receipt | SHA-256 |
| --- | --- |
| `acquisition.json` | `8e05a62552f85d56dbca4654c68040b2078e2fe6d6e6be3c3b9701621b8dc622` |
| `signature-status.txt` | `fa3c6bc8d6e56c84bbd402ff4315e5d4fa3ec8f30988d9c30656841aa2484788` |
| `signature-stderr.txt` | `3695b816510723737b00c45c877628f30752edb3d4297e556d4cf4d3a1d0d1a4` |
| `resources-acquire.json` | `bcee53013cf6e5c501773c15f822f59188166fdb926462d5dedef2d70874ebbb` |
| `execution-gates/acquire-v1-launch.json` | `906729034b678ad0349910c3887f201ce4acf311976ab5c878c2642528aa8602` |
| `execution-gates/acquire-v1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |

`operator-check.json` records the post-run hash/size/mode checks and binds all
download, authentication and execution receipts. No `boot/` or `prepared.json`
exists in this acquisition root. Independent receipt review is the next gate;
subsequent preparation/launch must use separately reviewed code and fresh
resource checks. No repository suite, Git transaction, native-policy journey,
compatibility-tuple promotion, commit or push is claimed by this acquisition.
