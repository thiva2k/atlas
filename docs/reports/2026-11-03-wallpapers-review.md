# Independent wallpaper repair review

What this change does: The repair limits wallpaper lifecycle writes/removal to
three marker-owned SVG filenames and checks filesystem/read-command failures
before changing desktop settings. It restores saved monitor images individually,
without the global apply operation that could overwrite an already-restored image.

Review assumption: one local workstation operator, repeat runs and ordinary
failures. Concurrent desktop/configuration changes after preflight are outside
the stated snapshot guarantee. This is a scoped Ponytail Review/Audit follow-up,
not the whole milestone or a complete gstack release review.

## Source review

The ownership/read/restore implementation follows the approved module-local
design. No engine, hook contract, dependency, support tuple or marker-schema
change is introduced. Accepted RFC text is preserved; the README explains
per-file publication, recovery and existing adoption limits.

- `modules/desktop/wallpapers/module.sh:36` preflights the collection, its
  `backgrounds` parent and every owned destination before mutation. At `:52`,
  direct byte comparison checks both inputs and propagates comparison errors;
  unrelated sibling SVGs are no longer part of collection health.
- At `:63`, every source is checked and every candidate is staged before the
  installing marker and destination publication. Exact destination renames avoid
  truncating/chmodding an old hardlinked inode. Final matching precedes installed
  promotion. Failures leave ordinary retry paths, without claiming rollback.
- At `:92`, remove checks all existing owned files before deleting any. It skips
  already-missing files for interrupted-removal recovery, deletes exact names,
  and only removes an empty shared directory. It retains ownership on failure.
- At `:124`, discovery checks file readability and enumeration status, then each
  containment-plugin read. At `:146`, framed Image capture retains terminal
  newlines until LF/CR validation and preserves empty versus absent values.
- Activation checks required reads before escrow/settings writes and refuses a
  changed containment list when resuming. Deactivation at `:249` distinguishes
  successful discovery of absence from a failed read, classifies all recorded
  desktops before writing, retains escrow on failure and never globally nudges.

The configured XDG root remains user-selected; this repair does not add a general
ancestor policy or race-resistant filesystem transaction. Existing update/reinstall
semantics still replace modified exact managed SVGs. First installation and
reinstallation after detach still refuse a pre-existing collection directory,
including one containing only another module's files. Those limits are documented.
Finding 5's data-loss paths are repaired in this checkpoint, but its first-install
coexistence requirement remains open for the milestone. A properly reviewed
contract change must resolve installation-order and shared-directory refusal
before broad desktop compatibility or a complete newcomer journey is claimed.
Documenting this limitation does not complete that remaining requirement.

## Finding resolved after supplemental RED

1. **Activation trusted a stale installed marker without checking its asset**
   (`modules/desktop/wallpapers/module.sh:208-211`).
   - **What this is:** The runner dispatches `activate` directly; it does not first
     run the installation `check` hook.
   - **Problem:** After installation, delete, modify or replace the primary SVG
     with a symlink. The installed marker still permits capture and selection of
     that missing/unhealthy asset. This is pre-existing code, discovered during
     connected review; RFC-0033 §5.2 explicitly requires the installed asset.
   - **Fix:** Three conditional-call regressions were added and failed on the
     pre-guard candidate. The existing `_wallpapers_match` predicate now runs
     immediately after the installed-marker check, before tools, activation state
     or settings are touched. Its failed result returns with repair guidance.
   - **If we skip it:** Atlas can report activation success while selecting a
     missing or untrusted replacement image.

Root included this directly connected correction in the current checkpoint.
The reviewer checked that the only production delta after supplemental RED is the
single health guard, and traced its existing path/type/byte checks and failure
return. Deactivation still works independently of asset health, preserving the
recovery path. No unresolved source finding remains in this repair. The original
94-assertion RED evidence remains unchanged; all three supplemental regressions
now pass in the full suite.

## Reviewed and validated source

The complete candidate was reviewed, followed by a fresh review of the sole
post-supplemental-RED guard and documentation changes. These hashes were obtained
independently; all five test/fixture files remain unchanged from their reviewed
RED versions.

