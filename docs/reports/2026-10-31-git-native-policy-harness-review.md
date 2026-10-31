# Git native-policy readiness and harness design review

Date: 2026-10-31. Independent file-only review using
[ponytail-review](/home/thiva/.codex/skills/ponytail-review/SKILL.md).

What this change does: It records the host resources available for a small
booted target and designs an offline Ubuntu 24.04 Minimal first boot. That first
boot observes the target's own kernel, normal login and security policy; native
Git package installation and the other target runs remain subsequent stages.

**PASS for the saved readiness assessment and revised design. No confirmed
must-fix or should-fix finding.** Ship this design to implementation review.
This verdict does not clear an unreviewed executable controller, authenticate
media that has not been acquired, prove a working VM, qualify native-policy
behavior, or promote any tuple.

## Reviewed binding and method

| Artifact | SHA-256 |
| --- | --- |
| [Readiness report](2026-10-31-git-native-policy-readiness.md) | `6b96a7bfd25a2d3fd2483608f3f4d1e117d318ff0f080d4f240ec3438672b09f` |
| [Harness design, including concrete first-boot appendix](2026-10-31-git-native-policy-harness-design.md) | `3bc0baf0da5d97a31edbe5a8d83f12282baa7a3954b4f148178847d033ef7620` |
| `.local/state/atlas/git-native-policy-20261031/evidence-index.json` | `a9d5969962561a1ef48e8f02a7a8448cf0244f243c84f6886af63a713b8a52ee` |
| [Accepted native-policy scope plan](2026-10-31-git-native-policy-validation-plan.md) | `159ddf0273df994a767dcf63fb377cdcd2840d65b4e713efe116de01062fe2a2` |

Read all three saved collectors, their JSON receipts and the eleven inputs/
evidence files named in the index. Independently recomputed **11/11 matching
fingerprints** using saved files only. No collector was rerun. No host probe,
test, package operation, VM/container command, media download or production
change was performed by this review. No source or tracker was edited.

The saved inspection contains **19 distinct exact CIDs**; each has the expected
image, `exited` status, `Running=false` and PID 0. The collector constrains its
Podman query to these known CIDs and explicitly uses local mode. This supports
the report's narrow terminality statement, not a claim that every unrelated
host workload is absent. Host metadata collection reads CPU, memory, cgroups,
device/file metadata and a bounded media-name walk; RPM queries inspect installed
headers. The code does not open KVM, execute a virtualization tool, inspect
process argv/environment or activate libvirt. The report correctly separates
installed-package metadata from signature/integrity revalidation and host KVM
access predicates from actual launch success.

## First-boot design acceptance

The expected load is one headless guest, one controller and serial observer,
with the operator's ordinary desktop still running. No parallel guests or full
desktop installer are covered by this resource assessment.

**Media and trust.** The first artifact is pinned to Ubuntu 24.04 Minimal
20261027 amd64, not a moving release alias. The design binds the exact image
digest `3839f148c5a3b4a736e7dbb0af75594743fa5ebee2a202424ba1a32e5d3b5d2c`
and date-specific manifest, and requires detached checksum authentication with
the cloud-image signing fingerprint before QEMU reads the image. Acquisition
must still save the actual signer/subkey binding, signature result and byte
comparison; website metadata in a design is not such a receipt. Rejecting
external backing/data files and explicitly binding image format prevents an
image filename from implicitly selecting other host paths.

The later Fedora signed-CHECKSUM and Debian HTTPS/SHA-512 approaches retain
their distinct publisher-authentication boundaries. The Debian design does
not invent a detached signature that its cited publisher does not supply.
Neither unresolved Fedora filename discovery nor remaining Debian/Ubuntu
26.04 acquisition details blocks implementation of the exact Ubuntu 24.04
first-boot milestone. Each later acquisition still requires its own reviewed
receipt. Fixed official artifact/key endpoints are sufficient for the first
acquisition; the proposed generic package-request downloader is deferred.

**Network.** The concrete QEMU argv explicitly uses `-nic none` together with
`-nodefaults`, and adds no network device/backend, forwarding, shared directory,
TFTP or SMB. This removes the guest-to-host/LAN route that ordinary QEMU user
networking would leave available. No `restrict=on` exception or firewall change
is needed for the selected first boot. The acquisition helper is a distinct
host action; the guest does not gain a generic host fetch or command service.

**Credentials, files and sessions.** The seed imports no host keys or login
credentials. The synthetic console credential stays inside a private run;
host HOME/XDG/session/agent/proxy credentials are excluded from the controller
environment. Only owned disks, copied firmware and a read-only allowlisted
ISO are attached. The firmware vars copy is private and writable; code/base
media remain read-only. Serial and QMP sockets are separate and private.
Framed bounded serial data is parsed as data rather than executed on the host.
Exact permissions, input bounds, path validation and no-secret output behavior
must be verified in the forthcoming controller code, rather than presumed
implemented from this design.

