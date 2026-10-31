# RFC-0039: Linux portability

Status: Accepted (2026-10-27; user authorization conditional on independent reviewer PASS)

## Decision requested

Approve a staged extension of Atlas beyond Fedora, beginning with explicitly
qualified Debian and Ubuntu installations. Arch and openSUSE are subsequent
qualification targets, not promises of support. No distribution, release,
architecture, module, or installation method is supported until its evidence
and compatibility entry are reviewed. The user authorized proceeding after an
independent review passed; that review passed on 2026-10-27.

## Motivation and observed constraints

The architecture currently specifies the Fedora base system as a runtime
dependency. `internal/os.sh` identifies Fedora, installs through dnf, and uses
RPM for package presence and file ownership. `bootstrap.sh` installs Git with
dnf. `core/git` and `core/ssh` directly request dnf packages; development
modules also guard Fedora, pin `/usr/bin` paths, and record Fedora package
sources in markers. Ghostty owns a Fedora COPR repository; Claude owns an RPM
repository and signing-key workflow. Desktop modules depend on Fedora packages,
services and desktop integration. Merely replacing a package command would
misrepresent support and can misinterpret existing ownership.

On 2026-10-27, `rg -l 'os::is_fedora' modules` found 24 files;
`rg -l 'os::is_fedora|/usr/bin/|dnf|rpm|COPR|copr' modules` found 47.
The latter is a broad audit indicator, not a count of incompatible modules.
`internal/runner.sh` currently maps install to check/install/verify, status
to check, doctor to verify, and the remaining lifecycle verbs to like-named
hooks; it resolves dependencies before running module subshells.

## Compatibility and lifecycle

Propose an explicit, versioned compatibility declaration per module and
platform, reviewed with that module's RFC. Identify platforms from trusted
`/etc/os-release` data without executing it; match explicit IDs and release
constraints, not a guessed `ID_LIKE` fallback. Missing, malformed, ambiguous,
or unqualified identity is unsupported. Do not infer a platform from an
installed package manager. A module may be qualified for one distribution and
not another in the same family.

The runner must preflight the complete resolved selection, including
dependencies, before hooks for install, update, activate or deactivate. An unsupported explicit selection or
default/all selection fails with exit 5, identifies every unsupported module and
platform, and performs no module mutation. This avoids a silently partial
install. Qualification of a subset does not make the whole workstation
supported. The proposed verb behavior is:

| Verb | Selection and behavior |
| --- | --- |
| install, update, activate, deactivate | Resolve dependency closure, then reject all unsupported members with exit 5 before any module hook. |
| verify, doctor | Run module verify hooks: unmanaged state succeeds; owned state must be checked and fails if broken or its backend cannot be verified. |
| status | Run module check hooks; an unsupported or unverifiable owned state must not be reported installed or healthy. |
| backup, restore | Run their module-specific ownership, artifact and runtime-dependency checks independently of installation qualification; preserve their own conflict rules. |

The runner does not introspect generic ownership markers. Each module implements
the read-only distinction using its existing state and reports an unverifiable
owned installation as failure; metadata alone never certifies health. Backup
and restore portability is governed separately by the applicable module and
backup RFC. There is no currently exposed remove verb; a future remove contract
requires its own accepted architecture decision.

## Proposed platform boundary

Keep the runner independent of module internals. Extend `internal/os.sh` or a
small sourced platform adapter with these accepted contracts. Existing RPM
helpers retain their names and output:

| API | Contract |
| --- | --- |
| `os::platform_detect` | Print ID, VERSION_ID, architecture and flavor as tab-separated fields; return 0, or 1 with no stdout on invalid identity. |
| `os::native_pkg_probe <native-name>` | No stdout; return 0 present, 1 absent, 2 for backend or query error. |
| `os::native_pkg_owner <absolute-path>` | Print native identity and newline, return 0 if owned; no stdout and 1 if unowned, 2 on error. |
| `os::native_pkg_install <native-name>...` | Require names; return 0 on success, 2 on failure; invalidate caches after every attempted transaction. |

Native names, approved source and paths remain module-local, selected by an
explicit platform case. This boundary does not translate arbitrary names or
assert equivalent package provenance. Package ownership is evidence about a
file, never Atlas ownership. Absence, query errors, unexpected output and
backend unavailability must not be confused with a healthy managed install.
Probe errors must never be cached as absence. Privileged calls follow the existing explicit failure and
logging conventions; no shell evaluation of release or package data.

RFC-0028 remains normative for Fedora until superseded: presence cache is
module-subshell-local, never populated in the parent, owner queries are not
cached, and every transaction invalidates presence unconditionally, including
failure. Adapters must preserve those properties; no persistent cache or
command-substituted mutator. Existing Fedora `os::dnf_install` callers remain
compatible during migration. No direct backend mutation may bypass invalidation.

## Ownership, migration and rollback

