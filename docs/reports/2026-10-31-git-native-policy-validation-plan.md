# Git native-policy applicability and validation plan

Date: 2026-10-31. Independent planning review of saved source, reports and
receipts, with primary documentation consulted for policy semantics. No runtime,
test, VM, package operation, media/package download or host configuration change
was performed. Official documentation was fetched as recorded below.
This is neither an execution harness nor execution approval. No Git tuple is
qualified or promoted. Root owns the trackers and final acceptance.

**Decision:** native-security acceptance remains open for each of
`fedora:44:x86_64:mutable`, `debian:13:x86_64:mutable`,
`ubuntu:24.04:x86_64:mutable` and `ubuntu:26.04:x86_64:mutable`.
The missing evidence is the actual target's process policy and file operations
under its normal booted defaults. Git needs no invented daemon, desktop agent,
credential-helper or signing test. The existing headless lifecycle results
remain useful and need not be discarded or renamed as native-policy proof.

## Contract and evidence boundary

This assessment follows AGENTS.md, architecture, conventions, module-authoring,
CONTRIBUTING, RFC-0039's qualification/security gates, RFC-0001 including its
errata, the [scope review](2026-10-29-qualification-scope-review.md), and the
[Git qualification plan](2026-10-30-git-real-qualification-plan.md).
The four root and four nonroot matrices have accepted reports. All four
package-failure roles, including Ubuntu 26.04's final report, are now accepted
by root. Together with the four inventories, all 16 planned headless roles have
accepted scoped evidence. The sole operator is doing read-only closeout. This
review does not independently re-audit every assertion.

Directly read saved root `native-install.inspect.json` receipts under
`.local/state/atlas/git-qualification-20261030-r3/roles/` identify **all four**
process labels as `container_t`, mount labels as `container_file_t` with distinct
MCS categories, empty `AppArmorProfile` and no `SecurityOpt` override. Ubuntu
26.04's saved `collected/native-install/shared-kernel.txt` identifies the shared
Fedora `7.2.11-200.fc44.x86_64` kernel. Fedora's saved `native/repeat-after` records
bytes, mode, UID/GID and inode at `/qualification-home/root/cases/...`, not native
home-policy labels. These are concrete reasons that container isolation and
POSIX preservation cannot establish target SELinux/AppArmor behavior. An empty
container AppArmor field says nothing about a normally booted Debian or Ubuntu.

## Actual process and path surface

The following are source facts, not observations from a booted target:

| Surface | Implementation and paths | Policy consequence |
| --- | --- | --- |
| Native package acquisition | `module.sh:304–307` requests only `git` through `os::native_pkg_install`; `internal/os.sh:347–381` executes `dnf install -y git` or `apt-get install -y git`, with ordinary sudo when nonroot. | Include the actual native transaction, its package scripts/dependencies, sudo transition and repository/trust defaults. Do not infer an unconfined transaction from an unconfined Git client. |
| Native runtime selection | `state.sh:24–58` resolves Git and validates `/usr/bin/git`; Fedora checks `git-core`/`git-core.x86_64`, Debian/Ubuntu `git` with accepted native identities `git` or `git:amd64`. | Observe actual installed executable label/profile and its execution from the fixture login context. Native owner association alone is not policy or authenticity proof. |
| User configuration | `module.sh:12–25,168–217` selects `$HOME/.gitconfig`, XDG `git/config`, or explicit `GIT_CONFIG_GLOBAL`; a supported symlink resolves to a safe user-owned real target. Fragment is `$ATLAS_CONFIG_HOME/git/gitconfig`, normally `$HOME/.config/atlas/git/gitconfig`. | Cover the normal home and XDG locations, supported symlink destination and explicit alternate path. Both logical and resolved paths matter; arbitrary administrator-customized paths are not automatically qualified. |
| Atomic writes and reads | `module.sh:219–259,298–354` creates `.atlas-gitconfig.*`, `.atlas-git-query.*`, fragment `.gitconfig.*`, global `.lock` and marker `.lock`. It validates staged includes, optionally lets Git create candidate locks while setting synthetic identity, then publishes with `mv -fT`. Removal rewrites global config and unlinks the fragment/marker. | Inspect create/read/write/rename/unlink and retained file context. `chmod --reference` preserves POSIX mode, not a demonstrated SELinux label. Same-directory staging avoids cross-directory moves but does not prove temporary-name and final-name policy equivalence. |
| State, input and logging | `state.sh:131–138` publishes `core-git.tmp.*` to `$ATLAS_STATE_DIR/installed/core-git`; `env.sh` reads optional `$ATLAS_CONFIG_HOME/atlas.env`; `log.sh` creates/appends `$ATLAS_STATE_DIR/logs/atlas-<date>.log`. Native query capture uses `${TMPDIR:-/tmp}/atlas-native.*` (`os.sh:182–208`). | Check state/log/input traversal and native temporary-directory permissions under actual policy. Logs are best-effort in the implementation: CLI success alone does not establish that the expected log exists. |
| Local Git use | Health invokes selected Git for version/config reads; the existing real matrix includes a disposable `git init`. External-source cases use a copy of native Git. | Recheck actual config consumption and local init under the measured domain/profile. External copies have different execution paths/possibly labels; their fixture provenance does not qualify every external vendor. |