| File | SHA-256 |
| --- | --- |
| `modules/desktop/wallpapers/module.sh` | `a4a7294dc9d1def2ed59da44f5b128f5a58ae198aef6900da9b63d6e2263623b` |
| `modules/desktop/wallpapers/README.md` | `152e6598de9462a9309e898c943eadf45e77193306000c94302099594cb84f43` |
| `tests/test_module_wallpapers.sh` | `c98b45b6148ba1f902dc9b5954cb75b8ceedfe1dfe13cb1e8a7eaa6bd579435d` |
| `tests/test_activation_wallpapers.sh` | `02e1e65f46cdcb6b74cd8eb18d826d06775a40ee0884aa6ee207bf1b7355b610` |
| `tests/fixtures/wp_mocks.sh` | `9f743e66f858d58eab18ccbb4ecc64bb55db67580c23d44ba1e7b72350249a7f` |
| `tests/lib/wallpapers_fixture.sh` | `dfbce44ba808699e54b35725bfe371618ffd702f8a3e5066f11d4437e6fb8c0d` |
| `tests/test_wallpaper_activation_asset.sh` | `8f728a65abd3700a2ba7972e096076d295ba5b03dda62a1ca73ced2487e3b89c` |

## Independently reconciled RED evidence

Root operated the original isolated probe and focused RED run. This reviewer read
the complete log, checked all 382 frozen-source hashes, checked test/production
bindings, and reconciled every assertion label against the prior static prediction.
Probe receipt is exit 0; focused receipt is terminal exit 1, with **41 passing
controls and 53 failures across 94 assertions**. Module tests are 17/19;
activation tests are 24/34. This is regression evidence, not a passing repair.

- RED manifest SHA-256:
  `b8f6f55698c39a905d999510c1182357799e0513b04f2203c30f762da990c532`.
- RED focused-log SHA-256:
  `a3f50d5fb99b25b2cd57834ff052df77dd03bd4a0b1579eb3206de9efba956f8`.
- Original production module SHA-256:
  `fbdc47ea78b376d8acd44c8e734e41579173f6e4156048b3196cd914c82fb6bb`.

The truthful all-monitor mock exposed the old interrupted-deactivation assertion
and empty-prior round trip. Some cases fail before the old implementation reaches
the proposed fault boundary: exact-file publication/removal does not exist there,
and old deactivate does not discover desktops. Their explicit fault-hit/retry
checks now pass in GREEN; the earlier RED alone did not prove those injections
were exercised.

The separate asset-precondition RED was also independently reconciled: the complete
three-label log reports **0 passed / 3 failed**, probe exit 0 and focused terminal
exit 1. All 383 frozen-source hashes verified; the test hash above and pre-guard
candidate hash `9a5f33c37b46b24068037b78be815d7354cdd02d914fecb398b75ad71ae81d26`
match the snapshot. Supplemental manifest SHA-256 is
`c4a75198f7cc330532220f641e2a88b5a7ac437679c643030884f6bd8cdc75d1`;
log SHA-256 is
`223c686437af984177c374f3ce12987ef6ead6ca69b7f0b2b17f6b9701123046`.
The guard was added only after root accepted this supplemental RED.

## Native KConfig evidence

Root's isolated native rehearsal completed with probe exit 0 and workload exit 0:
**K1–K12 all passed**. This reviewer read the complete result log, verified its
hash and all 385 snapshot-file hashes, and matched the approved worker/module
bindings. The native manifest is
`258a636b4dc27d35fef30fd1abb9dbaac34ac1478bf8356b2be5bf6d33fca22f`;
native-log SHA-256 is
`4c60fed161d7d96ed41d44b3c62dac489bbacb29cd40d923ee76f087647f7f9b`.

The run used installed KConfig programs and ConfigCore 6.31.0:

| Native file | SHA-256 |
| --- | --- |
| `/usr/bin/kreadconfig6` | `0e634c076856813930176c08e81d7e3d9ab9e5d7163663db936bf0ffa0dcd785` |
| `/usr/bin/kwriteconfig6` | `dde2fdf16306392d0623c967945edcb8a1d5a5f003f94f7d6b132cb2c5425c64` |
| `/usr/lib64/libKF6ConfigCore.so.6.31.0` | `f5519a10d370a43a2d2d02e9f58e7574c588da74de7ced09c5f66a29a98423e5` |

