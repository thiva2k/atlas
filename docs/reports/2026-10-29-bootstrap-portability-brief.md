# Bootstrap portability — design and RED-test brief

Date: 2026-10-29. Design only. No bootstrap code, package transaction or
qualification was performed for this brief.

## Decision and scope

Implement RFC-0039's bootstrap boundary after the native adapter increment is
reviewed. Preserve RFC-0027's Git transport and self-management ownership model.
Bootstrap prepares Git and obtains a checkout; it does not install modules,
migrate Windows data, choose a desktop or automatically execute cloned code.

Files: `bootstrap.sh`, `tests/test_bootstrap.sh`, a focused bootstrap-platform
test file, `docs/installation.md` and the related README quick-start/requirements
text. A narrow marked-copy parity test may also require markers around the
existing detector in `internal/os.sh`; do not change its behavior or interfere
with the native adapter author's current work. Do not change module markers,
runner preflight or the self-update lifecycle.

The current code installs Git based only on `dnf` existence and always invokes
sudo. It never checks platform identity, and its Git-present branch bypasses
platform checks entirely. It prints stale `./atlas install` guidance. Existing
tests cover launcher/marker ownership but not these platform or privilege cases.

## Standalone platform detection

Keep the bootstrap download self-contained. Embed a clearly marked copy of the
reviewed platform detector functions from `internal/os.sh`, with that file named
as the canonical source. Copy only the detector and its private dependencies,
not the package inventory/owner/cache implementation. Add a contributor test
that compares both marked blocks byte-for-byte and fails when they drift.
Maintainers update the copy alongside a reviewed detector change. This is a
bounded distribution copy, not a generator framework or second parser design.

This reuses the already reviewed no-evaluation release parser, native-layout
checks, immutable/initrd guards and writable-mount checks. Its existing bounds
and conservative rpm-ostree limitation must remain identical. Do not add a
production environment override for the release-file path or qualification
decision. Do not source `/etc/os-release`, use `ID_LIKE` as authorization,
download another script to execute, or source an existing checkout's helpers
before validating it. Git must not be needed to make this decision.

After detecting one valid four-field identity, match a separate, exact
**bootstrap-qualified** tuple table. Proposed targets for validation are
`fedora:44:x86_64:mutable`, `debian:13:x86_64:mutable`,
`ubuntu:24.04:x86_64:mutable` and `ubuntu:26.04:x86_64:mutable`.
These are candidates, not approved entries. Do not use ranges or other
architectures implicitly. An enabled bootstrap entry requires its own reviewed
real-bootstrap evidence; it enables no `MODULE_PLATFORMS` entry.

The gate runs before checking whether Git exists and before package, clone,
launcher or marker mutations. Unknown, invalid, immutable, read-only or
unqualified platforms return unsupported status 5 with a plain-language reason
and a link/path to installation support information. Do not tell an unsupported
user that manually installing Git will make the rest of Atlas supported.
`--help` remains available without platform checks or writes; invalid arguments
return usage status 2 before any mutation.

## Fixed Git transaction

Bootstrap only needs the fixed package name `git`. It does not provide a generic
package API or query/own arbitrary packages. After a qualified platform gate:

1. If `git` is available, require a successful `git --version`. Do not invoke a
   package manager or claim ownership of the existing executable/configuration.
   A present but nonfunctional Git stops with recovery guidance.
2. If missing, select the reviewed native install command for this exact
   platform: Fedora DNF or Debian/Ubuntu APT, with only the fixed `git` package.
   Match the final native adapter's transaction semantics and flags. No source
   repositories, keys, security policy or configuration-replacement flags are
   introduced by bootstrap.
3. Root invokes the backend directly. A non-root caller requires sudo and uses
   it only for the package command, not clone, launcher, marker or the entire
   script. Let sudo own authentication; Atlas never reads or stores a password.
4. Check each result explicitly, including when `main` is called conditionally.
   A backend/sudo failure stops before cloning even if the failed transaction
   happened to install Git. Report that package state may have changed and that
   the user can resolve the native failure and rerun. Do not remove packages as
   compensation or force native database repair.
5. After success, require Git to be discoverable and `git --version` to succeed
   before cloning. Backend success alone is insufficient.

No native or legacy presence cache is sourced or populated in this standalone
process. The fixed direct transaction therefore has no stale in-process cache
to invalidate or pass into module hooks. Later module execution is a separate
user command. Do not add `apt-get update` or another transaction implicitly:
if the reviewed minimal install fails because metadata is unavailable, show the
platform-specific manual recovery step and stop. Actual fresh-image testing
must establish whether the documented normal first-run path needs an explicit,
reviewed metadata-refresh step before this increment is accepted.

## Checkout, launcher and marker preservation

Keep existing checkout behavior: an existing checkout is left untouched, never
pulled, reset, switched, adopted or executed. A successful fresh canonical clone
on `main` may receive the existing launcher and schema-1 self-management marker.
Custom repositories and non-main branches do not receive canonical ownership.
The marker does not claim ownership of the system Git package.

An existing conflicting launcher remains untouched. Check whether the
self-management marker path already exists (including a dangling symlink)
**before** creating a new launcher or writing the marker. Do not truncate or
replace a marker belonging to an earlier checkout: leave the new checkout
unmanaged and report the conflict. This closes a related current blind overwrite
in `record_self_management_marker` without adding an adoption/migration path.
Preserve existing marker format, mode 600 and newly owned parent mode 700.
Never chmod an unowned path merely to make it fit a desired mode.

If a clone fails, leave recovery instructions and do not remove an existing or
partially populated destination automatically. No launcher/marker should be
created after that failure. Keep real credentials out of tests and diagnostics;
new messages must not echo credential-bearing repository URLs.

## Newcomer-facing result and documentation