**Normal target policy.** Acceptance starts through a serial getty/PAM login,
not cloud-init runcmd, autologin or a replacement service. Native `sudo -i`
provides the root path without unlocking the vendor root account. Package
updates/upgrades and SSH password login are disabled in fixture provisioning;
no custom LSM setting, permissive mode or allow policy is added. An explicit
ordinary OVMF boot makes no Secure Boot claim. Firmware pairing and hashes,
machine-type availability, live LSM state and normal login attributes are
recorded gates, not already proven results.

The minimal-cloud image's actual policy/profile surface must stay named in
every result. It does not represent an installed graphical workstation or
every profile available on that release. Missing policy, login or observation
capability remains an open setup finding. Existing custom contexts are checked
separately from expected pathname defaults; no automatic relabeling is an
acceptance repair. The report retains the substantive distinction between a
possible label-publication gap and a confirmed implementation bug.

## Resource assessment

The readiness snapshot records about 7.00 GiB MemAvailable on a 15.35 GiB host.
Its proposed 8 GiB start floor was an intentionally conservative sum, not a
normative requirement or measured minimum. The revised **6.5 GiB** proposal is
reasonable for the selected single 2 GiB headless guest: 2 GiB guest memory,
1 GiB for QEMU/controller/I/O, 3 GiB host reserve and 0.5 GiB margin. This is an
engineering allowance, not proof of memory reservation or future stability.
The selected image must actually boot within 2 GiB; an installer or workload
requiring more needs a recalculated budget.

The **58 GiB** incremental disk cap plus **32 GiB** host reserve gives a
**90 GiB** fresh-start floor, below the saved 113.06 GiB available. The budget
counts retained bases, baselines, two role overlays, staging and evidence;
sparse virtual size does not substitute for allocated-space accounting.
Fresh memory/pressure, workload and free-space checks at launch and stage
boundaries remain required. A failed floor defers new work; it never authorizes
killing the guest during a package transaction, closing the user's apps or
changing swap. No additional fixed 8 GiB blocker is justified by these receipts.

## Gates that remain separate

1. Implement, bind and review the exact first-boot controller, seed/source
   allowlist, acquisition endpoints, argv and observer. Exercise meaningful
   parsing, identity, path, secret-output and terminality guards with synthetic
   receipts before runtime. That work was not present for this review.
2. Acquire and authenticate the exact first artifact, bind firmware and source
   bytes, and pass fresh resource/preflight checks. Then the bounded offline
   normal-login/identity/policy boot can be considered for execution; it need
   not wait for all four target media acquisitions or offline package transport.
3. Review authenticated APT/DNF cache hydration separately against the live
   target baseline. It currently lacks demonstrated commands. Keep Atlas's
   native install argv, repository trust and defaults unchanged; no offline
   shortcut, unrestricted slirp fallback or direct package install can silently
   replace native acceptance. Initial boot success proves no Git transaction.
4. Run and independently review the applicable native-policy journey on each
   exact target before any support decision. Desktop/newcomer, hardware and
   Secure Boot coverage retain their explicit limitations.

**Verdict: Ship.** The saved readiness assessment and concrete first-boot design
are suitable inputs to controller implementation/review. No runtime execution
or tuple promotion is approved by this file-only design verdict.

**Not checked:** executable controller implementation, downloaded-image
authentication, actual KVM/firmware/guest boot, native policy observations,
offline cache hydration, package transactions or desktop behavior.

## Acquisition-only executable review addendum

The subsequent file-only review is **PASS for `spec` and `acquire` only** in
the byte-identical frozen controller
`.local/state/atlas/git-native-policy-20261031/host-draft/host-acquire-v1.py`,
SHA-256 `3af9311327c12a6449fd69d9e5b0ec7eef282408aa574577a5881ff38f8a93e2`.
Its sibling `source-pins.json` is
`226080b37d40091da48fa2813b81c40dedfeeb2e3df8a7ae081ccd4eca97ff2d`;
the specification hash includes those bytes. The controller's `prepare` and
`launch` actions are excluded, even though they are present in the frozen file.
The evolving `host.py` is not substituted for this acquisition binding.

Independently checked all four entries in `review-bindings.json` at this
snapshot, whose hash is
`cb22978d9ed27081df15e03e08a4edbe31dc4191f561da3ad3936a2d22f7707a`.
Read the complete acquisition path and test source. The saved binding records
13 pure/stub tests passing; this reviewer did not execute them. The original
missing-module scaffold failure is not production regression evidence.

The actual code creates a fresh mode-0700 destination, uses exclusive file
creation and retains failed artifacts. The private caller-owned mode-0600
technical gate binds action, exact destination, controller bytes and specification
hash before acquisition. A gate for another root/action or source fails. The
gate is not a security boundary against its own OS user.

