# Git and SSH qualification scope review

Date: 2026-10-29. Independent planning review; no implementation, tests,
network requests, host changes or compatibility entries made. Read the current
AGENTS, architecture, plan/progress, RFC-0039, applicable Git/SSH RFC sections,
module hooks and README contracts. This report defines evidence boundaries;
it does not qualify either module.

## Decision and normative gates

Clean official distro containers with real native packages and an actual
unprivileged user can substantiate the package and user-file lifecycle behavior
they execute. Neither accepted RFC-0039 nor the Git/SSH module contracts impose
a universal booted-VM requirement. Conversely, container success is not proof
of an installed desktop, the target distribution's kernel security policy, or
the entire newcomer milestone.

The following gates remain unchanged:

- **Exact platform and complete lifecycle:** RFC-0039, lines 116–138 and
  154–158, requires sequential module qualification, actual package/source/path/
  service/security checks, clean real Fedora and every named release and
  architecture, the full applicable lifecycle matrix, and reviewed records
  before enabling any tuple. Detection and mock tests are insufficient.
  `docs/module-authoring.md:190–228` repeats these requirements. Query and
  transaction helper evidence alone does not meet them.
- **Ownership and recovery:** RFC-0039, lines 49–63 and 92–105, preserves
  independent read-only/backup behavior, unmanaged success versus owned broken
  failure, legacy markers, foreign/malformed marker refusal and recoverable
  interrupted state. No package presence becomes Atlas ownership.
- **Git integration:** RFC-0001 §6 (`:276`) requires actual Fedora integration;
  §11 (`:333`) requires fresh install and repeat behavior. Its errata (`:344`
  onward) makes user overrides authoritative and limits remove acceptance to
  the hook, because no platform remove verb exists.
- **SSH acceptance:** RFC-0004 §11 (`:1142–1151`) explicitly requires clean
  Fedora **and** pre-existing-key acceptance with real `gh`, GitHub and GPG.
  An offline run cannot close that requirement. RFC-0038 validation steps 3–6
  (`:220–235`) additionally require synthetic identities, real encryption,
  recovery/failure/secret checks and a recorded real Fedora rehearsal.
- **Product milestone:** `AGENTS.md:3–20`, `docs/architecture.md:10–20`, and
  `plan.md:5–17,86–108` retain fresh Linux setup, verification, repeats,
  recovery and appropriate desktop/session evidence. `progress.md:79–81`
  records module qualification and the newcomer journey as still open.

## Per-module evidence matrix

| Module / claim | What a clean official container can establish | What remains outside that evidence |
| --- | --- | --- |
| `core/git`: native installation and user configuration | Actual approved repository/package/path resolution; real root and non-root sudo transaction paths; public CLI install → verify → doctor → status → second install; fresh/external/managed/broken states; identity set-if-unset, include precedence, user overrides and preservation; permissions, locks, interrupted writes and recovery; update, hook-level remove, no-op backup/restore. Run file operations as a genuine unprivileged user with disposable HOME, not root with a renamed HOME. | No current Git hook manages a daemon or desktop session (`modules/core/git/module.sh:268–399`). Thus no Git-specific service/session VM gate follows from this contract. A container does not prove native host SELinux/AppArmor confinement, default home labels, login provisioning, graphical credential integration, or the final installed-workstation journey. Credential helpers/signing are outside RFC-0001 §3. |
| `core/ssh`: local client/identity/recovery lifecycle | Actual native client/GPG packages; the full public CLI lifecycle above; no-key opt-in behavior, synthetic external keys left byte-identical, explicit synthetic import/generation, manifest binding/divergence, pinned Atlas known_hosts, POSIX permissions and failures; update; real local encrypted backup, backup-verify and restore, conflicts, repeat no-op, cold-cache passphrase checks, bounded staging and cleanup. Actual tmpfs must be verified for backup-verify. | A shared-kernel container does not prove the target's native SELinux/AppArmor enforcement or home/staging labels, host swap behavior, or desktop agent/session behavior. RFC-0004 §3 (`:88–96`) excludes ssh-agent lifecycle and inbound SSH/server management; do not invent sshd/systemd/desktop-agent acceptance as a core/ssh implementation requirement. No remove hook exists. |
| `core/ssh`: optional GitHub registration/connectivity | A separately scoped, authorized real-service exercise can run from a container using disposable identities and real gh/GitHub; a VM is not intrinsically needed for an outbound client operation. It must exercise actual registration/idempotency and preserve the explicit offline-success behavior. | No network-disabled or mocked run satisfies RFC-0004 §11's real GitHub acceptance. This review performs none. Encrypted-key connectivity is intentionally not tested by the module, and must not be claimed from backup recovery or agent availability (RFC-0004 `:793–805`; RFC-0038 `:13–34`). Backups/private keys must never be uploaded. |

## Booted-system boundary and recommendation

Use a booted installation of the exact target release (VM or physical machine)
when validating that release's active SELinux/AppArmor policy, default labels,
login/session behavior or installed services. Use an actual desktop session
for graphical/session integration and the final newcomer journey. A headless
container using the host kernel cannot certify those behaviors merely because
its os-release and package database identify the desired distribution. A VM
without the relevant native policy/session enabled would also be insufficient.

For Git and SSH, review the concrete package transaction and all file/process
paths to decide which native-security behaviors are applicable; record why
service/session checks are inapplicable where the module does not manage them.
Do not mark an applicable but untested security behavior N/A, disable native
security/signature checks to obtain a pass, or treat POSIX mode assertions as
SELinux/AppArmor coverage. Unresolved applicable checks keep support approval
open. RFC-0039's native defaults and trust gate still applies.

Proceed with per-module real container lifecycle validation after bootstrap,
one module at a time. Record image digest, actual packages/versions and trusted
sources, exact tuple, shared host kernel, UID/privilege path, commands, outcomes,
source revision, and exclusions. Review the completed matrix before any tuple
entry. Preserve the separate booted-system/newcomer milestone work; do not
rename the overall goal as adapter or container qualification.

**Architecture conflict: none in this evidence split.** It changes neither
hooks, ownership, support declarations nor accepted gates. Weakening SSH's
real-service acceptance, adding agent/server management, or substituting
query-only evidence for complete qualification would not be justified by this
review and would require resolution under the normative RFC process.
