# Git portability: implementation brief and validation matrix

Date: 2026-10-30. **Design proposal for independent review; no Git module code,
tests, package operations or compatibility entries changed by this task.**
Bootstrap qualification does not qualify this module. Begin execution only after
the current test-isolation work is cleared by root.

## Scope and governing decisions

Extend `core/git` under accepted RFC-0001 (including its errata), RFC-0039 and
RFC-0028. Keep the existing hooks, runner, configuration fragment, include-first
precedence and optional identity behavior. No new engine API, dependency,
service, credential workflow or remove command is needed. This is the first
module qualification cycle, not permission to convert other modules in parallel.

For a newcomer, success means Git works, existing preferences still win, Atlas
explains what it owns, and a second installation does nothing unnecessary.
The module never owns or removes the shared Git package, the user's identity,
repositories, signing keys or credential helpers. Its ownership is limited to
its configuration fragment, its include directive and its module state.

Read for this proposal: AGENTS.md, architecture, conventions, module-authoring,
CONTRIBUTING, the three RFCs above, the current module/README/test file,
`docs/native-package-api.md` and the Git/SSH qualification-scope review.

## Small implementation boundary

Change `modules/core/git/module.sh`, its README and `tests/test_module_git.sh`;
use a small module-local state helper only if the parser would obscure the hooks.
Do not change the runner or implement another package adapter. Use a short
explicit platform case and the existing native helpers, handling 0/1/2 separately.
Call package mutation directly, never through command substitution or a pipeline.
The current capture contract rejects streams reaching 8 MiB (64 MiB for the
separate RPM header scan); query errors must remain errors, never absence.

Proposed mappings below must be confirmed in the actual module qualification:

| Candidate tuple | Install request | Native executable and expected owner |
| --- | --- | --- |
| `fedora:44:x86_64:mutable` | `git` | `/usr/bin/git`, `git-core.x86_64` |
| `debian:13:x86_64:mutable` | `git` | `/usr/bin/git`, native `git` identity |
| `ubuntu:24.04:x86_64:mutable` | `git` | `/usr/bin/git`, native `git` identity |
| `ubuntu:26.04:x86_64:mutable` | `git` | `/usr/bin/git`, native `git` identity |

For dpkg, accept only the observed unqualified/native-architecture identity;
do not strip arbitrary architecture suffixes. An owner query proves package
database association, not package authenticity or Atlas ownership. Qualification
must separately record the configured trusted repository and actual package
origin/version. Do not add a repository, bypass signatures or force repairs.

### Existing Git versus native installation

- A working approved native Git can be reused without a package transaction,
  including a bootstrap-installed Git. Record its validated native identity,
  but claim only Atlas configuration ownership.
- Preserve RFC-0001's reuse of working external Git: do not replace it merely
  because it is outside the native mapping. Record `source=external`, its exact
  executable path and `native_identity=none`; explicitly say that the executable
  and its updates remain user-managed. This is configuration-only management,
  not native-source qualification. Do not invent a package identity for it.
- Resolve one executable file for the operation. A broken command, unexpected
  owner at the native path, ambiguous resolution or a later source/path change
  is a refusal, not permission to install over it. An installed `/usr/bin/git`
  hidden by the user's PATH needs PATH guidance, not another installation.
- Only established native package absence permits `os::native_pkg_install git`.
  An installed package with a missing/broken executable requires native repair;
  query error 2 stops. After installation, revalidate the executable, owner and
  runnable Git before recording any new installation state. A failed/partial
  transaction stops before configuration writes and never removes packages as
  compensation. Retrying reads fresh native state through the adapter.

## Ownership and the bounded marker state machine

Keep the current marker path. The exact proposed v1 record contains a schema
header plus `state`, `platform`, `source`, `native_identity`, `executable`,
`fragment`, `global_config`, `fragment_before` and `fragment_after`. The last two
fields contain a SHA-256 or the literal `absent`. Use strict, bounded line parsing,
not `source`/`eval`: reject duplicates, missing/unknown fields, unknown schema,
invalid tuples, controls, nonregular/symlink markers and wrong ownership. New
markers are mode 600, published atomically in a private checked parent. Paths
are bound to the actual selected configuration targets; changed environment
paths do not transfer ownership. Ordinary spaces in paths remain supported.
Installing/updating require a hash in after; before is a hash or absent. Removing
requires after=absent. Ready stores equal before/after hashes of the successfully
validated fragment at publication; neither field is consulted as an immutable
hash check while that ready state remains otherwise healthy.