Only five fixed official HTTPS endpoints are allowed: key, checksums, detached
signature, dated manifest and dated image. Proxy inheritance and redirects are
disabled. Downloads have bounded retained size and time; existing destinations
are not overwritten. GPG dearmor and gpgv use a private home/keyring. Signature
verification requires both successful verifier exit and exactly one accepted
VALIDSIG bound to the pinned cloud-image primary fingerprint or its signing
subkey; explicit invalid/expired/revoked statuses are rejected. Signed checksum
entries must match the two reviewed pins exactly, and the manifest's downloaded
bytes must match before its package inventory is used.

The image is fetched only after signature, checksum and manifest checks prove
Git absence and the required AppArmor/sudo/Python/cloud-init package entries.
Its downloaded digest must then equal the pinned image digest. The bad-signature
stub confirms no image fetch or acquisition-success receipt and retention of the
signature diagnostics. The successful-acquisition stub then changes image bytes
and confirms binding refusal. These tests exercise failure ordering and tamper
handling; they are not claims of actual OpenPGP/media verification.

Fresh resource floors remain checked before downloads. No virtualization binary,
guest boot, native package command, cache hydration or host configuration change
occurs in this stage. No confirmed acquisition defect was found. An actual
successful run must still retain and independently review its authentication
and artifact receipts before image preparation.

**Acquisition verdict: Ship `spec`/`acquire` from the frozen file under the
exact source-bound gate.** Preparation, launch, guest actions and native package
acceptance retain their separate review gates. This addendum records code
review readiness; it does not claim the acquisition has run.

## Guest observer inspect/baseline review addendum

**PASS for `inspect normal` and `baseline normal` only** in the frozen guest
payload. This is conditional on the separately reviewed host provisioning and
normal-login controller supplying the documented paths and bindings. It is not
approval to launch the current unintegrated host preparation/launch draft.

| Guest artifact under `.local/state/atlas/git-native-policy-20261031/guest-draft/` | SHA-256 |
| --- | --- |
| `worker.py` | `1791d9c4972728a5e2b25f35c63f17a6299e61511f83621917cbba2983488978` |
| `payload-manifest.json` | `d70a083076d6b987aa1cc178a0f1f9b1990eb7bdef89657f4ecb8e1d984e13c1` |
| `draft-binding.json` | `66d662cf2a1271f1157bd0fc0ddf73fbbfa719c41c19748511d7feea41a230f6` |
| `IMPLEMENTATION.md` | `c5da431871cefd9c59681920b5049fa6579c5e77c043c8f9069830bb8abcc766` |

Independently recomputed **12/12 draft bindings** and **26/26 payload hashes
and modes**, with no mismatch. Compared production and candidate bytes: the
only difference is the exact four-tuple declaration in the copied Git module.
The source manifest expected inside the guest is
`55c27d848170ffc78540e8c28657f6af2c75fe4461a5750f2fb53c5cb97f11f8`.

Read the complete worker and its source/approval guards, both adapters, test
source, saved 13-test success log/exit and syntax receipts. Tests were not rerun.
The oversized-output test is meaningful: its synthetic child produces 262,144
stdout and 131,072 stderr bytes, reaches a completion-file write and exits 7;
only 4,096 bytes per stream are retained, while observed byte counts preserve
the excess. The implementation similarly drains to terminal EOF without
signalling the writer or closing its pipe early. Truncation stays an explicit
gap. The reviewed actual identity assertions compare the returned email value,
not just Git's exit status; those later lifecycle paths are still excluded.

Before any observer subprocess, the worker validates root-owned bindings,
normal passwd HOME, real/effective UID, original PAM login UID, exact release
and architecture, machine/DMI identity, source bytes and the per-action token.
Existing output refuses token reuse. Filesystem guards reject symlinked source
and writable authority parents. These checks supplement the host VM boundary;
they do not substitute for it. The controller must transport the full 26-file
payload into `/opt/atlas-policy/` and create the documented root-owned authority
and evidence hierarchy. A host source ISO containing only the 22 Atlas files
does not by itself satisfy this worker interface.

`inspect` collects its own evidence. `baseline` additionally requires absent
Git and pristine fixture/config paths, runs unmanaged verify/doctor/status,
then exclusively creates the synthetic global config in the real fixture HOME.
Subprocesses receive private guest configuration/session environment. Both
actions compare before/after package/history observations, retain policy-source
and task-attribute gaps, and always emit `qualification:false`. Nonroot history
or policy access failures are not native-policy proof; complete root observation
and independent result interpretation remain later integration work.

Native installation is technically closed by `CACHE_CONTRACT_VERSION=0`.
Neither a root-owned `approved:true` JSON nor a nominal cache hash opens it.
`postlife`, all named variants and the root journal `evidence` action remain
outside this executable verdict; they require their own fixture/interval/sink
review. Actual temporary-creation contexts, complete short-lived exec lineage,
custom-label fixtures and audit-daemon correlation remain explicitly unproved.
No confirmed defect was found in the two reviewed initial actions.

## Actual Ubuntu 24.04 media receipt acceptance

