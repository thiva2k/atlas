# Wallpaper ownership and recovery repair

Date: 2026-11-03. Scope: whole-code audit findings 5, the wallpaper portion of 6,
and 12. Independent source review is complete. The isolated full suite passed
2,247 assertions, including all 97 wallpaper cases; the separate native KConfig
rehearsal passed 12 cases. Final independent evidence reconciliation and root
review accepted the local checkpoint. This is not the whole milestone release review.

## Problem and resulting behavior

`desktop/wallpapers` checked SVG contents but replaced or removed the entire shared
`backgrounds/atlas` directory. That could delete login-canvas/Hyprland PNGs and user
files. Failed settings reads could be accepted as captured prior values, and a
global live-apply call during partial restoration could overwrite a monitor already
restored to its own prior image.

The repair scopes matching, staging, publication and removal to the three
shipped SVG filenames. It checks all target types before mutation, stages all files
before publication, marks the collection installing during exact-file replacement,
and promotes installed only after matching the published files. Removal checks all
existing owned files before deleting any, permits missing files on retry, and
retains nonempty directories. Siblings and hardlink aliases to replaced old inodes
remain untouched.

Independent review also found that an installed marker alone allowed activation
of a missing, changed or symlinked primary image. The repair now calls the
existing collection match check before any activation state/settings change and
reports how to repair the collection or resolve unsafe path substitutions. This
enforces RFC-0033's installed-asset precondition without a new ownership mechanism.

Enumeration and tool-reported KConfig read failures abort before settings/state writes. Framed
capture preserves terminal newlines until validation and refuses LF/CR values that
the existing marker cannot round-trip. An interrupted activation refuses a changed
desktop set instead of applying globally over uncaptured desktops. Deactivation
classifies the whole recorded set before writes, warns/skips genuinely missing
desktops after successful discovery, and keeps the escrow through write failures.
It never invokes global live apply; restoration applies at next login.

## Contract boundary

The accepted RFC files remain unchanged, following `docs/rfcs/README.md`.
The independently reviewed design treats this as a module-local correction of
RFC-0021's ownership and RFC-0029/RFC-0033's exact-recovery invariants. There is no
engine, hook contract, dependency or marker-schema change.

RFC-0021's directory-refresh wording is clarified in the module README: publication
is atomic per owned file, not a whole-collection transaction. Ordinary partial
publication remains installing and can be retried with install/update. Partial
removal retains ownership and can be retried with remove, or reconstructed by
install. No historical content registry or automatic rollback is added.

The existing absent/detached pre-existing-directory refusal remains. This repair
does not implement the audit's suggested adoption of sibling-only directories.
First-install shared-directory coexistence remains required milestone follow-up,
not optional work or a finding closed by documentation. Resolving installation
order and post-detach coexistence requires a separately reviewed ownership/contract
decision; this checkpoint fixes finding 5's destructive managed-update/removal
paths only.
Explicit update/reinstall still repairs modified marker-owned SVGs. Remove requires
current shipped bytes, so it cannot distinguish an older shipped asset from a user
edit and may require explicit update first. This does not grant ownership of other
SVGs, PNGs or neighboring files. Future changes to the three owned names need a
deliberate ownership decision.

RFC-0033 restoration is conservatively implemented without the optional global
nudge. Activation still has an optional live apply after successful preflight;
concurrent topology changes after preflight are outside the snapshot-based safety
guarantee. Live Plasma behavior and next-login effects remain unvalidated here.
KConfig's string reader can return a successful default for missing/unreadable
entries, so its exit status alone is not evidence that every internal read worked.
The repair independently requires a readable appletsrc and successful direct
containment enumeration before settings operations. These checks are a preflight
snapshot, not protection against concurrent configuration changes. The completed
native KConfig rehearsal below is separate evidence from mock tests.

## Completed evidence

Root executed the reviewed tests against unchanged production in an isolated RED
snapshot. The probe exited 0. The focused test run began at
`2026-11-03T07:03:57Z`, exec handle 68543, and terminated with status 1. All 94 labels
were inspected and matched the predicted result: 41 passed controls, 53 failed
regressions. Module tests: 17 passed / 19 failed; activation tests: 24 passed /
34 failed. The accurate mock also exposed the existing interrupted-restoration
test, which the old recording-only live-apply stub had allowed to pass.
Some RED cases deliberately expose operations missing from old production: the
exact-file publication/removal faults and deactivation-enumeration fault do not
reach their new injection boundaries on that baseline. Their explicit fault-hit
checks and retry outcomes were subsequently proven by the passing full suite;
RED alone was not evidence that those faults were exercised.

Private RED log:
`.local/state/atlas/ponytail-audit-20261103/wallpapers-fix/red-r1/focused-r1.log`
SHA256 `a3f50d5fb99b25b2cd57834ff052df77dd03bd4a0b1579eb3206de9efba956f8`.
The approved design and tests-only handoff retain source hashes and the predicted
label map separately from runtime evidence. Frozen test files are unchanged by
this implementation phase.