Success means “Atlas downloaded; no workstation modules have been installed.”
Print the actual checkout path and repository-local `./atlasctl` spelling. Show
the global launcher only when it exists and was validated; do not assume it is
on PATH. State that available modules depend on the exact platform and refer to
the reviewed platform/module matrix in installation documentation. Do not print
an unconditional all-modules `atlasctl install` instruction for a partially
qualified target. A read-only `./atlasctl --help` and the compatibility guide
are valid next steps before choosing supported modules.

Fix the custom-path example: the current `ATLAS_HOME=... curl ... | bash`
assignment reaches curl, not the Bash process executing bootstrap. Document an
export before the pipeline or put the assignment on the Bash side. Keep script
execution as the user's explicit action; bootstrap does not fetch and execute
another installer. Explain that package installation may request the user's
sudo password and that checkout/configuration remain under the invoking user.

During development, document candidate versus qualified bootstrap entries
honestly. Do not replace “Fedora” with a blanket “Linux” support claim. After
validation, list exact bootstrap tuples separately from supported modules and
desktop/session evidence. Arch/openSUSE remain later qualification targets.

## RED matrix before implementation

Use existing sourced Bash assertions and temporary fixture homes only. For
whole-bootstrap tests, expose functions for sourcing without auto-running main;
the entrypoint guard must still run main for both `bash bootstrap.sh` and script
bytes supplied on stdin. No test-only production environment bypass. Mock the
detector after sourcing for dispatch fixtures, and separately exercise the real
embedded detector on the same synthetic release/layout matrix as `os.sh`.

| Area | Required cases and observations |
| --- | --- |
| Public entrypoint | File and stdin invocation; help succeeds without probes/writes; unknown/extra args fail before mutation; no stale `./atlas` guidance |
| Identity and qualification | Every exact candidate fixture; other ID/release/architecture; duplicate/malformed/missing release fields; shell text never executes; native backend/layout missing; immutable/read-only host; unknown tuple with Git both absent and present |
| Zero unsupported mutation | Separate counters for package manager, sudo, clone, launcher and marker writes; all remain zero on every refusal, including a mixed host with both package managers installed |
| Detector maintenance | Embedded/canonical marked blocks match; existing detector behavioral fixtures pass for the embedded copy; malformed output cannot bypass exact tuple validation |
| Git present | Functional Git skips all package calls; broken Git stops; existing Git/config remains unowned; platform gate still runs |
| Git absent | Fedora and APT argv recorded exactly; root does not call sudo; non-root uses sudo; missing/denied sudo and missing backend stop; reported success without usable Git stops |
| Failure and retry | Backend fails before mutation; backend creates synthetic Git then fails; neither clones; a subsequent fresh run sees Git and may proceed only after the platform gate; no compensating removal |
| Ownership | Existing checkout unchanged; fresh canonical main marker; custom/non-main no marker; conflicting/dangling launcher; existing/dangling marker never replaced; conflicting marker creates no new launcher; failures leave user files/modes unchanged |
| Clone and guidance | Clone failure creates no launcher/marker; checkout paths with spaces remain one argument; stdout/stderr never claim module support; global/PATH guidance reflects actual launcher outcome; no automatic cloned command or hook execution |
| Documentation | Both custom-path forms actually propagate to the executing Bash in a network-free fixture; support claims match enabled bootstrap entries and separately reviewed module entries |

Capture RED failures against unchanged production code, then implement, run
focused tests, Bash syntax, whitespace checks, module validation and the full
suite. Have an independent reviewer check the detector copy, transaction
ordering, privilege, preservation and user guidance. Existing bootstrap tests
must use explicit synthetic identities rather than the developer host.

## Real qualification gate and remaining decisions

Run the actual standalone script, including stdin invocation, on clean isolated
Fedora 44, Debian 13, Ubuntu 24.04 and Ubuntu 26.04 x86_64 userspaces before
enabling their bootstrap entries. Exercise genuinely absent Git, root install,
non-root sudo success/denial, already-present Git, clone, second run, and a
controlled failed transaction. Record image/release identities, exact source
hashes, native versions/commands/results, package downloads and ownership/modes.
Use no host home/SSH/GPG mounts or credentials. Signed native repository use and
network access for this future validation require the normal bounded tool
authorization; none is performed by this brief.

Container bootstrap evidence can establish package/clone/launcher behavior. It
does not qualify a booted desktop, module lifecycle or the Windows-to-Linux
journey. Candidate module entries remain disabled until their own gates pass.

No new architecture decision is required for a self-contained fixed Git
bootstrap under RFC-0039 and RFC-0027. Before implementation review, settle the
normal APT metadata-refresh behavior from fresh-image evidence and align the
fixed install command with the final reviewed native adapter. If implementation
instead needs remote-code execution, a non-Git distribution/update mechanism,
automatic module installation or adoption of existing checkout state, stop for
an RFC change rather than introducing it in bootstrap.

## Implementation decisions approved after real evidence

The initial metadata-refresh decision above is superseded: fresh official
Debian 13, Ubuntu 24.04 and Ubuntu 26.04 images have neither Git nor APT package
indexes, and cannot resolve Git before refresh. Root approved an announced,
checked `apt-get --error-on=any update` only after platform qualification and only when Git is
missing, using the same root/direct or non-root/sudo boundary. Refresh failure
stops before install and clone; configured trust and package defaults remain.

Independent review reproduced a TERM-ignoring rpm-ostree status process outliving
the detector deadline. Since every status result was already refused, root
approved deleting that unnecessary query: rpm-ostree availability immediately
returns unsupported. This preserves the acceptance set and avoids invoking the
service. A sentinel regression requires no status/timeout invocation; both
canonical and embedded detector blocks receive the identical change.