**PASS for the completed acquisition only.** Independently reviewed the
[operator report](2026-10-31-git-ubuntu2404-media-acquisition.md), SHA-256
`8a4492d5848cc9da9c57df1cf1d2ffa17e6cb70a555c395cd291480a7b46a0a1`,
and saved files under
`.local/state/atlas/git-native-policy-20261031/ubuntu2404-media-v1/`.
All **15 receipt/execution references** in `operator-check.json` match their
recomputed hashes. All **five downloaded artifacts** match their recorded full
hashes, lengths and mode 0400; the private root is owned by UID 1000, mode 0700.
No media parser, verifier or acquisition code was executed by this review.

The saved launch binds the frozen `host-acquire-v1.py` controller, exact action
and destination, canonical specification
`b991ee4ac22ae28787942305fef392c3023e3cfa7a844928c04455a6192dda58`
and technical gate. The saved controller exit is **0**; stdout/stderr are empty.
Its recorded PID is 519631 and the operator reports session 65781 terminal.
This review checks saved terminal evidence rather than probing the live host.

The retained verifier status has one GOODSIG/VALIDSIG for pinned primary
`D2EB44626FDDC30B513D5BB71A5D6C4C7DB87C81`, with no rejected status. The actual
signing fingerprint and primary fingerprint agree. Both unique signed checksum
entries match the reviewed pins. Independently hashing the entire **260,177,920
byte image** yields
`3839f148c5a3b4a736e7dbb0af75594743fa5ebee2a202424ba1a32e5d3b5d2c`;
the manifest yields
`02308c6c8a3bbabb48e9ae1e1d75ef36f217d69f6ad71a8dd4b51b51b0d337e6`.
This checks the actual bytes against the retained successful authentication
chain; it does not claim this reviewer independently reran OpenPGP verification.

Read the authenticated manifest: **284 entries**, no `git`/`git-core`, and the
reported AppArmor, cloud-init, Python and sudo prerequisite versions. These
remain publisher-manifest facts until the guest is booted and inspected.

Fresh acquisition receipts show **7,158,566,912 bytes MemAvailable** and
**121,450,242,048 bytes disk free**, above the applicable acquisition floors,
with recorded memory-pressure averages 0.00. No reservation or later boot
clearance follows. `prepared.json` and `boot/` are absent at this review.

Exact acquisition receipt:
`8e05a62552f85d56dbca4654c68040b2078e2fe6d6e6be3c3b9701621b8dc622`.
Operator check:
`fb612d31a3797756879b4ce3d1a49faf1587db383fd37e35a10c55bf2d05df3f`.
No confirmed finding remains for this stage. Preserve these verified immutable
bytes for separately reviewed image preparation; format/backing-file checks,
bootability, normal target policy and every native Git transaction remain open.

## Host preparation executable review addendum

**PASS for `prepare` only** in `host-draft/host.py`, SHA-256
`dce4ebacbfae46f158717e38e797696679f2c52c26d54a134124f7eb573b23cf`,
with the exact setup script bound into its technical gate:
`setup_guest.py`, SHA-256
`7b8020cf43adfbed784080571e4a3d92981bb60849634b886ca31e2d2f7c1793`.
Copying that script onto the ISO is approved by this preparation review;
executing it in a guest remains a separate stage.

All **9 source bindings** in `review-bindings-v2.json` matched, and all three
saved log hashes matched their records: 16 host, 6 control and 2 setup tests,
all successful. The binding manifest SHA-256 is
`e3c41b2b9f1a347f5a6b1bb26bab65f25668a9dcf7c63f2d5ce7dbe3d9bd334c`.
These are isolated pure/stub results; this reviewer executed no tests or host
tools. For preparation, the relevant added tests exercise exact 26-file payload
selection and refusal before copying when its bound manifest differs.

The code rebinds authenticated acquisition and the reviewed setup hash before
creating a new boot tree. It refuses prior preparation, checks fresh resource
floors, inspects the pinned image as qcow2 and rejects oversized, encrypted or
externally backed/data-file layouts. It validates the installed firmware
descriptor's exact raw OVMF code/vars pairing and non-Secure-Boot scope, then
copies private firmware state. Machine-type discovery is read-only. The sole
writable image is a new 16 GiB overlay with explicit qcow2 backing format;
the verified vendor base is not modified.

Preparation now transports the **full 26-file guest payload**, including the
worker and required `source.json` list/hash, plus its manifest and the separately
bound setup script. This resolves the earlier 22-file-only integration gap.
The seed creates only the synthetic account, disables package update/upgrade,
imports no credentials, and runs no worker from boot commands. The console
password is generated privately, passed to hashing on stdin and stored in a
mode-0600 owned file. The ISO is bounded to 128 MiB and made read-only; prepared
receipts bind firmware, overlay, ISO, source/payload/setup and exact no-NIC argv.

