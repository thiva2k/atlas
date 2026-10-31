# Git portability design review

Date: 2026-10-30. Current result: **PASS for isolated TDD after root's test-isolation
closeout**. The initial required-fixes review is retained below; its four findings
are resolved by the revised brief, as recorded in the re-review at the end.

Independent review of `2026-10-30-git-portability-brief.md` against AGENTS.md,
architecture, conventions, module-authoring, CONTRIBUTING, RFC-0001 and both
errata, RFC-0039, RFC-0028, the current Git module, README and tests. This was a
file-only review: no tests, package operations, containers or GUI operations ran.
No source, tests, proposal, plan or progress files were changed by this review.

The proposed portability boundary fits the accepted RFCs. No engine change or
new architecture RFC is needed for the bounded fixes below. This verdict is
about incomplete module transitions, not a request for a new framework or a
new approval of the already-authorized portability work.

## Decisions accepted

- Keep configuration ownership separate from package provenance. Native owner
  queries do not adopt the shared Git package; working external Git remains
  usable for configuration-only management, with an explicit external record.
- Preserve the empty Fedora marker as configuration installation evidence,
  without retroactively demanding native provenance or mode 600. Never upgrade
  its meaning during a read-only hook or migrate it as Debian/Ubuntu evidence.
- Markerless legacy fragment/include evidence may retain existing health
  reporting without authorizing overwrite or deletion. Do not turn
  `_git_atlas_state_present` into a mutation permission check. Refusing ambiguous
  markerless adoption follows the current ownership principles.
- Native absence, backend error and damaged installed Git remain distinct.
  Refusing a hidden/broken executable and retaining state after a partial package
  failure is sound. Direct native mutators preserve RFC-0028 invalidation.
- Lock and validate all configuration destinations before package/configuration
  mutation, including empty and absent global files. Include-first precedence,
  preserved user bytes/modes/symlinks and no package/identity removal remain
  mandatory. No-op backup/restore and hook-only remove are appropriate.
- Exact tuple qualification, independent evidence review, and no enabled tuple
  before qualification correctly implement RFC-0039. Bootstrap evidence alone
  cannot qualify Git or the complete newcomer journey.

## Required design resolutions

### 1. Pending update must recognize both sides of its own write

The proposed `preparing` record contains only the intended fragment hash and
accepts only an absent fragment or that hash. Start with owned ready fragment A,
then update to defaults B. Publishing pending B before replacing A leaves a
perfectly ordinary interruption with pending B plus fragment A. Retry rejects A
as divergence. Publishing pending only after replacing A instead loses the
durable description of the first mutation.

Define an explicit update transition before implementation. A small local
record may retain the validated prior hash and intended new hash, with an
operation discriminator, or an equally bounded rule may provide the same
guarantee. Only the specifically recorded prior or new content may resume;
arbitrary third content must refuse. Specify what happens if the repository
template changes again before retry. Test interruptions before replacement,
after replacement and before ready publication. This is required by RFC-0039's
recoverable transitional-state rule and RFC-0001's rerunnable updates.

### 2. Remove needs a recoverable transition, including incomplete installs

“Update/remove use the same guards” is insufficient. Removing the include and
then failing to delete the fragment leaves an incomplete ready installation.
Deleting both and then failing to clear the marker leaves ready state with no
configuration. If ready health is a prerequisite to mutation, the next remove
cannot finish. A pending install may likewise have only its marker, only its
fragment, or both fragment and include; removal behavior is unspecified.

Define removal eligibility separately from healthy installation. Retain
ownership evidence until the owned include and fragment have been removed;
allow a repeated remove to accept already-absent owned components. Either
record removal intent or document a precise idempotent sequence under the
existing ownership record. State how remove handles `preparing`, and how an
install/update reacts to an interrupted removal. Missing components must not
authorize deleting an unrelated replacement. Cover failures at include rename,
fragment unlink and marker unlink, plus repeat remove on fully unmanaged state.
Do not suggest an unavailable `atlasctl remove` recovery command.

### 3. Separate legacy ownership validation from legacy health