The accepted root reports record native Git versions Fedora `2.56.0`, Debian
`2.47.3`, Ubuntu 24.04 `2.43.0` and Ubuntu 26.04 `2.53.0`. Their official native
packages and full transaction inventories are baseline evidence. A future
booted installation must record its own versions and resolver result; these
older rows are not permission to assume identical packages or policy packages.

## Evidence-to-requirement matrix

| Requirement | Applicability and present status | Evidence needed to close it |
| --- | --- | --- |
| Native policy remains at the target's defaults | **Applicable/open on all four.** No disabling, permissive conversion, custom allow policy or trust bypass is authorized by the contract. | Exact OS/kernel/install flavor, policy package versions, effective LSMs, boot policy and before/after enforcement/profile configuration from each booted target. An unavailable policy query is unknown, not N/A. |
| Fedora SELinux process and package behavior | **Applicable/open on Fedora 44.** Container `container_t` is not the normal login, sudo, package-manager or Git context. | Normal fixture login context, executing process contexts/transition evidence for Bash, Git, sudo and native package path; successful applicable journey under default enforcing policy, with time-bounded denial records. An unconfined SELinux domain does not eliminate label requirements. |
| Fedora home and publication labels | **Applicable/open on Fedora 44.** Source contains no label-preservation/default-label operation. This is a concrete unverified risk, not a confirmed defect. | Before/after actual contexts and policy-expected contexts for home parents, globals, symlink target, fragment, marker, logs and native temporary paths. Inspect final published labels after install, identity write, update, recovery and remove. Establish temporary-file creation rules from installed policy or bounded observation. Separately assess preservation of existing user custom labels against ownership and expected final-path semantics; do not assume every nondefault context is wrong. Do not relabel to make acceptance pass. |
| Debian AppArmor coverage | **Applicable/open on Debian 13.** Whether Git, its parent, sudo, APT/dpkg or a helper is confined has not been established for a booted default installation. | Loaded profile inventory/modes, installed profile source/attachments and execution transitions, actual task attributes and relevant denial records. Record inherited profiles too. |
| Ubuntu AppArmor coverage | **Applicable/open separately on 24.04 and 26.04.** Generic Ubuntu defaults do not establish either exact target's active profile set; no cross-release inference. | Same evidence as Debian, separately per release, including the selected sudo implementation. Ubuntu 26.04's accepted container used sudo-rs; verify the booted target's native selection. |
| Per-file SELinux label checks on an AppArmor-only target | **Conditionally N/A**, because AppArmor mediates paths rather than SELinux file labels. The condition is not yet proved for these targets. | First establish the active default LSM/policy baseline. AppArmor path/profile checks stay applicable. If SELinux is also active, evaluate its relevant paths instead of declaring labels N/A. |
| A Git-specific AppArmor allow/deny rule | **Unknown**, not universally required and not presently N/A. Profiles can be absent or inherited. | If actual default parent/exec-chain policy proves the tested processes unconfined with no relevant transition, record “no Git-specific profile applies to this observed default path.” Continue package/helper and system-default checks. Do not install a synthetic profile merely to create a passing test. |
| Git service startup, daemon ports, boot enablement | **N/A for module-managed Git behavior.** No hook manages a service; RFC-0001 is a client/config contract. | Source inspection closes this scope question. Native package-script side effects still belong to transaction observation; unexpected activation is reviewed rather than silently excluded. No `git daemon` or systemd unit test is invented. |
| Graphical credential helper, keyring, signing, SSH agent | **Outside this module's acceptance contract**, explicitly excluded by RFC-0001 §3 or absent from hooks. | No Git-specific claim or test. Desktop/newcomer integration, hardware and later modules remain separate open milestone work. |
| Native denial and recoverability | **Applicable behavior/open integration evidence.** Ordinary fault tests already prove scoped error propagation, not MAC enforcement. | Preserve any real native-policy denial and its failure/retry evidence. Exercise controlled ordinary file refusal and owned-state repair under unchanged policy. No fabricated denial, policy weakening, crash signal, package interruption or power-loss claim is required. |