No confirmed preparation defect was found. This stage executes image/help/ISO
tools but starts no guest or native package operation. Its real image metadata,
firmware selection, output hashes and resource receipts still require result
review before launch. Failed partial preparation remains preserved, with no
automatic retry or cleanup. No first-boot outcome is inferred here.

## First-boot launch, observation and setup code review

**Scoped code PASS** for the reviewed launch path, QMP status, serial
`login-probe` and one-time nonroot inspect provisioning. Bindings are the same
v2 manifest above, with `host.py`
`dce4ebacbfae46f158717e38e797696679f2c52c26d54a134124f7eb573b23cf`,
`control.py`
`05149015319f6abc483052268fa0a362a9b29ecb366ebe2b8b4cccf5d42be922`
and `setup_guest.py`
`7b8020cf43adfbed784080571e4a3d92981bb60849634b886ca31e2d2f7c1793`.
No confirmed defect was found in these scoped code paths. **Actual launch
still requires accepted preparation results and the explicitly outstanding
reviewed graceful terminality procedure.** The current QMP client deliberately
refuses all mutators, including powerdown; this is not an implemented complete
unattended boot-to-shutdown workflow.

Launch rechecks preparation/file/argv bindings, socket ownership, KVM access
predicate and current resource floors. An exclusive persistent global claim
prevents a second guest after supervisor loss. Intent, exact process/UUID,
start time and terminal receipts are separate; there is no timeout kill or
automatic claim deletion. The claim-conflict stub verifies second-guest refusal.
The no-NIC argv remains fixed. Root explicitly accepted DEVNULL for QEMU
stdout/stderr in this first-boot milestone: **zero diagnostic text is retained**.
That known limit cannot be described as complete startup diagnostics. Full argv,
process/exit receipts, QMP identity/status and separately bounded serial evidence
remain available; a startup failure is preserved for review without automatic
retry or changes to host crash reporting.

`control.py` validates the recorded PID's owner/start time/executable and
socket-directory identity before QMP UUID/name matching. The QMP parser bounds
messages and events and binds response IDs. Tests reject mutating commands,
wrong responses and oversized messages. The approved host invocation uses an
explicit private environment and **`python3 -B /absolute/host-draft/control.py`**,
without `-I`, because it imports the reviewed sibling `host.py`. Both hashes
must match. Standalone guest setup/worker commands retain `-I`; their import
requirements differ.

Serial login uses only the private synthetic credential and a fresh framed
identity probe after a normal getty/PAM login. It does not run the worker,
packages, sudo or shutdown. Success is an observation, not qualification;
cloud-init completion is separately reported. Timeout/disconnect/refusal
preserves a bounded transcript, phase and error, with the exact synthetic
password redacted. The saved disconnect regression checks retained boot text,
redaction, mode 0600 and failure attribution. No automatic login retry follows.

The guest setup script must be invoked explicitly through ordinary sudo after
mounting the owned ISO read-only. Before mutation it checks the exact QEMU UUID,
product, release, architecture, PAM login UID, real home, read-only iso9660
mount and absence of shared-host filesystems/authority targets. It validates
all 26 payload hashes and normalizes copied file modes in a new root-owned
`/opt/atlas-policy` tree. The new sentinel matches the guest observer schema;
the generated technical token authorizes **inspect normal only**. Setup never
runs the worker, packages or policy changes. Partial setup is preserved and
refused on retry. The fixture's identity-rejection and worker-schema tests pass
in the saved logs; real guest setup has not yet occurred.

Nativeinstall/cache hydration, postlife variants, baseline reauthorization,
root-journal collection, worker-evidence export and final shutdown/terminal
reconciliation are not silently granted by these scoped PASS results. They
remain their stated subsequent stages, with no tuple or native-policy success
inferred from a running VM or successful login probe.

## Actual preparation receipt acceptance

**PASS for completed preparation.** Read the
[operator preparation report](2026-10-31-git-ubuntu2404-vm-preparation.md),
SHA-256 `f66054e712457122414d362e091b2d9b9ef01c7976e38463531d434bca6a73e8`,
and raw saved image/ISO/firmware and execution receipts. Independently recomputed
all **15 receipt bindings**, all **26 staged payload hashes and modes**, and
the four complete prepared artifact hashes/lengths/modes: no mismatch. The
entire immutable base image still matches its authenticated acquisition pin.
No image parser, ISO tool or VM command was run by this reviewer.

The exact prepared receipt is
`1ca2038855a0dfcf533eda000e3eeeb8ee16108a0ee40c9d440cdc02c8eaf7be`;
the inspection index is
`ccf964a26ef38c683948d790bc5a61a8d6a390451fa8683bc5b1f6dd33223763`.
The original source-bound preparation gate is mode 0600. Saved controller
exit is **0**, with empty stdout/stderr; recorded PID 521246/session 98223
are reported terminal by the operator. This review inspected those receipts,
not live host process state.

