# RFC-0040: Wallpapers in a shared directory

Status: Proposed

Date: 2026-11-03

Amends: [RFC-0021](RFC-0021-wallpapers-module.md), limited to initial/re-enrollment
preflight and collection-directory retention. Accepted RFC text remains immutable.

## 1. Problem and intended result

Checkpoint `ff745cb` fixed wallpaper updates/removal deleting neighboring files,
but retained RFC-0021's refusal of every existing unowned collection directory.
Consequently installing `desktop/login-canvas` first creates a legitimate shared
directory that blocks `desktop/wallpapers`. Removal also leaves sibling files in
place, so reinstall after detach encounters the same refusal.

This affects first-run ordering: `internal/module.sh:9-17` sorts discovered module
IDs and `internal/runner.sh:102-117` preserves resolved selection order; login-canvas
precedes wallpapers in the default list. Changing dependencies to force an order
would conceal the ownership problem. This RFC proposes that either file-only
installation order works, without claiming the full default installation succeeds
while other module/platform findings remain open.

Success means Atlas can create its three currently absent SVGs in an existing safe
shared directory, preserve every other entry and its directory mode, remove only
its unchanged managed SVGs, and reinstall after detach without manual directory
cleanup. No existing file is adopted, even if byte-identical to a shipped asset.

## 2. Observed boundaries

- `modules/desktop/wallpapers/module.sh:87-89` rejects an existing directory for
  absent/detached state. Its writer already stages the exact three filenames,
  marks installing before per-file publication, and preserves existing directory
  mode. These publication/retry semantics remain unchanged.
- `module.sh:92-107` currently removes the directory when empty. Once installation
  accepts a pre-existing empty directory, that cleanup could delete a directory
  Atlas did not create. The marker does not record directory provenance.
- `modules/desktop/login-canvas/module.sh:23,80-91` stages only
  `atlas-login-canvas.png` there and already preflights its own exact filename.
  Its privileged activation is unrelated and is never needed for this work.
- `modules/desktop/hyprland/module.sh:31-33` names `atlas-lock-bg.png` and
  `atlas-wall-bw.png` under the default HOME data path, not an arbitrary XDG data
  override. They are representative siblings here; Hyprland's generator, cleanup,
  package/activation paths and separate ownership findings remain out of scope.
- RFC-0029/RFC-0033 activation and RFC-0036 login-canvas ownership remain separate.
  Installing/reinstalling wallpapers must not touch an activation record or desktop
  setting. The existing asset-health activation guard remains in force.

## 3. Proposed ownership and preflight contract

The exact managed names remain `atlas-gradient.svg`, `atlas-grid.svg` and
`atlas-orbit.svg`, recorded by the existing wallpaper installation marker. The
collection directory and all other entries are shared storage, never adopted.
No directory ownership flag, content registry, schema or engine change is added.

For `module::install` with marker state absent or detached, complete these checks
before staging, making directories, changing permissions or writing a marker:

1. The collection directory and its `backgrounds` parent may be absent or existing
   real directories. Reject regular files, symlinks (including dangling links) and
   other types at either controlled directory path. Retain the existing configured
   XDG data-root boundary; do not introduce a general ancestor-path framework.
2. Existing controlled directories must be searchable by the effective user.
   Existing `backgrounds` must also be writable for the existing staging scheme;
   an existing collection directory must be writable for publication. Do not
   require read/listing permission: exact-name checks need search, not enumeration.
   Never chmod/chown an existing directory to make it acceptable.
3. For **each** of the three exact destinations, require both no existing entry
   and no symlink. An existing regular file, byte-identical copy, hardlink,
   symlink/dangling link, directory or special file is a conflict. Content equality
   does not confer ownership. Do not publish any early filename before checking
   the rest. Reporting the first conflict is sufficient; the operation must refuse
   before any mutation.
4. Continue through the existing source checks and staged writer only after the
   preflight succeeds. Preserve directory mode and all unrelated entry bytes,
   types, link targets and permissions. A new directory retains the existing mode
   755 policy; new SVG files retain mode 644. No sibling enumeration is needed.

