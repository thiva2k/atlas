# Wallpaper shared-directory design review

Date: 2026-11-03. Independent design review; no implementation or workload.

What this change does: RFC-0040 proposes allowing wallpaper installation into a
safe shared directory when all three exact wallpaper filenames are absent. It
also retains that directory on removal, so installing login-canvas first and
reinstalling wallpapers after detach no longer require manual directory cleanup.

Reviewed [RFC-0040](../rfcs/RFC-0040-wallpapers-shared-directory.md), including the
complete S1–S11 validation matrix, at SHA-256
`8a4dde7521cd7a6b63e9cdf290478476ab30bd885df1cc5207f8bae1c03d4a69`.
Its status is **Proposed**. This review recommends acceptance; it does not accept
the RFC or authorize implementation. Under the [RFC process](../rfcs/README.md),
maintainer approval is required. The prior approval of RFC-0038/RFC-0039 does not
approve this new contract change.

## Findings resolved in the draft

1. **Hidden files must not become managed through a failed install.** Without
   directory search permission, exact child existence predicates can report false
   for an existing user file. Staging in the accessible parent could then precede
   an installing marker and failed publication; retry after restoring access
   would incorrectly treat the hidden file as managed. Sections 3 and 6 now require
   searchability before ownership, a genuinely nonprivileged refusal fixture, and
   a retry that still refuses the revealed conflict. Write access is checked too;
   listing permission is deliberately unnecessary for known exact filenames.

2. **Removal must not delete a pre-existing directory.** Allowing installation
   into a user-created empty directory while retaining unconditional empty-directory
   deletion would violate ownership. Sections 4 and 7 now explicitly retain all
   collection directories, including those Atlas created. This avoids new marker
   fields and migration logic. S9 tests both directory origins and reinstall.

No unresolved technical design finding remains in the reviewed draft.

## Ownership, recovery and architecture assessment

All three exact destinations are checked before mutation, including identical
unowned files and unsafe types. Siblings and directory modes remain untouched.
Controlled paths reject symlink/non-directory substitutions; inaccessible earlier
storage ancestors must fail before the installing marker. Missing directories
retain the existing creation path. Absent/detached enrollment changes; managed
repair and partial-publication/removal retry semantics remain intact. Check/verify
and activation escrow remain separate. Directory retention is explicitly amended.

This is a module-local contract amendment. It adds no engine branch, dependency,
marker schema, ownership registry, privilege requirement or migration. Accepted
RFC-0021 remains unchanged; RFC-0029/RFC-0033 activation and RFC-0036 login-canvas
ownership are preserved. Single-operator use without concurrent path substitution
is explicit; no race-resistant transaction or whole-collection atomicity is claimed.

## Test design and review coverage

S1–S3 and S9 cover fresh/shared-directory enrollment, both real file-only
login-canvas installation orders, sibling preservation and detached reinstall.
S4–S6 cover every exact destination, equality without ownership, unsafe types and
controlled directory paths. S7–S8 require effective permission denial and the
valid write/search-without-listing case. S10 checks ordinary staging, publication
and final-marker faults with explicit fault-hit evidence and retry. S11 preserves
connected drift, removal and activation controls. Superseded directory-only
refusal/deletion assertions change only after approval; exact-file protection
and recovery assertions remain required.

Read current wallpaper source, README and lifecycle tests/fixture; traced activation
contracts, login-canvas's file-only installer, Hyprland sibling names and discovery/
runner ordering. Reviewed RFC-0021, RFC-0033, RFC-0036 and the RFC process against
normative architecture/ownership rules. The matrix plans real private-file
login-canvas hooks; representative Hyprland PNGs do not prove its lifecycle.

Applied Ponytail Review and Karpathy's smallest-complete-change principles, with
the relevant gstack data safety, widened acceptance, race-limit and gate-integrity
questions. This was a scoped engineering checklist, not the full release workflow.

Verdict: recommend maintainer acceptance of the proposed design and matrix.
Implementation, tests-first RED, fresh source review and isolated full-suite GREEN
remain future work after acceptance. This review changed only this report and ran
no test, desktop, package, service or network workload. No existing runtime result
is evidence that RFC-0040 already works. First-install coexistence remains open
until implementation and validation; desktop/distro qualification, the full
newcomer journey and final Cloudflare audit remain separate milestone work.