Saved backing-chain output identifies exactly two qcow2 nodes: the new 16 GiB
overlay and the exact owned authenticated vendor base with 3.5 GiB virtual
size. The base has no external backing/data-file/encryption entry; both report
clean metadata. The recorded firmware descriptor matches the selected raw
OVMF code/vars pairing and explicitly lacks Secure Boot. This establishes the
prepared image metadata and firmware scope, not guest filesystem health or boot.

The 651,264-byte read-only ISO hash and setup/payload/source-manifest bindings
match. Read the recursive ISO comparison output: 45 mode, 46 UID and 46 GID
normalization rows, plus the retained `Differences detected` summary. There
are no other difference categories or reported missing/content differences.
Those expected Rock Ridge changes are not represented as identical metadata.
The console credential was checked by mode/owner metadata only; no credential
or raw password-bearing seed content was exposed during this review.

Preparation recorded 7,357,407,232 bytes MemAvailable and 121,208,365,056 bytes
free disk, with zero recorded pressure averages. Its argv binds UUID
`4e3a2c5d-eafb-4242-8cb7-6327811bf383`, two vCPUs, 2 GiB RAM, private disks,
firmware and ISO, private sockets and `-nic none`. No guest/native command or
policy result follows from preparation. Launch still requires fresh checks and
the revised graceful-shutdown controller review below; the initial run is
limited to boot/status/login observation and shutdown, with no guest worker,
baseline or native package execution.

## Revised shutdown and combined first-boot recommendation

**PASS for the bounded first-boot bundle:** accepted prepared receipt
`1ca2038855a0dfcf533eda000e3eeeb8ee16108a0ee40c9d440cdc02c8eaf7be`,
unchanged launch controller `dce4ebac…`, and revised `control.py` SHA-256
`368e5ccdb3048c29e73debe460f2ff13f441f28e78ae9dbbf9fcb54e428d47f5`.
This closes the earlier missing graceful-terminality procedure **for initial
launch, read-only status, normal-login probe and `shutdown-firstboot` only**.
It does not clear guest setup, inspect/baseline workers, native packages or
later lifecycle stages for this initial run.

Read the full v3 shutdown path and exact v4 correction. All **6 bindings** in
`review-bindings-v4.json` match; that manifest's SHA-256 is
`38dc992f7b4e31cce7f0d599f1b02870f25d2c046879412a5c77b41cd6e4e386`.
The saved updated fake-protocol test log records **9 passing tests**. The new
test checks failed/degraded terminal cleanup while preserving error evidence
and `qualification:false`, and refuses active/running/unknown states. Tests
were read, not rerun. The author records a failing regression before the fix;
the retained old predicate independently confirms why those terminal-error
inputs were previously refused.

Root identified that v3 wrongly required a successful clean cloud-init run
before graceful cleanup. V4 separates successful qualification from terminality.
It accepts only the documented exact status/extended-status/exit tuples for
clean done, degraded done, failed done or disabled, with a terminal null stage
(disabled may omit the stage). Running, unknown, inconsistent or active-stage
results still refuse. Failure evidence remains in the receipt; successful
cloud-init is a separate flag, and cleanup eligibility never qualifies Git.
This resolves that concrete overconstraint without disabling cloud-init or
changing target policy.

The shutdown action requires its own source/root-bound gate and explicit
operator corroboration that this is first boot, all assigned guest commands
are terminal and no native package actions were issued. It obtains a fresh
normal-console record with two package-process-name scans and rejects active
package processes or unreadable scan entries. Failed idle checks retain their
transcript and send no powerdown request. These samples are evidence, not a
reservation against later timers; they are sufficient only within the stated
no-package first-boot scope and ordinary graceful guest shutdown semantics.

Immediately before shutdown it rechecks the recorded PID/start time and QMP
UUID/name. It records exactly one typed `system_powerdown` request and response
or response uncertainty, then observes the original process without deadline,
`quit`, reset, kill or automatic retry. An uncertain response requires observation
of that same VM. The launcher retains the actual QEMU exit status; the shutdown
observer does not invent it from PID disappearance or a zombie. The global
claim remains for explicit reconciliation after terminal evidence review.

**Recommendation:** proceed with the single prepared UUID's bounded first boot
under the exact current action gates and fresh resource/identity checks. Preserve
all boot/login/shutdown failures, including the accepted absence of QEMU stderr
under DEVNULL. Stop for review if actual status/schema or process observations
differ; do not bypass a refusal or force termination. Independent result review
is still required. No native-policy acceptance, support tuple or broader
newcomer milestone completion follows from this executable readiness verdict.

## Actual firstboot checkpoint and native helper diagnosis

**Accepted as partial fixture evidence; cleanup remains incomplete.** Reviewed
firstboot report SHA-256
`8cd4b69d892d45f7faa6009a53bfbca7f875b18f700583306b29e598ccd4320e`.
Independently rehashed all 10 bindings in checkpoint 01 and all 10 bindings in
checkpoint 02. The latter is
`251267d5aa69acf3b37bbf3652cb5604822669272c4c72a0a0932be3d5bf5bb4`.
Read the saved successful login, refused shutdown and all three diagnostic
captures, including the captured native helper source. No VM contact or
reviewer runtime probe occurred.