The policy distinctions above follow Fedora's
[file-context explanation](https://fedoraproject.org/wiki/SELinux/mvcpinstall)
and [move/copy discussion](https://fedoraproject.org/wiki/SELinux/Troubleshooting),
the kernel's [AppArmor description](https://kernel.org/doc/html/latest/admin-guide/LSM/apparmor.html),
Debian's [AppArmor handbook](https://www.debian.org/doc/manuals/debian-handbook/sect.apparmor.en.html),
and Ubuntu's [AppArmor documentation](https://documentation.ubuntu.com/security/security-features/privilege-restriction/apparmor/).
These explain semantics, not the installed Fedora 44/Debian 13/Ubuntu 26.04
policy inventory. Fedora quick-docs returned access denied; no claim relies on
its inaccessible contents. Exact default labels, profiles and transitions remain
empirical questions. In particular, absence of denial messages alone proves
neither confinement nor correct labels.

## Smallest additional real-system journey

Use one isolated booted installation of each exact release, sequentially. A VM
or dedicated disposable physical target is sufficient for this policy scope
when it runs its own target kernel and normal policy; a graphical session is
not necessary for the Git policy delta. Use two clean branches/snapshots per
target to retain genuinely absent-Git root and nonroot package paths. If chosen
media preinstalls Git, it supports reuse evidence only; choose an appropriate
clean official base for the absent case rather than deleting native packages
to manufacture it. Normal installation policy must be documented for that base.

1. Bind source/harness fingerprints to the reviewed candidate and its sole
   four-tuple metadata delta. Record trusted image provenance, exact tuple,
   actual kernel, default policy, filesystems, installed packages and native
   sources. Provision a disposable real login account with its normal home
   labeling. A renamed HOME under `/tmp` is not the default-home test.
2. Record process-policy attribution and initial/default labels without changing
   them. Run unmanaged verify/doctor/status, actual install, verify/doctor/status
   and second install in both clean privilege branches. Prepare native indexes
   explicitly if needed, retaining the known APT prerequisite distinction.
   Record package/trust/label outcomes and repeat preservation.
3. In the nonroot branch, use synthetic preexisting identity/preferences and
   exercise update twice, local `git init`, no-op backup/restore, remove-hook
   twice and unmanaged reads. Add small private path variants for XDG-only
   global, supported symlink/explicit target and the already-reviewed external
   executable copy. For each, bind actual policy paths/labels to the outcome.
   For existing user files, retain the original security context as well as
   bytes/mode. Inventory custom file-context rules separately from ordinary
   pathname defaults. If a custom-label fixture is needed, specify a valid
   disposable target-policy context and review its ownership/preservation
   expectation before setup; do not alter live user labels. No remote Git
   operation, credential, signing or commit is needed.
4. Exercise a held config lock without stealing it; clear only the fixture's
   own lock and retry. Demonstrate owned missing-fragment verify failure and
   explicit update repair. Reuse a reviewed ordinary publication-failure case
   that leaves a pending record, then retry and inspect final labels. If an
   existing shim changes process-policy attachment, label its evidence as such
   and do not use it to prove normal-path confinement.
5. Capture bounded audit/journal intervals, final enforcement/profile/label
   comparisons, package/history preservation where no transaction is expected,
   and cleanup/terminal receipts. Inspect real denials against the exact paths
   and process lineage. A required query that cannot be observed or a label
   mismatch is an unresolved finding, even if `verify` returns zero.

This supplements the accepted exhaustive headless matrix; it does not silently
replace any remaining failure role or final review. Do not repeat every
synthetic marker permutation without a policy-sensitive reason. Conversely,
new source, package-policy differences or a denial require impact review and
relevant reruns. No automatic `restorecon`, `chcon`, `setenforce`, AppArmor mode
change or generated allow rule is an acceptance fix. Stop and review a genuine
implementation issue through the required regression-test workflow.

## Future execution boundary and next read-only checks

No readiness is inferred from installed tools. Root observed sandbox-visible
QEMU/qemu-img/virt-tool and xorriso paths, and no `/dev/kvm` in that view. Actual
host KVM availability/access, working virtualization, firmware/media, storage
capacity, cloud authorization and a suitable physical/desktop target are still
unknown. Software emulation might be possible; neither feasibility nor resource
cost has been measured. This report starts none of them.

Before preparing an executable harness, the next checks are:

1. Read saved environment receipts and inventory metadata for already available
   official installer/base images, hashes/signature-verification records and
   architecture. An existing binary pathname or unverified image file is not a
   readiness result. Do not download media during this read-only phase.
2. Inspect host CPU virtualization flags, kernel/module and `/dev/kvm` metadata
   in the actual authorized host context, distinguishing sandbox visibility from
   host absence. Check the operator's permitted access without changing groups,
   devices, modules, services or policy. Read-only metadata cannot by itself
   establish that a VM launch will work.
3. Read current MemAvailable, CPU availability, filesystem/free-space and
   competing-workload receipts. Wait for the existing sole operator's runtime
   to finish before allocating another workload. Define numeric guest RAM/vCPU,
   disk-growth and retained-evidence limits with host reserves before launch;
   old container capacity receipts do not budget a VM.
4. For any already available booted target, read its identity, kernel/LSM,
   policy inventory/modes, ordinary login-home metadata and mount topology.
   Typical read-only observations are `/sys/kernel/security/lsm`, SELinux
   status/context/default-context queries, AppArmor loaded-profile status and
   task attributes. Missing permissions/tools are recorded gaps. Review precise
   commands and collection scope before running them; these are not a harness.

Future guests must use dedicated disposable disks/accounts and copied allowlisted
source, with host HOME, repository history, credentials, desktop/session buses,
agents and existing disks absent from writable mounts. No shared directories,
clipboard, USB/device passthrough, host network or forwarded ports. Guest-local
system services needed for native boot/policy may run; no host desktop access is
needed. Use a private environment and guest-owned HOME/XDG/runtime paths; clear
desktop and agent variables. Do not add another container-style confinement
layer that substitutes for the target's normal login policy.

Use isolated outbound networking only for the reviewed native package work,
retain signature/CA checks and normal recommendations, and use console/file
transfer without host credentials. Any synthetic admin authentication remains
guest-local. Process/VM termination must never be a package timeout mechanism;
preflight capacity and preserve active transaction handles. Scope shutdown and
cleanup to recorded owned guest identities, preserve evidence, and stop on any
desktop crash notification for isolation review. Cloud provisioning/costs and
hardware changes require a separate concrete decision; none is approved here.

**Recommendation:** retain the completed headless evidence and complete the
read-only closeout and readiness assessment next.
Then review a bounded native-policy harness against this matrix. Native-policy
acceptance, Git tuple promotion and the broader desktop/newcomer milestone
remain separate open decisions.