Internal raw-byte comparisons passed for URL/space/equals values, empty versus
absent keys and decoded embedded/terminal LF/CR. Unrepresentable values were
refused before activation mutation. Native missing/unreadable reads actually
returned status 0 with the sentinel, while module filesystem preflight refused
activation. A native read-only write returned status 2; deactivation retained
escrow and retried successfully. Per-desktop A/B restoration, repeated operations,
empty/absent restoration and panel preservation passed.

The `applied live` log messages came from a recording-only shell substitute.
No native wallpaper apply executable, desktop session or GUI was exercised. The
Fedora gate was explicitly substituted for private asset setup inside minimal
`/etc`. This finite KConfig/file-contract result does not qualify a Fedora desktop,
prove next-login rendering, or cover every native I/O failure and concurrent edit.

The RED runs used separate namespaces, private HOME/XDG/runtime/temp/GPG paths and
private `/home`, `/run`, `/tmp`, `/dev/shm` and work files. Source/runtime inputs
were read-only; desktop/package/service/privilege interfaces were mocked, the
operator session and credentials were unavailable, and network access was absent.
The login-canvas case called its real private-file staging/verify path, never its
privileged activation. Faults used ordinary statuses, not crash signals.

## Independently reconciled full-suite GREEN

The sole broad GREEN run completed with **2,247 passed, 0 failed**, probe exit 0
and workload exit 0. This reviewer independently counted all 2,247 passing labels,
found zero failed labels, inspected every wallpaper label, and verified all 385
snapshot hashes and terminal receipts. The wallpaper sections contain exactly
36 module, 58 activation and 3 asset-precondition assertions: **97 passed**.

Full-suite log SHA-256:
`d26c6b38712a05301990e183132e0630033ec80e760b7d83fb1dfaf013626a0b`.
The suite uses the same manifest as the native rehearsal:
`258a636b4dc27d35fef30fd1abb9dbaac34ac1478bf8356b2be5bf6d33fca22f`.
The log terminates with `FULL_SUITE_EXIT=0`. Root reported exec 65366 terminal;
this reviewer did not poll or operate that process.

Passing cases now require and reach the actual exact-file publication/deletion
and deactivation-enumeration fault boundaries, including their fault-hit files and
recovery assertions. Staging failure, unchanged siblings, hardlink preservation,
comparison failure, restore/finalize retry, failed read capture and damaged-asset
refusal also pass. Tests and assertions were not weakened between RED and GREEN.

The complete live snapshot comparison found only subsequent evidence/tracking
changes in the repair report, this review report, `plan.md` and `progress.md`. Production,
README, tests/fixtures and every other snapshot path remained byte-identical.
No focused GREEN duplicate was needed. The already reconciled 12-case native
result remains separate evidence from this mocked full suite.

## Coverage and remaining validation

Read the normative repository documents and accepted wallpaper/activation RFCs,
the whole-code audit and supplement, the complete wallpaper module/README/assets,
all three complete wallpaper tests, the mock and shared fixture, and their diffs.
Traced runner dispatch and assertion semantics, all changed helper consumers, and
connected login-canvas staging and Hyprland background paths/consumers. Shared
asset owners include login-canvas's `atlas-login-canvas.png` and Hyprland's
`atlas-lock-bg.png`/`atlas-wall-bw.png`; tests also preserve arbitrary user siblings.
No unrelated module's open audit finding is claimed fixed by this review.

Applied Ponytail Review/Audit and Karpathy's minimal-change/observable-outcome
checks. Relevant gstack checklist questions covered data safety, guard/value
completeness and assertion integrity; the full release workflow was not performed.
Tests were reviewed before execution, including ordinary failure reachability,
independent global-mock effects and unchanged-state assertions. This reviewer
executed no test, desktop, service, package or network workload.

KConfig can return a default with success for unavailable entries, as the native
rehearsal confirms. The code checks file readability and tool-reported failure;
neither mocks nor these finite native cases establish every KConfig failure
semantic. The full-suite and native results establish the scoped safety repair's
tested behavior; they do not close the remaining coexistence contract work or
replace actual desktop/newcomer validation.

Verdict: accept this safety repair as a local checkpoint. No unresolved source
finding remains in the scoped change. First-install shared-directory coexistence
remains required milestone work. Real Fedora desktop/next-login validation, distro
qualification, the full newcomer journey and final Cloudflare audit remain open;
this review does not authorize publication or claim milestone completion.