The normal PAM login receipt supports UID/loginuid 1000 on `/dev/ttyS0`, the
exact prepared UUID, Ubuntu 24.04.5 with its own kernel `6.8.0-147-generic`,
AppArmor among active LSMs, and clean terminal cloud-init. Git command lookup
failed; this does not replace native package inventory. The login shell was
unconfined; this does not prove loaded profile attachments, path labels or Git
policy behavior. Getty timeout and passive-observation failures remain saved.
No setup/worker or Atlas native package installation was performed.

The v4 guard correctly refused PID 615's `unattended-upgr` name before issuing
ACPI. The later diagnosis supports a more precise distinction: exact argv
`/usr/bin/python3 /usr/share/unattended-upgrades/unattended-upgrade-shutdown
--wait-for-signal`, root UID, start time 12436, native service MainPID 615,
matching cgroup/ExecStart, native package `unattended-upgrades`
`2.9.1+nmu4ubuntu1`, no children in either observed thread and no held locks.
The root-owned helper's bytes hash to
`8fbf4e278c4ad457e82cc05586631b1a0550dd9d10892a70487ef74c623066e0`.
Its source waits for shutdown and conditionally starts upgrades only when its
native `InstallOnShutdown` expression permits them. The saved native
`apt_pkg.init_config()` / `find_b(..., False)` query returns false. These facts
support a waiting helper rather than an active transaction at those samples.
`/proc/615/exe` remained unreadable with `PermissionError`; no executable-link
proof or privileged inspection is claimed.

This evidence justifies review of a separate, tightly bound guard correction;
it does not itself exempt all similarly named processes or authorize another
runtime attempt. Fresh exact identity/unit/config/child/lock checks must still
precede any single graceful ACPI request, and active/unknown peers must refuse.
The original QEMU PID 523061, start time 1176967, supervisor session 60548 was
still live at this saved checkpoint. No terminality, shutdown success or Git
qualification is inferred.

## V5 exact-helper correction: scoped executable PASS

**PASS for one fresh-gated graceful cleanup of the same firstboot VM only.**
Reviewed separate `host-draft/control-v5.py` SHA-256
`5820216fb0aadfba2a2e9034dd6b1103ec4b2866f465079d1d89ce9e5a2af3fa`.
All nine file bindings match `review-bindings-v5.json`, whose SHA-256 is
`e062e431494698e959bc72af2bd7fee11e20c4083062f209e8a354b9aaf78c52`.
Preserved `control.py` remains `368e5ccdb3048c29e73debe460f2ff13f441f28e78ae9dbbf9fcb54e428d47f5`;
the imported `host.py` remains `dce4ebacbfae46f158717e38e797696679f2c52c26d54a134124f7eb573b23cf`.
Read the complete candidate, its diff from v4, tests, notes and saved RED/GREEN
receipts. No reviewer test or guest/host runtime probe was executed.

One concrete pre-freeze finding is resolved. The collector's `query()` function
was overwritten by the cloud-init subprocess result, causing both helper
samples to fail with `TypeError`. The minimal `cloud_query` rename preserves
the callable. The new regression executes the actual embedded collector with
all OS, filesystem, native subprocess, APT and time boundaries stubbed; its
saved RED shows that exact failure. GREEN records four passing tests, including
seven expected native read-only calls, two complete helper records and their
successful eligibility parsing. Removing a textual `apt-get` prohibition from
the test is sound: that string is an intentional process denylist entry, while
the collector stub rejects every unexpected native command.

Eligibility is bound to UUID `4e3a2c5d-eafb-4242-8cb7-6327811bf383` and the
observed helper PID 615/start 12436, root UID/parent, exact argv, cgroup, native
unit/ExecStart, package ownership/version, root-owned script hash/mode and APT
library hash. Two fresh samples require that this is the only matching
package-related process, every observed helper thread has no children,
native lock files have the expected metadata, `/proc/locks` is empty and
native `InstallOnShutdown` is false. Unknown reads, changed identities,
children, locks, active transaction peers or enabled/unknown shutdown upgrade
configuration refuse. The normal-UID executable-link `PermissionError` stays
explicit and is not turned into an executable verification claim.

The diff leaves action/root/source gates, original QEMU PID/start and QMP
UUID/name checks, console serialization, bounded serial evidence, cloud-init
terminality, single recorded `system_powerdown` and observation without
forced quit/kill/deadline fallback intact. The operator must use a fresh gate
bound to this separate v5 file and corroborate terminal assigned commands and
no native package actions. A new refusal preserves evidence and the same VM;
it is not permission for automatic retries or weaker predicates. Snapshots
remain evidence rather than a reservation against future timers.

