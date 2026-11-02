# Ubuntu 24.04 native APT request discovery

2026-11-02. The isolated guest completed `/usr/bin/apt-get --print-uris update`
with exit 0 and then shut down gracefully. This establishes native request
discovery only: no repository download, authenticated index update, package
installation, Atlas lifecycle action or distro qualification was performed.

The fresh guest reused the verified Ubuntu minimal image, with 2 vCPUs, 2 GiB
RAM, a private overlay and firmware, no NIC or host shares, and a read-only
payload ISO. UUID was `a3f3273c-72c9-487f-8984-982a85e7119a`. Actual-host resource
and KVM access checks passed before launch. Cloud-init reached done without
errors before provisioning. Commands used the ordinary `atlasqual` PAM login
(UID/loginuid 1000) and native `sudo -i` root context, with root HOME `/root`.

## Observed result

Native output contained 52 distinct HTTP URLs: 39 under `archive.ubuntu.com`
and 13 under `security.ubuntu.com`. Stdout was 8,376 bytes, complete and valid
UTF-8; stderr was empty. Every URI row advertised size 0 and omitted a digest.
Those are unknown sizes and hashes, not verified empty files or trusted
metadata. Future acquisition needs explicit reviewed byte caps and native APT
authentication; this report does not authorize it.

Fresh package, source/configuration, keyring, dpkg status, APT extended-state,
history and cache fingerprints matched the accepted baseline and remained
identical before and after the command. Git remained absent among 284 installed
packages. The helper reported `ok=true`, `unchanged=true` and no holds.
Native apt-news/esm-cache hooks were retained; observed units were inactive/dead
with no pending job or process before and after the action.

## Preserved harness failures and repairs

The initial wrapper failed Python compilation after the native login-shell
boundary removed literal newlines. No helper or apt-get command executed.
A whole-program compressed bootstrap repaired that boundary; a focused
regression reproduced the observed transform as RED with the original source
and GREEN with the correction, preserving exact embedded bytes and one call.

The second wrapper executed but refused before apt-get because the read-only
APT configuration query used DEVNULL stdin. Two fixed read-only native queries
isolated the sole difference: `binary::apt::DPkg::Lock::Timeout` was `120`
instead of `-1`. Reusing the frozen collector's inherited-stdin query recovered
all 10,863 accepted bytes and the exact full configuration hash. The versioned
helper changed only that query and validates its complete structured output;
the actual apt-get command retains DEVNULL stdin. No configuration field was
dropped or normalized. Three focused helper tests and two adapter tests passed
in private, stub-only host environments; prior accepted checks were reused.

One v3 submission timed out in automatic approval review before process
creation. All expected launch/output files were confirmed absent, then the
single permitted exact resubmission succeeded. This was separate from the two
preserved guest-side harness outcomes.

## Closure and evidence

Fresh identity and idle checks passed after the terminal request result. The
controller sent one `system_powerdown`, with no forced fallback. QEMU PID 20845
returned 0; the original supervisor session 43225 also returned 0. A subsequent
actual-host check (PID 1 `systemd`) confirmed both QEMU 20845 and supervisor
20824 absent. The prior closed baseline claim was preserved intact as
`vm-active-closed-baseline-v1`; its mapping is in `claim-archive.json`. The
current `vm-active` claim retains this run's terminal receipt.

Private evidence is under
`.local/state/atlas/git-native-policy-20261031/ubuntu2404-cache-v1/`.
`request-discovery-checkpoint.json` binds the source freezes, gates, preserved
failures, paired diagnoses, native console/terminal receipts and cleanup.
Key SHA-256 bindings:

| Artifact | SHA-256 |
| --- | --- |
| Connected v3 freeze (`host-draft/cache-requests-freeze-v3.json`) | `51cdb8d4ac409ab5e5393e9dd98b2dba509e0a7c63be5d2cef2cab52d76a61f1` |
| Helper v2 freeze (`cache-draft/prep-config-freeze-v2.json`) | `d017661fd8c716712b9012d8e5eb05c9039a829943eba148e09fe2a4ba4669f1` |
| `cache-v3-requests.json` | `671694cdd98cf0b3b68d94fa6b7c31178b7d0606b6988bd1615acda1b3ca7466` |
| `cache-v3-requests.log` | `318522c7eb4fddf67b30fd4dd8901b8bdcbd61b936957dc1a75e14f3fbf9e22a` |
| Native stdout | `79f1780409ca06560c076fd67d7bba4906620c66d689a0f29954e24e9105213c` |
| Original supervisor `boot/terminal.json` | `9fb670fff484ba09935433fad7e6f1b13e5690cd809b1918e712d4d03886b202` |
| `host-exit-observation.json` | `6a87efce24314b70ec378e78e5c56a3c69ec504d07caa46d4b00bbb08c2bd7d8` |

Recommendation: accept this bounded discovery stage for independent receipt
review and use its actual URLs for the next separately reviewed cache plan.
Native repository authentication, download-only resolution and Git installation
remain unexecuted.