The legacy row requires validation of “existing configuration/source” before
migration, but does not say whether a missing fragment, emptied fragment or
bottom include fails that prerequisite. Those states are broken, yet an empty
legacy marker is still installation evidence. RFC-0001's errata explicitly
requires correcting a bottom include, and the existing update regression
repairs an emptied owned fragment.

Specify that a valid legacy marker preserves ownership independently of health:
safe, owned missing/damaged defaults and misplaced includes can be repaired on
an allowed Fedora mutation after structural/conflict checks. Refuse symlink,
ownership and path conflicts without treating every unhealthy owned component
as an unowned file. Define the same distinction for ready v1 records: does
`fragment_sha256` describe health/recovery bytes or revoke all repair authority
when defaults are damaged? Do not silently replace the accepted regenerable
configuration contract with the SSH secret-manifest divergence policy.

Keep markerless migration tests separate. Existing bottom/inline-include tests
create no marker; add genuine legacy-marker fixtures for authorized migration
and separate unchanged-byte refusal tests for ambiguous markerless remnants.
Preserve the latter's existing read-only health checks.

### 4. Make identity write outcome and locking explicit

The proposal correctly preserves success when identity is absent. Reporting a
requested write failure also fits RFC-0001's real-failure rule; state explicitly
that it returns failure and leaves recoverable pending state, rather than
logging an error and returning success as the current helper does. A query
error must not be interpreted as an unset identity, and an explicitly present
empty value needs a documented set-if-unset decision rather than a generic
nonempty-string test.

Releasing the global lock before reading/writing identity prevents self-locking,
but does not make set-if-unset atomic: Atlas reads an unset key, another writer
sets it, then Atlas's writer replaces it. The module lock excludes other Atlas
calls using that state directory, not the user's `git config` process. Resolve
this with the existing staged global-file transaction (Git can edit the staged
candidate while the real destination remains locked), or another concrete
locking strategy that keeps the read and conditional write protected. Preserve
set-if-unset semantics, user content and mode; update/remove still never write
identity. Include a deterministic competing-writer regression and failure
between name/email writes. No new engine locking service is warranted.

## Recommendation

Amend the brief with these transitions and outcomes, then obtain a focused
re-review before the isolated TDD phase. Keep the accepted external-source,
legacy read-only, package ownership and qualification decisions. The remaining
work is local state/recovery precision; it does not require expanding scope or
weakening conflict-before-mutation guarantees. Root's isolation closeout remains
a separate prerequisite for executing tests or qualification.

## Re-review of revised brief — PASS

Read the complete revised brief on 2026-10-30, including the explicit
before/after field constraints. All four initial findings are resolved:

1. Installing/updating retain actual authorized before bytes and intended after
   bytes. Retry validates the old transition before any template rebinding, so
   interruption on either side of replacement is recoverable and third-party
   bytes do not become adopted state.
2. Removing retains ownership evidence until include, fragment and marker
   deletion complete. Absent components are completed steps; pending-operation
   cancellation checks the existing transition first. Install/update refuse to
   reverse removal implicitly. These rules cover the concrete interrupted
   removal cases without adding a lifecycle hook or engine transaction system.
3. Empty legacy markers retain repair authority independently of health.
   Markerless remnants retain read-only compatibility without mutation authority.
   Ready hashes are bookkeeping, not immutable ownership pins; regenerable and
   user-editable owned defaults retain their accepted behavior.
4. Identity changes occur in the staged global candidate under the live target's
   lock. Present empty values remain present, query errors differ from absence,
   requested write failure precedes live publication, and missing inputs remain
   nonblocking. Retry preserves values already published; update/remove do not
   write identity.

The expanded matrix names the required regression scenarios, including failure
at publication boundaries and a competing Git writer. No remaining architecture
conflict or design blocker was identified. Proceed with this module's isolated
TDD after root clears the separate test-isolation gate. Implementation review
must verify that the concrete parser, writer and cleanup actually enforce these
rules; this design PASS does not certify implementation or any platform tuple.

This re-review used file reads and report editing only. No tests, packages,
containers or GUI operations were executed.