Verdict: Ship this narrowly scoped cleanup correction. No unresolved review
finding. Actual ACPI response and the original launch supervisor's terminal
receipt remain to be reviewed; tests and PID disappearance alone cannot claim
the QEMU exit status. This PASS authorizes no setup, cache preparation, Atlas
lifecycle, native-policy qualification or tuple promotion.

## V5 runtime refusal and V6 minimal API correction

The v5 executable PASS above is **superseded** by actual runtime refusal and
the corrected v6 reviewed here. V5 token
`258268b4250e2dad22588f7556906d8a` retained two `helper:TypeError` errors and
refused before powerdown. Its console SHA-256 is
`6c0e08df707d67ea1d3ffdb97e4ebcc8484d18d59ea66242bf33cd9b327437ee`.
The earlier stub incorrectly permitted a no-argument `apt_pkg.config.clear()`.
This review did not catch that API mismatch before v5 execution; a stub pass
was not installed-library proof. The failure remained safe and preserved.

The actual read-only API diagnostic token
`78a9581d2366451144b20687d7746a0b`, console SHA-256
`070cb6d9f7976406afecaa7d1d1a41f5b227c292bc521551b97ed8af91c16789`,
shows `clear(key: str)` and the exact no-argument TypeError. Native
`init_config()` / `find_b` still returns `InstallOnShutdown=false`.
Context7 lookup did not expose the Python binding documentation; the
[maintainer API reference](https://apt-team.pages.debian.net/python-apt/library/apt_pkg.html#apt_pkg.Configuration.clear)
independently confirms the required key argument and configuration initialization.

**Scoped V6 PASS.** `control-v6.py` SHA-256 is
`db3fa00444e5b14be9b37de27ba050fe98664b260a614bf0cd54ae17d6e3a475`.
Its sole source difference from preserved v5 removes `config.clear()` and
retains `init_config()`, matching the packaged helper and previously successful
actual diagnostic. No eligibility predicate or runtime action changes.
All ten `review-bindings-v6.json` entries match; manifest SHA-256 is
`63152d174fdc3fea2f97b26e27bb01abbec040ffea988b0a5e3ba657ff4e9d23`.

The corrected stub requires `clear(key)`. Saved RED reproduces the actual two
helper TypeErrors; GREEN records four passing tests after deletion. The actual
embedded collector still must make seven exact native read-only queries and
produce two complete helper records, now with no clear call. Tests were read,
not rerun. The prior exact-UUID/PID/start/helper/unit/package/config/child/lock
requirements, fresh source-bound gate, terminal commands, no native package
actions, QMP identity checks and single graceful ACPI path are unchanged.

Verdict: Ship v6 for one fresh-gated same-VM graceful cleanup attempt. Any new
unknown still refuses and preserves the VM. Actual request/response and original
supervisor terminal evidence remain required; no lifecycle or support claim
follows from this correction. No reviewer runtime action was performed.

## Actual firstboot graceful closeout: accepted

**PASS for fixture firstboot identity and graceful cleanup only.** Final
operator report SHA-256 is
`ea0a7da571b7231172b0b55da33a16e83ce74029d9e891c1c3ca2e44f5e4cb7c`;
`firstboot-final-checkpoint.json` is
`9c2a8ae05f3d7f8445fe8be4f6d89f5ca6749e0c049af8a33f02bb09c1e5cb9f`.
All 19 checkpoint bindings independently match. Review was limited to saved
final receipts, their source/gate bindings and report; no live probe or repeat
media/code qualification was performed.

V6 token `dea242d9204291d299369a1bb6050c4b` contains two fresh complete helper
samples matching the reviewed PID/start/argv/unit/script/package identity,
`InstallOnShutdown=false`, empty thread children and locks, no scan errors and
clean terminal cloud-init. Its console hash matches its JSON receipt. The
fresh gate binds v6, the prepared root and completed probe, and corroborates
terminal assigned commands with no native package actions. Qualification
remains false.

There is exactly one saved powerdown request, for UUID
`4e3a2c5d-eafb-4242-8cb7-6327811bf383`, bound to that idle proof and gate. QMP
acknowledged `system_powerdown` with `{}`. The original launch supervisor's
`boot/terminal.json` SHA-256
`23ced9cba127293c23f87645137fda26bedbd8680479ca83cd237c468913ddaa`
records original QEMU PID 523061 and exit 0; the global claim terminal receipt
agrees. The original wrapper and shutdown observer also recorded exit 0.
Saved actual-host terminal inspection records QEMU 523061, supervisor 523059
and observer 538549 absent. The unavailable old tool-session lookup was not
used as exit evidence. V4/v5 refusals remain preserved, and the runtime claim,
sockets and evidence were not recycled.

This closes the bounded firstboot stage. No forced quit/kill, restart or policy
weakening is evidenced. Root/nonroot native-policy baselines, package/cache
feasibility, actual Atlas Git lifecycle, profile/path-label behavior and all
support-promotion decisions remain separate uncompleted work.