Searchability is a safety requirement, not merely usability: without it, `-e` and
`-L` on a child can both appear false while an unowned exact file is hidden. The
current writer can stage under the parent and publish an installing marker before
publication into the inaccessible collection fails. A later permission repair
could then turn that marker into authority to overwrite the hidden user file.
Refuse this case before staging/ownership instead. A readable but unsearchable
directory is insufficient; a writable/searchable but unreadable directory can be
valid. When an earlier selected-storage ancestor is inaccessible, directory
creation/staging must still fail before the existing installing-marker boundary.

Failure messages identify the conflicting exact path or directory access problem
and ask the user to preserve/move their conflicting entry or restore intended
access before retrying. Never advise deleting shared files or ownership markers
to bypass a refusal. Absent-state refusal leaves no marker; detached-state refusal
preserves the detached marker byte-for-byte. No external state is adopted.

## 4. Lifecycle and recovery

| State/action | Behavior |
| --- | --- |
| Absent/detached install, missing directory or safe existing directory with all three names absent | Enroll only the newly created SVGs; unrelated contents stay unowned. |
| Absent/detached install with any exact-name conflict or inaccessible/unsafe controlled directory | Refuse before staging or marker mutation. |
| Installing/installed install or update | Existing managed repair, source matching, staging and publication semantics remain unchanged. Do not apply the unowned exact-name absence requirement. |
| Remove managed collection | Preflight every existing owned SVG against current shipped bytes, then remove exact unchanged names. Missing owned files permit retry. Always retain the collection directory, even empty or originally created by Atlas. Detach only after successful owned-file cleanup. |
| Check/verify | Existing ownership/health semantics: unmanaged/detached verify succeeds; managed broken state fails; unrelated siblings do not affect health. |
| Activate/deactivate; backup/restore | Unchanged: opt-in activation remains separate, and reconstructable asset backup/restore remain no-ops. |

Retaining **all** collection directories is the smallest consistent cleanup rule
without a provenance registry. It deliberately changes the current empty-directory
removal behavior. Reinstall can now reuse that empty directory, so the retained
directory does not become a recovery obstacle. Cleanup of Atlas-created unique
temporary staging directories remains permitted; those are not shared storage.

Existing failure boundaries remain explicit: a source/staging failure before the
installing marker does not acquire ownership; publication/finalization failure may
leave installing state and a partial collection; retry install/update completes
repair. Partial removal retains ownership and can be retried. No whole-collection
atomicity or automatic rollback is promised. Known conflicts/access failures are
preflight refusals; ordinary later I/O failures still use these existing retry paths.

## 5. Scope, risks and alternatives

Only wallpaper module-local preflight/removal, its README and connected tests
should change after acceptance. No new dependency on login-canvas/Hyprland, shared
registry, runner branch, marker migration, platform tuple or privileged operation.
Existing installed/installing state remains readable. Changes to the owned name
list need a future deliberate ownership decision.

Assumption: a single operator, with no concurrent path replacement between
preflight and publication. These checks are not a race-resistant filesystem
transaction. Search/write permission predicates cannot predict every ACL,
read-only-filesystem or later I/O failure; actual operations must retain checked
statuses and the existing marker/retry boundary. This RFC does not broaden
activation, resolve other modules' audit findings, or qualify a desktop/distro.

Alternatives rejected: infer ownership from equal bytes (adopts user data); force
installation order (does not fix detach/reinstall); copy or replace the entire
directory (destroys siblings); retain empty-directory deletion without provenance
(deletes unowned storage); add a directory-ownership field (unnecessary migration
for harmless empty-directory retention); require directory read permission or
enumerate siblings (unnecessary access and ownership scope).

## 6. Validation matrix — planned, not executed

After maintainer acceptance, add failing regressions before implementation. Use actual file-only module hooks
in separate sourced subshells, with `if`/`if !` invocation as the runner does and
explicitly checked setup/evidence. Preserve the prior 97 wallpaper assertions,
except the narrowly superseded directory-refusal/deletion expectations: replace
directory-only refusal assertions with exact-file collision refusals, add positive
shared-directory cases, and change empty-directory removal to retention. Do not
weaken file ownership or recovery assertions.