Keep existing Fedora markers readable with exactly their current meaning. New
markers record a schema version, qualified platform, package source and native
identity only after validating the installation; transitional state remains
recoverable. An existing marker for another platform, malformed marker, or
unrecognized schema is a conflict: report and stop without overwriting, adopting,
or deleting anything. Define migration per module and test interrupted writes,
rollback and repeated execution. Package existence, a binary in `PATH`, or an
OS upgrade never grants Atlas ownership. Installation failure may have changed
the system package database; invalidate cache and retain accurate recoverable
state, without removing packages or user data as compensation. Remove remains
limited to resources that the module can prove Atlas owns. Backups and restore
retain their existing ownership and conflict rules.

## Bootstrap and module qualification

Bootstrap must detect an explicitly supported platform before any package
transaction, install Git using its reviewed native backend, and otherwise stop
with a manual recovery instruction. It must also work when Git is already
available without falsely claiming that the rest of Atlas is supported. Test
root and non-root privilege paths and failed or partially successful package
transactions. No new runtime framework or parser is required.

Qualify one module at a time: `core/git`, `core/ssh`, Python, uv, Node, pnpm,
Claude and Codex, then other development and desktop modules. Confirm native
package names, trusted source, binary paths, service and security behavior on
each actual release before enabling an entry. Fedora COPR, RPM signing keys,
systemd assumptions, and desktop-specific configuration require their own
module decisions; no automatic repository or security-policy weakening is
allowed. Some modules may remain explicitly unsupported indefinitely.

## Validation and release gates

Before code, define tests for exact and unknown platform IDs, malformed release
data, unavailable backends, selected dependency closure, unsupported default
selection with zero mutation, native query success/absence/error, path owner,
cache isolation and invalidation after successful and failed transactions.
For each module cover fresh, external/unmanaged, managed healthy and broken,
repeat install and verify, marker mismatch, interrupted install, permissions,
update/remove/backup/restore where applicable, and Fedora regression. Run Bash
syntax checks, `git diff --check`, module validation and full suite. Qualify
with clean real Fedora and each explicitly named target release and architecture,
including fresh install, verify, doctor, status, second install, and failure
recovery; record versions, commands and outcomes. Mocks do not substitute for
real system qualification. Unavailable real systems block support claims, not
documentation of the limitation.

## Review questions

The module declaration is an optional indexed Bash array `MODULE_PLATFORMS`
of exact `id:version_id:arch:flavor` tuples. Absent metadata preserves legacy
Fedora behavior without claiming qualification; an empty array supports no
platforms. Fields are lowercase `[a-z0-9][a-z0-9._-]*` tokens. Architecture
comes from `uname -m`. Flavor is `mutable` for an explicitly identified regular
installation with its expected native package database and backend available,
unless `/run/ostree-booted` exists, `rpm-ostree` reports a booted deployment,
or a known transactional/read-only system layout is detected. Such systems and
non-native package layouts are unsupported. Detection is a practical safety
gate, not proof against a deceptive or unusual host; real-system qualification
is still required. Malformed or duplicate release fields fail detection. For example,
`MODULE_PLATFORMS=('debian:13:x86_64:mutable')` illustrates syntax, not support.
Each enabled tuple requires a reviewed qualification record with module, tuple,
source, lifecycle matrix, commands, date and real-system results; candidates do
not enable support. Restore artifact compatibility is a separate module decision
from host support. Native security defaults, signatures and repository trust
remain mandatory on every target.

1. Approve fail-before-mutation behavior for unsupported selections and the
   proposed compatibility declaration, including read-only reporting?
2. Approve the platform/package boundary and RFC-0028 cache constraints?
3. Approve marker compatibility and per-module qualification rather than an
   automatic migration or broad distribution-family claim?
4. Which exact distribution releases and architectures will maintainers fund
   and test before declaring each support entry?

## Acceptance test examples

1. Valid exact identity selects an explicitly declared tuple; another release or
   architecture does not, even with the same `ID_LIKE`.
2. Duplicate or malformed `ID`/`VERSION_ID`, missing fields, and an ostree boot
   yield unsupported detection without evaluating release-file contents.
3. An absent declaration permits legacy Fedora behavior without a qualification
   claim; an empty declaration rejects it.
4. A supported selected module with an unsupported dependency causes exit 5
   and zero hooks, as does an unsupported member of a default selection.
5. Package probes distinguish present (0), absent (1), and backend error (2);
   an error is never cached as absence; owner output distinguishes no owner.
6. A failed package transaction flushes cached presence, and a sibling module
   does not inherit a result populated in another module subshell.
7. Verify on a never-installed module succeeds; verify on owned broken or
   unverifiable backend state fails, including on an unsupported host.
8. An incompatible marker is not overwritten or adopted; interrupted writes
   and repeated operations preserve recoverable state.
9. Backup and restore apply their own artifact and ownership checks even when
   the installation compatibility declaration does not match the host.