| State | Read-only behavior | Mutation/recovery rule |
| --- | --- | --- |
| No marker and no Atlas configuration evidence | `verify` succeeds as unmanaged; `check` is unsatisfied | Fresh install may create configuration after all guards. Existing Git alone grants no ownership. |
| Empty legacy Fedora marker | Retain its existing meaning: Atlas configuration was installed; missing/broken fragment/include fails. Do not infer native provenance or require a new marker mode retroactively. | This marker authorizes safe repair of a missing/emptied owned fragment or misplaced include; existing health is not a prerequisite. Validate paths, ownership, global-config syntax and source, then migrate atomically on an allowed Fedora mutation. Never migrate it as Debian/Ubuntu state or on a read-only verb. |
| Markerless fragment/include evidence | Preserve existing health inspection: complete healthy legacy configuration may verify, broken remnants fail. This is not new proof authorizing overwrite/delete. | Refuse ambiguous mutation with inspection/recovery guidance; do not silently adopt a file by location or matching bytes. Cover this distinction explicitly in the README. |
| Valid v1 `installing` or `updating` | `check`/`verify` fail with an incomplete-operation explanation | Resume the recorded operation only on the same tuple, source and bound paths. Current fragment state must equal recorded before or after state; other bytes/types conflict. |
| Valid v1 `removing` | `check`/`verify` report incomplete removal | Resume remove only. Include removal, fragment removal and final marker deletion are individually repeatable; install/update refuse to reverse this state implicitly. |
| Valid v1 `ready` | Check the recorded source plus intact/resolving configuration; user overrides are healthy | Install is a no-op when satisfied. Update refreshes owned defaults without changing identity or packages. Recorded hashes are not an immutable-content policy for a ready fragment. |
| Foreign tuple, malformed/unknown record, conflicting path/source | Owned state is not reported healthy | Stop before packages, fragment, include or identity changes. Never replace or delete the record to make it pass. |

These are four module-local states, not new lifecycle hooks. Write an installing
or updating record only after Git itself is validated, all destination conflicts
are checked and candidate file construction succeeds, before publishing live
configuration. For fresh install, before is absent and after is the template
hash. For repair/update, before captures the actual authorized fragment (including
an empty or user-edited owned fragment), and after is the new template hash.
An interruption before replacement therefore still matches before; one after
replacement matches after. Publish ready only after configuration health checks
succeed. A failed final marker publication leaves the pending record for retry.
Failure to record state is a real failure, not warning-only success.

On retry, validate the old transition before doing anything. If the repository
template changed, atomically replace the pending record with current observed
authorized bytes as before and the current template as after, then continue.
Do not reset an old transition over divergent bytes. An installing operation is
resumed by install, updating by update; another mutator must explain which action
is pending. No package rollback or removal of unrelated user files occurs.

Remove can cancel a compatible installing/updating operation only after the same
before/after check. It records removing with the authorized current fragment hash
(or absent) as before and absent as after, removes the owned include first, then
the still-matching fragment, then the marker last. Missing include/fragment are
completed steps, not lost ownership. A changed fragment or bound path conflicts;
unrelated user edits to the global configuration are preserved. Failure to delete
the final marker retains removing for retry. Repeat the same hook invocation to
finish removal; do not invent an `atlasctl remove` command.

The ready state's hashes are transition bookkeeping, not permanent integrity
pins. Keep RFC-0001's health rule and explicit update semantics: a user may edit
the owned fragment, a healthy configuration can still verify, and update can
regenerate that owned fragment. Capture its actual bytes when starting a new
transition. Global overrides remain authoritative and are never regenerated.

Keep legacy health compatibility distinct from mutation authority. In particular,
the current `_git_atlas_state_present` OR of marker/fragment/include must not
become a generic permission to overwrite a markerless file. This distinction and
the explicit external-source record are review decisions within RFC-0039's
module migration, not changes to the engine contract.

## Mutation order and concrete repairs

1. Inspect marker, paths, existing fragment and selected Git before mutation.
   Validate writable parents, regular files, ownership, supported path encoding
   and symlinked global-config targets. Do not chmod an existing user's directory.
   If Git is absent but a nonempty user configuration exists, refuse with a clear
   prerequisite to make Git available first: Atlas cannot safely parse that file
   yet. Do not invent another Git-config parser.
2. Acquire an exclusive module-state lock and the resolved global-config `.lock`
   in one fixed order, including missing/empty configuration. Recheck state under
   the locks. Clean only locks this invocation acquired; never steal a stale lock.
   This closes the current empty-file lock bypass and concurrent publication gap.
3. Perform a necessary native install, then validate it. Stage fragment and
   global-config candidates in their respective parent directories; check every
   write and mode operation before publishing. Preserve the user's mode and
   symlink, and put the include first in the global candidate. Never overwrite
   the fragment before a locked/invalid config refusal.
4. For install only, resolve optional identity and edit that same global-config
   candidate while still holding the real global-config lock. Query the fixed
   keys with includes enabled: status 0 means present even for an empty value;
   clean missing-key status 1 means unset; any other error or diagnostic is a
   failure, not absence. Write only unset supplied keys into the candidate,
   never an included file. The candidate is in the original directory so relative
   includes keep their meaning. No unlocked read-then-write of the live file.
   Missing inputs warn and succeed. An actual requested query/write failure
   returns nonzero before live publication, preserving the prior marker and user
   files; retry rebuilds the candidate and rechecks current values. This follows
   RFC-0001's real-failure rule without turning absent identity into a fault.