| ID | Fixture/action | Observable result; expected old-code result |
| --- | --- | --- |
| S1 | Absent marker, existing empty directory with nondefault mode; install, verify, repeat install | Success, three matching files, installed marker, original directory mode; old code refuses. |
| S2 | Existing sibling-only directory: user SVG/PNG, nested file, dangling sibling link and representative Hyprland PNGs; install/update/remove/reinstall | Sibling bytes/types/link targets/modes and directory mode unchanged throughout; only three names acquired/released; old first install refuses. |
| S3 | Actual login-canvas install then wallpaper install; separately reverse order; remove/reinstall wallpapers while login-canvas remains installed | Both checks/verifies healthy after installation; login-canvas asset/marker unchanged by wallpaper operations; old login-first and post-detach reinstall refuse. No login-canvas activation. |
| S4 | Both absent and detached markers; conflict at each exact SVG name using different regular bytes and byte-identical shipped bytes | Refuse with unchanged files and absent/unchanged detached marker; no earlier filename published. Existing behavior is a control. |
| S5 | Last exact name is a symlink, dangling symlink, directory or FIFO, earlier names absent; both unowned states | Refuse whole operation, preserving the entry/link target; no read/open of the FIFO, no marker/staging work. |
| S6 | Collection or backgrounds path is a symlink/dangling link or regular file; existing selected storage root has traversal failure | Refuse without changing links/targets/markers or acquiring ownership. Existing directory/path safeguards remain controls. |
| S7 | Nonprivileged fixture: collection has no search permission and hides a conflicting exact file; separately parent lacks search; repeat for detached | Refuse before marker/staging mutation. Verify denial actually applies to effective user. Restore permissions only in test setup/recovery, confirm hidden bytes/marker unchanged, and retry still refuses the revealed conflict. |
| S8 | Nonprivileged existing collection or backgrounds has search but no write permission; separately directory has write+search but no read permission and exact names absent | No-write refuses before ownership and preserves mode; restore intended permission then retry succeeds. No-read/write+search case succeeds without enumeration and preserves original mode. Old code refuses the allowed shared case. |
| S9 | Pre-existing empty directory install/remove, and newly created directory install/remove; then detached reinstall | Both directories retained with unchanged mode; detached verify succeeds and reinstall succeeds. Old remove deletes empty directories. |
| S10 | Shared directory enrollment: ordinary staging fault, second exact publication fault and final installed-marker fault, then retry | Stage failure leaves marker absent/detached and siblings untouched; later failure retains installing state and only managed partial files; retry succeeds without changing siblings. Reuse existing fault seams and assert each fault was reached. |
| S11 | Existing managed drift repair, changed-file removal refusal, partial-remove retry, damaged-asset activation refusal and per-monitor recovery | Existing connected controls remain green; marker schemas and activation records unchanged by install/remove. No new activation workload needed beyond the reviewed mock suite. |

Permission cases must run as an effectively nonprivileged user in reviewed isolation,
with explicit `-x`/`-w` preconditions; an unexpectedly privileged fixture invalidates
the case rather than passing it. Snapshot hidden contents before denying access,
check modes/markers while denied, and restore access only to inspect preserved
bytes. Use known exact filenames; no assertion may require directory listing in
the deliberately unreadable-but-searchable case.

All runs use private HOME, all XDG roots, GNUPGHOME, runtime/temp and a nonexistent
private bus, with no operator session/credentials and no network access. Use the
reviewed bwrap harness and mock desktop/package/service/privilege boundaries.
Never invoke Hyprland generators, login-canvas activation or real desktop tools.
Faults use ordinary nonzero exits. Root alone executes after independent test and
isolation review: focused RED, then fresh code review/audit and one full-suite GREEN
plus syntax/diff/module checks. Real Fedora/newcomer/desktop qualification and the
final Cloudflare audit remain separate milestone gates.

## 7. Decisions requiring approval

1. Replace RFC-0021's absent/detached directory-existence refusal with complete
   exact-destination absence and controlled-directory type/access preflight.
2. Refuse every unowned exact-name entry, including byte-identical content; preserve
   all unrelated contents and existing directory permissions without adoption.
3. Always retain the shared collection directory on remove, including empty and
   Atlas-created directories, instead of adding directory provenance state.
4. Accept the scoped matrix and unchanged managed publication/recovery semantics,
   with the stated concurrency and qualification limits.

Status remains Proposed. Independent and root reviews may recommend acceptance;
the maintainer (user) must approve this contract under the [RFC process](README.md#process)
before implementation. Earlier authorization for RFC-0038/RFC-0039 does not accept
RFC-0040. No implementation or validation result is claimed for this RFC.