A separate tests-first addendum covered that activation asset precondition without
changing the original four frozen files or 94-test RED receipt. Root accepted the
supplemental isolated RED: probe exit 0; start `2026-11-03T07:48:38Z`; three
assertions, all failed as predicted (missing/changed/symlink primary); terminal
exit 1, tool chunk `8b1dbc`, no live exec session. Private supplemental log:
`.local/state/atlas/ponytail-audit-20261103/wallpapers-fix/red-asset-r1/focused-r1.log`
SHA256 `223c686437af984177c374f3ce12987ef6ead6ca69b7f0b2b17f6b9701123046`;
snapshot manifest SHA256
`c4a75198f7cc330532220f641e2a88b5a7ac437679c643030884f6bd8cdc75d1`.
Only after this accepted RED was the collection-match guard added. All five
test/fixture files remained frozen through the passing native/full-suite checks.

The RED environment used private HOME, all XDG roots, GNUPGHOME, runtime/temp
directories, synthetic identity/index, read-only source input, private /home,
/run, /tmp and /dev/shm, isolated namespaces and no operator bus or network access.
Desktop/package/privilege/service boundaries were mocked. Read, copy, rename,
delete and marker faults used ordinary nonzero exits, never crash signals. The
login-canvas coexistence case exercised its real file-only install hook under
private paths, without privileged activation. No real desktop, service, network or
package operation ran for this repair.

Independent implementation review and the scoped Ponytail audit follow-up are
complete: [review report](2026-11-03-wallpapers-review.md). They bind the module,
README and all five frozen test/fixture hashes, trace connected callers/owners,
and report no unresolved source finding in this repair. The approved module SHA256
is `a4a7294dc9d1def2ed59da44f5b128f5a58ae198aef6900da9b63d6e2263623b`.

Root then ran a separately reviewed private-file native KConfig rehearsal. Probe
exit 0; start `2026-11-03T07:58:29Z`; exec handle 15834; terminal exit 0. All
12 cases passed. Real `kreadconfig6` and `kwriteconfig6` exercised output framing,
empty/absent values, LF/CR refusal, missing/unreadable appletsrc handling,
per-desktop restoration, and ordinary native write-permission refusal followed by
recovery. The native reader returned status 0/default for missing and unreadable
files; the module's independent existence/readability checks refused them before
mutation. The permission fault returned native write status 2 and retained escrow
until a successful retry.

Private native log:
`.local/state/atlas/ponytail-audit-20261103/wallpapers-fix/native-kconfig-r1/native-r1.log`
SHA256 `4c60fed161d7d96ed41d44b3c62dac489bbacb29cd40d923ee76f087647f7f9b`.
Recorded binaries: `kreadconfig6`
`0e634c076856813930176c08e81d7e3d9ab9e5d7163663db936bf0ffa0dcd785`,
`kwriteconfig6`
`dde2fdf16306392d0623c967945edcb8a1d5a5f003f94f7d6b132cb2c5425c64`,
and `libKF6ConfigCore.so.6.31.0`
`f5519a10d370a43a2d2d02e9f58e7574c588da74de7ced09c5f66a29a98423e5`.
Only private config files were exposed to these tools. Live wallpaper apply stayed
stubbed; log messages saying “applied live” reflect the successful stub, not a real
desktop observation. This establishes private native-file behavior, not real
Plasma visual or next-login validation or distro qualification.

Root completed the full suite as the sole GREEN suite workload after source review
and isolation approval. Probe exit 0; start `2026-11-03T07:59:15Z`; exec 65366;
terminal exit 0. Result: **2,247 passed, 0 failed**. Root checked all 97 wallpaper
assertions: 36 lifecycle, 58 activation and 3 asset-precondition cases. The suite
also includes the repository's module checks. Per-file Bash syntax and scoped
`git diff --check` passed. No duplicate focused GREEN run was performed.

Private full-suite log:
`.local/state/atlas/ponytail-wallpapers-suite-20261103/full-suite-r1.log`
SHA256 `d26c6b38712a05301990e183132e0630033ec80e760b7d83fb1dfaf013626a0b`.
Native rehearsal and full suite used the same reviewed 385-file snapshot manifest,
SHA256 `258a636b4dc27d35fef30fd1abb9dbaac34ac1478bf8356b2be5bf6d33fca22f`.
Root confirmed the source, README and test bindings remained unchanged. Both
workloads are terminal; there are no live validation handles.

## Recommendation and remaining work

Recommend this scoped repair for the local checkpoint: independent final evidence
reconciliation and root review are accepted. A local commit is pending; no push or
publication is authorized. Required first-install wallpaper coexistence work
remains open. The remaining modules
affected by audit finding 6, unrelated whole-code audit findings, distro release
qualification, full newcomer journey and final Cloudflare security audit remain
outside this scoped repair. No publication is authorized by this report.