5. Publish the pending record, fragment and global candidate, then validate the
   final configuration and publish ready. Release both locks using checked cleanup
   following the existing module EXIT-trap convention. A retry after global-file
   publication sees identity already present and preserves it; update never adds
   identity. There is no separate identity-pending state.
   Update/remove use the same guards. Remove remains hook-only, removes only
   proven owned configuration, and never uninstalls Git or removes user identity.

Preserve the existing include-first writer and parser rather than replacing them
with a framework. Add only the necessary absent-file atomic-write branch and
checked mode preservation. Unsupported path encodings must be refused before
mutation, with actionable guidance; ordinary quoted paths must not become an
injection channel. `backup`/`restore` remain explicit no-ops. Fix the stale README
claim that these hooks are absent and use `atlasctl` in recovery examples.

## Tests before implementation

Run future tests only through the reviewed isolated validation route. No test
may inherit the operator's HOME/XDG/Git configuration or invoke real package or
desktop services. Use synthetic fixtures and stub the native boundary. Invoke
hooks in the runner's conditional context so `errexit` cannot hide failures.
Preserve existing include/identity/override regressions and add these cases:

| Area | Required evidence |
| --- | --- |
| Platform and source | Four exact candidate mappings; unknown release/arch rejected; native presence/absence/error distinguished; external Git reused without package adoption; broken/shadowed/changed source refuses. |
| Marker parser | Empty Fedora legacy; four v1 states and valid before/after combinations; foreign platform, unknown schema, duplicate/missing fields, symlink/dangling marker, wrong owner/mode, bound-path change; rejected bytes unchanged. |
| Refusal before mutation | Locked populated, empty and absent config; invalid syntax, unsafe parent, unowned existing fragment; assert marker/fragment/global config/identity/package-call log all unchanged. |
| Recovery | Package success/failure/partial failure; failures before/after each pending-record, fragment, include and ready publication; update accepts recorded old or new bytes; changed template retry safely rebinds only a valid transition; unrelated fragment edits refuse. Remove interruption after include, fragment and before marker deletion; removal from compatible pending state; install/update refuse removing. No crash-producing fault injection. |
| Existing behavior | Legacy marker permits missing/empty-fragment repair and bottom-include migration; markerless remnants do not grant mutation authority; ready customizations do not lose ownership. User bytes, mode/symlink, foreign includes, includeIf and global overrides survive. Missing identity warns; present-empty identity remains set; query errors and requested candidate-write failure fail without publication; concurrent Git writer is locked out; update does not touch identity/packages. |
| Lifecycle/concurrency | Public runner install/verify/doctor/status/second install; read-only never creates state; two serialized installs; no lock theft/leak; hook remove and repeat remove; backup/restore no-op. |

Use controlled failing-command seams for error tests, not SIGABRT/SIGXFSZ or
live desktop configuration. Write a small state-transition regression first,
observe RED safely, then implement in slices. Run focused tests, syntax,
whitespace/module-contract checks and the isolated full suite before qualification.

## Real qualification and promotion

For each proposed tuple use a clean pinned official userspace with actual native
packages and an actual unprivileged fixture user. No host HOME, credentials or
keys are mounted. Record source hash, image digest, package origin/version,
native owner/path, UID, security defaults and the shared-kernel limitation.

Exercise Git-absent native install with root and normal sudo paths; then run the
public CLI install → verify → doctor → status → second install as the fixture
user. Separately cover preexisting native Git, working external Git, legacy
Fedora configuration, user overrides/symlinks, managed broken state, failed
transaction/recovery, pending marker recovery, update, hook remove and no-op
backup/restore. Compare user-file bytes/modes and package transactions on repeat.
Test denied privilege without modifying host authorization. No GitHub account,
network credential or repository push is needed for this module.

Keep production compatibility entries unenabled until the complete module matrix
passes independent review. Use a private candidate copy with only the proposed
declaration during qualification; promote the exact reviewed declaration after
evidence acceptance. Until then, preserve existing Fedora metadata behavior.
Unknown/new platforms remain unsupported; no family-based fallback.

This evidence can qualify Git's package/user-file behavior. It does not certify
native desktop/login policy, graphical credential integration or the complete
newcomer milestone. Follow the existing qualification-scope review for applicable
booted-system security checks; do not weaken SELinux/AppArmor or mark untested
applicable behavior as N/A.

**Recommendation:** independently review the source/legacy/pending-state rules,
then begin this module's isolated TDD. No new architecture RFC is identified by
this bounded design. Any implementation requiring an engine change must stop
for that separate decision. Root retains plan.md/progress.md ownership and the
decision to resume execution after the test-isolation closeout.

Revision note: the independent review identified old/new-fragment recovery,
interrupted removal, legacy repair and identity locking gaps in the first draft.
This revision resolves them in the module state/writer design; it is not evidence
of implementation or executed tests. Current Git configuration semantics were
checked through Context7 (`/git/htmldocs`):
[git-config documentation](https://github.com/git/htmldocs/blob/gh-pages/git-config.adoc).
The exact supported Git versions must still exercise query errors, includes and
candidate writes during qualification.
