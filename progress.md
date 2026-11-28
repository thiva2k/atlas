# Atlas work progress

## Cloud agent handoff

The maintainer approved publishing work in progress on the existing public
`thiva2k/atlas` branch `feat/hyprland-source-build`. Merging into `main`
and releasing the milestone still require the maintainer's review.

**Goal.** Give someone moving from Windows a verified path to set up Git
with Atlas on Ubuntu 24.04, check the result, repeat setup safely, and recover
while preserving their Git settings and credentials.

1. Start from the feature branch. Confirm `git merge-base --is-ancestor
   d042969 HEAD` succeeds and record the full checkout commit in `progress.md`.
2. Walk through `modules/core/git/README.md` against the published module and
   tests as a newcomer. Fix one missing setup, verification, or recovery
   instruction. If all three are covered, record the exact instructions and
   supporting evidence. Have an independent reviewer check the result.
3. Continue the support matrix and newcomer walkthrough while native testing
   is blocked. The reviewed isolated suite had 3,028 passes and zero failures.
   Ubuntu qualification still needs a disposable Ubuntu 24.04 guest on a
   runner with working KVM, 90 GiB free disk and 6.5 GiB available RAM. Use
   the discovery and native authentication steps below before exercising the
   Git lifecycle. Keep SSH material, backups and private VM artifacts local.
4. Record evidence, remaining gaps and the next action in both trackers. The
   milestone review needs the verified support matrix, repeat-run and recovery
   evidence, independent review and the final security audit.

## Cloud checkpoint — 2026-11-28

Feature branch `feat/hyprland-source-build` started this assignment at
`a987ff66f027f156dc4477ef78aba8bc3c5fe563`. Both
`git merge-base --is-ancestor a987ff6 HEAD` and
`git merge-base --is-ancestor d042969 HEAD` exited 0.

The [Git guide](modules/core/git/README.md) previously opened with an install
command before explaining the Ubuntu restriction. It now starts Ubuntu 24.04
users with `git --version`, points them to Git's Debian/Ubuntu instructions
if the executable is missing, and explains why their existing settings and
credentials need no repair after an unsupported-platform refusal.

Where Atlas enables the module, run `atlasctl install core/git`, then
`atlasctl verify core/git` after success. Repeating install skips healthy
configuration. After an interruption, address the reported problem and repeat
`atlasctl install core/git` for an installing record or `atlasctl update core/git`
for an updating record, then verify. Preserve the record and existing user
configuration. The [runner](internal/runner.sh) checks platform eligibility
before install or update. The [Git tests](tests/test_module_git.sh) cover
verification on fresh and managed accounts, preservation of user settings,
and retries after failures at each configuration publication step.

| Ubuntu 24.04 scope | Evidence and status |
| --- | --- |
| Installer pinned at `a987ff6` | [Qualified for bootstrap](docs/reports/2026-10-30-bootstrap-real-qualification.md). It downloads the default branch, currently `main`. |
| Public `main` installer at `2379b11` | Uses DNF when Git is missing. The Ubuntu bootstrap qualification applies only to the pinned installer. |
| Git candidate in headless containers | Reviewed [install and repeat-run evidence](docs/reports/2026-10-31-git-ubuntu2404-sudo-validation.md) and [partial package failure and recovery](docs/reports/2026-10-31-git-ubuntu2404-failure-validation.md). |
| Feature-branch Git module on Ubuntu | Install and update remain gated. The [headless closeout](docs/reports/2026-10-31-git-headless-qualification-closeout.md) holds tuple promotion. The [metadata review](docs/reports/2026-11-27-ubuntu2404-release-metadata.md) leaves native APT authentication open. |

In a fresh private HOME and XDG directories on the **Debian cloud host**, the
CLI install probe exited 5 because platform identity could not be verified.
Status exited 0 with `not installed`. Verify exited 0 with
`skipping verification`. In a second private probe, substituting only the
platform detector with `ubuntu:24.04:x86_64:mutable` made the runner report
that platform as unsupported and exit 5. No global Git configuration, Atlas
fragment or install record appeared. Native Ubuntu was not exercised. The
previous isolated suite result remains 3,028 passed and 0 failed. It was not
rerun for this documentation change.

Independent review accepted the README with no required corrections. Next,
run the private controller
readiness check on a persistent KVM runner with 90 GiB free and 6.5 GiB
available RAM. This runner has no `/dev/kvm` and 59.7 GiB free. The
discovery round, native authentication and guest Git lifecycle remain open.

### Installer revision follow-up

The walkthrough resumed at `8034d3f214420f915cffc3dcd747a0961b8acc0b` on
`feat/hyprland-source-build`. Both ancestry checks above passed. Five download
examples in the [README](README.md), [Quick Start](docs/quick-start.md) and
[installation guide](docs/installation.md) now use the qualified installer.
A fresh HTTPS download matched the checkout and the qualification report's SHA-256,
`ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`.
The downloaded script passed `bash -n` and displayed bootstrap help. Both
custom-path documentation fixtures passed (exported and inline `ATLAS_HOME`).
A fresh default HTTPS clone selected `main` at `2379b11` and its
`./atlasctl --help` displayed usage. These checks exercise the download and
command guide. Native APT authentication and the Git module rehearsal in a
booted Ubuntu guest remain pending.

Independent review flagged a README sentence that could imply the downloaded
`main` checkout includes the feature branch's platform checks. The README now
tells Ubuntu users to stop after opening help. The independent reviewer
rechecked the correction and accepted all three guides.

## Current status — 2026-11-27

**Icons exact recovery (RFC-0042): closed.** The scoped icons read and restore
findings are closed within the limits in
`docs/reports/2026-11-08-icons-recovery.md`.

- **Final full isolated suite.** Herdr job `t1j` ran the reviewed green-r2
  snapshot (418 files, manifest `214778e0…68f9`). Exit 0: **3,028 passed /
  0 failed**, `FULL_SUITE_EXIT=0`. The private log is
  `green-r2/suite-herdr-20261127.log`, SHA-256 `e9265d10…59bd`.
- **Earlier evidence is kept below:**
  - RED 195 / 104 and focused GREEN 299 / 0;
  - the first full suite, 3,027 / 1. Its one SSH failure is consistent with
    the proven fixture flaw, which was corrected in the test only. The
    failing input was not captured;
  - the focused SSH check, 1 / 0;
  - two interrupted reruns (sessions 74782 and 66464), with no result and
    their logs preserved.
- **Working tree matches the snapshot.** The icons `module.sh` and README,
  `tests/test_activation_look.sh`, `tests/test_ssh_recovery_archive.sh` and
  RFC-0042 match the snapshot hashes.
- **Commits.** The SSH fixture correction is already its own local commit,
  `13587f0`. Root commits the icons changes as a separate local checkpoint,
  then the metadata report and trackers. No push.
- **Not covered:** no distro or module tuple is qualified, and there is no
  live Plasma or next-login check.

**Git native qualification, Ubuntu 24.04: metadata stage.**

- **Fetch.** The corrected four-anchor InRelease fetch completed: exit 0, 4
  files, 634,275 bytes. It used helper v3 `ef63543a…059ab`, plan
  `94cfc1a2…78641` and gate `4c2f9670…8dd1`.
  - t1h's read-only independent review is a PASS for the fetch claim only;
    see `docs/reports/2026-11-27-ubuntu2404-release-metadata.md`.
  - The failed v1 fetch (exit 65) is preserved.
- **Anchors ISO.** Root built the private `ubuntu2404-anchors-iso-v1/anchors.iso`
  (SHA-256 `d1b2eca9…1d2e`, 1,013,760 bytes).
  - Root reports that xorriso extraction verified exactly five readable files,
    the four payloads plus the manifest, and every hash.
  - t1h confirmed only the ISO's hash and size.
  - The ISO has not been attached or booted.
- **Limits:**
  - unauthenticated: there was no keyring signature check;
  - metadata only: no `Packages` indexes, archives, APT, VM or package run;
  - a moving snapshot with no `Valid-Until`;
  - Ubuntu 24.04 and Git on Ubuntu are not qualified.
- **APT media harness (private, simulated only).** The adapter
  `apt-integration-20261127/host_media.py` (now `7b919ca8…7413`) attaches the
  anchors ISO as a second read-only CD through the frozen `host.py`.
  - Review follow-up: the adapter now pins `apt_media.py` (`e9425319…78be`)
    and executes only the hashed bytes, so the gate's adapter hash binds the
    helper. Any future prepare or launch gate must bind the new adapter hash.
  - Tests now use one private base per test for HOME/XDG, firmware, claim and
    the socket directory, with QEMU, subprocess and `/dev/kvm` stubbed. The run
    used a short private TMPDIR, needed by the UNIX socket path limit.
  - Evidence: RED 9 tests with only the new changed-helper test failing; GREEN
    adapter 9 / 0 and staging 9 / 0, both exit 0. The private bases were
    removed empty. No `/tmp/atlas-policy-*` path, bytecode or frozen input
    changed.
  - t1g verified these results. Its independent Ponytail review accepts the
    host-media simulation at single-operator load. No new commit was made for
    this private work. The latest local commit is `1ac0d68`.
- **Source bundle.** `source-refresh-20261127/source.json` is `dc3c8c42…07bf`,
  refreshed from `1ac0d68`. It keeps the same 11-file allowlist for both
  production and candidate. The only difference is the candidate-only tuple
  declaration in `modules/core/git/module.sh`. It has not been run in a guest.
- **Next.** Run native APT with its default authentication. That
  authentication is still pending, and this harness scope authenticates no
  metadata and launches no VM.
  - Runtime prerequisites are now handled by the round-1 controller below.
  - Latest preflight (20:49): about 7.7 GiB `MemAvailable`, which clears the
    6.5 GiB floor, and 74.6 GiB free disk, below the 90 GiB minimum. No VM
    may start until there is enough disk.
  - Do not refetch the anchors or rerun the capture.

- **Guest round-1 discovery entry point (private, simulated only).**
  `git-native-policy-20261031/guest-apt-round-20261127/apt_round.py`
  (`e25fc16a…0547`) provides `run('proxy-update-r1', uuid, gate, baseline,
  prep, collector, transport, pins)`. It reuses the unchanged `cache_prep-v2`
  (`c4da1fb2…2756`) and `static_cache` (`c01bef58…6083`) and runs the exact
  two-origin loopback `apt-get --error-on=any … update`.
  - It classifies `discovery` only when all of these hold: exit 100; every
    bound anchor received a complete GET at its manifest length; every 404
    receipt is bound to its URL; stderr contains only those 404s plus APT's
    summary; and no measured baseline field changed outside
    `/var/lib/apt/lists/`. `pkgcache.bin` and `srcpkgcache.bin` are not
    observed.
  - Every other outcome is `review`. That includes exit 0, a signature or
    validity diagnostic, HEAD requests, partial anchors and unrelated errors.
    `native_authentication_performed` is always false.
  - It refuses, before invoking `apt-get update`, a wrong gate, pins, UUID, machine
    identity or media mount; a listener that does not belong to the expected
    user; and an unsafe or stale receipt log.
  - Focused synthetic tests: 21 / 0 with exit 0 and no warnings. Mutation
    checks killed 23 of 23 mutants. Nothing ran: no VM, APT, sudo, socket or
    network.
  - The real VM round and native authentication remain pending the
    resource preflight.
  - t1g's scoped independent Ponytail review, after root reviewed source
    `e25fc16a…`, tests `ce0fbb5d…` and the connected `cache_prep`/transport
    paths, accepts synthetic guest discovery only. `discovery` requires a
    complete GET of every bound anchor at its exact length, the recognized
    exit 100, and only the bounded 404 diagnostics; every other outcome is
    kept for review. Native behaviour is unverified.
- **Round-1 controller (private, simulated only).**
  `apt-round-controller-20261127/apt_round_controller.py` (`2fbe71c0…ab00`)
  runs one fresh discovery guest from one reviewed master approval:
  - resource floor, pins, master and read-only claim checks, and a fresh run
    root;
  - fixture copy from `ubuntu2404-media-v1`, then the reviewed media-adapter
    prepare;
  - archive of the closed `ubuntu2404-cache-v1` claim, then a detached launch
    supervisor;
  - login, cloud-init and provision, with the seed mounted by label;
  - a read-only `ATLAS_APT_META` mount, the nonroot listener, source-bound
    root discovery, an orderly stop and a receipt hash match;
  - graceful shutdown and terminal proof.

  Frozen consumers get derived gates under `ROOT/gates`.
  - Shutdown happens only when there is a bound terminal record, a clean
    listener stop and verified package state.
  - After launch it never kills, retries or claims an exit without
    launch/terminal receipts bound to this guest's UUID and PID. An unproven
    lifetime is reported as `reconciliation_required`.
  - Tests `739caec9…fbf3`: 24 / 0 with exit 0 and no warnings, every external
    action injected. The generated shell and Python bootstrap was checked
    with `bash -n` and `compile` only. 30 of 32 mutants were killed; the 2
    survivors are redundant duplicate guards.
  - t1g's final local review accepts the simulated scope.
  - Root ran only the read-only `check` on the final bytes. It returned exit
    65, `stopped_before_launch`, with 74.64 GiB free. No run root, claim
    archive or records directory exists, and the global claim bytes are
    unchanged.
  - The maintainer tested the Codex Cloud runner for `thiva2k/simpl-calculator`.
    Opening `/dev/kvm` failed
    with `ENOENT` before VM creation, and the probe found no installed QEMU
    or other VM runner among those it checked. The workspace had 59.73 GiB
    free (90 GiB required). Effective available RAM was about 31.93 GiB
    (6.5 GiB required). This runner cannot host the Ubuntu check as configured.
  - On the workstation, the host check opened `/dev/kvm` and
    `KVM_GET_API_VERSION` returned 12. The host has
    `qemu-system-x86_64` installed. Before cleanup the workspace had 74.67 GiB free.
  - The authorized cache cleaners completed without errors. The uv cleaner
    reported 12.2 GiB and the system dnf5 cleaner reported 7 GiB. After
    cleanup the workspace measured 82.41 GiB free, about 7.6 GiB below the
    90 GiB requirement. Available RAM was about 7.8 GiB. The native controller
    check exited 65 with `stopped_before_launch`. No guest started.
  - Stage the Ubuntu harness on a persistent KVM-capable Linux runner and
    run its readiness check. The cloud documentation work can proceed in parallel.
  - **Next real operation, once `check` reports `ready` at 90 GiB or more
    free:** root reviews the printed `expected_master`, saves it as a private
    0600 approval, and runs
    `python3 -B -I apt-round-controller-20261127/apt_round_controller.py run --approval <master>`.

The cross-distro milestone remains pending the user's review.

## Historical: RFC-0042 icons implementation — 2026-11-08 to 2026-11-27

Superseded by the current status above. This section is kept as the record.

### RFC-0042 accepted; bounded icons implementation resumes — 2026-11-08

The maintainer explicitly approved RFC-0042 on 2026-11-08, after the root and
independent reviews, and asked to keep the icons work short. The RFC status is
now Accepted. Its behaviour text is unchanged; only the status line changed,
so the reviewed hash below no longer matches the file. The accepted file's
SHA-256 is `9e2bbe49f1d7339e0ca78b5eb9ed75e352a0f85a974add720d012353a55604c3`.

Steps, in order (all complete):

1. t5 owns the icons test block and the tests-first preparation.
2. Root reviews the test isolation before RED.
3. Production implementation of `desktop/icons` only.
4. Ponytail review and the required checks.
5. Return to the core cross-distro work.

There is no new design work and no other module is in scope.

Ownership at the time (historical; the t5, t6 and t10 work has finished):

- **t5 (Claude):** the icons `module.sh` and README implementation only. The
  tests are frozen.
- **t6 (Gemini):** the private implementation and harness scripts that adapt the
  existing isolation enclosure. The user welcomes a larger Gemini contribution to
  the implementation.

**RED result.** These steps ran in the isolated harness; the logs are the
private `implementation/harness/syntax.log` and `red.log`.

- Root's isolated probe passed (418 files).
- The syntax check reported 299 passed and 0 failed. The earlier prediction
  of 297 was off by 2.
- The focused RED run had 195 passed and 104 failed, with exit status 1. All
  104 failures are in icons.
- The frozen test manifest's SHA-256 is
  `bb35fb5fe4098a4cd51343bb5c158cc387ade1302fcb552e7112c031c95e6aec`.
- Gemini's Ponytail test review accepted the tests.
- Root independently confirmed the cursor and fonts test bytes are unchanged.

**GREEN status.**

- Focused GREEN: 299 passed, 0 failed, exit 0.
- `bash -n` passed on all 134 frozen shell files.
- Snapshot: 418 files, manifest
  `fed6d1b84946288ee1b950c82d3186e864ea26911d173abead7fb2e44458cbca`. The
  pinned `module.sh` (`3573b4da…`) and tests (`1904c074…`) are unchanged.
- t10's final ponytail review found no blockers (private
  `implementation/final-review.md`).
- After the snapshot, t5 applied the review's nice-to-have to the README. It
  is a docs-only wording change ("may apply live"). The README hash moved from
  `08339cc2…` to
  `03f6524a591caea221917d86e344f1636bdfd928f01b718fc455b2a79cb7c6db`, and that
  version was not re-run.
- **Full isolated suite** (session 10295, private
  `implementation/green/suite.log`): exit 1, 3,027 passed and 1 failed.
  - The one failure is the SSH recovery archive validation, with diagnostic
    "FAIL parser mode" (suite.log line 3157).
  - All icons rows passed.
  - Root is investigating the frozen-test cause. No production change is
    authorized.
- **The icons commit and closeout were held** until the reruns completed
  (superseded: closed after the 3,028 / 0 suite). Focused GREEN stays at
  299/0.
- **SSH failure diagnosis.** The fixture flaw is proven: the old mutation
  could rewrite a random hash that contained `600` and leave the mode
  unchanged. The original failure is consistent with that flaw, but its
  failing input and hash were not captured.
- **Fixture correction, test only.** `tests/test_ssh_recovery_archive.sh` is now
  `e99e6ab8…543e`. t5's independent fixture review accepted it with no blockers
  (private `ssh-fixture-independent-review.md`, `2f2230e…`).
- **green-r2 freeze (root).** 418 files, manifest
  `214778e0f105b36517c17f352723a684ac833ce1f81188929973d979eb3968f9`.
  - Production code is unchanged.
  - Changed: the SSH fixture, the docs-only README and the trackers.
- **Focused isolated SSH check.** 1 passed, 0 failed, exit 0. The log is private
  `implementation/green-r2/ssh.log`.
- **First full-suite rerun: interrupted, no result** (session 74782, private
  `implementation/green-r2/suite.log`). That session no longer exists. Its log
  ends partway through the SSH tests with no summary or exit status, so it is
  neither a pass nor a failure. The first run's 3,027 passed / 1 failed is
  preserved.
- **Second rerun, 2026-11-27: interrupted, no result** (session 66464, private
  `implementation/green-r2/suite-resume-20261127.log`). The terminal runtime
  restarted. Root verified that the session disappeared and no Atlas
  bubblewrap process remained. The log stops partway through the Git tests
  with no summary or exit status. Both interrupted logs are preserved.
- **Third rerun, 2026-11-27: passed.** It ran as durable Herdr job `t1j`
  (private `implementation/green-r2/suite-herdr-20261127.log`, SHA-256
  `e9265d10…59bd`) on the same reviewed, immutable green-r2 snapshot. Exit 0:
  3,028 passed / 0 failed, `FULL_SUITE_EXIT=0`, confirmed by root. Source
  hashes and reviews are unchanged.
- All production and test files are now frozen.

t10 drafted `docs/reports/2026-11-08-icons-recovery.md`. It records this
result. Its recommendation is now Closed.

**Core action after the icons checkpoint (historical; see the current status
for the next step).** This was resumed from t5's
private `git-resume-20261108.md` (final `8b1e712f…`).

- Native request capture is already complete and was reviewed on
  2026-11-02 (52 URLs).
- Done 2026-11-27: the fresh fetch of the corrected 4 InRelease anchors, using
  the reviewed `acquire_batch-v3.py`, into a new v2 destination. Root ran it
  ahead of the icons checkpoint. See the top section and
  `docs/reports/2026-11-27-ubuntu2404-release-metadata.md`.
- Root binds readiness and execution; an independent reviewer checks the
  receipt.
- No VM or package work yet.
- The Git native qualification was prepared in the private
  `git-fetch-resume-20261108.md` (`a2e6f6e3…`). Its fetch step is now done.
  Its next step is native APT authentication and cache integration. Native
  request capture is not rerun, and the anchors are not refetched.

The old "next implement/review native request capture" statement in the
core plan is marked superseded.

## Icons preparation complete; awaiting maintainer decision — 2026-11-08

Root verified the corrected private test-binding.md, SHA-256
`bc938a903e62e370f29e5ca17c660312f5c7ed37f9fc5b8b5dd691c7382348fa`.
The plan contains 124 proposed new cases plus 14 existing activation cases;
10 lifecycle cases remain separate. Counts are predictions, not executed results.
Fixture isolation, the vacuous assertion replacement, and direct caller-environment
checks are specified. Manual test review was performed; gstack test-audit was
not invoked. t5 and t10 have completed their assigned preparation work.

This entry is superseded by the entry above: the maintainer approved RFC-0042
on 2026-11-08, and tests-first implementation is now authorized.
No production/test changes or native validation occurred during this preparation.

## RFC-0042 review record — 2026-11-08

t10 delivered `docs/rfcs/RFC-0042-icons-exact-recovery.md` (Status: Proposed,
untracked). Its SHA-256 is
`977f617764c10b4546c2c819f4646538cfbac4b4a6e58db7121bc91e71330148`.

The root review and the independent t6 review are both complete. t6 accepted
this exact hash with no blockers. The receipt is
`.local/state/atlas/ponytail-icons-read-fix-20261108/rfc-review.txt`, a
verbatim, read-only copy of t6's terminal output. The file stays frozen. Its
scope:

- It amends RFC-0030 §5.1, §8 and §9 decision 3 without editing RFC-0030.
- Named restore goes through `kwriteconfig6 -- "$prior"` and applies at next
  login.
- Activation runs the tool with command-scoped `QT_QPA_PLATFORM=offscreen` and
  `QT_QPA_OFFSCREEN_NO_GLX=1`. The documented limits: no guarantee against
  crashes or GPU access, and inherited theme and input-method plugins sit
  outside the guarantee.
- Post-write verification is exact, with state-specific retries.
- The schema and ownership are unchanged, and the identifier is corrected to
  `prior_icontheme`.
- It claims no qualification.

The pre-write/post-write correction is complete:

- A failed pre-write read refuses with no change.
- A failed or mismatched post-write readback refuses and says the setting may
  already have changed. The record is kept as `activating` or `active` (§3 and
  §6).

The draft is 219 lines; the line target is editorial and is not a gate.

Frozen design r3 is unchanged:
`8a6a14ceb203f4864725646ca03dc6cc322fddc4adc991435b8574ec0358276b`.

The maintainer approved both decisions:

- exact named restore that applies at next login, which gives up live
  restore;
- the command-scoped offscreen + `NO_GLX` apply, with its stated limits.

While that decision is pending, t5 delivered the private `test-binding.md`.
It maps rows R1–R14 to the existing test fixtures, and root has reviewed it.

Root accepted:

- a test-only `KDE_SKIP_KDERC=1` default, with an explicit unset in the
  cases that need it, and a synthetic `/etc` spy;
- a correction to a second misleading test label and comment;
- a meaningful replacement of an existing row.

Root asked for these report corrections:

- describe the existing-row replacement as a replacement, not an extra
  test;
- attribute the manual workflow correctly;
- remove any claim that RED was executed;
- check the caller's environment directly for R14.

t5 corrected the report before the maintainer's decision. That work ran no
code, test or native validation, and edited no production, test or RFC file.

Nothing has been implemented yet. Implementation follows the tests-first order
above.

## Frozen icons design accepted; RFC draft review — 2026-11-08

Independent t6 accepted design r3 digest8a6a14ce…58276b with no blockers;
receipt design-review-r3.txt. This permits RFC drafting only, not implementation.
RFC0042 draft now exists, Status Proposed. Root found misleading generic
no-change statements for read failures; t10 must restrict these to pre-write
reads and preserve truthful post-write state/setting uncertainty. Editorial
line target is not a correctness gate; author instructed to stop shortening
passes and deliver coherent corrected draft. Next final root and independent
RFC review, then concrete user decision under repository approved-RFC rule.
No module/test changes or native probe authorized.

## Icons final design frozen; RFC draft assigned — 2026-11-08

Claude completed design r3, SHA8a6a14ceb203f4864725646ca03dc6cc322fddc4adc991435b8574ec0358276b.
Root checked predicate consistency, command-scoped QPA pair, state-specific
retries, write-flag reset, absence-confirmation cases and provisional counts.
t6 independently reviews this fixed digest; design must not change meanwhile.
t10 now exclusively drafts docs/rfcs/RFC-0042-icons-exact-recovery.md, Status
Proposed, concise concrete amendment; no edits to original RFC0030 or code.
Tradeoff: exact named restore via kwriteconfig6 applies at next login. No
acceptance or implementation claimed; user decision follows reviewable draft
and independent review. t5 finishes private evidence wording corrections.

## Offscreen proposal independently accepted — 2026-11-08

Gemini t6 accepted offscreen-evidence.md and the two command-scoped QPA
assignments with no blockers, limited to source-backed integration avoidance.
Private receipt offscreen-review.txt. Neither runtime behavior, no-crash nor
no-GPU guarantees were established. Root notified t10; final coherent design
and digest are next, then frozen independent design review and RFC drafting.
No new code/test/native validation run; proposal acceptance is not milestone
or module qualification. t5 continues evidence wording corrections.

## Offscreen source evidence received — 2026-11-08

Private offscreen-evidence.md identifies installed Qt6.11.2 offscreen plugin
as X11/GLX-capable. Source selects plain integration when
QT_QPA_OFFSCREEN_NO_GLX is nonempty; DISPLAY access is lazy otherwise. Fedora
patch list was checked for these relevant source targets. No native execution.
Root proposes command-scoped offscreen + NO_GLX=1, retaining bus/session and
plugin preferences, with no no-crash/no-GPU guarantee. t10 integrates into
final design and mock scope tests; t6 independently reviews this source-based
choice. t5 now exclusively corrects tool-evidence.md using confirmed review
findings; host-contamination finding was withdrawn. Next freeze final design
for review, then concise RFC0042 proposal for exact restore/activation behavior.
No production edits or native probe authorized yet.

## Icons independent design review follow-up — 2026-11-08

Preserved Gemini findings in private design-review-r2.txt. Concrete additions
requested: interrupted activating restore with silent writer, absent-delete
wrong value, failed post-delete absence confirmation, and absent-delete retry.
File-backed wrote flag must reset before every hook/pre-read; retain newline-
less framing coverage. Some predicate comments may reflect concurrent old
design; root requires reconciliation against final snapshot. RED counts remain
provisional until concrete test labels/assertions are authored and reviewed.
t10 is making design-only corrections; t5 source-only offscreen report remains
live and unsaved. No implementation/RFC/native probe gate has passed.

## Icons r2 reviewed; corrections pending — 2026-11-08

Offscreen prerequisite delegated to existing t5 fish pane: launched normal
Claude Opus5.5 for a narrow source-only investigation. Sole ownership is
private offscreen-evidence.md; no Qt execution, native tests, builds, settings,
agents/advisors or commits. Determine Qt6.11.2 offscreen X/GLX initialization
with DISPLAY set and minimal supported command-scoped mitigation; no no-crash
guarantee. t10 retains design.md ownership; t6 independent review continues.
Root clarified gstack skill is available on disk even if absent from Claude's
Skill catalog; the report must not call it uninstalled without that distinction.

Recovered author saved design r2. Proposed RFC0030 revision uses exact
kwriteconfig6 named restore (next-login behavior) and command-scoped offscreen
activation. Root found conflicting predicate/tests: all-hyphen refusal versus
accepted -dash/--help cases and cursor-equivalent claims. Returned for one
consistent writer-based predicate. Offscreen X/GLX behavior when DISPLAY is
set must be resolved source-only before a safety claim or native probe.
Gemini evidence findings preserved in private evidence-review.txt. Root
challenged its host-global contamination claim: existing wrapper already has
synthetic /etc and private XDG_CONFIG_DIRS; reviewer must verify before keeping
that finding. Genuine kdeglobals cascade semantic wording remains to reconcile.
t6 now independently reviews saved design r2; t10 corrects design only.
No production/test/RFC changes or native executions authorized.

## Independent icons evidence review — 2026-11-08

Gemini t6 completed review with six findings; verdict fix1/2/3 and account
for4/5/6 in design/RFC. Root verified finding1: Qt startup options can take
effect before argc rejection, so claiming every option prior fails safely
is wrong. This was relayed to design author t10. Terminal rendering corrupted
parts of remaining findings; t6 is restating them plainly before root accepts
or assigns fixes. Do not treat unreadable findings as reviewed or resolved.
t10 remains live writing design r2; saved file is still r1.1. No production,
test or native probe execution is authorized until design/RFC gate is settled.

## Icons design worker recovered after Herdr restart — 2026-11-08

Independent reviewer recovered in existing t6 pane using agy/Gemini4Argon,
working directory Atlas. It advanced past the sign-in warning to a requested
Ponytail skill-file read, which root approved individually. Do not classify
that warning alone as a hard authentication failure. t6 reviews tool-evidence
r2 only; t10 still authors design r2 (last bounded wait confirmed working).
No production changes or validation workload authorized.

Authoritative hc inventory: t9 and obsolete t8 finished stopped_by_restart;
t6/t10/t15 returned as fish shells, not live agent work. Saved design remained
r1.1; tool-evidence r2 survived. Root launched explicit claude-opus-5-5 with
normal settings in existing t10 shell pane and verified foreground Claude PID5529,
status working. No pane/layout restructuring; main layout confirmed. t10 now
owns ONLY private icons design.md to finish r2; old evidence task is complete.
Assignment includes exact-restore, QPA/bus distinction, no unsafe Qt probes,
no production/tests/RFC edits or native executions, and no further delegation.
Next: inspect r2, independent review, then concrete RFC proposal if required.
No Atlas validation process is running; last code checkpoint remains c76d6ac.

## Herdr control unavailable during session shutdown — 2026-11-08

Latest hc read failed: systemd exit.target has a start job queued and starting
hc-serve would be destructive. Root did not retry/restart core or launch agents.
Last authoritative t9 status was working on icons r2; t10 evidence r2 is saved.
Do not assume either agent finished or was killed solely from this IPC failure.
On resume check hc availability/status before sending or restarting work.
Root additional design feedback: QPA offscreen and D-Bus notifications are
independent; env display presence is not proof of working display. Do not
complete this repair by merely refusing common breeze restoration; prepare a
concrete exact-restore contract proposal and review any necessary RFC change.
Private tool-evidence r2 now corrects base c76d6ac and withdraws the unsupported
claim that removal necessarily leaves effective breeze. No native icons probe,
production or test edit has been authorized. Next inspect saved design revision,
reconcile evidence, and obtain independent review before implementation.

## Icons design review findings — 2026-11-08

Reviewed private design r1 and tool-evidence from t9/t10. Primary-source
evidence identifies basename normalization, Qt argument consumption, ignored
save status and KConfigSkeleton default-key reversion. These are not native
observations; Fedora patches have not been checked. Root rejected accepting
absence alone as exact restoration, and rejected native probes with Qt startup
options. Offscreen avoids a known display-init failure but cannot guarantee
crash isolation. t9 prepares r2; t10 corrects base metadata and fallback/default
inference. Both are existing live tasks; no production/test changes or probe
runs authorized. Next review r2 against exact restore contract; any necessary
RFC0030 behavior change must be presented concretely before implementation.
Broader Git qualification still holds promotion pending native policy/labels;
headless four-distro evidence remains recorded in its 2026-10-31 closeout.

## Icons recovery design started — 2026-11-08

Cursor checkpoint c76d6ac complete locally (2904/0); no push. Next module is
desktop/icons, continuing whole-code audit finding6 before module qualification.
Claude t9 owns private ponytail-icons-read-fix-20261108/design.md; Claude t10
owns tool-evidence.md in the same private state directory. Both tasks are
design/source inspection only: no production/tests changes or native tool runs.
Root confirmed unchecked reads in activate/deactivate, stale README claiming
no settings changes, and an existing not-installed assertion with unconditional
exit1 that does not prove refusal. Design must cover read safety, restore
representation, absence, save verification and truthful state-specific retries.
Do not assume plasma-changeicons argument/bus behavior matches kwriteconfig6.
Next: inspect tool evidence and design, independent review, then failing tests
before implementation. All native validation requires reviewed isolation.

## Cursor verified-save checkpoint ready — 2026-11-08

Full suite session50047 completed exit0: 2904passed/0failed, including module
contracts; log SHA77248ba06ad38e3b76dab69b472146ce11d0292e6aabfebf305c45cc9a5d750f.
Focused173/0, syntax134entry points, independent Ponytail review accepted.
Production/tests still match frozen GREEN. No validation process remains live.
Evidence report finalized and root-reviewed. Final README wording now distinguishes
active/activating retry paths; this docs-only correction does not change frozen
code/tests or rewrite validation evidence. Committed locally as `c76d6ac` with
verified thiva2k identity; nothing pushed. Plymouth host-crash erratum reviewed.
Gemini t15 completed separate Herdr cursor investigation: settings lack a
shape/blink option; inspected master does not render blinking, not a proof of
installed binary internals. No further host changes made.
Remaining: finish audit finding6 connected desktop readers, other open audit
findings, exact module/distro qualification, newcomer journey and final audits.
Milestone publication still awaits user review; no push.

## Cursor save verification GREEN — 2026-11-08

Plymouth evidence correction has now been applied by Claude t9 to both the
layout report and its review, and root reviewed the exact diff. It accurately
records systemd-coredump and DrKonqi involvement, with notification visibility
unconfirmed; no private host identifiers were added. Full-suite session50047
remains live (last observed SSH divergence checks). All134shell entry points
passed bash-n; scoped whitespace check passed.

Root reviewed production and connected tests; independent Gemini t6 accepted
under Ponytail review. Frozen417files manifest c3d92b71…1ff7d5; tests remain
identical to the observed RED. Namespace enclosure probe passed. Composed
syntax173/0 and focusedGREEN173/0 both exit0 (focused session94626).
Full suite is RUNNING, exec session50047; observe this handle, do not restart.
Private evidence: sync-fault/green-r1/{preparation.json,root-result.json,
syntax.log,focused.log,full-suite.log}. Full-suite result is not yet claimed.
Claude t9 is preparing private Plymouth erratum; t15 investigates Herdr cursor
appearance in its own tab. Next: observe suite, review erratum, finalize report
and meaningful local checkpoint after all checks. No push or distro qualification.

## Separate Gemini cursor investigation — 2026-11-08

User requested a separate Gemini investigation and an uncluttered workspace.
Herdr t15 (gemini-herdr-cursor) now has a dedicated Ghostty cursor tab; Atlas
focus restored without rearranging its panes. Investigation is read-only: no
build, restart, terminal escape injection or host configuration changes.
Existing t6 independently reviews cursor save verification; individual external
file-read approvals are being handled, not blanket filesystem permission.
Production implementation exists; GREEN remains pending review acceptance.

## Herdr appearance and agent handoff — 2026-11-08

Applied the operator-requested Atlas Ghostty palette and installed JetBrainsMono
Nerd Font (16px, ligatures off) using Herdr personal settings and a custom theme.
Screenshot confirmed black terminal appearance; no configuration error files.
No pane/session restructuring. Cursor color matches, but default blinking-bar
shape is not exposed by documented Herdr settings; no unsupported keys or
terminal-input injection used. This is a personal configuration, not Atlas code.
Claude t10 reported its evidence draft saved before the API interruption;
t13 exited129 after private host diagnostics. Neither was restarted.
Next Atlas action remains review t9 implementation and run the accepted GREEN
validation gate; finalize the evidence draft only after observed results.
Also pending: correct the earlier Plymouth report with the Xvfb coredump evidence.

## Verified-save RED passed its gate — 2026-11-08

Root reviewed testdiff, connected fixtures and mechanical helper adaptations;
icons/fonts byte-identical. Independent t6 accepted tests/helpers. Initial
crash triage identified Cursor desktop; no evidence of Atlas validation link,
so root resumed only isolated ordinary-nonzero tests, not Cursor workloads.
Frozen417files at ebb2c84, manifest
`9f03f5820ae976bc1a666dc5d51240cae91f0292ed66ff3d6a8a1f4abc151c6a`.
Enclosure passed; composed syntax173/0; focused RED153/20 exit1, session10038
terminal20e0e0. All20failurelabels exactly match reviewed authorreport. Private
red-r1/root-result.json records log SHA4fddf843…abc89. No validation live.
Claude t9 now authorized cursor module/README only + private implementation
report per r2; testSHA545963ef…5aeaa immutable. Next independent code review,
GREEN173/0 and fullsuite (expected2904/0, not yet observed). Host diagnostics
t13 remain separate/read-only; no hostfix or push.


## Initial host triage — 2026-11-08

Dedicated Claude t13 report is private at /tmp/atlas-host-health-20261108/findings.md.
Recent notification maps to Cursor desktop main-process SIGTRAP at15:19:59;
shutdown hypothesis unproven. Cursor CLI models succeeded; no plain cursor
launch by root. No evidence found linking current Cursor crash to Atlas tests.
Earlier head SIGXFSZ reports end October30; historical output-limit connection
is plausible, not proven. Namespaces/privateHOME do NOT isolate host core_pattern;
ordinary non-crashing fault rules remain essential. No host repairs applied.
User clarification about opening/closing Cursor pending. t13 performs bounded
read-only Xvfb/failed-input-method follow-up. Do not launch Cursor workloads yet.
Atlas20regressions/helpers accepted by t6; root preliminary testdiff reviewed,
no new validation executed during initialtriage. Next review helperdiffs/pins,
then resume isolated ordinary-nonzero RED path after triage assessment.


## System notification triage and resumed goal — 2026-11-08

User resumed the goal and authenticated Cursor. cursor-agent models succeeded
(exit0); user then identified a fresh Cursor tray crash notification. Do not
launch Cursor tasks or new Atlas validation until initial triage identifies
the failing process. Continue read-only code review meanwhile.
User requested Claude diagnostics: dedicated Opus5.5 t13, System health tab
`tbbee02d6b837f760236dc3488bf0bac22`, private reports only under
/tmp/atlas-host-health-20261108. Read-only logs/metadata; no crashes, stress,
host changes, notification suppression or credential access. First t12 exited
at temporary-folder trust prompt before diagnostics; t13 runs from trusted
Atlas cwd with no repo write authorization. Cursor models timing is correlation
only, not established causation.
Atlas t10 delivered20regressions and isolation helpers; t6 reviews copied
save-tests inputs. Test SHA545963ef…5aeaa. No RED run or production change yet.


## Verified-save regression implementation — 2026-11-08

Root accepted corrected repair design r2 SHA
`dba7fc6c9bd1b7abaded88a4e0f646344bc59d871f2dcc0625faa50e88596026`;
Gemini t6 independent design review pending. Gemini turn16 separately confirmed
the native result interpretation; saved native-observations-review.txt.
Claude t10 now owns cursor-only test fixture/20 regressions plus private
sync-fault RED/GREEN helpers and test-author-report.md. Expected counts only:
RED153/20, GREEN173/0, full2904/0, syntax173/0. No new run yet.
Claude t9 owns production/README after observed RED only; no production edits
authorized now. Preserve icons/fonts and lifecycle tests, private isolation
and frozen test bytes. Next: review tests/helpers, freeze, syntax then RED.


## Verified-save design review — 2026-11-08

Root reviewed t9 sync-fault/repair-design.md r1: outcome readback before
terminal record is the accepted direction. Two concrete corrections requested
before tests: shared capture/access diagnostics must not claim no settings
changed after a write; retry documentation must distinguish silent no-op from
wrong-value drift and successful write with failed readback. Add regression
for truthful post-write errors; limit claims to one effective read, not atomic
edit/durability guarantees. t9 owns r2 design; t10 will implement regressions
after acceptance; t9 production only after observed RED. Existing read-safety
checkpoint ebb2c84 unchanged. Gemini accepted probe design/helpers after the
separate t9 peer-review-led execution; runtime observation review pending.
Root accepted t10 observations against raw log and checked recovery bytes.


## Native save failure reproduced — 2026-11-08

Root executed sync-fault after independent t9 peer review (peer-review.md)
and verification of script/native-tool pins, under umask077. Exit0, terminal
`b283f6`; result `sync-fault/result-20261108T091821Z.log`, SHA
`cf180c3516c8d7eb96ce475963b4b179dcc71cb3490dc786dbe16051fbfa03e1`.
Five cases/five writes/ten reads. Normal control saved; all three existing-file
fault writer forms exited0 with unchanged bytes and old readback, empty stderr.
Missing-file fault exited2 and remained absent. No timeout; no live probe.
This upgrades the previously source-only sync concern to tool-level observed
false success, not an Atlas lifecycle run or distro qualification. t10 now owns
private observations.md; t9 owns private repair-design.md and regression matrix.
No production/test edits authorized before design review and RED. Gemini t6
review still pending; Claude t9 supplied the independent accepted helper review.
Cursor read-safety checkpoint ebb2c84 remains separate. Next: review design,
add regressions, observe RED, implement and review verified-write repair.


## Sync-failure probe preparation — 2026-11-08

Claude implementer t10 completed private sync-fault wrapper/worker/preparation.
Root reviewed scripts and bash-n passed; a writer-status overwrite found by
root was fixed before freeze. Wrapper SHA `cd5fc5a4…a61d9`; worker
`30ceac86…b1970`; design `510304d3…24af7`. Five cases, five native writes,
ten reads; private non-writable directories only, no host config/session.
Gemini t6 remains live working on design review; exact final helpers copied
to /tmp/herdr-agenttrail-20261108/atlas-cursor-review/sync-fault and review
queued. No probe executed. Next: collect independent review, resolve findings,
then root executes wrapper with umask077. Cursor checkpoint remains ebb2c84.


## Current cursor closeout — 2026-11-08

The cursor portion of whole-audit finding 6 (read safety only) is validated.
Committed locally as `ebb2c84` by thiva2k after root's final review; nothing
has been pushed.

- **Implementation:** module `7a0bb47b…52cf5a`, README `63e6ef17…522cf0`.
  Argon `t6` turn14 accepted it independently. Root accepted the README
  prerequisite correction.
- **RED:** **65 passed / 88 failed**, as expected (session53304). Composed
  syntax **153/0** (session63840). Manifest `abee0c56…f852`.
- **GREEN focused:** **153 passed / 0 failed** (session1617, exit0). Tests are
  byte-identical to RED. GREEN manifest `5b19b846…ef17`.
- **Full isolated suite:** **2,884 passed / 0 failed**, `FULL_SUITE_EXIT=0`
  (session6865, terminal `911624`). Log SHA `2ec83c57…4dfa`.
- **Other checks:** the module contract passed within the suite; `bash -n` on
  133 tracked `.sh` files plus `atlasctl`; scoped `git diff --check` passed.
- **Receipt and processes:** receipt `green-r1/root-result.json`. No validation
  process is live.
- **Reports:** `docs/reports/2026-11-08-cursor-read-safety.md` and
  `-review.md`.
- **Not claimed:** live Plasma or next-login behaviour, distro or module tuple
  qualification, or milestone completion. The `kwriteconfig6` `sync()` concern
  remains open and separate.

Next: review t10's isolated sync-failure probe helpers, resolve independent
review findings, then execute only after enclosure acceptance. No push.

## Parallel sync-fault work — 2026-11-08

User authorized additional visible Claude implementers, not extra reviewers.

- **Assignment:** Claude Opus5.5 `t10` (normal skills/plugins; parent t3,
  pane `p765ff4051a0f0031a4caddb748866694`) implements isolated
  `kwriteconfig6` sync-failure probe tooling.
- **Status:** its design
  `ponytail-cursor-read-fix-20261108/sync-fault/design.md` (SHA
  `510304d3…`) is accepted by root; independent review by `t6` is pending.
  Root authorized t10 to prepare private wrapper/worker/preparation files.
  No execution is authorized before finished-helper review; no production
  change has been made for this separate concern.
- **Roles:** `t9` owns the cursor reports; `t6` remains the independent
  reviewer.
- **Layout:** the main pane layout is preserved. No push.


## Historical: cursor RED handoff — 2026-11-08

Argon t6 turn13 accepted the frozen cursor test draft and RED/GREEN helpers.
Root froze 415 tracked source files at a14665e; manifest
`abee0c561be340c42853c3a8a2a6d08b1168b47d1843b11dfeb037a8e97cf852`.
Isolation probe passed. Composed-command syntax: **153 passed / 0 failed**
(session63840, exit0). Focused RED: **65 passed / 88 failed**, exactly expected
(session53304, exit1, terminal d42f4d). Private log:
`.local/state/atlas/ponytail-cursor-read-fix-20261108/red-r1/focused.log`.
No validation process remains live. Production was unchanged for RED.
Next: Claude t9 implements accepted r3 design in cursor module and README only,
with tests frozen; root and independent Ponytail review precede GREEN/full suite.
Normal Claude Opus5.5 skills/plugins remain enabled. No push.


Updated 2026-11-08. Current handoff for work on `feat/hyprland-source-build`.
Local checkpoints `0fa5368` (CI/security), `1330832` (backup recovery and
portability foundations), `780fb4d` (tracking/fixture closeout) and `0bf9c92`
(Ubuntu prerequisite evidence and cache tooling reviews), plus `40cc5fa`
(whole-code Ponytail audit and native request discovery) and `f831c13`
(Git/self-update credential-trace repair) and `2092d37` (SSH live-manifest and
helper-load safety), `92df6f7` (SSH pinned-file publication) and `dfae291`
(SSH generated-identity publication) and `ee1222f` (GitHub environment-token
trace protection) are committed;
no push has been performed.
Preserve the user's preexisting dirty
`.superpowers/sdd/` files and other unrelated changes. Only synthetic fixture
keys were used; no backups or keys were uploaded. The user lifted the hard
Sol/Terra restriction; choose agents and tools according to the work and retain
independent review.


## Historical: cursor design, native probe and test authoring — 2026-11-08

Design r2 SHA-256 `aab98aac84455a5a52e744a554462c0f24ea6a3cf87efac35c71478502dbc98f`
is accepted in direction by root and Argon (`t6` turn10), pending native N1–N6
evidence. All three r1 findings are addressed: saved-prior validation,
separator-aware writer mock with exact argv checks, and anchored fixture cleanup.
No new RFC/engine change; module-local helpers only. No cursor code/tests changed.

Claude Opus5.5 `t9` now owns only private `native-r1/wrapper.sh`, `worker.sh`
and `preparation.md` under `.local/state/atlas/ponytail-cursor-read-fix-20261108/`.
Argon accepted wrapper `5443d6fb…` and worker `3a74f22d…`. Root executed
the isolated native probe: **62 cases,95 reads,27 writes**, exit0, session72928
terminal `4162bc`. Result SHA `025ddbcc2909839faba3889e4bf3fe25ce1f01aefb95d6cb37a986c4f6fbaf9c`.
No timeout. Accepted `--` values round-trip; debugger=value forms refuse without
writing; unreadable configs silently fall back; candidate/root rules confirmed.
No native process is live. Argon `t6` accepted observations (turn12).
Claude `t9` now owns cursor-only changes in tests/test_activation_look.sh and
private test report plus mechanically adapted RED/GREEN validation helpers.
Icons/fonts blocks and all existing lifecycle tests stay unchanged. Production
and README edits are not authorized until observed RED. Next: review tests and
helpers, check composed-command syntax inside isolation, freeze/probe/run RED.
No Atlas lifecycle/distro qualification from the native probe.

Theme checkpoint remains `a14665e`, full isolated suite2780/0. Nothing pushed.


Additional source-only audit concern retained for later verification: upstream
kwriteconfig ignores the return from sync(); a zero exit may not prove a write
landed. The cursor probe did not trigger this failure. Do not mark it reproduced
or repaired; assess with a separately reviewed isolated fault case before final
milestone security/reliability sign-off. Current cursor repair stays read-safety.

## Theme read-safety evidence — 2026-11-08

Theme portion of whole-audit finding 6 is validated and committed locally as
`a14665e` (thiva2k); nothing was pushed. Reports: `docs/reports/2026-11-08-theme-read-safety.md` and
`-review.md`. Private evidence: `.local/state/atlas/ponytail-theme-read-fix-20261108/`.

- **RED:** frozen tests r2 (`eb46ae4a…`) against unchanged production at
  `23abacb` gave **52 passed / 68 failed** (session 34795, exit 1). All 120
  assertions completed and the counts matched the expected baseline. The
  composed-command precheck was omitted; this is recorded as a deviation.
- **Fix:** root and Argon found that a set-but-empty `KDE_SKIP_KDERC` was
  wrongly treated as unset (primary KConfig source). It was fixed, with one
  authorized regression assertion. Argon accepted module r2 and tests r3.
- **GREEN:** focused run **121 passed / 0 failed** (session 11660). Full isolated
  suite **2,780 passed / 0 failed**, `FULL_SUITE_EXIT=0` (session 56426, terminal
  `3aabd3`). The module contract check passed, all 134 tracked shell files passed
  `bash -n`, and the scoped `git diff --check` passed.
- **Pins:** module `356b524a…`, tests r3 `41cf5ab2…`.
- **Processes:** all validation processes are terminal; no workload is live.
- **Not claimed:** no native Plasma lifecycle, distro qualification or milestone
  completion.

Next: assess the cursor module portion of whole-audit finding 6, then finish
its design/review/test cycle before implementation. No push.
Claude `t9` is assigned the cursor design and matrix only under private
`.local/state/atlas/ponytail-cursor-read-fix-20261108/`; no cursor code/tests
may change before design review and regression evidence.
Claude worker `t9` uses explicit `claude-opus-5-5` with normal user settings,
skills and plugins enabled in the existing Claude pane. `t8` is the old
restricted author and is idle. Argon remains `t6`. Preserve unrelated untracked
`.swarm/`, `.claude-flow/` and `ruvector.db` data from the local setup; never stage it as Atlas source.


Cursor design handoff: root read RFC-0019 and RFC-0030 §5.2 plus the live
module. Cursor is a direct `kwriteconfig6` write to `kcminputrc` and takes
effect at next login. Current upstream reader uses NoGlobals for this named
file; writer parses positional values. Preserve this distinction from the
theme apply-tool contract. Claude `t9` remains live working on source-grounded
design (last status: pinning KConfig source lines); no design artifact yet.
Use `hc wait t9 --timeout 50`, then inspect its two assigned private artifacts.
Do not restart due to wait timeouts. No cursor code or tests are authorized yet.


Cursor design r1 delivered by skill-enabled Opus `t9`; model and actual skill
usage recorded in private design-report.md. Karpathy skill was invoked; gstack
and Ponytail were read from Codex paths, not native Claude slash commands;
full gstack preamble/reality checks were not run. Argon `t6` independently
reviews the frozen r1 inputs in /tmp/herdr-agenttrail-20261108/atlas-cursor-review/.
Root selected module-local access helpers (no engine extraction) and found
a blocker: loaded recovery priors need the same value validation as fresh reads.
Claude is revising that design and matrix only. Native kcminputrc/kwriteconfig
probe remains necessary to settle exact values, -- handling and candidate roots.
No cursor tests or production changes authorized; no new native results claimed.


Argon completed cursor design r1 review (t6 turn9). Required corrections:
validate saved priors before reads/writes; make the writer mock honor the bare
`--` separator and assert exact restoration argv; anchor private fixtures and
restore permissions for cleanup; cover both debugger-argument forms. Root
accepted these concrete changes (with the clarification that the existing trap
expands HOME when defined). Claude `t9` is revising the design; no cursor tests
or implementation are authorized yet. Review retained privately as
`ponytail-cursor-read-fix-20261108/design-review-r1-terminal.txt`.

Waiting policy: use blocking Herdr waits when independent work is exhausted;
avoid repeated screen reads and status-only goal turns. Parent is explicitly `t3`.
A notification waking a fully ended Codex turn is not yet verified.

## Active goal and current checkpoint

Herdr setup (2026-11-08): read its installed agent guide; reviewed and installed
the 16 AgentTrail mod files, each matching its pinned upstream Git blob hash.
The staged and installed mod passed the native check; live app status has no
errors. The first sandboxed native check failed to access Wayland and panicked;
the compositor-authorized invocation passed. Do not repeat the sandboxed check.
This is panel-installation evidence, not a full AgentTrail server/security audit.

Claude `t5` and Gemini via `agy` `t6` completed scoped reviews and remain visible
for the user's monitoring and subsequent assignments. Orchestrator is `t3`;
its shell tools lack HC_TERMINAL_ID, so pass explicit `--parent t3` when needed.
Claude's `atlas-claude-review` template restricts tools to Read/Glob/Grep and
disables external MCP. Gemini plan mode is not a file-access security boundary;
it completed the task but reports sign-in permissions need refreshing.
Map tab `t7` reports localhost:5330 and no uppercase PLAN.md. Root did not launch
that tab or modify Atlas's canonical lowercase plan. No keys/backups were copied.

The user rejected the experimental personal layout. Standard `main` is restored
and explicitly approved: orchestrator left, other agents stacked right. Preserve
the current arrangement. The unused `atlas-orchestrator` clone remains inactive;
do not select it. Private setup/review material is in
`/tmp/herdr-agenttrail-20261108/`. No Atlas implementation or validation ran during
this setup, and no commit or push occurred. Next: theme test authoring and RED
against the already accepted design below.

Independent review preparation found the existing first activation precondition
assertion ends with unconditional `exit 1`; it can pass without proving hook
refusal. Root verified this in the test source and assigned a scoped correction
to the current author, preserving its intent and count. No execution evidence
is claimed for that finding.

Root reviewed the first theme test draft and completed outer `bash -n` and
scoped whitespace checks. No behavioral tests ran. Two missing design cases
are assigned back to Claude `t8`: the confirmation-default literal as a valid
scheme name, and empty/relative fallback HOME refusal with anchored cleanup.
The private `root-test-review-r1.md` records these findings. Gemini `t6` continues
reviewing the original fixed snapshot; re-review revised bytes before RED.

Theme test draft is written: `tests/test_activation.sh` snapshot SHA-256
`4cd7f5ddf272f00f37684aa3f6ef7714b4476eaa3bef3e0733d1121b51a67d8a`.
Gemini `t6` is reviewing the fixed copy at
`/tmp/herdr-agenttrail-20261108/atlas-theme-review/candidate-test_activation.sh`.
Claude `t8` is finishing its author report. Recheck the final source hash before
acceptance; no validation has run and production remains unchanged.

Theme test authoring resumed in Herdr terminal `t8` (`atlas-theme-tests`),
parent `t3`, displayed in the existing Claude pane without resizing it. The
worker owns only `tests/test_activation.sh` and its private author report;
production edits and execution are prohibited. Root rechecked design acceptance
and the prepared RED enclosure. Next: collect the author report, independently
review connected tests, then freeze and execute the isolated RED. No new test
result or production fix is claimed.

Theme's portion of audit finding 6 has an accepted design. The proposed
module-local repair checks both current-value reads, rejects unrestorable values,
confirms absence separately from a literal sentinel, and checks ordinary access
to the known KDE configuration layers before capture. The actual KConfig merge,
activation lifecycle, ownership and marker schema remain unchanged. Private design:
`.local/state/atlas/ponytail-theme-read-fix-20261108/design.md`.

The first isolated native KConfig probe completed 12 cases / 24 reads before the
inaccessible-parent case unexpectedly spawned an offscreen `kdialog` and blocked.
The completed observations distinguish missing/empty values and literal sentinel
values, preserve Unicode/control characters, and show that an unreadable local
file can return status 0 with a default or named global fallback. These are
partial reader observations, not completed probe or module validation.

Root verified the private worker/network/PID namespaces and terminated the held
worker with pidfd-directed TERM. Session `8872` is terminal, exit 143 (`49030f`);
no host desktop/session was exposed and no workload remains live. Preserve all
`native-read-r1/` evidence under the private theme work directory.

The reviewed r2 probe completed **28 cases / 56 reads**, terminal exit 0
(`ed3b72`), with every reader status 0 and no stderr/timeouts. `kdialog` was masked;
all HOME/XDG/etc inputs were synthetic and private. It confirms the access/default
behavior and resolves the path question: preserve raw XDG_CONFIG_HOME paths,
including symlink/`..` and missing-component/`..`; clean only XDG_CONFIG_DIRS
entries lexically. The exact result log pin is in the private design. This proves
installed reader semantics under that enclosure, not module or distro support.

Root and independent review accepted the corrected design (`1dcfd9d8`); the
private `design-review.md` records the resolved path and safety boundaries.
The earlier Herdr installation hold is lifted for test authoring only. Claude
terminal `t8` is live; Gemini `t6` is preparing the independent Ponytail review
checklist from scoped connected-code snapshots. Neither worker may execute
validation. Production still requires reviewed tests and observed isolated RED. The last completed checkpoint is Plymouth `23abacb`, full
isolated suite **2,689 / 0**; no push.

Previous completed Plymouth read-safety checkpoint (2026-11-08):

The Plymouth portion of audit finding 6 is repaired and accepted by root after
review and completed GREEN: failed or invalid default-theme reads now refuse
before activation state or boot-setting changes. The design preserves RFC-0032.

Root observed the intended RED after the fixture correction: **52 passed / 49
failed**, exactly the predicted 49 labels and order (101 total). All 22 existing
activation and 13 lifecycle assertions passed. Session `18576` is terminal,
exit 1 (`078c60`); the isolation probe passed, exit 0 (`1ef625`). The frozen
411-file source manifest and exact log pins are recorded in
`docs/reports/2026-11-08-plymouth-read-safety.md`. Private evidence is under
`.local/state/atlas/ponytail-plymouth-read-fix-20261108/red-r2/`.

The earlier r1 result remains preserved: **35 passed / 66 failed**, all new cases
exit 2 because READ_PRE retained a final newline before an appended semicolon.
The independently reviewed one-line trim fixed the fixture. This was not a
production regression result and is not substituted for accepted r2 evidence.

After observed RED, root authorized the minimal module/README repair. It adds
checked, framed read capture; ASCII-safe restorable-name validation for both the
current value and saved prior; and explicit failure propagation in activate and
deactivate. Invalid records are preserved, never rewritten. No assets, engine,
schema or architecture change. Tests remain frozen at accepted r2. Static shell
syntax and scoped whitespace checks pass.

Root accepted the reviewed repair after the full isolated suite completed
**2,689 passed / 0 failed**, `FULL_SUITE_EXIT=0`: all 88 activation, 13 lifecycle
and 10 layout assertions passed, along with recursive syntax and module contracts.
Session `72177` is terminal, exit 0 (`14eb0b`); no live workload remains. The probe
passed (`ce51b5`). GREEN's 411-file manifest and exact log SHA are recorded in the
engineering report and private `green-r2/` evidence. Code/tests remain frozen.

The exact seven reviewed files are committed locally as
`23abacbb00ec3b5a36639bb101de2a11e4777fe5`
(`fix: reject unsafe Plymouth recovery theme reads`), with verified thiva2k author
and committer identity (`178917250+thiva2k@users.noreply.github.com`). No push
occurred. Post-commit inspection showed only the ten unrelated `.superpowers/sdd/`
files dirty; preserve them. These subsequent tracker updates are retained working
handoff changes, with no extra documentation-only commit.

This completed checkpoint led to the theme module's design review described
above. Other portions of finding 6 remain open. The accepted Plymouth evidence
covers isolated hooks, not native boot or an exact distro/module tuple.

Previous reviewed Plymouth layout checkpoint (2026-11-08):

Plymouth audit finding 4 is implemented and has completed RED, GREEN and the
isolated native rendering matrix. Independent review verified all three heights;
root accepted the repair and finding 4 evidence. The exact nine reviewed files
are committed locally as `43c5d724e4e3f6cc886849b8f0fbd32e23724ae5`
(`fix: keep Plymouth unlock text within the framebuffer`), with verified thiva2k
author and committer identity. No push occurred. Post-commit inspection showed
only the user's ten unrelated `.superpowers/sdd/` files dirty; preserve them.
These subsequent tracker updates remain working changes for the next checkpoint.

The asset-only fix anchors interactive text to the actual framebuffer using
measured image heights, with 16px bottom padding and a 20px prompt gap above the
tallest lower row. Empty-entry space keeps the first masked character from moving
the prompt. Artwork, masking, colors, activation and ownership remain unchanged.
The README explains layout limits and the separate initramfs refresh for boot.

Completed evidence (2026-11-08):
- Independent review accepted the tests before RED: **16 passed / 7 expected
  failures** on unchanged production. All 13 lifecycle assertions passed; the
  six framebuffer matrices and origin-clamp regression failed as predicted.
- Fresh connected review accepted implementation/tests. The unchanged tests and
  full isolated suite then passed **2,623 / 0**, with `FULL_SUITE_EXIT=0`, all 10
  new layout assertions, recursive shell syntax and module contract checks.
- Actual Plymouth/X11 previews at **1920x600, 1920x768 and 1920x1080** completed
  blank/masked entry, message, hide and normal-state callbacks. Root's raw-PNG
  checks find visible prompt/masked/message pixels and cleared normal states.
  Independent decoded-PNG review verified all six states at all three heights,
  including identical artwork/prompts, exactly five glyphs and exact hide restore.
- Sessions `91424` (600px), `57675` (768px) and `34783` (1080px) are terminal,
  exit 0 (`3aae60`, `d18e6f`, `4e1e3d`). All ask clients, Plymouth and Xvfb exited
  0 in the completed matrix. No live workload or process handle remains.

Private evidence is under `.local/state/atlas/ponytail-plymouth-fix-20261104/`:
`red-r1/`, `green-r1/`, `acquisition-r1/`, and `preview-{600,768,1080}-r3/`.
Exact source/log/package pins, pixel bounds and limitations are recorded in
`docs/reports/2026-11-08-plymouth-layout.md`. The RPM was authenticated and its
renderer privately extracted, never installed as a package. Validation used
private HOME/XDG, device/network/session isolation and software-only X11; it did
not change host theme/boot settings, credentials or crash reporting.

Earlier preview failures remain documented: r1 Xvfb crashed in NVIDIA EGL before
Plymouth launched; reviewed r2 excluded GLX/GPU drivers and exited Xvfb cleanly,
but the callback run timed out and required daemon cleanup. Reviewed r3 drained
the debug PTY and completed without increasing timeouts. An initial misleading
image presentation suggested missing artwork; independently repeated raw-PNG
analysis disproved that inference, which is retracted. The unused r4 variant was
never executed. These helper corrections required no production/test changes.

This proves the tested isolated X11 callback/layout behavior, not encrypted boot,
initramfs propagation, arbitrary text or an exact distro/module support tuple.
RFC-0024b/c remain Proposed; no architecture or RFC status changed. RFC-0040/0041,
full native module qualification, newcomer-journey checks and the final security
audit remain milestone work. Publication remains pending user milestone review.

The next work identified at this historical checkpoint was Plymouth's unchecked
prior-default-theme read (the Plymouth portion of audit finding 6), preserving
RFC-0032 ownership and recovery. That design, observed RED and implementation are
now recorded in the active section above. Root alone executes workloads and
commits; this layout checkpoint did not complete the broader cross-distro goal.

Previous reviewed Docker repository checkpoint (2026-11-04):

Docker repository ownership and interrupted recovery are implemented and
independently reviewed. The change separates historical ownership from the
current template, preserves edited/linked/unowned repositories and ownership
flags, and retains a candidate to prove publication before committing ownership.
The work stays inside RFC-0005; no engine or platform declarations changed.
Review also caught and resolved missing recovery guidance and ignored private
source-stage cleanup failure. The latter received its own tests-first regression.

Completed evidence (2026-11-04):
- Original RED against runtime checkpoint `4d2a2b2`: **169 passed / 79 expected
  failures**, exact predicted labels; all 137 prior Docker assertions passed.
- Cleanup RED against candidate `99ef0e6`: **248 passed / 1 expected failure**.
  Probe exited 0 (`0ee74e`); session `41547` is terminal, exit 1 (`6698fd`).
- Fresh connected Ponytail review and root review accepted the final correction.
  Scoped gstack checks and Karpathy guidance were applied; this is not the full
  milestone/release review.
- Final isolated suite: **2,613 passed / 0 failed**, including all **249 Docker
  assertions**, recursive shell syntax and all 31 module contracts. Probe exited
  0 (`d7d52f`); session `86342` is terminal, exit 0 (`46cee9`),
  `FULL_SUITE_EXIT=0`. Independent review verified the logs and source pins.

Final module SHA-256:
`bfdfc8a5eb28bcd129d63d5188988de0232bd98ed01b5ea0c17e2282c5bb09cc`.
Final tests SHA-256 (unchanged between cleanup RED and GREEN):
`beb61d7b02a3bd4f460fab81d38347f24eade6a41ca3f6c666d608a0f8253839`.
GREEN 405-file manifest SHA-256:
`7803a53084a9f271b4a29ca0c2cc29ec194032623d57a5bf53fef22801f69e7d`.
Full-suite log SHA-256:
`23f60a2f7f0644c7001bd530fd1ed17fad08d0ca709c2ffaefe070c23212207b`.
Private evidence: `.local/state/atlas/ponytail-docker-repo-fix-20261104/`,
with `red-r2/focused-r1.log` and `green-r2/full-suite-r1.log`. Earlier design
records remain under `.local/state/atlas/ponytail-docker-fix-20261104/`.
Public reports: `docs/reports/2026-11-04-docker-repository-recovery.md` and
`docs/reports/2026-11-04-docker-repository-review.md`.

Validation used private HOME/XDG/GPG/runtime/temp paths, no host session or
network, and mocked Docker/package/service operations. The synthetic index
excluded historical `.superpowers` files and private artifacts; it does not
establish cleanliness of the real index or native Docker qualification.
All validation workloads are terminal. No push, keys/backups upload or milestone
completion is claimed. Unrelated changes remain preserved; RFC-0040/0041 remain
pending. The full cross-distro objective remains active.

The next work identified at this historical Docker checkpoint was Plymouth's
off-screen unlock prompt (finding 4), subsequently repaired and committed as
`43c5d72` above. Remaining audit repairs, exact distro/module qualification, the
newcomer journey and final Cloudflare security audit remain release gates.

Previous reviewed checkpoint (2026-11-04):

Docker audit finding 13 is implemented and independently reviewed. Managed
repair and detached re-enrollment allow an active containerd only with recorded
Atlas intent, installed containerd.io, the exact loaded vendor unit, no effective
drop-ins or pending reload, and an exact successful RPM package-owner response.
Unmarked and foreign runtime cases still refuse before mutation. The change is
module-local; repository ownership and package/service behavior are unchanged.

Tests-first RED used unchanged Docker production at HEAD `34798f5` and passed
**134 assertions with 3 predicted failures** (137 total, 51 existing + 86 new).
Probe exited 0 (`cac57a`); session `57116` is terminal, exit 1 (`2c6d2b`).
RED log SHA-256:
`acbfea987839de9de2db7588177a874b0a2a241a7614c25f46a0973294139011`.
Fresh connected Ponytail implementation review passed before GREEN; scoped gstack
checklist and Karpathy guidance were applied. Root's full isolated GREEN passed
**2,501 assertions, 0 failures**, including all 137 Docker assertions, recursive
shell syntax and all 31 module contracts. Session `70766` is terminal, exit 0
(`b09961`), with `FULL_SUITE_EXIT=0`; root independently counted passing/failing
labels. The GREEN enclosure probe passed, exit 0 (`e3ec60`). Log SHA-256:
`b9cd36e81e1febbc84c909c082beca5ce78ffec40df08d8fdb715bd266315e84`.
Reviewed 403-file GREEN manifest SHA-256:
`a4004751871818a81e8b8fcdb67a4ae27b9867f57d3049c4aeb9eac34b74b545`.
Module SHA-256:
`6f127864b93438c9dd833a4c0efc7146cdf0cade97b262f23645e46120bff038`.
Reviewed tests unchanged from RED:
`91954aca1368472608ece2f8b8a66b8adb1a48c0876e941c2d258f519b8f142a`.

Validation used private HOME/XDG/Atlas configuration/GPG/runtime/temp paths,
no desktop/session bus or network, and mocked Docker/package/service commands.
The synthetic Git source excludes 51 historical .superpowers files and the two
new public reports; it does not establish live-checkout ignore cleanliness.
All workloads are terminal. Final independent and root report/evidence reviews
accepted this runtime-only checkpoint. The reviewed seven-file local commit is
`4d2a2b2` (`fix: allow Docker repair with its managed containerd`), using verified
thiva2k author and committer identity. The staged whitespace check passed. No
push, native Docker qualification or milestone completion is claimed.

The next action at that historical runtime checkpoint was the repository
ownership follow-up. Its design, tests-first evidence and implementation review
are now tracked in the active section above. RFC-0040/0041 remain pending.
Unrelated changes remain preserved. Private work: `.local/state/atlas/ponytail-docker-fix-20261104/`.
Public reports: `docs/reports/2026-11-04-docker-runtime-repair.md` and
`docs/reports/2026-11-04-docker-runtime-review.md`.

Previous reviewed checkpoint (2026-11-04):

Claude audit finding 18 reproduced in root's isolated focused RED:
**48 passed, 8 failed** across 56 assertions. All eight predicted source-upgrade
regressions failed; the 44 existing tests and four new guard assertions passed.
Probe exited 0 (`ceaa99`); session `71922` is terminal, exit 1 (`2a337f`).
RED log SHA-256:
`2cfa1aca087a43b92c58ef1c7bae3aa6fbc71c7be9cab744ec932b3ed379ef61`.
Root authorized implementation after reviewing this evidence. The module now
parses marker hashes by syntax, preserves current-source and recorded-marker
consistency for check/verify/remove, and refreshes the installed marker only
after both update writes succeed. Existing install recovery and package/security
boundaries remain unchanged. README recovery and removal guidance is updated.
Module SHA-256:
`057dcb4fcf8209b03eea6cb4f1ec9844f6696cd36986d0a367f9e1f5cf3129a3`.
The 12 reviewed regressions are unchanged at test SHA-256:
`74b93e161b21d01d447e104729e1403ca8e674209eb76df125d773e5c9907045`.
Syntax and whitespace checks pass. Test fixtures use private HOME, XDG,
Atlas config, GPG, runtime and temp paths, no desktop/session bus, and bounded
mock privileged/package/key/CLI calls. No author workloads have run.
Fresh connected Ponytail implementation review passed with no findings.
Root's full isolated GREEN passed **2,415 tests, 0 failures**, including all
56 Claude assertions, Bash syntax and module-contract checks. Session `83762`
is terminal, exit 0 (`040e27`), with `FULL_SUITE_EXIT=0`; root independently
counted all 2,415 passing labels and no failing labels. GREEN log SHA-256:
`741293a68f4cbaab33d05cac8379ad5bcbf4d53b5391bd7a128209f83137112a`.
The GREEN enclosure probe passed, exit 0 (`b09410`). Reviewed 401-file source
manifest SHA-256:
`2d9ab005121a87964be0a6aa28c3f0de7b6eb1dddc408e6c378a689521526aa5`.
The isolated source excludes 51 historical `.superpowers/sdd/` tracked files
and the two new public reports. Its synthetic index does not establish live
checkout ignore cleanliness. All workloads are terminal.
Final independent and root evidence reviews accepted the source, logs and
reports. The seven-file local checkpoint is committed as `34798f5`
(`fix: recover Claude installations after template changes`) using verified
`thiva2k` author and committer identity; the staged whitespace check passed.
All workloads are terminal. Nothing is pushed. Next: assess Docker audit finding
13 and related repository-template consistency, then follow design and
tests-first review before implementation within the authorized goal.
Private design/evidence:
`.local/state/atlas/ponytail-claude-fix-20261104/`.
No native qualification, milestone completion or publication is claimed.
RFC-0040/0041 remain pending; unrelated changes remain preserved.

Previous reviewed checkpoint (2026-11-04):

Ghostty audit findings 9 and 19 reproduced in root's isolated focused RED:
**49 passed, 17 failed** across 66 assertions. All five theme-conflict cases and
all twelve owner-query-failure cases failed as predicted; the remaining controls
and 38 existing assertions passed. The probe exited 0 (`1f4fba`); session `24817`
is terminal, exit 1 (`464dde`). RED log SHA-256:
`8df1b6b89c9b3dfc010e27481a3eed3248653ada6f506eee4fcba342a0dd1a66`.
Root authorized the minimal implementation after reviewing actual RED evidence.
The module now rejects existing first-enrollment theme paths before any mutation
and returns on failed RPM ownership queries before binary execution. README
safety/recovery guidance is updated. The 28 reviewed regressions are unchanged;
PRE uses private HOME/XDG/GPG/runtime/temp paths, scrubs the desktop session,
records binary execution and refuses unexpected privileged commands.
Syntax and whitespace checks pass. Fresh connected Ponytail implementation
review accepted the module, README and unchanged tests with no new findings.
Root's full isolated GREEN passed **2,403 tests, 0 failures**, including all
66 Ghostty assertions, Bash syntax and 31 module-contract checks. Session `90675`
is terminal, exit 0 (`c9e18d`), with `FULL_SUITE_EXIT=0`; root independently
counted all 2,403 passing assertion labels. GREEN log SHA-256:
`5f6e2a8a90549b6bfa7dd69d3886df792f96297af7922e121bde1bd7c98cac29`.
The GREEN enclosure probe passed, exit 0 (`5055e5`). Reviewed 399-file source
manifest SHA-256:
`2f0d2c855c3fe2619dc68a547ae54af818a4987022b1b594fd2b78d4baf08304`.
The isolated source excludes 51 historical `.superpowers/sdd/` tracked files
and the two new public reports; its synthetic index does not establish live
checkout ignore cleanliness. All workloads are terminal. No author workloads
run. Final independent and root evidence reviews accepted the source, logs and
reports. The seven-file local checkpoint is committed as `a2570ca`
(`fix: enforce Ghostty theme and executable ownership`) using verified `thiva2k`
author and committer identity; the staged whitespace check passed. All workloads
are terminal. No native qualification or milestone completion is claimed. Next:
assess Claude's source-upgrade marker failure (audit finding 18) separately;
RFC-0040/0041 remain pending. Nothing is pushed. Private design/evidence:
`.local/state/atlas/ponytail-ghostty-fix-20261104/`.
Public repair report: `docs/reports/2026-11-04-ghostty-ownership-repair.md`.

Previous reviewed checkpoint (2026-11-04):

Fastfetch audit finding 10 reproduced in root's isolated RED: **29 passed,
5 failed**, covering all five detached-conflict regressions; clean reinstall
and the 28 existing cases passed. Probe exited 0 (`684d87`); session `7706` is
terminal, exit 1 (`e708b3`). RED log SHA-256:
`444744b8c4d7e10cfdc09a9c3c8b1c1b7dc3f88aa8e7f02182362351cb2ac162`.
The two-line repair now runs existing unowned-path preflight for absent and
detached states before mutation. README preservation guidance is added; the
reviewed six new regression cases are unchanged. Fresh connected Ponytail review
accepted the repair with no findings. Root's full isolated GREEN suite passed:
**2,375 passed, 0 failed**, including all 34 Fastfetch assertions, syntax and
module-contract checks. Session `31720` is terminal, exit 0 (`70ac35`), with
`FULL_SUITE_EXIT=0`; all 2,375 passing assertion labels were independently counted.
GREEN log SHA-256:
`876af24877e13478c32dc152a4e00720f0d42820f7a7a10b375e72276b9177af`.
The GREEN probe passed (exit 0, `84e3f1`); reviewed 397-file source manifest SHA-256 is
`8ca0e1e4f98605500052525c62c62603a53818825304fafb9cf7a8caeb276a8d`.
The isolated source excludes 51 historical `.superpowers/sdd/` tracked files and
the two new public reports; no live-checkout ignore-cleanliness claim is made.
All workloads are terminal. Final independent evidence review and root review
accepted the logs, reviewed source and reports. The seven-file local
checkpoint was completed as `19c4cde` (`fix: preserve user Fastfetch config after
detach`) using `thiva2k`, with exactly seven reviewed files and a passing staged
whitespace check. No author workloads run. Next: assess Ghostty's first-enrollment
unowned-theme overwrite (audit finding 9) as a separate scope.
Private evidence: `.local/state/atlas/ponytail-fastfetch-fix-20261103/`.
Report: `docs/reports/2026-11-04-fastfetch-detached-reinstall-repair.md`.
RFC-0040/0041 remain pending. Nothing is pushed; no milestone completion or
distro qualification is claimed.

Previous reviewed checkpoint (2026-11-03):

Login-canvas Phase A is implemented and independently reviewed. The previous
turn committed CI repair `848297b` with 2,275/0 tests. This turn reproduced
login-canvas read/asset failures in RED (**61 pass / 77 fail**, 138 assertions),
then added checked configuration access/capture and healthy-asset preconditions.
The schema and privileged-copy ownership/recovery behavior remain unchanged.

The exact reviewed module `b9c48f1f` and source manifest `d7778a57` passed native
KConfig replay **35/35**, using `kf6-kconfig 6.31.0-1.fc44` only on private files.
Native session `51080` is terminal, exit 0, chunk `cc69ae`; probe was 0 (`e4a658`).
Native log SHA-256: `423fd347f84a8604e9928c97217fd1ae47c4a1698f675185b6e7ae07c802a460`.
This is not live greeter, real privileged deployment or distro qualification.

Full isolated suite passed **2,369/0**, including all 138 login-canvas assertions
(94 new and 44 existing). Session `13321` is terminal, exit 0 (`283182`); probe
passed (`8d0715`). Full-suite log SHA-256:
`21b41a915fb3a0643346f1448a641be5efb2316d41f2cf2bcc821b0046250541`.
All workloads are terminal. Independent evidence reconciliation and root final
review accepted the scoped repair. Local checkpoint `10138d4` is committed as
`thiva2k`; staged whitespace checks passed and only the 12 reviewed files were
included. No private evidence, credentials or unrelated changes were committed.
No new source changes or repeated test runs are needed. After this
checkpoint, review the Fastfetch detached-reinstall ownership finding while
RFC-0040/0041 decisions remain pending. No milestone completion is claimed.
RED session `61171` is terminal, exit 1 (`58c815`), log SHA-256
`319e9eac9f37d78c557579211a3b71792ba8e95e15498820c03a593090533819`.

Proposed RFC-0041 passed independent/root design review after restricting the
privileged target to the fixed Atlas path and clarifying legacy ownership and
recovery. Maintainer approval was requested and is pending. It is not implemented;
audit findings 7 and 11 remain open. RFC-0040 is also still pending. No native
qualification, acquisition, VM or desktop process is running. Nothing is pushed.
Private design/evidence: `.local/state/atlas/ponytail-login-canvas-fix-20261103/`.
Reports: `docs/reports/2026-11-03-login-canvas-read-safety-repair.md` and
`docs/reports/2026-11-03-login-canvas-read-safety-review.md`.

CI infrastructure audit repair passed the full isolated suite: **2,275 passed,
zero failures**, including all 28 new regression assertions. Reviewed tests first
reproduced 10 passing controls and 18 expected RED failures. Root and independent
connected source review and final evidence reconciliation accepted the two-file
fix. Local checkpoint `848297b` is committed as `thiva2k`; final staging checks
passed and no private artifacts or unrelated changes were included. Next: continue
the remaining production audit repairs while RFC-0040 approval is pending. Reports: `docs/reports/2026-11-03-ci-git-repair.md`
and `docs/reports/2026-11-03-ci-git-review.md`. Private evidence:
`.local/state/atlas/ponytail-ci-fix-20261103/`; GREEN session `66119` is terminal
(exit 0, tool chunk `880451`), log SHA-256
`b4568d6362b466d4a2ca53e1cb1ea00384b3f117dba4933c4208cafde5b03610`.
No workload is live. The unrelated local ignore rule matching 51 historical
tracked files is preserved and excluded from the isolated snapshot; live-checkout
ignore cleanliness and hosted Actions execution are not claimed. RFC-0040 remains
pending, native qualification is held, and nothing is pushed.

**Previous checkpoint: inventory candidate passes 21/21 filesystem tests.**
The previous goal turn was progress: reviewed Proposed RFC-0040 and its matrix
were committed as `9cc873e`. Maintainer approval is still pending. This turn
made progress on the separate private validation-tooling audit finding: tests
reproduced omitted subtrees, the v3 candidate passed fresh connected source review,
and all 21 isolated filesystem methods passed. Final independent evidence
reconciliation and root review accepted this scoped candidate and its results;
Documentation checkpoint `bdfc080` is committed locally as `thiva2k`; nothing was pushed.

Artifacts are under `.local/state/atlas/ponytail-inventory-fix-20261103/`:

- RED: probe 0; started `2026-11-03T10:02:45Z`; tool chunk `075cf2`, terminal 1.
  Exactly 21 methods: 10 passing, 11 failing, 12 failure events (two root-type
  subtests), matching the reviewed prediction. Both native-call counters were 0.
  Log `red-r1/focused-r1.log`:
  `951cb730c7b0faec0cf2ec95b5c3c570e1ac8b8e95c82988b97a541fcb3ce16c`.
  Manifest `00a9ae9293ce5e877c9d5ac5c2d39a27ad152bd190e2f8782daba7c501f9f1a4`.
- GREEN: probe 0; started `2026-11-03T10:05:02Z`; tool chunk `ffeb93`, terminal 0.
  **21 methods passed, zero failures/errors**, native commands 0 and forbidden
  attempts 0. Log `green-r1/focused-r1.log`:
  `335332f407f5d58534758ec48a6babcda4434df940406611019d8f189d0b30f2`.
  Manifest `c1584618f1b220a2cfef3758290f34fa8f6143c62a1a7d6c0f5fa6ef1896324e`.
- Candidate `baseline_collect-v3.py`:
  `5676b7f39d8a250665fc840788b79eddbe1fe5cefb01542d68ddddfed6ff8969`.
  Frozen tests: `a8ab3d615327ccd6144e6368e1a78ad05207f656eb9faee6ff8d3bab3d3a787f`.
  The consumer, tests, original v2 collector, pins and historical receipts are
  unchanged. No assertions were weakened. Only inventory traversal changed.

Reports: `docs/reports/2026-11-03-inventory-completeness-repair.md` and
`docs/reports/2026-11-03-inventory-completeness-review.md`. The private
candidate/tests/evidence remain ignored and excluded from the local documentation
checkpoint. No production module changed and no broad Atlas suite
was rerun for this filesystem helper. All workloads are terminal; no VM, network,
desktop or test process is live. Nothing was pushed. Future native use still
requires reviewed v3 adapter/helper/pin integration and new complete prerequisite
evidence; old unchanged-state claims are not upgraded by these synthetic results.
Native qualification and the broader milestone remain open.

**Pending decision: RFC-0040 reviewed, awaiting maintainer approval.**
The previous goal turn was progress: wallpaper safety repair was committed as
`ff745cb` after accepted RED, full-suite and native evidence. This turn is progress:
the required coexistence contract and matrix are proposed, and independent/root
design reviews recommend acceptance. No implementation, test changes or runtime
workload occurred for RFC-0040. No test, VM, acquisition or desktop process is live.
Nothing has been pushed; the cross-distro goal remains active.

Author `/root/wallpaper_author`, independent reviewer `/root/wallpaper_reviewer`
and enclosure preparer `/root/audit_coverage` handled their separate scopes. Root
alone operated workloads and reviewed the actual results. Final report closeout,
independent evidence reconciliation and root review are accepted. Local checkpoint
`ff745cb` (`fix: preserve shared wallpapers and recovery state`) commits the 11
reviewed files. Nothing was pushed.
Reports: `docs/reports/2026-11-03-wallpapers-repair.md` and
`docs/reports/2026-11-03-wallpapers-review.md`.

The required coexistence follow-up is now drafted as **Proposed RFC-0040** at
`docs/rfcs/RFC-0040-wallpapers-shared-directory.md`, with an explicit validation
matrix. It permits absent/detached enrollment only when all three exact targets
are absent, the controlled directories are safe/searchable/writable, and no
existing file is adopted. Directory read permission is unnecessary. The draft
also proposes always retaining the shared directory on removal, including empty
directories, because its provenance is not recorded. These are proposed contract
decisions, not accepted behavior. Independent and root design/source reviews
recommend acceptance; see
`docs/reports/2026-11-03-wallpapers-coexistence-design-review.md`, bound to RFC hash
`8a4dde7521cd7a6b63e9cdf290478476ab30bd885df1cc5207f8bae1c03d4a69`.
RFC-0040 remains Proposed awaiting maintainer (user) approval. No new code/tests or
workloads were performed for this proposal; the passing suite/native receipts below
belong to `ff745cb` and do not validate unimplemented RFC-0040 behavior.

The repair limits lifecycle writes/removal to three owned SVGs, preserves shared
siblings and hardlink aliases, checks filesystem/read failures before mutation,
preserves representable per-monitor priors, and removes the unsafe global restore
apply. Repeat recovery keeps each monitor's original image. Resumed activation
refuses changed topology; activation also checks actual collection health instead
of trusting only the install marker. Accepted RFCs, engine and schemas are
unchanged. Publication is per-file, with explicit failure/retry limits.

- Original design: `690b2803c73feb7b431ef981f22eb4633225e5ae71b908c7ded7cd2218ec36c9`;
  independent design review: `724babdcb0239c79196d9c41c9e075eebbebb62412c9fe498e19ae6c17484d0c`.
  Files are under `.local/state/atlas/ponytail-audit-20261103/wallpapers-fix/`.
- Original RED, exec **68543**, terminal **1**: **41 passed / 53 failed**, exactly
  matching the preregistered 94 labels. Probe 0; 382 files; started
  `2026-11-03T07:03:57Z`. `red-r1/focused-r1.started/.log/.exit` are preserved.
  Manifest `b8f6f55698c39a905d999510c1182357799e0513b04f2203c30f762da990c532`;
  log `a3f50d5fb99b25b2cd57834ff052df77dd03bd4a0b1579eb3206de9efba956f8`.
  The truthful all-monitor mock also exposed an old interrupted-restore test and
  empty-prior bug. Some old-code failures precede new exact-file fault boundaries;
  their actual hit/retry assertions were subsequently exercised by GREEN.
- Supplemental asset-health RED: **0 passed / 3 failed**, terminal **1**, no
  long-running handle. Probe 0; 383 files; started `2026-11-03T07:48:38Z`.
  `red-asset-r1/focused-r1.*` are preserved; manifest
  `c4a75198f7cc330532220f641e2a88b5a7ac437679c643030884f6bd8cdc75d1`;
  log `223c686437af984177c374f3ce12987ef6ead6ca69b7f0b2b17f6b9701123046`.
  Pre-guard production was `9a5f33c37b46b24068037b78be815d7354cdd02d914fecb398b75ad71ae81d26`.
  One probe approval review timed out before process creation; its single permitted
  retry succeeded. No approval block remains.
- Native KConfig rehearsal, exec **15834**, terminal **0**: **12/12 passed**.
  Probe 0; started `2026-11-03T07:58:29Z`; `native-kconfig-r1/native-r1.*`.
  Log `4c60fed161d7d96ed41d44b3c62dac489bbacb29cd40d923ee76f087647f7f9b`.
  Real installed read/write programs and ConfigCore 6.31.0 library hashes are
  recorded. Missing/unreadable reads returned status 0 with the sentinel; Atlas
  refused through its file preflight. Actual write refusal returned 2; escrow
  preservation/retry passed. Live apply remained a recording stub: log text
  saying applied-live is not GUI evidence.
- Full GREEN, exec **65366**, terminal **0**: **2,247 passed / 0 failed**, including
  all **97 wallpaper assertions** (36 lifecycle, 58 activation, three asset guards).
  Probe 0; started `2026-11-03T07:59:15Z`. Receipts:
  `.local/state/atlas/ponytail-wallpapers-suite-20261103/full-suite-r1.started/.log/.exit`.
  Log `d26c6b38712a05301990e183132e0630033ec80e760b7d83fb1dfaf013626a0b`.
  Native and full-suite snapshots use the same 385-file manifest:
  `258a636b4dc27d35fef30fd1abb9dbaac34ac1478bf8356b2be5bf6d33fca22f`.
  The full-suite worker is byte-identical to the accepted GH-trace baseline;
  normal `tests/run.sh` is unchanged. No redundant focused GREEN was run.

Final production SHA-256:
`a4a7294dc9d1def2ed59da44f5b128f5a58ae198aef6900da9b63d6e2263623b`.
README: `152e6598de9462a9309e898c943eadf45e77193306000c94302099594cb84f43`.
All five test/fixture hashes remain frozen and are bound in the independent report.
Root verified unchanged runtime/README/test bindings and the 97 passing labels.
Syntax and whitespace checks pass. Validation used private HOME/all XDG/GPG/temp/
runtime, namespace-isolated files/processes/network, read-only source/runtime,
no operator credentials/session bus, and ordinary failure exits without crash
signals. Private logs are ignored and excluded from publication.

The prior coverage checkpoint `588773e` reconciled 203 then-current scoped text
paths plus four infrastructure paths; exact changed-code review bindings passed.
See `2026-11-03-ponytail-coverage-reconciliation.md`. This new change has its own
fresh review and adds two test/helper files. Nine PNGs remain unrendered; no whole
release, desktop session, next-login behavior or distro tuple is qualified here.

Next: present the reviewed Proposed RFC-0040 and matrix for maintainer (user)
acceptance before tests-first implementation. The current
pre-existing-directory refusal is retained here, so original finding 5's data-loss
paths are repaired but the coexistence requirement is still open for the milestone.
Finding 12 and this module's portion of 6 are repaired; other modules in 6 and all
other open audit findings remain required. Native qualification, newcomer journey,
full gstack release review and final Cloudflare audit are still pending.

**Current checkpoint: GitHub CLI token-trace repair committed (`ee1222f`).**
Previous goal turn was **progress**: SSH publication repair committed as
`dfae291` after independent review and 2,136/0 isolated full-suite validation.
This turn repairs the remaining GH_TOKEN/GITHUB_TOKEN trace path in audit
finding 1. The helper scopes shell options and disables tracing before either
secret expansion, preserving name-only output, precedence, status and caller
options. Production adds only a comment and guard; README names all protected
variables. No authentication, ownership, engine or platform-support change.

Author `/root/gh_trace_author`, reviewer `/root/gh_trace_reviewer` and preparer
`/root/gh_trace_enclosure` completed their scoped work. Root and independent
connected Ponytail/source/evidence reviews pass; relevant gstack checklist and
Karpathy guidance were applied. The seven-file local commit is `ee1222f`, authored
and committed by verified `thiva2k`; commit whitespace checks passed. The branch
has ten unpublished commits. Reports:
`docs/reports/2026-11-03-gh-trace-repair.md` and
`docs/reports/2026-11-03-gh-trace-review.md`. No test, VM or acquisition process
is live. Preserve unrelated `.superpowers/sdd/` edits; publication remains
pending the user's milestone review.

- Approved matrix: `353d967763ccaa61f949ef1122925234dd4536e5d8af5ad968e697a8d517837b`.
  Adds 42 assertions: eight direct helper states and six actual runner
  install/verify/doctor cases. Direct calls observe shell options in the same
  shell; install starts with mocked gh absent to reach authentication. Review
  required checked capture creation/reads and argv/state collection so missing
  evidence cannot pass. No production edits preceded accepted RED.
- Frozen tests: `3137a9f919dc7026864e4b31befd4b8d53a1aa7918bd60dc7dc835d43420b478`.
  Production: `08112c9e52d00a57b89af9606bd94b69b195a0b594a8eafa026efb36fd65bd8a`.
  README: `074502ffd33eb13f0a481a88338c5f74f5c12e22f3240b8cda002bd6fac5bf3c`.
- RED, exec `14954`, terminal 1: **101 passed, ten expected containment failures**
  (four direct-helper, six runner), with all other assertions passing. Old module
  `dfe01c6d...` and frozen tests were used. Probe exit 0; 378 files. Private receipts:
  `.local/state/atlas/ponytail-audit-20261103/gh-trace-fix/red-r1/`.
  Manifest `ebe24169834548578bef8d1f4aab3ee8246152288185b0d707dd97f08064bb6a`;
  log `ec0f55ae6607fba1ef40377fe0950b66112f5edd6a5481f6a70e00c10a04993f`.
- Full GREEN, exec `45520`, terminal **0: 2,178 passed, zero failed**, including
  all 111 GitHub CLI assertions (42 new). No redundant focused GREEN. Probe exit
  0; 380 files. Private receipts:
  `.local/state/atlas/ponytail-gh-trace-suite-20261103/`, as
  `full-suite-r1.started/.log/.exit`; start `2026-11-03T06:33:52Z`.
  Manifest `399879e1b2a7124fbbbdf143c07029c667e2ecd632e848ff2bda4efc35590711`;
  log `da6b82aadbc205476f0222ddadc713c07a6605d4fc36c07d2401738eed06835f`.

Source, test and manifest bindings were independently reconciled. Syntax and
whitespace checks pass. Validation uses private HOME/all XDG/GPG/runtime/temp
paths and separate namespaces with no operator credentials, desktop/session bus
or network access. GitHub and package calls are mocked; only synthetic tokens
are used. No crash-signal fixtures. This does not qualify a distro/module tuple
or prove real gh authentication. No raw validation artifacts enter the commit.

Combined with `f831c13`, this completes all three trace paths recorded in finding
1. SSH writer finding 2 is closed by `92df6f7`/`dfae291`; findings 3 and 15 by
`2092d37`. Other audit findings, including unmanaged health (20), remain open.
Next: review a desktop/wallpapers test matrix
for data preservation and recovery before code. Native qualification, newcomer
journey, full gstack release review and final Cloudflare audit remain required;
the overall cross-distro goal stays active.

**Completed checkpoint: SSH key generation/publication (`dfae291`).**
Part B of audit finding 2 now uses private same-filesystem staging, exclusive
publication, rollback bound to this invocation's staged inode, and checked
cleanup. A complete published pair survives cleanup/recording failure unclaimed.
Existing private-only identities retain RFC-0004 check/install convergence; the
README and verify/doctor explain recovery before import. No engine, recovery
format, pin writer or global cleanup redesign is included.

Root and independent connected Ponytail source reviews pass; the scoped gstack
checklist was applied, not the full release workflow. Final independent evidence
reconciliation and root review pass; the seven-file local checkpoint is `dfae291`.
Author:
`/root/ssh_pin_author`; reviewer: `/root/ssh_pin_reviewer`; enclosure preparer:
`/root/ssh_pin_enclosure`. Root alone operated workloads. No test, VM or
acquisition process is live. Publication remains pending the user's milestone
review; preserve the unrelated `.superpowers/sdd/` edits.

Reviewed production SHA-256:
`67cdfbfec86c732f0520e647bc4eca3f0c935ab3a330fd70efc569347bd3e7a8`.
README: `1ea608c374290febf3ff2cd10c695b25bbb5e16be125c5f2dd1218e5555710d7`.
Final 39-assertion test:
`0f13367086646fc1b9dc2c295727368d241d1ef70d57b7b523d52c1bddf62634`.
The independently approved matrix is
`b90b906ee989789f01ea7e8938823fb7a6e1bac365dfc3e1f976aab4b8008710`.

Evidence is preserved, including the fixture failure:

- Original RED, exec `9902`, terminal 1: **108 passed, 35 failed**. Four new
  controls and 104 existing tests passed. Later review found one new failure
  occurred at the wrong boundary: `private_*` also prohibited generation for
  `private_link_fail`. That assertion did not establish the intended regression.
- First full suite, exec `32214`, terminal 1: **2,135 passed, one failed**.
  The same classifier prevented the link injection. Author, reviewer and root
  confirmed the fixture defect; production was unchanged. The one-pattern fix
  names the six external-private cases explicitly, retaining every assertion and
  injection marker. Root and independent review passed the corrected test.
- Corrected RED, exec `86205`, terminal 1: **four controls passed, 35 expected
  failures** against unchanged old production `ad7d968...`. Root and independent
  reviewer reconciled all 39 names and source bindings. Probe exit 0. Receipts:
  `.local/state/atlas/ponytail-audit-20261102/ssh-key-fix/r2/`.
  Manifest `e4c74f6c4b62fdbc8eff7a644155d92ece89d98c4b81f1de93d982d8c6e24b84`;
  log `ccf9c34a532efd497c21b1159d458579644ac18116837538cb4b2dbc3f07063e`.
- Final full suite, exec `91052`, terminal **0: 2,136 passed, zero failed**,
  including all 39 new assertions. No focused GREEN duplicate. Its 378-file
  snapshot passed the isolation probe (exit 0). Receipts:
  `.local/state/atlas/ponytail-ssh-key-suite-20261102/r2/`, with filenames
  `full-suite-r1.started/.log/.exit` inside the separate r2 directory.
  Started `2026-11-02T17:29:46Z`.
  Manifest `7e8caba0dcc1acd584b3469ddb303490ce6aa99e6432f09df2c0c220369ec4b9`;
  log `81fdcc84dc1d855a2c6c4cae101e2df0894f02551c382d7cbedc348cb7e8c210`.

The enclosure has private HOME/all XDG/runtime/temp paths, separate namespaces,
read-only source and system tools, no host credentials/session bus/network, and
only synthetic keys. Failure fixtures use ordinary exits, not crash signals.
Syntax and whitespace checks pass. This does not qualify a native distro/home
filesystem or security labels; abrupt-stop and malicious same-UID ancestor races
remain documented limits. Full details and final recommendations are in
`docs/reports/2026-11-02-ssh-key-repair.md` and
`docs/reports/2026-11-02-ssh-key-review.md`.

Final report hashes: engineering
`924c325b2b267c4b2bd6f0404987b5befd2672c16eed906a303db60bb9cc8bf2`;
independent review
`7c57bb58a1a299c7766ff73300af9a9df9b826b7e53ad187ad2a59ca1807a58f`.

Next: address GitHub CLI's
remaining token-trace leak with its own reviewed failing-first repair. SSH key
registration/JSON and unmanaged-health findings remain open, along with the
other repository audit findings, native qualification, newcomer journey, full
gstack release review and final Cloudflare audit. The overall goal stays active.

**Completed validation: SSH pinned-file writer safety; key publication next.**
Previous goal turn was **progress**: pin design and failing regressions were
independently reviewed and isolated RED reproduced 13 intended failures.
The pin-writer checkpoint follows `2092d37`; its new 2,097/0 full-suite result
supersedes that commit's 2,081/0 baseline. Publication remains pending milestone
review; preserve the preexisting user changes under `.superpowers/sdd/`.
At resumption, no test, VM or fetch process was live. After the new instruction turn, the old
agent instances were absent from the authoritative agent inventory. Work resumed
from saved evidence with author `/root/ssh_pin_author`, independent reviewer
`/root/ssh_pin_reviewer`, and harness preparer `/root/ssh_pin_enclosure`.
They implemented/reviewed the scoped pin repair. Key generation remains a
separate required repair. Root reviewed the pin design before failing regressions
and isolated RED; no production edit or
host operation is authorized by a test fixture. Root accepted Part A of the
written design (initial SHA-256 `bdf101f554253a3e20f79b384d70956a2cac6ea01f52115be57fbd9895f782d5`,
clarified matrix SHA-256 `e23c1f394787837f59c4aa57bf4a808d290b83ec17e0e18c3275a5fb5eb752d3`):
first repair the shared pin writer with complete preflight, atomic replacement,
existing-mode preservation and ordinary-failure cleanup. Author added its
failing tests. The new `tests/test_ssh_pin_writer.sh` is frozen at SHA-256
`b2b35e912c16f5206afcb6ac0facc948bbb0811584232ea7d2aa3f30b97187c0`:
16 assertions, expected 13 intended RED failures and three normal controls.
Review corrected a draft overconstraint on directory timestamps after candidate
cleanup; only preflight refusals require an unchanged full tree. Independent
test review passed. The 373-file snapshot passed the isolation probe (exit 0),
and root completed focused RED in exec session `16019`, terminal exit 1:
**107 passed, 13 failed**, exactly the intended new failures. All three controls
and 104 existing assertions passed. Root accepted RED and assigned Part A
implementation; production was unchanged at RED. No live test handle remains.
The Part A candidate now passes independent and root connected-code review:
module SHA-256 `ad7d968fe8537915d9d16539eb54e7df2bfb28edd6d873e7849f4dc334bbbca8`,
README `dd627f57ae096160377d2a9761ea1de42c13b3c55c6bef324e823f7c94f3dddd`;
the frozen tests are unchanged. Both install/update call the safe shared writer;
README documents refusal and recovery. Syntax and whitespace checks passed.
The 374-file full-suite snapshot passed its isolation probe (exit 0). Root's
sole GREEN/full-suite run completed in exec session `61771`, terminal exit 0:
**2,097 passed, zero failed**, including all 16 new assertions. No live test
handle remains. Receipts are under
`.local/state/atlas/ponytail-ssh-pin-suite-20261102/` as
`probe-r1.log/.exit` and `full-suite-r1.started/.log/.exit`. Snapshot manifest:
`ff3ad0b2a30c5b0918451cfcd6c3b8c50e3a26070d4c8538b9ece5de1320233a`.
The worker is unchanged from the accepted enclosure. No separate focused GREEN
run is needed. No VM or acquisition process is live.
GREEN log SHA-256:
`21757f1174869f66c45b5dba931956f6556e4013054df5f433535afb1c01cafc`.
Final evidence reports passed independent result review and root final review;
the seven-file local checkpoint is `92df6f7`:
`docs/reports/2026-11-02-ssh-pin-repair.md` and
`docs/reports/2026-11-02-ssh-pin-review.md`.
Receipts are under
`.local/state/atlas/ponytail-audit-20261102/ssh-pin-fix/` as
`probe-red.log/.exit` and `focused-red.started/.log/.exit`. Snapshot manifest:
`e683ce55eafbf67473b346af772a53a25629c13b482adf35e3f2e23f60996fb1`.
RED log SHA-256:
`9266fcef0d0629df53491fd19552bf8a4661790ee00d18da5ed6f134d243952d`.
Part B's earlier proposal lives under
`.local/state/atlas/ponytail-audit-20261102/ssh-writer-fix/`; the accepted refined
matrix, actual RED evidence and current status are in the key-generation section
above. Key-generation hazards remain open until implementation passes review
and GREEN validation.

**Completed validation: SSH live-manifest and helper-load safety.** Git/self-update
repair committed as `f831c13`; the reviewed SSH repair committed as `2092d37`,
with publication pending milestone review. Author
`/root/git_native_policy_scope` prepared test design and
failing-first regressions for audit findings 3 and 15 only. Independent reviewer
`/root/checkpoint_review` reviewed the connected paths and tests;
`/root/git_vm_readiness` prepared the existing private enclosure. Root accepted
isolated RED before production edits. The frozen new test file is
`tests/test_ssh_manifest_boundary.sh` (SHA-256
`d89f756951a558d1c1525ab8668db7d9e1e9606f2a44de5fa83c62b7dab06ef6`);
all 14 assertions passed independent and root source review. Eleven intended
RED failures and three passing controls were predicted. Existing SSH and
platform-preflight tests accompanied it. Private design/enclosure:
`.local/state/atlas/ponytail-audit-20261102/ssh-manifest-fix/`. Key/pin writers
remain the next separate SSH change. The 370-file enclosure passed its private
filesystem/namespace probe (exit 0). Root completed focused RED in exec session
`72767`, terminal exit 1: **143 passed, 11 failed**, exactly the expected new
regression failures. All controls and existing tests passed. Root accepts RED;
the four-guard candidate now passes independent and root connected-code review.
`modules/core/ssh/module.sh` SHA-256 is
`b132a9321da4310bc6567576588975179cd21fffd417da76eab9b6272a2ebca9`;
tests remain at the RED binding above. It checks directory/helper loading and
validates each live key path through the existing ownership predicate. No
recovery parser, key/pin writer, package rule or architecture change. Full suite
provided GREEN and complete validation: **2,081 passed, zero failed**, including
all 14 new assertions. Its 371-file frozen snapshot passed the isolation probe;
root-owned exec session `39435` is terminal exit 0. No live test handle remains.
Full-suite receipts are under
`.local/state/atlas/ponytail-ssh-manifest-suite-20261102/` as
`full-suite-r1.started/.log/.exit`. Snapshot manifest SHA-256:
`3cdccd32e51e0ab10615a403b54d699e6e573369dc77667f67c5b8940b8af6b3`.
No focused RED handle remains. RED receipts are
`probe-red.log/.exit`, `focused-red.started/.log/.exit` in the private directory.
Snapshot manifest SHA-256:
`c5842195e45eea271f4302698ecc48d2c4ab28dc383d9141b18b1173aeef32f2`.
Full-suite log SHA-256:
`a1436378a290f812c1fb0e3784b944d410f671082ff7f4b0b47265980ca1cf83`.
Engineering report: `docs/reports/2026-11-02-ssh-manifest-repair.md`;
independent review: `docs/reports/2026-11-02-ssh-manifest-review.md`. Final result
review and root report review passed; the six-file checkpoint is `2092d37`.
The current reviewed/tested baseline is 2,081/0, superseding 2,067/0. No VM or acquisition process is
running. Next concrete change is SSH key-generation/pinned-file ownership safety.

**Completed validation: Git/self-update credential-trace repairs.** Previous
goal turn was **progress**: the whole-code audit changed the repair priorities
and its reports/coverage were committed as `40cc5fa` under verified `thiva2k`.
The current focused change addresses the Git/global-config and self-update URL
parts of finding 1; GitHub CLI's exported-token branch remains a separate module
change. `/root/git_native_policy_scope` owns code and failing-first regressions;
`/root/checkpoint_review` independently reviews connected paths using Ponytail
and relevant scoped gstack checks. `/root/git_vm_readiness` prepares the existing
isolated full-suite enclosure for root execution after candidate review. No
suite, native VM, acquisition or package operation is currently running.
Root owns final review, trackers and meaningful local commits. No push before
milestone review; preserve unrelated `.superpowers/sdd/` changes.

The first direct focused runs were invalid Git regression evidence: the tool
sandbox reports foreign ownership for parent directories, so existing guards
correctly refused fixtures. These failures are preserved; no guard was relaxed.
Root independently reviewed the versioned existing bwrap enclosure and its
367-file tracked-only snapshot. The no-workload namespace/private-filesystem
probe passed0. Focused RED completed in root-owned exec session `84313` with
exit1: **218 passed, four failed**, exclusively the expected self-update accepted/
refused URL traces and Git include-first/header-first traces. All other baseline
and new checks passed. Logs/terminal receipt are `trace-fix/enclosure-red.log` /
`enclosure-red.exit` under the private audit directory. There is no live enclosure.
Root accepted the intended RED evidence before the surgical production fix.

The frozen candidate now changes only `internal/self.sh` and
`modules/core/git/module.sh`, plus their two regression-test files. Self-update
contains URL reads/normalization in a locally trace-disabled boolean predicate;
Git compares the first two significant config lines directly without capturing
their contents in shell variables. Root and independent connected-code review
found no remaining defect in this scoped change. Syntax and whitespace checks
passed. Root ran the full isolated suite once; its included regressions supplied
GREEN as well as the complete-suite result. No duplicated focused GREEN run was
needed. Finding 1's GitHub CLI token path remains open.

**Validation closed:** root-owned exec session `51954` returned0 with
**2,067 passed, zero failed**, including all37 new assertions. The log contains
`FULL_SUITE_EXIT=0`, and the separate terminal receipt is0. There is no live
enclosure handle. Source snapshot has 368 files, manifest SHA
`2c2ed2a179d881bcb136ba88fcf7fb86a9296b916a479e40db531411ad35681a`;
the no-workload probe passed0. Evidence root is
`.local/state/atlas/ponytail-trace-suite-20261102/`, with
`full-suite-r1.log`, `full-suite-r1.started` and `full-suite-r1.exit`.
The worker is byte-identical to the accepted prior enclosure; all four changed
implementation/test files match the reviewed candidate exactly. No native VM or
acquisition process is assigned. Log SHA
`ca15b84c40e70fc32e0d9b28e3ccd7a1ef6045de2f772bab76b84e34fd011ad3`.
Engineering report: `docs/reports/2026-11-02-git-self-trace-repair.md`;
independent review: `docs/reports/2026-11-02-git-self-trace-review.md`.
Independent result review and root final review passed; the related local code
checkpoint committed as `f831c13`. Both reviewers checked the exact four tested
file bindings and the final evidence reports. SSH follow-on work is recorded
above under the one-module workflow. Native qualification must use updated reviewed
source bindings; older native evidence is retained at its original source scope.

**Completed checkpoint: whole-code Ponytail review/audit; fixes remain open.** The user explicitly
invoked both skills and clarified that all code must go through this workflow.
Root read both full skills and assigned independent read-only audit slices:
`/root/git_native_policy_scope` engine/bootstrap/CLI/core Git+SSH;
`/root/git_vm_readiness` development/apps;
`/root/checkpoint_review` desktop shell/QML/Plymouth/configuration.
Root reviewed CI, test infrastructure, current task-owned changes and active
qualification tooling, then checked source sites, reproductions and coverage.
The accepted tracked deliverables are:

- `docs/reports/2026-11-02-ponytail-whole-code-audit.md` — 20 consolidated
  production findings, concrete cases, minimal fixes and final recommendation.
- `docs/reports/2026-11-02-ponytail-whole-code-audit-details.md` — full slice
  explanations, including three additional validation/tooling findings.
- `docs/reports/2026-11-02-ponytail-whole-code-audit-coverage.json` — exact source
  hashes, full/targeted/binary coverage and independent reconciliation.

Private raw reproductions remain ignored under
`.local/state/atlas/ponytail-audit-20261102/`. No production/test implementation,
network retry, VM or broad suite ran during this audit. Preserve unrelated
`.superpowers/sdd/` changes. Neither release readiness nor a new support tuple
was established.

All three production slices have now delivered reports: seven core finding
groups, six development/apps groups, and ten desktop groups. Root checked the
concrete source sites and synthetic evidence; overlapping findings are now
consolidated. Two additional validation-check defects and one private inventory
completeness defect are recorded separately. No production code has been fixed
in this report-only pass. The retained 2,030/0 suite result predates these new
regressions and does not disprove the demonstrated bugs.

Independent coverage reconciliation found all 200 nonbinary tracked files in
the selected production/config/README/test inventory have full-read attestations;
nine PNG assets were inventoried without rendering. The 266 existing coverage
entries rehashed with zero mismatches. Historical design diffs, inactive private
harness versions and unselected historical documents are excluded explicitly.
Consolidation/final review is complete; next implementation is focused
credential-trace and SSH ownership/path repair, one module at a time. All runtime
and acquisition work remains unassigned, with no live VM/fetch handles.

The first four-anchor fetch actually ended65 (PID30138), with no payload files
or completed batch; there is no live acquisition handle. A later DNS-only lookup
returned18 public addresses for security.ubuntu.com, exceeding the helper's16
bound. That reproduces a refusal condition; the original generic ValueError did
not record its exact stage/count, so the cause is inferred, not proved by that
original receipt. Failure checkpoint SHA
`8902edda9059a0595b8dbced3da96065ed32d31bbcfa75feee3b94467dfb60de`.
A one-line versioned16→32 correction passed three focused tests and independent
review: `acquire_batch-v3.py` SHA
`ef63543a6582ff57b71d8bc3a76d70816df805eff1e4fdd4e84862d0456059ab`,
freeze `2a292add85da3f5aa13ee6743d4d1b5729dc07ba280517c2c0fbae8e0f23398b`.
Every-address public validation, pinned peer, TLS and no-retry behavior remain
unchanged. No corrected fetch is assigned until the current audit is reviewed.

An earlier five-file local documentation checkpoint was not staged: automatic
approval review timed out before git-add process creation; the index was checked
and was empty at that time. This was not a safety finding. The now-reviewed
audit and native-discovery documents form the next meaningful local checkpoint
after `0bf9c92`; inspect Git history for its commit identifier. Publication remains
pending the user's milestone review. No push is assigned.

Previous goal turn: **progress** — the request-capture helper/controller and
focused review were completed. This continuation: **progress** — actual native
request discovery and graceful closure passed, two harness defects were repaired
with regressions, and the next bounded metadata-selection helper passed review.
The full cross-distro milestone remains active; no complete module/platform tuple
is enabled. Git implementation and headless qualification are complete within
reported scope; native installation/policy/lifecycle qualification remains open.

**Resume checkpoint: no live VM or observation handle remains.** Original
supervisor session43225 and cleanup session22434 returned0. QEMU20845 and
supervisor20824 are confirmed absent in the actual host namespace. The closed
fixture is `.local/state/atlas/git-native-policy-20261031/ubuntu2404-cache-v1`,
UUID `a3f3273c-72c9-487f-8984-982a85e7119a`. Preserve its image, terminal receipts,
all prior failures and the archived baseline claim; do not restart it implicitly.

The actual Ubuntu24.04.5/6.8.0-147 guest ran native
`apt-get --print-uris update` once: exit0,52 unique URLs,8376 stdout bytes,empty
stderr/no holds,284 packages with Git absent, and identical before/after package,
source, trust, configuration, history and cache fingerprints. Every advertised
size was0 and no digest was supplied: these are unknown unauthenticated metadata
observations. No download, authenticated update or Git installation has occurred.

Root and independent reviewer read the actual matching native frame, true
supervisor exit and host process-absence evidence, then rehashed all27 entries
in `request-discovery-checkpoint.json`, SHA
`ab346c4c7c25c6009d7b607ce370bd041d09ef6bc16671c6766b67612ce8107d`.
Actual request receipt SHA
`671694cdd98cf0b3b68d94fa6b7c31178b7d0606b6988bd1615acda1b3ca7466`.
The engineering report records the complete isolation boundary, source freezes,
failed attempts, stdin diagnosis, focused regressions and closure evidence:
`docs/reports/2026-11-02-git-ubuntu2404-native-request-discovery.md`.
Independent scoped gstack/Ponytail/Karpathy findings and acceptances are maintained
in `docs/reports/2026-11-02-git-native-request-review.md`. Full gstack release
review and final Cloudflare audit are still open. Private review telemetry,
artifact sync and outside-provider review stayed off.

Both harness defects were repaired without altering native configuration: encode
the complete Python wrapper across the login-shell boundary; reuse the original
read-only apt-config observer so its terminal-dependent default matches the
baseline. Full configuration hashes remain compared; the actual native request
still uses DEVNULL stdin. Both earlier attempts stopped before native APT.
An approval-review timeout also prevented one process creation; the tool-permitted
single resubmission ran only after absence of its launch/output files was checked.
No host service, notification or crash-reporting setting was changed.

**Completed metadata-plan checkpoint (retry held for audit):**
The52 observed requests contain4 InRelease anchors and48 index requests. Fetch
only the four anchors first, preserving all52 observations and explicitly
recording the48 deferred requests. Native APT must then determine the needed
index/by-hash requests; no custom Release parser or unsupported404 claim.
The initial-anchor converter passed root/independent review and4 focused tests:
`cache-draft/convert_initial_anchors.py` SHA
`5ff07925949442f0f8c929179a45897d459e6ff56883d2300b1e2996b2c6799a`,
14-file freeze SHA
`52145c4f709edad1421fc9ffc7ee580c87b8ddbc50fab2740909cecbf0b51c40`.
Expected size/digest fields stay null. Root accepted concrete caps of4MiB per
anchor,16MiB aggregate, within the existing512MiB metadata budget. Local conversion
completed0; the actual plan has exactly those4 entries and48 explicit deferrals.
Plan SHA `94cfc1a2bb613f36a554c1a80899c0fef6f13719d1b512ee24428e0a06b78641`,
selection SHA `38bd89925a500c76264f90a66ece17d5894aec2e7b7159c6a16720920d0b839e`.
Root and independent reviewer read both, verified all3 evidence bindings and
reconciled the52 observations. The concrete plan and caps passed review.

`/root/git_vm_readiness` is the sole runtime operator. Actual output is under
`host-draft/cache-runtime-v1/ubuntu2404-inrelease-plan-v1/` within the private
evidence root. The initial output-parent guard refused0755 before writes; the
successful attempt used an existing0700 parent and fresh child, with identical
code/inputs and no chmod. Preserve that refusal. Root assigned one acquisition
using accepted `acquire_batch.py` source d22c7780... and a fresh source/plan/
destination-bound gate. Destination is a fresh
`host-draft/cache-runtime-v1/ubuntu2404-inrelease-fetch-v1/`. Preserve partial
failures. This attempt subsequently ended65 as recorded above; no live process
remains and no retry is assigned. Only the four
official HTTPS requests are included, with existing public-address, TLS, no-redirect
and private-environment checks. No VM restart or native package action belongs
to this host acquisition stage.
`/root/git_native_policy_scope` independently reviews results and plans;
`/root/checkpoint_review` completed the converter. Root owns final acceptance and
trackers. Reuse the accepted2,030/0 full-suite snapshot because no production code
changed in this stage; run only checks justified by a changed boundary.

User preferences remain durable in AGENTS.md: meaningful reviewed local commits
as verified `thiva2k`, no activity-only commits, regular relevant gstack use,
Ponytail and explicitly requested `karpathy-guidelines`. Publication remains
pending milestone review. Claude Code/Codex work means integrating their existing
Linux distributions with Atlas, not porting the upstream applications.

## Historical prerequisite-stage record (2026-10-31)

Known next-stage native behavior: effective APT Update Pre-Invoke starts
`apt-news.service` and `esm-cache.service` with `--no-block`. Preserve those
defaults; later preparation, evidence collection and idle checks must account
for their actual completion/side effects instead of silently disabling them.
Root inventory holds=[] is not authentication or package-work clearance.

At turn entry the worktree was revalidated at `780fb4d`; only the ten preserved
`.superpowers/sdd/` modifications existed before this turn's reports/tracking.
`/root/git_vm_readiness` implemented the follow-on guest baseline execution
path, reusing reviewed host/setup/guest helpers and the verified base, and
completed the accepted runtime sequence described below. It collected actual APT
source/trust/config/cache and root-readable policy
information; the old worker's `baseline` action also seeds Git configuration
and is not interchangeable with read-only prerequisite inventory.
`/root/checkpoint_review` completed the conditional guest static HTTP transport
in `cache-draft/`, with private pure/stub tests and no host listener.
`/root/git_native_policy_scope` independently reviewed concrete deltas and native
API assumptions. No new acquisition, package or cache-transport runtime is assigned.
Root retains final acceptance and tracker ownership. Reuse completed evidence;
do not introduce a new framework or repeat broad suites for harness-only work.

Static transport candidate is implemented and accepted for later integration
review after independent Ponytail PASS. Root read the complete source/interface
and saved test result: eight isolated pure/in-memory/stub tests passed, with
socket/DNS APIs forbidden; no listener or package command ran. Frozen source
SHA `c01bef581b20d96998e97b692793eef80fd5ce8adf96248a97e412af6a756083`,
freeze SHA `fb1ba7ff71042dccf9a287bafadc34f47a76fc998466a5e8bf7f8084fdf4e554`.
Review: `docs/reports/2026-10-31-git-static-cache-review.md`, SHA
`35a647ca3810e8e4b3663cc8aeddedb9a70fd12afb3507ab2e4e6ce6dbc8148f`.
It serves exact URL-mapped, hashed ISO payloads on guest loopback only; native
APT still owns repository authentication. Actual origins, native-client behavior,
media integration, cache reuse and process cleanup remain unproved. No runtime
authorization follows from this candidate acceptance.

The baseline collector/controller/dynamic shutdown delta is implemented and
frozen. Fifteen focused private/stub checks pass, including realistic terminal
prompt bytes, one-password/cached-sudo paths and an initial180s getty observation
matching the actual prior boot delay. Root's draft review requested bounded file
reads across growth and structured inventory-limit records; both are fixed.
Independent scoped review passed, report SHA
`845509deb88e71a0b5f09f807966c91abdfff93b5e4d9a86e1b84ea31fd7a4a6`
at `docs/reports/2026-10-31-git-ubuntu2404-baseline-review.md`.
Root read/accepted implementation/runbook SHA
`fe5c63cbbdad2be5b34b58fc5b90e19d966c6600d13d4f11d8c9a53c59108374`
and authorized the sole operator's exact prepare→fresh-resource launch→normal
login→provision→inspect→normal/root prerequisite inventory→graceful cleanup
sequence. Every stage retains its bound gate and receipts; no auto retry or
forced cleanup. The old baseline action that seeds Git config stays excluded,
as do package/update/cachetransport/Atlas lifecycle actions. Await actual results.

Execution source bindings: baseline.py
`cd48204f982210ed97f2dbe43e0e6cee345198360013d0c3e8998ccdf8959a76`,
baseline-pins.json
`811985621faec3bbb92db22a3be76d04593efae602d3be74794a635c05f448b2`,
baseline_collect.py
`a0c973388c884054cc91413a512237c99c4828b011e1f06113fb229189cabf5b`,
control-baseline.py
`5b8cfd35b1cfc08bf6e47574a1f061085ddde9d8c63855f342a6162cecd50ddf`.
Fixed fresh root: `.local/state/atlas/git-native-policy-20261031/ubuntu2404-baseline-v1`.
Preparation completed0 in session69319/controllerPID542766. Sole operator is
`/root/git_vm_readiness`. Source/dependency revalidation receipt SHA
`20172434899ae8fbf84e812625174ed2c0a94f047da42dbadc04319488116121`;
prepare gate SHA `f83ff7e9bc5ba74861b4d17abb4ff123d3e779d8e8ac17ee790e8a81f86327a6`.
Prepared receipt SHA `04fe5bd3fac29eaa798afaba8c5b811283f7ab4c03d4ba27724b78c39be44eb7`;
fresh resource check recorded9.974GB available memory/121.153GB disk, zero
pressure, KVM access and no competing QEMU. Root read prepared argv/bindings.
Baseline guest is now live: UUID `b7e79273-43da-4db0-a5d9-d4d51050879c`,
supervisor session50781/PID543036, QEMU PID543047/start2938453.
QMP/serial directory `/tmp/atlas-policy-b7e79273-43da-4db0-a5d9-d4d51050879c`.
Launch receipt SHA `c6bcdcdc2e4a1198f95a7e460da4098c7af717808747a3fb0215f37fc0551ee1`.
Status confirmed exact UUID running; login observer session41641/PID543233
completed0 with normal UID/GID/loginuid1000 and expected guest identity. Token
`a77cc53af6c95d20d123c0740e84d293`, log SHA
`957306e410e9ddfad2b8c549827014267db1c24c4309093712f34a3a28336364`.
Actual cloud-init remained running, so provisioning did not execute. Root
authorized only fixed read-only cloud-init JSON status observations on the same
authenticated console, at least5s apart and at most12 samples/60s. Continue the
accepted prerequisite sequence only after done/done rc0 with empty error fields;
terminal errors/unknown/observation failure require preserved evidence and review.
No login retry/restart or package action is authorized. One subsequent fixed
observation completed0 and proved done/done rc0, stage null, errors[] and
recoverable_errors{}, with exact UUID rechecked. Receipt SHA
`d81dbfde9354bf1108c0068586e2e720540cf1fdacc95a6d53cc977b9c47bbec`.
The earlier running result is preserved. Provision, inspect, normal and root
collector stages all completed0; normal UID1000 and root UID0/home/root with
preserved loginuid1000 were observed. Native status/history were unchanged.
Normal inventory SHA `554fbcc6b95be5f1ba593a83703e30e3ff6b91011c96d89a91517295bcebeb7c`;
root inventory SHA `9935ac8a9be980fc05dc8ef7401ebb2ab9013daab82be23304fb6f0244c05c4b`.
Original collector holds remain: global secret-keyword filtering suppressed the
successful dpkg output (including native passwd package) and root aa-status JSON;
source scanning also misread a help.ubuntu.com documentation comment as an origin.
The normal-user aa-status permission failure/cache access gap are real and remain
distinct. Actual active sources are archive/security Ubuntu HTTP with the Ubuntu
archive keyring; no proxy/auth hold appeared. Root read sanitized query/hold
summaries; no transport clearance or Git-absence claim follows yet.

Supervisor50781/VM543047 was held idle before shutdown for a minimal versioned
collector-only correction, avoiding another boot. No shutdown request was sent.
V2 now passed seven focused tests and independent review; the retained RED
reproduces native passwd/1password name suppression. Structured export applies
only to exact native dpkg/aa-status commands and strict public schemas; the
unstructured credential filter/auth-file exclusion remain unchanged. Actual
source comment and upstream versioned AppArmor JSON evidence informed the fix.
Root read the complete delta/adapter and accepted one new normal then root
observation on the same UUID, followed by the unchanged reviewed graceful
cleanup after fresh terminal/idle checks. No provision, inspect, package/config
change or lifecycle rerun is assigned. Updated review SHA
`0fe0b376442295ad65b1a540f28fb6b39c31da9a23534f5965bf1eaaf38889b0`.
V2 adapter SHA `dd441613691ac7ab4de0d5709a6bbe89fb449093619b90e6ce9a06fc52d857a0`,
collector SHA `a9fc1aee4ce4e93f56955e5e5d80404c4ab5c8b317f60b1c98fdffd513c32144`,
pins SHA `a7c0d445323054636a910a539f5d7e911be07e6a00608f1f597fa4c6fef07ee5`.
Both source/prepared-bound v2 observations completed0, preserving all originals.
Root independently read/rehashed normal inventory
`3f21dd71b15fe75f8553fab0913ed1063b5daee9ac570b57ab2a47d01c89b088`
and root inventory
`3cb5296f283938fb3d25c1a67c84aab5112fa8968c29941fad86ec99bb4a1b98`.
Both report284 native packages, Git absent, APT2.8.3 amd64, only official
archive/security Ubuntu HTTP origins, and unchanged native state/history.
Root holds=[]; AppArmor JSONv2 reports112 profiles/0 process groups. The normal
user's genuine cache/AppArmor permission holds remain explicit. This establishes
prerequisite evidence, not native installation/policy-behavior qualification.
Independent actual-result review is assigned.

Graceful cleanup is complete: observer session91532/PID546655 and original
supervisor session50781/PID543036 exited0; QEMU543047 is absent.
Updated cleanup gate SHA
`c1278792738bfa0699cb6c086218b8919163e3fbcd18e99d6887107ee61470f7`
binds both v2 terminal receipts and prior stages. Fresh idle proof passed,
exactly one powerdown was acknowledged, and original boot/terminal.json recorded
QEMU exit0 (SHA `76acc4cf75d6aa4425714c1b4ac8867f309bdd859f1ce3583bb6465a3f5d1587`).
Actual-host terminal check SHA
`613c7bb8bb82065ff4dfd077967ec6079e76fc20de5945c673fad1c3bf308a70`
confirms all three PIDs absent. Root independently read/rehashed these receipts;
independent final result review passed. No forced shutdown was used.

The host HTTPS batch acquisition candidate is implemented and accepted for
integration review only. Root read the complete source/interface and the final
one-line scoped-IPv6 correction; independent review passed. Original nine
private/stub checks passed; a focused RED exposed a textual IPv6 zone reaching
socket creation, then four relevant GREEN checks proved pre-connect refusal and
ordinary IPv4/IPv6/TLS handling. No network or native command ran. Corrected
source SHA `d22c77800cd6db29e5cb84d7ff38565fcd762c9e2aaadb203d3be23e9eaf60d7`,
freeze SHA `4ae7175ea25c8246158df39106a1c2b39288666d2b3be825fda9258861d10ede`,
review SHA `c454c0e09291d2eb3579568a8acfcaa68704c6afe7e879728c2ee7c39ac8de58`.
Original candidate/evidence are preserved in cache-draft/acquisition-v1/.
The helper binds exact source/native-request evidence, complete strong archive
resolver sets, official same-path HTTPS and public numeric TLS peers. It does
not itself establish native APT authenticity. Real native requests, actual
authentication/resolution and concrete ISO/controller integration remain next.

The old successful firstboot `vm-active` claim was explicitly archived to
`.local/state/atlas/git-native-policy-20261031/vm-active-closed-firstboot`.
All three original hashes are preserved; baseline `claim-archive.json` SHA
`55c0b107351d301092c528d1eb21c897179a65aefc9b3bd0dc04b8e57c3e7177`
maps old report/checkpoint `vm-active` references to this archive. Do not compare
old firstboot terminal bindings against the new active baseline claim.

User requested a clear build/status overview and asked why nothing was committed
or pushed. At that point the branch remained at e08945e with milestone edits local
and uncommitted. Root acknowledges that review-before-publication did not require
withholding local checkpoint commits; the old blanket no-commit interpretation
is superseded. Task-file inventory, independent review and two code checkpoints
are now complete, excluding unrelated work/raw artifacts/credentials. This
tracking/report checkpoint records the cleanly closed fixture and remaining
qualification work. No push before the user's review.

Current cleanup checkpoint: `/root/git_vm_media_design` hit its usage limit;
`/root/git_vm_readiness` completed the saved v5 draft. Actual host/QMP checks
confirmed the same QEMU PID523061/start1176967 and supervisor PID523059 were
alive despite the missing tool session60548. A collector name-shadowing defect
was reproduced with fully stubbed execution of the actual script, then fixed;
four private tests passed. Independent scoped review passed. Root reviewed the
delta and accepted control-v5.py SHA
`5820216fb0aadfba2a2e9034dd6b1103ec4b2866f465079d1d89ce9e5a2af3fa`
for one freshly gated, same-VM graceful shutdown. The actual v5 attempt refused
before powerdown with helper:TypeError.
Native `apt_pkg.Configuration.clear` requires a key; the stub had accepted a
no-argument call. Actual read-only API diagnosis confirmed the mismatch.
V6 removes only that unnecessary call; stricter regression reproduced the
failure then passed four checks. Independent scoped review passed; root read
the exact delta and accepted control-v6.py SHA
`db3fa00444e5b14be9b37de27ba050fe98664b260a614bf0cd54ae17d6e3a475`
for one fresh-gated same-VM graceful shutdown. V6 fresh idle proof passed;
exactly one system_powerdown was acknowledged. Session72846 exited0 and original
supervisor boot/terminal.json records QEMU exit0, SHA
`23ced9cba127293c23f87645137fda26bedbd8680479ca83cd237c468913ddaa`.
Global terminal receipt agrees, SHA
`ef3974a5d94f7905f7d53b1bcdec48a927c59c573b25a76fb0ea203bbcda8e7e`.
Host observation confirms QEMU523061/supervisor523059/observer538549 absent,
saved as `ubuntu2404-media-v1/firstboot-observations-v1/shutdown-v6-host-terminal.json`
SHA `baa78b92c1552efab9fc23e608a95b4c00743b3503796af34646d2b247682993`.
Root independently read/rehashed these receipts. Earlier failures are preserved;
no forced shutdown, package action, setup or native Git lifecycle occurred.
There is no live VM/process handle to resume from this firstboot stage.
Independent actual-result review passed, rehashing all19 final checkpoint
bindings. Root accepts firstboot report SHA
`ea0a7da571b7231172b0b55da33a16e83ce74029d9e891c1c3ca2e44f5e4cb7c`
and final checkpoint SHA
`9c2a8ae05f3d7f8445fe8be4f6d89f5ca6749e0c049af8a33f02bb09c1e5cb9f`
within fixture-only scope. This is not native Git qualification.

Next concrete engineering action: use the accepted native-policy plan and
offline-APT design to prepare the follow-on guest baseline/cache implementation.
First collect the actual guest source/trust/policy baseline through a reviewed
guest-only path; the offline transport design is conditional on that baseline.
Do not rerun the completed16 headless roles or media acquisition. Reuse the
verified immutable image and source snapshot, with a fresh bounded guest branch
for actual package qualification. No Git tuple promotion until the required
native-policy journeys pass on all four targets; subsequent modules, newcomer
journey, full gstack review and final Cloudflare audit remain open.

Independent read-only checkpoint review by `/root/checkpoint_review` established
task-file provenance, coherent local commit grouping and sensitive-data exclusions
without repeating the completed suites. Initial local inventory has
127 candidates and zero simple credential-pattern hits; this preliminary scan
alone is not staging approval. Independent review passed the six CI/security
files; root inspected their exact staged delta and committed them as `0fa5368`.
The reviewer also verified all50 non-report/non-tracker candidate files match
the saved source snapshot for the accepted2,030/0 suite. Remaining117 foundation
files passed scoped checkpoint review and were independently rehashed by root,
staged by exact NUL-delimited paths and committed as `1330832`. The commit
includes45 source/test/config/product-doc files and72 historical reports. Live
VM reports and trackers were excluded for an updated separate checkpoint.
There is no complete initial dirty-tree manifest proving authorship line by
line; scoped diffs, reports and accepted source snapshots consistently tie these
candidates to the goal, with no unrelated change identified. All ten preexisting
`.superpowers/sdd/` changes remain uncommitted. No private runtime artifacts,
keys or backups were staged. Publication remains pending user review.

Atlas exists to make switching from Windows to Linux easier. The goal remains
the complete cross-distro/newcomer milestone for user review before GitHub
publication. Two reviewed local checkpoints exist; no push or Git
compatibility-tuple promotion has occurred.

All16 planned Git headless roles now have accepted scoped results: four
inventories, four root, four nonroot and four failure/recovery roles. Frozen
implementation review passed; focused143/0 and isolated fullsuite2,030/0 remain
last code-validation results. No production change was made during these runs.

| Target | Root install | Nonroot main matrix | Package-failure scope |
| --- | --- | --- | --- |
| Fedora44 |30 assertions; accepted |798 assertions/265 invocations |10 refusal assertions; manual17-package git-core prep;23 nonroot recovery assertions |
| Debian13 |30 assertions; controller75 and reviewed recovery retained |750 assertions/251 invocations |10 post-invoke failure +26 same-HOME recovery assertions |
| Ubuntu24.04 |30 assertions; accepted |750 assertions/251 invocations |10 post-invoke failure +26 same-HOME recovery assertions |
| Ubuntu26.04 |30 assertions; accepted |750 assertions/251 invocations; native sudo-rs |10 post-invoke failure +26 same-HOME recovery assertions |

Prior privilege-refusal checks and fixture preparation are separate counts.
Each successful post-install/recovery stage preserved complete native package
AND history receipts. All containers have checked stop receipts; earlier fixture
failures and Debian root's recovered controller failure remain explicit.

Root read/accepted the final report
`docs/reports/2026-10-31-git-ubuntu2604-failure-validation.md`, SHA
`fc1d66f2166124318f42b304a7b9d01086014d89c0475a0e242bf20abe56e12b`.
Last exactCID `4b604b08813781691c7147c78340d98ebf23e0a775d04a276035731fdcd98fe2`
exited/PID0;stop24146 and all test sessions terminal. No active workload/controller
at that checkpoint. Individual report hashes/handles remain in history below.

**Current/next action:** read-only closeout completed. Root independently checked
all19 exactCID receipts/current stopped snapshots,148harness hashes,11 LIVE
source bindings and sole candidate tuple delta. Saved
`headless-closeout-20261031.json`, SHA
`6dc496d2f8dea9cbd193bbf5735273970125f737250f5a3da718666fd493300a`.
No tests/packages/container mutation/VM launch occurred in closeout.
Root read/accepted consolidated independent report
`docs/reports/2026-10-31-git-headless-qualification-closeout.md`, SHA
`139f0887cc452be4ff3958f2301c71ccfdbe55efc8c6861b29585e2a340f7d89`.
It links the16-role matrix, preserves historical failures and recommends HOLD
on tuple promotion. No runtime work remains from this headless phase.
Root read/accepted `docs/reports/2026-10-31-git-native-policy-validation-plan.md`,
final SHA `159ddf0273df994a767dcf63fb377cdcd2840d65b4e713efe116de01062fe2a2`.
Readiness and design review are now complete at the scope recorded below.
Next is executable harness review, followed by authenticated acquisition and a
bounded networkless boot. No VM launch is authorized by the planning report
alone. Root owns
`plan.md` and `progress.md`; full original milestone remains active.

Evidence base: `.local/state/atlas/git-qualification-20261030-r3/`.
Frozen v3 controller uses manifest SHA
`9ad021e49e984fb7521d7ac7ecc70d545c7dc7916129f45cf473b0534bab5cd5`
and `execution-gates-useradd-v3.json`; original artifacts remain unchanged.

**Open gates:** applicable native SELinux/AppArmor/default-label behavior is not
proved by containers. Atomic file replacement needs actual target-policy label/
access evidence; no defect is yet established by that gap alone. Do not promote
Git tuples or move on as if module qualification were complete. Subsequent
modules, actual newcomer/desktop journey, full gstack review and final Cloudflare
security audit remain required. No change to the original milestone scope.

### Booted-system readiness work in progress

Root read and accepted the scoped metadata evidence in
`docs/reports/2026-10-31-git-native-policy-readiness.md`, SHA
`6b96a7bfd25a2d3fd2483608f3f4d1e117d318ff0f080d4f240ec3438672b09f`.
Root independently rehashed all11 indexed input/evidence files. Actual-host
observations show `/dev/kvm` accessible to UID1000, loaded KVM modules, four
physical/eight logical CPUs, roughly7GiB available RAM and113GiB free workspace
storage, no QEMU processes, and all19 exact containers still terminal. All
read-only collector handles are terminal. No usable trusted bootable media was
established. Access metadata is not a successful VM launch.

`/root/git_vm_media_design` completed official-media research and the reviewed
QEMU/console design and now implements the host controller. No download,
install or VM launch is assigned yet. `/root/git_native_policy_scope` completed
the independent Ponytail design review and will review executable drafts.
Its saved-readiness check verified all11 hashes and19 unique terminal CIDs
without finding a report defect. The former8GiB proposal is superseded by the
reviewed6.5GiB planning floor below; execution still requires fresh readings.

`/root/git_vm_readiness` now owns a separate guest-worker draft and test design
under ignored `git-native-policy-20261031/guest-draft/`, with host execution
restricted to static/parsing or isolated stub-only checks. The draft covers the
normal-login policy/label delta, not a repeat of every headless permutation.
It cannot run package/runtime/policy commands on the host or launch a guest.
No agent edits production code or these trackers. No guest runtime handle exists
at this checkpoint. Next: resolve official media/network/login-policy details,
review the concrete design and implementation, then perform bounded validation.

Early design findings: plain QEMU user networking permits host access, while
`restrict=on` removes outbound routing too; no-hostfwd alone is insufficient.
Official normal Ubuntu cloud manifests already contain Git, so absent-package
qualification requires a suitable clean base rather than deleting it. These
are design inputs, not failures of Atlas or permission to weaken isolation.

The concrete design now prioritizes one first boot with `-nic none`, read-only
NoCloud/source media and normal serial PAM login. Independent reviewer agrees
that identity/native-policy/home observations can proceed as a separately
reviewed milestone before offline package-cache hydration is solved. Exact media
trust, firmware, seed, launch arguments and confinement still need review; no
launch is authorized by a preliminary design message. Later native installation
must consume authenticated metadata/dependency cache using unchanged normal
commands and trust checks. Missing cache feasibility blocks that installation
stage, not development of the offline boot/observation harness.

Root read/accepted the concrete first-boot design
`docs/reports/2026-10-31-git-native-policy-harness-design.md`, SHA
`3bc0baf0da5d97a31edbe5a8d83f12282baa7a3954b4f148178847d033ef7620`,
and independent Ponytail design review
`docs/reports/2026-10-31-git-native-policy-harness-review.md`, SHA
`4676e7614c0d11db9ffdedb53118889df21ee084ef2fa5c21559a9f3f706ad36`.
First target is official Ubuntu24.04 Minimal20261027, pinned image SHA
`3839f148c5a3b4a736e7dbb0af75594743fa5ebee2a202424ba1a32e5d3b5d2c`,
requiring actual detached-checksum authentication before use. The accepted
planning limits are one2vCPU/2GiB guest,6.5GiB fresh MemAvailable floor,
58GiB incremental disk budget and32GiB free-space reserve. This accepts design
inputs, not unreviewed executable code, downloaded bytes or a support claim.

At the latest checkpoint all three assigned agents are running. Media designer
now owns `host-draft/` controller implementation/tests; readiness author owns
`guest-draft/`; independent reviewer will review both once ready. Guest draft
has `TEST-DESIGN.md`, `test_model.py`, worker/adapters and initial missing-worker
scaffold RED receipts; these do not establish production regression or runtime
validation. Root read the draft and requested two concrete repairs: bound/drain
child output without interrupting a transaction, and assert preserved identity
value rather than only query success. Author is repairing/test-checking both.
Named path/failure scenarios and cache-bound install are not accepted for runs.
The two worker findings are repaired. Root read the implementation/updated
independent review and rehashed12 guest draft bindings.13 private parser/stub
tests passed, including excess output drained through normal child exit, and
two Bash adapters passed syntax checks. Independent review checked26 payload
hashes/modes. Worker SHA
`1791d9c4972728a5e2b25f35c63f17a6299e61511f83621917cbba2983488978`;
payload manifest `d70a083076d6b987aa1cc178a0f1f9b1990eb7bdef89657f4ecb8e1d984e13c1`.
Only `inspect normal`/`baseline normal` are accepted subject to host integration.
Nativeinstall is hard-disabled; later lifecycle/root-journal actions are excluded.

Root accepted independent acquisition-only review and rehashed all4 host
bindings. Frozen `host-draft/host-acquire-v1.py` SHA
`3af9311327c12a6449fd69d9e5b0ec7eef282408aa574577a5881ff38f8a93e2`
is approved for `spec`/`acquire` only. Updated scoped review SHA
`cde72ad2c44879355a85e273a3c4b2acb95ded09f2d0b6588fae8022fb5a8b69`.
`/root/git_vm_readiness` is now the sole acquisition operator for fresh owned
`git-native-policy-20261031/ubuntu2404-media-v1`, using the exact private
source/spec/action/root gate and isolated environment. Authorization includes
the five fixed public HTTPS downloads/signature checks, not image preparation
or VM launch. Acquisition **completed0**; exec65781 and controller PID519631 are
terminal, with no retry. Spec SHA
`b991ee4ac22ae28787942305fef392c3023e3cfa7a844928c04455a6192dda58`;
gate SHA `dd467f53c7df90d3126a90947333e8a27402118606c5e42f48aae8ae54a4d5d2`.
Launch receipt is `host-draft/execution-gates/acquire-v1-launch.json`.
Root read the acquisition report (SHA
`8a4492d5848cc9da9c57df1cf1d2ffa17e6cb70a555c395cd291480a7b46a0a1`)
and independently rehashed all5 downloaded artifacts and checked mode0400.
Image260,177,920bytes matches the pinned3839f148 digest; signed checksum status
has actual primary fingerprint D2EB44626FDDC30B513D5BB71A5D6C4C7DB87C81 and
2026-10-27 signature. Acquisition receipt SHA
`8e05a62552f85d56dbca4654c68040b2078e2fe6d6e6be3c3b9701621b8dc622`.
Independent receipt review accepted all15 receipt/execution references and all5
full artifact hashes/lengths/modes. No bootability/native-policy claim.

The evolving host controller remains with `/root/git_vm_media_design`. Root
identified a transport mismatch (old22-file ISO/mapping versus reviewed26-file
payload/list manifest); author is integrating the exact guest payload before
prepare review. First-boot QEMU diagnostics may go to `/dev/null` with explicit
loss of startup stderr documented; structured startup/exit/QMP and bounded
guest serial evidence remain required. This avoids an unbounded diagnostic file
without changing host crash reporting. No VM or guest/package handle exists.
Next: accept actual media authentication, review preparation/launch/console code,
pass fresh resource checks and run the bounded offline observation.

Host v2 preparation-only review is now accepted by root. Root rehashed all9
source bindings after reading the code changes and review. Frozen host.py SHA
`dce4ebacbfae46f158717e38e797696679f2c52c26d54a134124f7eb573b23cf`,
setup SHA `7b8020cf43adfbed784080571e4a3d92981bb60849634b886ca31e2d2f7c1793`.
24 isolated checks passed (16host/6control/2setup); new payload integration and
serial failure-transcript retention have focused tests. Review at prepare
authorization SHA `4be01a3e7952ea8baed55ab01fdd0272eb145de386c0773df235e19e4dd34c6c`.
`/root/git_vm_readiness` is assigned exact `prepare` on the acquired root, with
fresh source/spec/root/setup gate and resource checks. This permits only image
metadata/help/ISO tools and creation of owned overlay/firmware/seed artifacts;
no QEMU guest launch, guest command or package operation. Prepare **completed0**;
exec98223 and controller PID521246 are terminal. Prepare gate SHA
`5c8acfb7fd885fc61004b8349f585bc0c90e569d289424337a9f3d914f6de2c7`.
Root read the preparation report SHA
`f66054e712457122414d362e091b2d9b9ef01c7976e38463531d434bca6a73e8`
and independently rehashed all4 prepared artifacts. `prepared.json` SHA
`1ca2038855a0dfcf533eda000e3eeeb8ee16108a0ee40c9d440cdc02c8eaf7be`;
guest UUID `4e3a2c5d-eafb-4242-8cb7-6327811bf383`, private sockets directory
`/tmp/atlas-policy-4e3a2c5d-eafb-4242-8cb7-6327811bf383` currently has no guest
sockets. Operator observed exact16GiB overlay/3.5GiB base chain, matching
firmware,26 payload hashes/modes and ISO content comparison with only expected
Rock Ridge owner/mode normalization. Independent result review is in progress.
Author keeps host/setup/payload frozen while adding a separately reviewed
graceful first-boot shutdown path to console control. That terminality path,
prepared-result review and fresh runtime conditions precede launch.
Root requested one shutdown correction: a terminal failed/degraded cloud-init
run must remain a failed validation result but must not prevent safe graceful
shutdown when no package work is active. Running/unknown initialization remains
ineligible. That correction passed a failing regression then9 fake protocol
checks. Root read/rehashed the6 updated bindings; control SHA
`368e5ccdb3048c29e73debe460f2ff13f441f28e78ae9dbbf9fcb54e428d47f5`.
Independent actual-preparation and combined first-boot review passed, report SHA
`db95bbc5fbe5f87c77c898987c67429f8db2462e1b5ac7366d7bddf90a729d0e`.
Root assigned `/root/git_vm_readiness` the single prepared UUID's first boot:
launch, read-only status, normal login-probe and separately gated graceful
shutdown only, subject to fresh resources/identity. **Live first-boot supervisor:
exec60548/PID523059; QEMU PID523061, starttime1176967**, UUID
`4e3a2c5d-eafb-4242-8cb7-6327811bf383`. QMP/serial sockets are under the recorded
`/tmp/atlas-policy-4e3a2c5d-eafb-4242-8cb7-6327811bf383/` directory.
The sole operator reports fresh7.72GiB MemAvailable, zero PSI averages,
121,217,724,416bytes disk free, no competing QEMU processes and KVM access.
Launch/claim receipts exist; guest identity/login success is not yet claimed.
QMP status completed0 and matched the exact UUID/name, running=true, QEMU10.2.2.
The first login-probe exec89778/PID523162 ended1 at the getty wait, before
credentials or guest commands were sent. Saved token
`856146f41114ec754ad9a83e384934a6`, transcript13,462bytes SHA
`5fa2b6fabb8accdd6cb2ffef73115e0f4170a48e7d81b0a5293cb4699c025595`.
Console showed native systemd-networkd-wait-online progressing41s–1m41s.
Original VM/supervisor60548 remain running; no shutdown gate/request exists.
Root authorized a bounded passive serial observation of that same UUID using
reviewed helpers, with no bytes/authentication sent, to establish actual getty/
boot progress before any new login attempt. Retain all failure/capture evidence;
an observer timeout must not restart or stop the guest.
Passive observation exec66322 ended at its deadline with0bytes received/sent;
that receipt is retained. One explicitly authorized newline redraw then produced
the actual `atlas-policy login:` prompt (22bytes), SHA
`3a87fff57e166fd69825c04d9505e2b87b9a924286e242ed6ea7e52263de75c9`,
bound by `firstboot-observations-v1/redraw-01.json`. Root authorized a fresh
second login-probe gate against the same unchanged controller and VM based on
that new observed state. No restart/config change or credentials in prior
captures. Original supervisor60548 remains the live VM handle.
Second login-probe completed0, token`f62ba8efdd0b07ce8c11d3802914cf25`, with
the framed command end observed. Sole operator reports actual Ubuntu24.04.5
LTS / VERSION_ID24.04, own kernel6.8.0-147-generic x86_64, fixture UID/loginuid
1000 on `/dev/ttyS0`, matching product UUID, unconfined shell, AppArmor in active
LSMs, no `git` in PATH, and clean cloud-init done/RC0. These observations await
final receipt review and do not prove package absence or Git qualification.
All assigned probe commands are terminal. Operator is proceeding with the
separately gated fresh idle proof and one graceful powerdown; original
supervisor60548 remains authoritative until its actual terminal receipt.
The first shutdown helper ended1 **before any powerdown request**: its two
process scans saw guest PID615 `unattended-upgr`. Cloud-init was clean done,
UID/loginuid1000 and scan_errors empty. Receipt token
`3ece27937f26accac2dcebf4855eee37`, log SHA
`341c5b1eeccda241564870d8d1d5fbef54534f268c4e0d0cdd0654c4a45e6535`.
No shutdown-request exists; VM523061 and originalsupervisor60548 remain live.
Root authorized only bounded read-only diagnostics of that exact guest process,
its native unit/helper identity and package-lock metadata before any retry.
`/root/git_vm_media_design` is assigned a separate candidate control-v5.py if
actual evidence proves this is the persistent shutdown helper rather than an
active package transaction. Current reviewed control.py stays frozen; no helper
kill, service/config change, VM restart or name-only exclusion is authorized.
The three scoped guest diagnostics completed0 and identify PID615/start12436
as root-owned packaged `/usr/share/unattended-upgrades/unattended-upgrade-shutdown`
with `--wait-for-signal`, native unit MainPID615/ControlPID0 and no children
across both threads. Actual helper SHA
`8fbf4e278c4ad457e82cc05586631b1a0550dd9d10892a70487ef74c623066e0`,
package unattended-upgrades2.9.1+nmu4ubuntu1. Native apt_pkg query reports
InstallOnShutdown=false; `/proc/locks` is empty and the unattended lock absent.
Normal-user `/proc/615/exe` denial remains explicit. Root accepted using exact
unit/argv/native-script evidence for this scoped helper distinction without
inventing a sudo requirement merely to remove that access gap.
Candidate v5 is deliberately restricted to this actual UUID/PID/starttime and
must freshly recheck its proof before permitting the one graceful request.
Firstboot report checkpoint SHA
`8cd4b69d892d45f7faa6009a53bfbca7f875b18f700583306b29e598ccd4320e`;
stage-checkpoint-02 SHA
`251267d5aa69acf3b37bbf3652cb5604822669272c4c72a0a0932be3d5bf5bb4`.
Still no powerdown request or terminal receipt; supervisor60548 remains live.
No setup, worker, baseline or native package action
is authorized for this first run. Keep original supervisor live and poll its
exact handle; no restart/force-kill on observation timeout.

`/root/git_offline_cache_design` completed official-doc/source-only research in
`docs/reports/2026-10-31-git-apt-offline-cache-design.md`, SHA
`91816e8278e0a4a4fa26e0d6d96a53f112b8184201cc730b0a6955e552bc8937`.
Candidate route, conditional on actual HTTP sources: guest-only loopback static
proxy over read-only staged files, original repository URLs/native APT trust
and cache identities, followed by native download-only and unchanged Atlas
install with the proxy stopped. This is a future preparation transport, not
guest networking or a package shim. It remains design-only pending review and
actual baseline/feasibility; no package download/runtime was performed.
Independent file/docs-only review of that conditional APT design is now assigned
to `/root/git_native_policy_scope` while the sole operator handles first boot.

Read-only next-stage capability observation: sandbox-visible PATH contains
qemu-system-x86_64,qemu-kvm,qemu-img,virt-install,virsh,virt-host-validate and
xorriso; cloud-localds/genisoimage were not found. `/dev/kvm` was absent in that
sandbox-visible read. This earlier observation did not establish host KVM
availability; the new actual-host assessment above supersedes that visibility
gap, subject to final evidence review. Neither is native-policy evidence.
No virtualization binary was executed,
no VM started and no host configuration changed by this observation.

## 2026-10-31 headless execution checkpoint history

Previous goal turn: **progress** — completed and independently reviewed the fresh
Debian and Ubuntu24.04 nonroot Git installation, lifecycle and recovery matrices.
Root accepted both final reports. The previous skill-status-only reply made no engineering
progress; saved state was revalidated before execution resumed.

- Full objective remains the complete cross-distro/newcomer milestone for user
  review before GitHub publication. No commit, push or Git module tuple promotion.
- Frozen Git implementation: independent review passed; focused143/0 and latest
  isolated full suite2,030/0. No production code changed during this qualification.
- All four inventory and root roles completed/stopped. Debian root's controller75
  remains explicitly recorded alongside independently reviewed recovered results.
  Fedora and both Ubuntu root roles completed normally;30 product assertions each.
- Fedora nonroot role:798 main assertions/265 recorded invocations, independent
  PASS and stopped. Debian fresh v3 nonroot role:750 main assertions/251 recorded
  invocations plus18 prior refusal assertions, independent PASS and stopped.
  All four Debian post-install workers preserved full package AND history bytes.
- Root read/accepted `docs/reports/2026-10-31-git-debian-sudo-validation.md`, SHA
  `6cb48ea876918d16e39f9c0094186c472d00818b4fa2a482b74a34eb5322525e`.
  ExactCID `b191729d2e8893377ca1a9a36366b1e72a8e35b11bca15c7017f86370ca9f731`
  exited/PID0; stop16595 and all earlier sessions terminal. Original failed Debian
  attempt remains preserved. No controller lock at that checkpoint.
- Ubuntu24.04 nonroot also passed750 main assertions/251 recorded invocations,
  plus18 refusal assertions. Root accepted independent final report
  `docs/reports/2026-10-31-git-ubuntu2404-sudo-validation.md`, SHA
  `b881dd2a7315aa0a0d20701c5940e4338f8986b27201fd1e2cc29d6bdacabfe3`.
  ActualUID/GID1001; root independently verified complete package/history
  preservation through all four post-install stages. ExactCID
  `65f9c7d5a421be3d70c7d470fb899741802d7b18b03c260905d22103d133a062`
  exited/PID0; stop42297 and every prior runtime session terminal. No active
  qualification controller or runtime at this checkpoint.
- Ubuntu26.04 nonroot passed750 main assertions/251 invocations plus18refusal
  checks through native sudo-rs. Root read/accepted independent final report
  `docs/reports/2026-10-31-git-ubuntu2604-sudo-validation.md`, SHA
  `5adefa9ef5e910fee53344ede122d7b9706ad9ec653968384fcc73f5650165cb`.
  ActualUID1001, exact48Git additions after21sudo-preparation additions;
  all four post-install package/history comparisons unchanged. ExactCID
  `9c855f22b577f396b7467972e4976ee7eb4f344b620f47a0faf9f9d665fd8c31`
  exited/PID0; stop82215 and all previous sessions terminal. All four root and
  nonroot Git lifecycle roles now have accepted scoped evidence; no tuple yet.
- Fedora failure role passed the planned exclusion/refusal/restoration path:
  10 assertions/CLI4 with zero package changes; explicit git-core fixture prep
  added17 packages; nonroot recovery23 assertions/ten calls preserved complete
  package AND history bytes. Root accepted independent final report
  `docs/reports/2026-10-31-git-fedora-failure-validation.md`, SHA
  `ef366d0b06a03bce6bd88ad97e77ecf3aa7201f562dd22cb13b48dc881ca4d59`.
  ExactCID `224da75ab2137147ca2aad17964e2783774585ea1b02ae42b1a63bbcd393d251`
  exited/PID0,stop32740/all earlier sessions terminal. No live controller/runtime
  at that checkpoint. This is manual prerequisite repair/reuse, not DNF partial
  transaction or candidate-driven runtime repair.
- Debian APTfailure role passed10failure assertions/CLI4 after55exact additions,
  with no Atlasownedpublication and checked hookremoval. Same-HOME rootfixture
  recovery26assertions/ten calls preserved complete package/history receipts.
  Root accepted `docs/reports/2026-10-31-git-debian-failure-validation.md`, SHA
  `4ee01bbc753aabb1e381db3f8fd7ef6187e371595d8cc501189b60564a6d00de`.
  ExactCID `dd6dc6cbec9f8a4daebba11879b40e6cf3b75831ba1e07b9f902654e214f63c5`
  exited/PID0;stop46041/all prior sessions terminal. This tests actual post-invoke
  backend failure, not mid-install interruption; nonroot coverage is separate.
- Ubuntu24.04 APTfailure role passed10failure assertions/CLI4 after46additions;
  hook removed/noownedpublication. Same-HOME root recovery26assertions/ten calls
  preserved complete package/history. Root accepted final independent report
  `docs/reports/2026-10-31-git-ubuntu2404-failure-validation.md`, SHA
  `180e61f4e790f5f22d10949fc57a100cc0b7d434d9eaab988865b0e44765ca49`.
  ExactCID `5f90dad210dbe92e2cb1aa6dc5c7a066ac1e4adda99db1192bca8328d1eb36db`
  exited/PID0,stop88123/all earlier sessions terminal. No active runtime/controller
  at that checkpoint. Actual target stderr/inventories independently reviewed.
- **Current/next action:** sole operator `git_debian_v3_operator` cleared for
  final planned target Ubuntu26.04 failure-useradd-v3 preflight,create,refresh,
  resolve-git ONLY, then fresh exact bound review before fault/transaction.
  No sudo/account preparation in this root APTrole; do not reuse the prior
  nonroot48-addition bound. `git_debian_v3_review` checks actualtarget metadata,
  baseline,image/source/resources. Root owns trackers and final acceptance.
  Preflight passed18prior exactCIDs exited/PID0,148hashes,7.18GBmemory/
  121.51GBdisk. Create82635 terminated0; freshCID
  `4b604b08813781691c7147c78340d98ebf23e0a775d04a276035731fdcd98fe2`.
  Refresh71965/resolve-git9909 terminated0. Root/independent accepted bound SHA
  `82e82cc07e2d515b8a800fe99c2bd79bdd42804a7dc3ed426b068c90c5c9f460`:
  53 exact metadata rows matchacceptedUbuntu26root,87-rowbaseline unchanged,
  22,595,876archive/106,575,872installed bytes,no upgrades/removals,all15hashes/
  fingerprint/floors verified. Operator cleared package-failure ONLY with
  exacthook cleanup/noownedpublication required before recovery clearance.
  Package-failure6771 terminated0/10PASS/CLI4; root/independent confirmed87→140
  inventory/exact53additions/no originalchanges/removals,actualtargetpost-invoke
  error,no Atlasownedfiles/locks,arm/disarm0/hook+markerabsent. Same-HOME root
  recovery3088 terminated0/26PASS/tenrecordedcalls0; root independently compared
  complete package/history equality. Stop24146 terminated0 and root checked
  exactCID exited/PID0. No active runtime/controller atcheckpoint; final
  independent final PASS subsequently read/accepted by root; currentcheckpoint
  records exact report/hash.
  Independent `git_native_policy_scope` is doing file-only native-policy
  applicability planning for Git, writing only a new report. No VM/tests/runtime
  commands authorized to that reviewer. Root retains acceptance and trackers.
- Frozen controller `.local/state/atlas/git-qualification-20261030-r3/run-host-useradd-v3.sh`
  uses manifest SHA `9ad021e49e984fb7521d7ac7ecc70d545c7dc7916129f45cf473b0534bab5cd5`
  and existing `execution-gates-useradd-v3.json`.148 hashes reviewed; original
  artifacts and failed attempts unchanged. No package-killing deadline, crash
  signals, host mounts/session/credentials or host configuration changes.
- Ubuntu26.04 package-failure role remains. Complete Git
  qualification/security applicability review before tuple promotion; subsequent
  modules, real newcomer/desktop journey, full gstack and final Cloudflare audit
  remain required. Container success does not establish desktop support.


## 2026-10-31 Ubuntu24 failure execution history

- Execution history: sole operator `git_debian_v3_operator` cleared for
  fresh Ubuntu24.04 failure-useradd-v3 preflight,create,refresh,resolve-git ONLY.
  Root and `git_debian_v3_review` review a fresh exact package-failure bound before
  arming the container-only APT hook or installing. Same rootfixture and failed
  HOME recovery protocol; no create-user. Preserve all previous roles/evidence.
  Preflight passed17 prior exactCIDs exited/PID0,148hashes,7.32GBmemory/
  121.61GBdisk. Create92243 terminated0; freshCID
  `5f90dad210dbe92e2cb1aa6dc5c7a066ac1e4adda99db1192bca8328d1eb36db`.
  Refresh93467/resolve-git67124 terminated0. Root parsed46 exactmetadata rows
  equal acceptedUbuntu24root and verified freshbound SHA
  `3c5bcabbadf823dfdf9ef1cd830ec7c189af21a608ac48870069895b43b84add`:
  18,892,596 archive/92,694,528 installed bytes,92-rowbaseline unchanged,
  no upgrades/removals,allresolverhash/fingerprint/floors pass. Independent
  readiness PASS accepted; operator cleared same-role package-failure ONLY,
  exacthookremoval/noownedpublication required before recovery clearance.
  Package-failure42743 terminated0/10PASS/CLI4. Root/independent verified actual
  targetstderr post-invoke error and92→138 inventory/exact46additions/no original
  changes/removals; no Atlasownedfiles/locks. Arm/disarm0,hook+marker absent.
  Operator cleared same-HOME root package-recovery thencheckedstop onlyifpass;
  complete rootpackage/history equality required.
  Ubuntu24 package-recovery25306 terminated0/26PASS/tenrecordedcalls0; root
  independently compared complete package AND history equality across138packages.
  Stop88123 terminated0; root verified exactCID exited/PID0. No active
  controller/runtime atcheckpoint; final independent PASS subsequently
  read/accepted by root, exact report/hash in currentcheckpoint.

## 2026-10-31 Debian failure execution history

- Execution history: sole operator `git_debian_v3_operator` cleared for
  fresh Debian13 failure-useradd-v3 preflight,create,refresh,resolve-git ONLY.
  No create-user in this root APT failure role. Review fresh exact package-failure
  bound before any fault/transaction. A unique container-only post-invoke false
  hook exercises a real backend error after native package installation; confirm
  hook removal and no managed-state publication, then separately clear recovery.
  `git_debian_v3_review` owns file-only review of APT fault/restore flow and bound.
  Independent reviewer found no concrete mismatch in frozen APTfault/cleanup/
  recovery flow. Preflight verified16 prior exactCIDs exited/PID0,148hashes,
  8.53GBmemory/121.73GBdisk. Create69301 terminated0; freshCID
  `dd6dc6cbec9f8a4daebba11879b40e6cf3b75831ba1e07b9f902654e214f63c5`.
  Refresh64286/resolve-git66033 terminated0. Root checked fresh bound SHA
  `d84ebc3f1457a28d68fb34707448ad592c41e38f89122538809a83bc826db0fb`:
  all55 exact metadata rows match accepted Debianroot,78-rowbaseline unchanged,
  29,061,260 archive/134,767,616 installed bytes,no upgrades/removals,hashes/
  fingerprint/resourcefloors pass. Full55 expectedadditions reflect the planned
  post-invoke failure after native installation. Independent readiness PASS
  accepted; operator cleared package-failure ONLY, automatic exact hook removal
  and no owned publication required. Recovery awaits actual-result review.
  Package-failure45966 terminated0/10PASS/expectedCLI4 after actual post-invoke
  false error. Root/independent accepted78→133 inventory/exact55additions/no
  originalchanges/removals; nativeGit2.47.3 present but Atlasownedfiles/locks
  absent. Arm/disarm0,exacthook/armedmarker absent confirmed by collected and
  additional read-only receipts. Operator cleared same-HOME package-recovery
  thencheckedstop onlyifpass; complete rootpackage/history equality required.
  Debian package-recovery17665 terminated0/26PASS/tenrecordedcalls0 in same
  failed privateHOME/rootfixture. Root read log and independently verified
  complete package AND history equality across133packages. Stop46041 terminated0;
  root verified exactCID exited/PID0. No live controller/runtime atcheckpoint.
  Independent final PASS subsequently read/accepted by root; currentcheckpoint
  records exact report/hash.

## 2026-10-31 Fedora failure execution history

- Execution history: sole operator `git_debian_v3_operator` cleared for
  fresh Fedora44 failure-useradd-v3 preflight then create,create-user,refresh,
  resolve-git ONLY. Root and `git_debian_v3_review` must review the exact bound
  before the temporary container-only DNF exclusion refusal. Expected additions
  are empty for this fault; retain full fresh resolver evidence/resource bounds.
  Restore DNF configuration exactly before any recovery. Subsequent git-core-only
  preparation requires its own fresh resolver/bound; it is manual fixture repair,
  followed by actual nonroot Atlas reuse, not candidate-driven runtime install.
  Independent reviewer read frozen fault/restoration flow and found no concrete
  mismatch; confirms unarmed fingerprint→container-only exclusion→terminality→
  hash-verified backup restoration/byte equality before recovery.
  Operator preflight passed15 previous exactCIDs exited/PID0,148hashes,
  8.20GBmemory/121.86GBdisk. Create5268 terminated0; freshCID
  `224da75ab2137147ca2aad17964e2783774585ea1b02ae42b1a63bbcd393d251`.
  Create-user terminated0,actualUID/GID1000/1000. Refresh65267 terminated0;
  root verified both prerequisite package inventories unchanged. Normal unarmed
  resolve-git97539 terminated0. Root/independent accepted package-failure bound
  SHA `c938c2bb9cd0fc996a0489d3b9d722d8a8716a8a13fb53f4f5629fde7e20f66f`:
  expectedzeroadditions,13resolverhashes/fingerprint/147-rowbaseline matched.
  Root parsed91 exact normalresolverrows equal acceptedFedoraroot;37MiBarchive/
  142MiBinstalled estimates conservatively bounded64/256MiB,2GiBdisk/memoryfloor.
  Operator cleared package-failure ONLY with automatic container exclusion and
  checked restoration. No subsequent git-core preparation cleared yet.
  Package-failure22863 terminated0/10PASS/expectedCLI4; root inspected exact
  empty packagecomparison,absenceownedstate/locks and arm/disarm0. Saved original
  and restored DNF config hash
  `925151c8e1f2b1dd097877f3b53c9a8e236fe5b391ca091e2da3164305b30faf`
  match; additional read-only check confirms byteidentity and armedmarkerabsent.
  Root accepted scopedfailure and cleared resolve-git-core ONLY then fresh
  git-core-fixture bound review before manual prerequisite installation.
  Independent failure/restoration PASS accepted; verified armedbytes exactly
  original plus the declared exclusion, restoredhash matches pre-armfingerprint.
  Resolve-git-core71978 terminated0. Root/independent accepted manual
  git-core-fixture bound SHA
  `5be8837aaea295550c438f47be781010f95a895f0002bdd1d121c71ee391f5e3`:
  17 exact additions,git-core0:2.56.0-1.fc44,git metapackage absent,weakdeps
  retained;22MiBarchive/86MiBinstalled estimates bounded32/128MiB. All13resolver
  hashes/147-rowbaseline/restoredconfig fingerprint match,2GiBfloors passed.
  Operator cleared git-core-fixture ONLY; nonroot recovery awaits actualresult.
  Git-core-fixture86619 terminated0; root/independent accepted actual147→164
  inventory/exact17additions/no existingchanges/removals. Git runtime2.56.0
  ownedbygit-core.x86_64;git metapackage,faultmarker and Atlasownedfiles absent.
  Native download retried a mirror503 and completed;no override used.
  Operator cleared actualnonroot package-recovery thencheckedstop onlyifpass,
  requiring complete unchanged rootpackage/history through recovery.
  Package-recovery50027 terminated0/23PASS/tenrecordedcalls0 atUID1000; root
  read full log and independently compared complete package AND history equality.
  Git metapackage remains absent/runtimegit-core2.56.0;164package rows preserved.
  Stop32740 terminated0; root verified exactCID exited/PID0. No live runtime or
  controller at checkpoint. Final independent PASS subsequently read/accepted
  by root; current checkpoint records report/hash.

## 2026-10-31 Ubuntu26 sudo execution history

- Execution history: fresh Ubuntu26.04 sudo-useradd-v3 qualification with
  the same frozen controller. Recheck all prior exactCIDs terminal, source and
  resource floors before create. Sequential prerequisites: create,create-user,
  missing-sudo,refresh,resolve-sudo; then review its fresh exact sudo transaction
  bound before installation. Preserve default sudo-rs and actual nonzero fixture
  UID. Each package transaction requires its own reviewed bound.
  Reuse sole operator `git_debian_v3_operator` and independent file-only reviewer
  `git_debian_v3_review`; both resumed for this role. Root owns trackers.
  Operator preflight verified all14 known exactCIDs exited/PID0,148hashes and
  8.13GB memory/121.97GB disk available. Create23923 terminated0; freshCID
  `9c855f22b577f396b7467972e4976ee7eb4f344b620f47a0faf9f9d665fd8c31`.
  Create-user terminated0(actualUID/GID1001/1001); missing-sudo50474 terminated0
  with9PASS. Root checked complete package/history equality through both stages.
  Refresh27689/resolve-sudo26110 terminated0. Root parsed21 exact metadata rows
  and checked all resolver hashes/fingerprint/87-rowbaseline for sudo bound SHA
  `da8073bcee191cf98b9df5c43f5000470367691cb9fd7bbb6ce407df0a044431`:
  native sudo/sudo-common/sudo-rs and dependencies,11,093,596 archive/38,524,928
  installed bytes,no upgrades/removals. Independent readiness PASS accepted;
  operator cleared install-sudo→denied-sudo→exactgrant→resolve-git, retaining
  native sudo-rs. Fresh native Git bound review required before Git transaction.
  Install-sudo32219 terminated0/exact21additions; root checked actual
  `sudo-rs 0.2.13-0ubuntu1.2`. Denied-sudo8198 terminated0/9PASS/CLI4 with
  sudo-rs's refusal diagnostic; no fabricated password-required claim.
  Authorize terminated0, exact apt-get Git-only rule parsedOK. Root compared
  complete unchanged package/history through both stages. Resolve-git89790
  terminated0. Root/independent native bound PASS accepted SHA
  `e4ec96c4eb2f604626fe0c8e1c11115db13edaab228c85b4f5376f12c64fed17`:
  48 exact additions equal prior root53 minus five exact-version dependencies
  supplied by sudo preparation;no upgrades/removals. Git1:2.53.0-1ubuntu1.1,
  21,076,792 archive/103,099,392 installed bytes,108-rowbaseline and all15
  resolverhashes/fingerprint verified. Operator cleared native-install only,
  retaining sudo-rs; postmatrix follows actual-result review.
  Native-install40454 terminated0:29 assertions/nineCLI0,actualUID1001 through
  sudo-rs,exact48additions/no existingchanges/removals. Root read log/comparison
  and terminal sleep1+exitedorphans1332/5595. Operator cleared same-role
  lifecycle/configuration/states/file-faults then checkedstop only if allpass.
  Independent native actual-result PASS accepted; recomputed108→156 inventory,
  ninecalls/repeatbytes/mode600/ownership/inodes/sourcechecks. Lifecycle17413
  and configuration28967 terminated0 with28/154PASS. Root checked complete
  package/history equality forboth; independentreview matched57calls/20saved
  equalitypairs. States93621 terminated0/298PASS with fullpackage/history
  unchanged. File-faults43566 terminated0/241PASS; root independently checked
  complete package/history equality for both finalworkers. Stop82215 terminated0;
  root verified exactCID exited/PID0. Main750assertions/251invocations plus18
  refusal assertions passed; allsessions terminal/no controller atcheckpoint.
  Final independent PASS subsequently read/accepted by root; current checkpoint
  records exact report/hash.

## 2026-10-31 Ubuntu24 sudo execution history

- Execution history: sole operator `git_debian_v3_operator` is cleared for
  fresh Ubuntu24.04 sudo-useradd-v3 prerequisite stages: recheck all prior exact
  CIDs terminal/resources/source, then create,create-user,missing-sudo,refresh,
  resolve-sudo. Record actual nonzero UID; Ubuntu has a preexisting account that
  must not be adopted. Fresh sudo bound requires root/independent acceptance
  before installation. `git_debian_v3_review` owns file-only independent review.
  Operator owns new live handles and must send them promptly for this tracker.
  Ubuntu preflight passed13 prior exactCIDs exited/PID0,148hashes,7.61GB memory
  and122.14GB free storage. Create7915 terminated0; newCID
  `65f9c7d5a421be3d70c7d470fb899741802d7b18b03c260905d22103d133a062`.
  Create-user95051 terminated0, actual newUID/GID1001/1001 only atlasqual group;
  preexisting Ubuntu account not adopted. Missing-sudo81227 terminated0/9PASS.
  Root checked complete package/history equality through both stages.
  Refresh46275/resolve-sudo48838 terminated0; all92 baseline packages unchanged.
  Root parsed and verified sudo bound SHA
  `4251a4170a83b1c1b27057fbab96ca16fb3f816269e853290c9b064256a1f19d`:
  libapparmor1 amd64 4.0.1really4.0.1-0ubuntu0.24.04.9 and sudo amd64
  1.9.15p5-3ubuntu5.24.04.4 only;1,000,460 archive/3,678,208 installed bytes,
  no upgrades/removals. Independent bound review PASS accepted; all15resolver
  hashes,92-rowbaseline,fingerprint,UID1001/isolation/sourcechecks matched.
  Operator cleared install-sudo→denied-sudo→exactgrant→resolve-git, then fresh
  native bound review before Git installation. No concurrent workload.
  Install-sudo80402/denied-sudo86424/authorize terminated0. Root checked exact
  two-package comparison and unchanged complete package/history through denial
  and grant; sudo required a password without a terminal, not authenticated
  policy denial. Exact single Git-install grant passed visudo.
  Resolve-git52475 terminated0; root/independent accepted native bound SHA
  `e5098c855ac0334c6e4b850bf6dc20188ab378085de9c4b783f52c8066746ff8`:
  46 exact additions match accepted Ubuntu24 root, Git1:2.43.0-1ubuntu7.4,
  18,892,596 archive/92,694,528 installed bytes,no upgrades/removals. All15
  resolver hashes/fingerprint/94-rowbaseline matched; capacityfloors passed.
  Operator cleared same-role native-install; report actual result before
  post-install matrix. Independent actual-result review remains open.
  Native-install43149 terminated0:29assertions/nineCLI0,actualUID/GID1001,
  exact46additions/no existing changes/removals. Root read full log/comparison/
  sleep-only terminal receipt. Operator cleared sequential lifecycle,
  configuration,states,file-faults and checkedstop only if allpass. Independent
  native result review PASS accepted; final matrix review remains open, no tuple
  promotion. Lifecycle75207 terminated0/28PASS with complete package/history
  equality. Configuration32394 terminated0/154PASS; root independently compared
  complete package/history equality for both workers. Independent interimreview
  also matched all57 calls/20stored equalitypairs andUID1001/sourcechecks.
  States42450 terminated0/298PASS; complete package/history unchanged.
  File-faults30192 terminated0/241PASS; root independently checked complete
  package/history equality for both final workers. Stop42297 terminated0; root
  verified exact Ubuntu24 CID exited/PID0. Main750 assertions/251invocations and
  18prior refusal assertions passed. No active runtime/controller at this
  checkpoint. Final independent PASS subsequently read/accepted by root; see
  current checkpoint for exact report/hash.

## 2026-10-31 Git qualification execution history

Previous goal turn: **no progress** — answered the user's skill-status question.
Revalidated the saved review and execution gate; the next safe action is the
fresh Debian fixture retry described below. The preceding engineering turn
completed the reviewed fixture correction without changing production code.

- Full objective remains the complete cross-distro/newcomer milestone for user
  review before publication. No module tuple, commit or push is approved yet.
- Frozen Git code passed independent implementation review and the isolated
  full suite (2,030/0). Real Fedora root checks passed30 assertions;9CLI calls0;
  exactly91 new packages/no changed or removed originals. Container stopped.
- Real Debian root checks passed30 assertions;9CLI calls0; exactly55 additions,
  no changed/removed originals. The controller exited75 on an unreaped zombie.
  Independent recovery collected/verified results and stopped the exact container.
  Controller75 and missing original worker exit remain explicit; no fabricated
  ordinary stage success. Both independent reports were read/accepted by root.
- Ubuntu24.04 root passed30 assertions,9CLI calls and exact46 package additions,
  with no changed/removed original packages. Root inspected native-install0 and
  stop0 receipts, exactCID exited/PID0. Sessions30864/9834 are terminal. Root read
  and accepted independent PASS in `docs/reports/2026-10-31-git-ubuntu2404-root-validation.md`,
  SHA `2657866d26dbd060b23209e91acfdc1623ba91c2a6f6b7c87741e458ee4810b9`.
- **Current work:** terminal-v2 host correction passed27 synthetic checks and
  independent review; root accepted all91 manifest hashes, unchanged original82
  and bundle, then created its distinct gate. Manifest SHA
  `dd30ca3ca1841d3d4fbf07ccadc107a2bffb86b66e5c5adf51470c6494770d52`.
  Report: `docs/reports/2026-10-31-git-terminality-harness-review.md`, SHA22137990….
- Ubuntu26.04 root passed30 assertions and9CLI calls0; exactly53 additions,
  no changed/removed originals. Root inspected native-install0/stop0 and exactCID
  `6f0566650b76bd5906c075adbae74e4e35efe03591a0f92fce65e4444a24af53`
  exited/PID0. Sessions84484/42906 are terminal. The real terminal receipt showed
  sleep1 plus exited orphan2157/PPID1/Z; terminal-v2 completed normally. Root read
  and accepted independent PASS in `docs/reports/2026-10-31-git-ubuntu2604-root-validation.md`,
  SHA `50e8ef9ba9a372687a086267905c0874e81f02377bf2902adb6eed12dcf8f29a`.
- All root-install product checks now have passing evidence across Fedora44,
  Debian13, Ubuntu24.04 and Ubuntu26.04 (30 assertions and9CLI successes each).
  Debian retains controller75 and separately reviewed recovery; never label all
  four original controllers successful. All previous role containers stopped;
  no active runtime session/controller lock at that checkpoint. No module tuple
  is qualified yet.
- Fedora44 sudo role completed with genuine fixtureUID/GID1000/1000. Before
  authorization, install correctly returned4 without package/owned-file changes.
  The exact container-only Git sudo grant was verified; native install passed
  29 assertions/nineCLI0 with91 exact additions. Independent native review PASS.
- Remaining Fedora sudo matrix completed: lifecycle28/configuration154/states346/
  file-faults241 assertions (769 total), all controller exits0. Root independently
  checked full before/after package AND history bytes unchanged for each stage.
  ExactCID `e9057253d153b68afc5ad6a0d26f95b271171fe97b3ea3e01a447d1cb198945c`
  is stopped/PID0; sessions50736/34078/57644/5551/90154 terminal. Root read and
  accepted independent PASS in `docs/reports/2026-10-31-git-fedora-sudo-validation.md`,
  SHA `f341173861f4533bfb9aca572371459d3c9a7817db2055e63c0297046489d1d0`.
  Its five main workers total798 assertions/265 recorded CLI+hook/direct-query
  invocations; prior denial9 is separate. Package-failure role remains pending.
- Debian13 sudo create35006 passed; create-user failed1 before account creation:
  `/usr/sbin/useradd` exists but the root fixture's restricted PATH omits it.
  Saved probe confirms command lookup1, getent2 and no fixture home. No subsequent
  stage or package operation ran. Failed original role and logs stay unchanged.
  Root checked stop90477 terminal0 for exactCID
  `68ed69571b4f6580a39c7090a5ab9165a265f41ad1a3135982fa818647ed74de`, now stopped/PID0.
- **Current/next action:** operator prepares an additive versioned fixture bundle/
  controller using explicit trusted `/usr/sbin/useradd` for root-only account
  preparation and `/usr/sbin/visudo` for its later policy validation. Root review
  identified the second same-class PATH defect before execution. Operator verified
  both regular executable paths in all four exact pinned userspaces via archive
  headers from previously recorded stopped bootstrap-sudo containers (no start,
  pull, extraction or execution); evidence `useradd-v3-path-evidence/summary.json`.
  Original82/91, bundle and failed role stay unchanged. New role/name
  suffix and bound identity prevent overwriting/reusing the failed attempt.
  Frozen v3 is ready:148-file manifest SHA
  `9ad021e49e984fb7521d7ac7ecc70d545c7dc7916129f45cf473b0534bab5cd5`,
  bundle SHA `74834a3a871305d3bdf31755aabf17d404e8d7e7877403dba5834e6c1206f2f5`.
  Root read exact three-line helper delta/controller changes and verified148
  hashes, unchanged original91 and only prepare-inside/bundlemanifest differences
  in the new bundle. Useradd private RED3/2→GREEN5/0; visudoRED1/3→GREEN4/0.
  Final independent review PASS accepted by root, report
  `docs/reports/2026-10-31-git-fixture-admin-path-review.md`, SHA
  `cec1ed46fecf1dc18cf4041e7226c3bdf975527f5c0624a8703da1efb31dc5cc`.
  Root verified the distinct `execution-gates-useradd-v3.json` exists and binds
  that report/manifest with unchanged full-suite and implementation-review gates.
  Sole operator `git_debian_v3_operator` is cleared to recheck runtime and
  resources, then execute fresh Debian sudo-useradd-v3 create, create-user,
  missing-sudo, refresh and resolve-sudo sequentially. It owns live handles and
  must report them promptly. No package transaction cleared until its fresh
  role-specific resolver bound is reviewed. Previous roles remain historical.
  Previous resumed operator/reviewer were interrupted after returning no status
  or new role evidence; fresh agents received a concise saved checkpoint.
  `git_debian_v3_review` owns independent file-only review. At root's last read
  no new role or controller lock existed; the operator must inspect actual
  process/container state before execution, not infer terminality from that.
  Fresh operator preflight verified all12 known containers exited/PID0, rootless
  runtime,148 hashes,9.06GB available memory and122.20GB free storage. Saved
  `debian-v3-operator-preflight.json`. Create62586 and missing-sudo33942 terminated0;
  create-user also0, actualUID/GID1000/1000 only atlasqual group. Root inspected
  all9 missing-sudo assertions and expected CLI4, and independently compared
  unchanged authoritative package/history bytes for both preparation stages.
  NewCID `b191729d2e8893377ca1a9a36366b1e72a8e35b11bca15c7017f86370ca9f731`.
  Refresh42127 and resolve-sudo15587 terminated0. All78 baseline packages
  unchanged; the APT resolver alone rewrote its eipp.log.xz history, explicitly
  permitted and recorded, not a native package change. No controller lock/live
  workload at this checkpoint; exact container retained idle.
  Root and independent reviewer accepted install-sudo bound SHA
  `9bdee9cf26bfae49f31faf56902fadf88cdea6ce79188f5d0884b9d21de72698`:
  libapparmor1 amd64 4.1.0-1 and sudo amd64 1.9.16p2-3+deb13u2 only,
  2,130,144 archive/6,983,680 installed bytes; no upgrades/removals. All15
  resolver file hashes/fingerprint/metadata matched; disk floor1,082,855,648 and
  memory floor2,147,483,648 bytes passed fresh capacity checks. Operator cleared
  for install-sudo, denied-sudo, exact narrow authorization and resolve-git,
  then prepare a fresh Git bound for root/independent review before installation.
  Install-sudo6642 terminated0 with exactly those two additions. Denied-sudo68761
  terminated0/ninePASS/CLI4: actual refusal was no terminal/password available,
  not authenticated policy denial. Authorize also0; root inspected exact
  `atlasqual ALL=(root) NOPASSWD: /usr/bin/apt-get install -y git` and visudo OK.
  Authoritative package/history bytes unchanged through denial/authorization.
  Resolve-git86100 terminated0. Root/independent reviewer parsed all55 exact
  metadata/resolver additions, identical to the accepted Debian root set;
  Git1:2.47.3-0+deb13u1,29,061,260 archive/134,767,616 installed bytes,no upgrades
  or removals. Baseline80 rows unchanged; all15 resolverfile hashes/fingerprint
  passed. Native bound SHA
  `2050cb2ce5ae58940a87905bac6f51fddbe73e8f1c0d94417970a9d6b48fe7cf`
  accepted and native-install cleared for same exact role. Terminal receipt had
  only sleep1 plus exited orphan937/PPID1/Z, correctly accepted by reviewed
  state-aware guard. Root package history changed only resolver eipp.log.xz.
  Native-install48957 terminated0:29 assertions/nineCLI calls0, actualUID/GID1000,
  exactly55 additions/no changed or removed originals. Root read log/comparison/
  terminal receipt (sleep1 plus exited orphans937/2557 PPID1/Z). Git owner git,
  native version2.47.3/package1:2.47.3-0+deb13u1. Operator cleared sequential
  lifecycle/configuration/states/file-faults, then checked stop only if allpass.
  Any failure halts following stages; complete root package/history equality is
  required for each post-install stage. Independent result review remains open.
  Independent native result review PASS accepted: recomputed80→135 inventory,
  verified allnine calls/repeat files/mode600/ownership/inodes/sourcechecks.
  Lifecycle82261 terminated0/28PASS with complete package AND history equality.
  Configuration44850 terminated0/154PASS; root independently compared complete
  package AND history equality for both completed post-install workers.
  States77699 terminated0/298PASS; Debian exercises foreign-empty-legacy refusal
  in place of Fedora's five legacy migrations. Independent interim review
  reconciled lifecycle12/configuration45/states118 invocation exits and58 stored
  equality pairs, UID1000/sourcechecks and unchanged root package/history.
  File-faults89895 terminated0/241PASS; root independently compared complete
  package/history equality for states and file-faults too. Stop16595 terminated0;
  root checked exactCID exited/Runningfalse/PID0. No live runtime/controller at
  this checkpoint. Five mainworkers total750 assertions/251 recorded invocations;
  18 prior refusal assertions/twoCLI4 separate. Independent final role report
  pending before closing this scoped result. No Git tuple qualified yet.
- Retry Debian sudo in the fresh role, then complete its actual
  missing-sudo/denied-sudo/native/configuration/state/failure matrix. Ubuntu
  nonroot and all package-failure roles still remain; no module tuple qualified.
- Reports: `docs/reports/2026-10-31-git-fedora-root-validation.md` (SHA95dd60af…)
  and `docs/reports/2026-10-31-git-debian-root-validation.md` (SHAb74d4725…).
  Full hashes, handles and recovery detail are preserved below.

## 2026-10-31 Fedora sudo execution history

- **Current/next action:** sole operator completed Fedora44 sudo prerequisites
  (create, create-user, refresh, resolve-sudo) and bound preparation. It owns
  new handles and reports actual nonzero fixture UID. Fedora sudo create30837
  and create-user80925 terminated0; actual fixtureUID/GID1000/1000 with only
  atlasqual group. Refresh6316/resolve-sudo62847 terminated0, exactCID
  `e9057253d153b68afc5ad6a0d26f95b271171fe97b3ea3e01a447d1cb198945c`.
  Preflight91 hashes/all8 priorroles stopped/resource floors passed.
  Root/independent review passed empty-additions install-sudo bound
  `417bdbfea445eaa39314fd066f96c8a37036ef89cca4fc5cbc0628f1bb551eeb`:
  actualRPMsudo0:1.9.17-10.p2.fc44 alreadyinstalled,147package rows unchanged.
  Install-sudo90995, denied-sudo58658, authorize73995 and resolve-git95740
  terminated0. Denial9PASS/CLI4 left native/userstate unchanged. Root inspected
  the exact grant `atlasqual ALL=(root) NOPASSWD: /usr/bin/dnf install -y git`.
  Git bound ready SHA `6aca6b5bc20cc9dda2c9c08f8356991c2dd75485279248285755f397ba4cf5e6`:
  91 exact additions,37MiB archive/142MiB installed rounded estimates,no upgrades/
  removals,147 unchanged baseline. Root matched freshrows/resolverhashes and
  same exact versions as reviewed Fedora root. Independent boundary/bound PASS
  also verified root package/history receipts and actualUID1000 permission denial.
  Fedora sudo native-install **32770 terminated0**:29PASS/nineCLI0,91 exact
  additions/no changed or removed packages. WorkerUID/GID1000; recorded process
  snapshot shows Atlas as atlasqual and only sudo/dnf elevated. Repeat user-file
  and package preservation passed; user history is explicitly nonauthoritative.
  Root inspected log/comparison/terminalsleep-only and accepted independent
  native-stage PASS. Container retained for the remaining same-role matrix.
  Root reread all frozen case/shim files and cleared sequential lifecycle,
  configuration, states and file-faults under terminal-v2, then checked stop ONLY
  if all four pass. Lifecycle50736/configuration34078/states57644 terminated0;
  file-faults **5551 is active** (hostPID117308), operator owns polling. Root counted
  lifecycle28/configuration154 passing assertions; all completed stages preserved
  authoritative package/history receipts. Unexpected failure stops
  further stages with evidence preserved; no code edits or reruns authorized.
  Nonroot lifecycle/configuration/states/file-faults and package-failure roles
  remain for each target before Git tuple promotion. User's complete milestone,
  subsequent modules/newcomer journey/final security gates remain unchanged.

## 2026-10-31 root-install execution history

**2026-10-31 resume:** previous turn made progress: Fedora root create, metadata
refresh and resolve-git each have exit0. Old session43355 is now unavailable and
its persisted terminal receipt supersedes the stale active note below. Native
installation had not started at that checkpoint. Root inspected exact owned CID
`96fdfd8b8d68659f168ee50c1b2ae83425f836d6bc7aa4511b2537ce3e0a457e`:
exited/PID0, exit137, OOMKilled=false, finished2026-10-30T23:16:44+05:30.
The reason for that earlier stop is not established; no stop.exit receipt existed
at the resume checkpoint.
The independent `git_resume_review` passed the exact source/bound and minimal
resumption. Root restarted only this recorded sleep keepalive; runtime identity,
isolation and idle-process checks passed. Native-install completed **exit0** in
root-owned session **30888 (terminal)** using unchanged r3 controller and bound SHA
`3e88224a8675d6ca1fe14a6071add6a33199fbe22684f688cdaa2bf21cf40963`.
Root read30 passing assertions and exact91 additions, no removed/changed existing
packages. Native install/verify/doctor/status and repeat preservation passed.
Stop session46529 terminated0; saved inspection shows the exact container stopped.
Root read and accepted the independent Ponytail PASS in
`docs/reports/2026-10-31-git-fedora-root-validation.md`, SHA
`95dd60afca3ab773b6f5d55aa8c39bde6ef0b4c77609acfdd4cf4d640b1b5307`.
It independently checks nine CLI calls,30 assertions, actual DNF proposal and
147→238 package count, repeat preservation and cleanup. Sole next operator
`git_qualification_operator` is cleared for Debian13 root create, production-gate,
fresh-cache, refresh and resolve-git, then bound preparation only. No Debian
installation is cleared yet; operator owns and reports all its live handles.
Debian root create session73829 and production-gate session3169 terminated0.
Fresh-cache session87198 terminated0 (expected empty-index failure passed).
Metadata refresh session24822 and resolve-git session13122 terminated0.
All five Debian prerequisite stages passed; exact CID
`031c1e3690d0c50b63dfedffed3e6fa041dcd12ace0069ee446f956ddd37df1c`. Its preflight
verified82 frozen hashes, Fedora stopped/PID0 and current11,140,243,456B
MemAvailable plus124,789,448,704B free storage/evidence.
Debian native-install bound is ready: SHA
`e0b14028314c767a60caa3e321550fe28dc3b5cd5d9faafd5f4e95f382922bc3`,
55 exact additions,29,061,260B archive/131,609KiB installed estimates, no upgrades
or removals. Root matched all55 rows and bound resolver hashes. Independent
metadata review passed, including all selected archive records/size sums. Root
cleared the sole operator for native-install with this exact bound, then stop
after confirmed terminality. Native controller session **65306 terminated75**:
worker log contains30PASS/MODULE_STAGE_COMPLETE, but guard refused process1795
`[dpkg-preconfigu]`. Fresh operator inspection proves PPID1/stateZ (zombie),
with only PID1 sleep otherwise. This is a controller-cleanup failure, not yet a
completed qualification verdict. No native-install.exit exists; root post-package
comparison/result copy were not reached. `.controller-active` and unresolved
handle remain; no installation rerun/stop is authorized yet. Operator is preparing
an exact-CID zombie-aware evidence/cleanup recovery script, with independent
`git_resume_review` review before execution. Preserve original75 and separate
recovered receipts; never invent a normal stage0. Independent recovery-script PASS and root review bind SHA
`3db77dad207c34ea86da5eea50785f62284b6193f8ca953922300b1e1d7f5a23`.
Root collection session33110 terminated0; root independently verified55 exact
additions/no changed/removed and nine numbered CLI exits0. Stop session55012
terminated0; root checked exactCID exited/PID0 and released global lock. The reviewed script preserves original75/missingworkerexit, proves exact
PID1795 Z through top/proc, gathers and compares full finalpackages, then has a
separate stop mode with fresh exact-CID checks and archived stale-lock release.
No test process/container remains live. Original role unresolved receipt remains
as historical failure evidence; no ordinary native-install.exit was fabricated.
Root read and accepted independent recovered-evidence PASS in
`docs/reports/2026-10-31-git-debian-root-validation.md`, SHA
`b74d47251c959307a13bf4fd648a6373e987fd3463f3b0d9037f9353739e264c`.
It explicitly separates30 product assertions/nineCLI0, controller75, unpersisted
workerexit, recovered55 exactadditions/78→133installed and collect0/stop0.
Next: operator prepares an additive host-only terminality-guard correction for
future roles (PID/PPID/state-aware zombie handling with synthetic parser checks),
without altering frozen r3 files/insidebundle/old evidence. Root must review that
small delta and new manifest/gate before any next role; no new workload cleared. Investigation receipts are under the
Debian role's `terminality-investigation-20261031/`.
The controller checks
source, metadata/package fingerprint and current resources before installation,
then compares exact actual additions. The15-hour-old resolver is recorded local
state, not a freshly refreshed claim; native re-resolution drift remains detectable
after the transaction. Root saved before/after restart inspections and receipts
under the role's `resume-20261031/` directory. No production or harness edits.

## Earlier checkpoints and evidence (historical)

User crash-notification follow-up (2026-10-30 17:41 UTC): user identified
`/usr/bin/head`. Root repeated bounded, read-only crash-metadata queries. The
available journal lists the earlier `head` SIGXFSZ at **20:00:18 +05:30** (PID
139308), matching the documented SSH exhaustion fixture incident. Query since
16:35:30 UTC returned `No coredumps found`; both queries retain the bus-access
warning, so this is not complete desktop-monitoring evidence. No core contents
were read, notifications disabled, or services restarted. Receipts:
`test-crash-isolation-20261030/head-notification-followup.{log,exit,checked}` and
`inventory-closeout-coredumps.{log,exit,checked}` under ignored local state.
At that checkpoint, no package-installation stage had started and all inventory
containers were stopped.


Prepare the verified cross-distro milestone for user review before GitHub
publication. Atlas exists to make switching from Windows to Linux easier.
The full module/newcomer/recovery/final-security scope remains in plan.md.
No commit or push; no exact module/platform tuple qualified yet.

**Bootstrap promotion and incident isolation closeout are complete.** Root read
both independent PASS verdicts in
`docs/reports/2026-10-30-bootstrap-final-review.md` and
`docs/reports/2026-10-30-test-crash-isolation-review.md`.
Bootstrap hash `ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`
enables Fedora44, Debian13, Ubuntu24.04/26.04 x86_64 mutable bootstrap only.
Its prior actual662-check qualification was independently reviewed; old raw/tmp
artifacts are unavailable and were not rerun in this restored environment.
Post-promotion focused385/0; final isolated full suite **1,942/0, exit0**.
No live test process remains (session83663 terminal). Published main still
serves the older artifact until later user-reviewed publication.

**Current module: core/git.** Approved design and independent re-review PASS:
`docs/reports/2026-10-30-git-portability-brief.md` and
`docs/reports/2026-10-30-git-portability-design-review.md`.
Four initial findings were resolved: interrupted update/removal, legacy ownership
versus health, and identity set-if-unset locking. Root read the resolved design.
Agent `/root/git_portability_implementation` is cleared for test-first module-local
implementation using the reviewed isolated test route. It owns core/git code,
README, tests and implementation report; root owns plan/progress and final review.
No module tuples until actual per-target qualification. No engine changes.
Initial isolated Git RED is recorded and root-inspected: **54 passed/7 failed**,
`.local/state/atlas/test-crash-isolation-20261030/git-red.log`. It exercises new
ready state, empty/absent config locks, markerless refusal, explicitly empty
identity, pending publication recovery and native install selection. Existing
hooks now use conditional invocation and authorized legacy migration fixtures
have genuine empty markers. This is the first slice, not the full required
matrix. The module-local state helper and staged transaction implementation are now in
`modules/core/git/state.sh` and `module.sh`, with expanded tests saved. **Implementation review PASS; root accepted the next validation gate.**
Final focused r19 passed **143/0, exit0**; no test process remains. Root read the
independent Ponytail report `docs/reports/2026-10-30-git-portability-implementation-review.md`,
the final author report and candidate source/README/test hashes. All concrete
ownership/parser/include/XDG/lock findings were resolved. The suspected conditional
include-origin defect was retracted: r15–r18 used an inactive fixture condition;
r19 proves the supported active condition preserves identity. Do not count those
failed fixture runs as production regressions or retain the speculative restriction.

Frozen module SHA: `745d651f4e7886515f77b7d6fbd4640e8eab85a043f976f124ded24cd4c92b60`;
state helper: `0c4856b2e8c53417ac4f99995a5ec9247786ba495876403fb2e98714eead1ee1`;
tests: `e5a22c5294110ff3d57e91346dcb9709c3fb872602ed3fd0a8f5dfea86a782f6`.
Full hash/evidence tables and honest intermediate run results are in the reports.

Root inspected the r19 wrapper/worker and all321 snapshot fingerprints. All live
production/test/README bytes match. Five new Git reports are absent from that older
snapshot, so author is preparing a fresh `full-git-r1` snapshot with all approved
current regular source files for synthetic-index static checks. Exclude .local,
.git and the user's preexisting .superpowers files; no keys/ignored files. Its
namespace/filesystem/session boundary and unchanged tests/run.sh stay the same.
Root verified all326 snapshot fingerprints and the unchanged reviewed worker,
then the no-workload enclosure probe passed. The isolated full suite completed
**2,029 passed/1 failed, exit1**; root session73378 is TERMINAL. Evidence paths
under the incident directory: `full-git-r1.{log,exit,started}`, source/manifest and
wrapper files named `full-git-…-r1`. Manifest SHA
`14f4850274e213c34cfec12ed4e64679ef1e756160ce045ea8bea3e459e2a1f9`;
wrapper `619de258f4b7358f6d2824f779ceaa2bd7dc000609fe7f20f3e2eee20c32fe27`;
worker `59377283524897afce69375c68888e200643c83f35e0b35a68a6ee50f894d60d`.

The sole r1 failure was `tests/test_module_github_cli.sh`: its runner update
fixture never provisioned core/git. The original author corrected only that
fixture: checked dependency setup, deterministic native query mocks/unexpected
install guard and private XDG/Git configuration. Product Git remains unchanged.
Focused isolated RED211/1 → GREEN**212/0, exit0**; independent narrow review PASS
is appended to the Git implementation review. Root read the actual diff/report
and accepted it. Test SHA
`fb76bb878124420e2fdc77bcf4796535fabf0e1a5fca04c00b8c4ce199ede1c0`.

**Full-git-r2 PASSED: 2,030 checks, 0 failures, exit0.** Root-owned session
**63033 is TERMINAL**. Root verified all327
fingerprints, exact live production/test match and wrapper-only path changes.
Same reviewed worker and isolation checks. Evidence: `full-git-r2.{log,exit,started}`,
`full-git-source-r2/`, `full-git-snapshot-r2.sha256`, `full-git-bwrap-r2.sh`;
worker remains `full-git-bwrap-worker-r1.sh`. Manifest SHA
`ea341f1ec0e6377b3c15aa04a7009e1f57e5456e02009fb271ce4248413ca736`;
wrapper `8bf3865327d78657ebcf47911c85d3d5128dfeb20518f6c2df8b0b70ee966895`.
Final log SHA `ada42e67742dabd7292ac57d2ed6a6c0d86f13035f74dc22d8ed9c92ddd66424`.
Root inspected terminal output/receipt and `git diff --check` passed. The independent reviewer independently counted assertions, verified all327
snapshot hashes and added a final closeout PASS; root read and accepted it. No live
test process remains; previous failed-run logs/receipts remain intact.

Root queried crash metadata since full-suite start `2026-10-30 16:35:30 UTC`:
`No coredumps found`, alongside `Failed to acquire bus: Operation not permitted`.
Saved `full-git-r1.coredumps` and `.coredumps.exit`. This is available journal
metadata, not independent desktop monitoring; no core contents were read and no
host reporting/service setting was changed. Root repeated the same bounded metadata query after full-r2: again no records
with the same bus warning, saved in `full-git-r2.coredumps/.coredumps.exit`.
The new **2,030/0** result supersedes **1,942/0** as the passing code baseline;
it is isolated regression evidence, not real distro qualification.

The completed real qualification plan is
`docs/reports/2026-10-30-git-real-qualification-plan.md`: 16 sequential disposable
roles, pinned official images, actual root/sudo installs, user-file/recovery
matrix and separate real versus injected fault evidence. Root read the plan and
accepted the Fedora git-core-only fixture preparation design. The same-module planner is now preparing
the concrete harness against frozen source; no qualification workload has run. Execution requires current-candidate
isolated full-suite PASS and review of the concrete harness; no host session or
configuration mounts, and no package transaction deadline.


The original 48-file qualification harness passed independent review and root
acceptance at manifest SHA
`59ab56f352dea4cf79a38da93952ebcf76a1e0e4fd8bfcd91f09c24942e4a336`.
Root read the final review and critical controller/guard/workers, verified its
hashes and created `execution-gates.json`. Actual local preflight confirmed all4
pinned image IDs/amd64/Linux, rootless Podman, 7.9GiB MemAvailable and116.7GiB free
storage/evidence space (`preflight-runtime.json`). No package stage was cleared.

**First create attempt failed on a harness format bug, before source copy or
qualification workers.** `run-host.sh` used bare `read` under `set -e` on Podman's
64-byte CID file with no newline. The keepalive was created, then the controller
exited1 before inspection/create.exit. Cleanup exposed a second parser issue:
Podman's process table adds trailing whitespace; the original strict command
string comparison refused it. These are harness defects, not product Git bugs.

Root independently inspected exact CID
`79559e2f1e96c3f5b10542f58c1578c264bad6f8dabb0794a40071223f2af483`
(name `atlas-git-20261030-fedora44-inventory`), confirmed its sole PID1 command
`/bin/sleep infinity`, then stopped only it. Standard Podman stop needed its10s
SIGTERM→SIGKILL fallback for idle PID1; no worker/package process existed or was
killed. Root tool session25107 is terminal0. `root-stop.exit=0` and
`root-stopped.inspect.json` show Running=false; the independent reviewer rechecked
that cleanup and all48 original frozen hashes. No live workload remains.

Preserved evidence is in original ignored
`.local/state/atlas/git-qualification-20261030/roles/fedora44-inventory/`:
raw cid/create stdout/stderr, `root-create-attempt.exit`=1, actual process and
inspection receipts before/after cleanup, and root-stop receipts. Do not overwrite
or silently retry this role. No metadata inventory or package operation ran.

**r2 retry created successfully; its inventory failed on a missing fixture tool.**
The r2 CID/process-format repair passed31 synthetic checks and independent review;
root accepted all62 frozen artifacts and its gate. Base
`.local/state/atlas/git-qualification-20261030-r2/`, manifest SHA
`98de00c5b52275471b72c9e31279926daf2e3633593ab8f107ddaed4dfbfdd07`.
Its updated independent review SHA at clearance was
`5693db79ec8912751724e3c5782671e135e2c0207bb7fb081d9fc7c7038dc0eb`.
Fresh resource checks passed before create (`preflight-resources.json`).

Fedora r2 create passed0, with runtime mount/source/identity checks. Container
`03889e755a0f7b62791dc0698d53de9b7e421a3ef314806d18fc06e9f4be82b7`
(`atlas-git-20261030-r2-fedora44-inventory`) completed its inventory worker with
**exit1**, root session69143 TERMINAL. Native Git absence passed; repository
metadata and dry-run resolutions were produced, then the harness's package-set
comparison failed because the minimal Fedora image has no `cmp`. This is a
harness dependency assumption, not a product bug or passing qualification run.
The controller independently retained identical root before/after package
receipts (147 rows); the reviewer confirmed that no installed package changed.

Root ran the reviewed r2 stop stage after terminal-process checks; stop.exit0 and
stopped.inspect.json confirm that exact keepalive is stopped. Root session26346
is TERMINAL0. The reviewer independently checked create0/inventory1/stop0 and
both container identities. **No live test, worker or container workload remains.**
Both previous evidence directories remain intact; do not overwrite their failed
stages or reinterpret them as qualification PASS.

**r3 comparison repair passed independent review and root acceptance.** All32
harness comparisons use a pure checked stdin-SHA256 helper, with no production
command shadowing or extra packages. Twelve private synthetic checks passed.
Root read the helper/regressions/final review and verified all82 frozen artifacts.
Base `.local/state/atlas/git-qualification-20261030-r3/`; harness SHA
`1e0ff8aa278007bc86fe450a958234d36f4a4e379f3b102be2f1cd94b084cf25`;
bundle SHA `6b4d7e28fe2948ca785a68101e542563eab2448618ad5c71d1052294c5212cb9`;
review SHA at clearance
`b48e3d9bcfa6af0f777b5e9d9026490d1b690c230a75a98a11f186d732c9026d`.
Root created its new execution gate and rechecked current memory/storage.

**Fedora r3 inventory PASSED and is stopped.** Create0, inventory0, stop0;
root sessions3475/66867/93603 are all TERMINAL. Exact container
`fe03edacd22dff7b2e0dfc0851e76ff519b086784cb5b10bc5425e7fe4cf3c7a`,
name `atlas-git-20261030-r3-fedora44-inventory`, has its final stopped receipt.
Root verified all147 installed-package rows unchanged. Resolver estimates:
Git91 packages/37MiB archives/142MiB installed; Git+sudo same (sudo already present);
git-core-only17 packages/22MiB archives/86MiB installed. These are proposals, not
installed packages or reusable transaction authorization. Metadata/absence checks
passed; this does not qualify the Git module.

**Remaining inventory operator: `/root/git_portability_plan`.** Root cleared only
three sequential inventory targets (debian13, ubuntu2404, ubuntu2604), each
create→inventory→inspect unchanged packages→stop, under the exact frozen r3
controller/gate. Operator owns all new tool handles and sends them immediately;
root must not duplicate those workloads. Check≥2GiB available memory and≥2GiB
storage/evidence free space before each inventory. No root/sudo/failure role or
package installation is cleared. On unexpected failure preserve it and stop
further matrix stages; stop only known-terminal keepalives. Operator will write
`docs/reports/2026-10-30-git-inventory-validation.md` with actual evidence/limits.
Operator checkpoint: Debian completed create0/inventory0/stop0. Sessions71691 and
85653 are TERMINAL; CID`bd87f3ff510809c3b412b8b518c9094336a79ca2f472424e263c10fa6ead4ba7`
is stopped. Operator confirmed78 unchanged installed packages; Git proposal55
packages/29,061,260 archive bytes/131,609KiB installed, sudo2/2,130,144B/6,820KiB;
combined57/31,191,404B/138,429KiB, no upgrades/removals. These remain estimates.

Ubuntu24.04 completed create0/inventory0/stop0. Sessions74968/16183 are terminal;
CID`e218e1091881ce7b994109af2b7f9c381f9f9e1ccc7c5567b7d076c3d7494400` is stopped.
Operator confirmed92 unchanged packages; Git46 additions/18,892,596 archive bytes/
90,522KiB installed; sudo2/1,000,460B/3,592KiB; combined48/19,893,056B/94,114KiB,
with no upgrades/removals proposed.

**All four r3 inventories now passed and are stopped.** Ubuntu26.04 completed
create0/inventory0/stop0; sessions48163/24396 are TERMINAL and exact CID
`0d9ef00c660e31576237f3ccb3437d8127fd1c4136518048de900d551d661afd` is stopped.
Operator confirmed87 unchanged packages; Git53 additions/22,595,876 archive bytes/
104,078KiB installed; sudo21/11,093,596B/37,622KiB; combined69/32,170,388B/138,305KiB.
No target proposed upgrades/removals. These are resolver estimates, not installations.
No live tool session, metadata/package worker or inventory container remains.

Operator completed the four-target report; root read it and verified its SHA
`4a45e04ed11151cf642fc2a2282dfcc7e35ffd3a55145f39bb0244042eae94d4`.
Report: `docs/reports/2026-10-30-git-inventory-validation.md`. The 231-file evidence
manifest SHA is `dad244f85b73b342f90f0f90e8c431fa0ea14fa5e1d69b91ce78e55d0f9a420a`.
Independent reviewer confirmed all231 fingerprints, four target source/pin/
package/cleanup receipts and resolver sizes. Root read and accepted its final PASS in
`docs/reports/2026-10-30-git-inventory-review.md` (SHA
`336d5b3d6c27927cbf6e504adc5401efc494ea84f442132573d2dae80fe0b9f6`).
No root/sudo/failure role or installation transaction is cleared.

Both older failed attempts and receipts remain preserved/stopped and are checked
by the r3 controller before creating new roles. Product Git and accepted
full-git-r2 **2,030/0** remain unchanged; no tuple is enabled.

Previous goal turn: progress — crash attribution was verified and the four-target
inventory independent PASS was accepted. Current action: sole operator
`/root/git_portability_plan` is cleared for Fedora root create, refresh and
resolve-git, then preparation of exact additions/resource bounds. No transaction
is cleared until root reads its fresh resolver and bound. Operator owns new live
handles; Fedora root create session86469 terminated0. Metadata refresh session57407 terminated0. Role-local
resolve-git session **43355 is active**, host PID1441837, exact CID
`96fdfd8b8d68659f168ee50c1b2ae83425f836d6bc7aa4511b2537ce3e0a457e`. Frozen
82 harness and22 source hashes passed; preflight8,791,625,728B MemAvailable and
124,986,257,408B storage/evidence free. Do not duplicate its workloads. Frozen r3 harness
and accepted source remain unchanged. No new workload ran during the earlier
notification follow-up itself.
Full-suite product validation is complete; metadata-only inventories are complete. No tuple promotion,
commit or push. Do not redefine bootstrap or this module as the complete milestone.

## Test safety incident and reusable isolation boundary

The earlier host suite passed1,938/0 but caused desktop crashes: native overflow
fixtures produced two cat SIGXFSZ events; SSH resource exhaustion caused head
SIGXFSZ; real KConfig tests inherited the user's configuration and caused two
kdialog SIGABRT events. User reported the problem; root accepted responsibility.
The stop request reached the completed suite, so do not claim it was interrupted.
No core contents were read/deleted and no host notifications/services were disabled.

The scoped repair was independently reviewed: native capture ignores XFSZ only
in its child and rejects streams reaching either byte ceiling; SSH fault fixture
requires ordinary failure1; real KConfig uses private HOME/XDG/session and a
recording-substitute gate. Current native helper baseline before Git work:
`ac01eab7a6c8b2b81c11e1d12ebbeade9420441e34cf4cee99e32073e7fe0c18`.
Safe preserved-before RED0/4 → GREEN4/0; then separately reviewed actual guarded
native overflow/SSH cleanup/substituted KConfig4/0; then real KConfig round-trip
passed inside verified filesystem/PID/network isolation.

The isolated full r1 run completed1,918/24 without new crashes. Its failures
revealed three fixture assumptions:22 Starship cases used the operator's binary,
one SSH symlink case depended on /etc/hostname, and one staging case assumed
/tmp was disk-backed. Three test-only repairs preserve behavior assertions:
command stub, private sentinel with before-byte comparison, exact filesystem-type
mock with a query sentinel. Corrected r3 focused **188/0**, then full **1,942/0**.
One prior full-r3 permission review timed out before process creation; the
explicitly allowed single retry ran successfully. Never restart a live process
merely because observation expires.

All production/test bytes matched frozen r3 at closeout; later report/tracker
edits were separate. Source snapshot320 files, no actual Git history/hooks/remotes,
no .superpowers/ignored artifacts; synthetic index includes prospective new code.
Read-only /usr and source; private writable /work/repo, /home, /tmp, /run, /dev/shm;
no host home, desktop bus or network. Outer tool sandbox blocks namespace setup,
so execution used narrowly approved escalation to this inner confinement.
A no-workload probe proved isolation first; there is no unsandboxed fallback.

Reusable scripts/evidence under ignored
`.local/state/atlas/test-crash-isolation-20261030/`:
`full-suite-bwrap-r3.sh`, `full-suite-bwrap-worker-r3.sh`,
`full-suite-snapshot-r3.{sha256,json}`, `full-suite-source-r3/`,
`focused-r3.{log,exit,started}`, `full-suite-r3.{log,exit,started}`.
Wrapper SHA `3ae7d0f5f9e1eea1e8b867e46cccd48d404b0145505d852b62cf16bb4204baf7`;
worker `59377283524897afce69375c68888e200643c83f35e0b35a68a6ee50f894d60d`;
manifest `7ee536551115316a5ee7771c5535208a26f5c34d91901b5ded3f38d6f4e9f71e`.
Keep original failed evidence; future module tests use versioned fresh snapshots
inside this boundary. Existing ordinary-SSH disk-warning test conditionally skips
on tmpfs; substituted filesystem type does not prove physical-disk behavior.

Root queried crash metadata after controlled/KConfig/full runs: no new coredumps
since20:16 (same journal bus-access warning as earlier queries). This is scoped
observed evidence, not a guarantee about every unrelated host service. AGENTS.md
now records durable validation-safety rules, linked from CONTRIBUTING.md.
Incident details: `docs/reports/2026-10-30-test-crash-isolation.md`.

## Restart recovery — 2026-10-30

Current filesystem inspection confirms the recorded production bootstrap and
`internal/os.sh` SHA-256 values still match. However, all prior
`/tmp/atlas-bootstrap*` scratch directories are absent. The historical raw logs,
receipts and staged docs cannot be re-read in this environment. The completed
qualification report and final independent review survive in the repository;
they record the earlier actual execution and independent receipt inspection.
Do not describe those historical checks as newly rerun.

An independent in-memory reconstruction of the single four-tuple case line
produces the exact qualified candidate hash `ed28f135…`. Reconstruct promotion
drafts under ignored `.local/state/atlas/bootstrap-promotion-20261030/`, review
the new documentation/test patch, then apply only after root clearance. Retain
new validation logs there and summarize observed results in tracked reports.
The reconstruction and patch-review agents completed their recorded work but
are no longer live. Current closeout agent/validation handle are above. No live
package operation.

## Bootstrap: historical pre-promotion evidence

Historical bootstrap SHA-256 (before promotion, empty qualification table):
`6af027a5699f35131860de4f2f65ca2001a559b05393e2752e90cbc707f802d2`.
Candidate `/tmp/atlas-bootstrap-candidate-20261029/bootstrap.sh`:
`ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`.
Its only difference is one case enabling the four proposed exact tuples.
Do not use the preserved initial `bootstrap-v1.sh` candidate (945f7fd4).
Historical canonical detector/native-helper file `internal/os.sh` before
the crash-isolation repair (current hash is in the active checkpoint):
`0e4241160b92971d61fa7abb64c4edeadf10bcec2611eab46f5cc6c4d3fe5f6f`.

Final focused checks: **378/0**. Independent reviewer repeated them and passed
34 extra actual-main credential/control probes. Final exact-snapshot full suite:
**1,931/0**, session 87327 terminal, `/tmp/atlas-bootstrap-full-final.log`, SHA-256
`d5ada78218fe2c15e817360ab041b33bae91713bd007da54abaa421e018f7666`.
Root inspected the final log, source hashes, code/diff and independent review.
No implementation test handles remain. Syntax, whitespace and all 31 module
contracts passed. Earlier RED/intermediate evidence is preserved in the report.

The implemented repairs include strict APT refresh failure handling, no-query
rpm-ostree refusal (same accepted host set), credential-safe URI validation,
exclusive marker/launcher publication, preservation of existing files/modes,
standalone detector-copy parity and clear bootstrap-only user guidance.
Actual APT 2.8.3/3.0.3/3.2.0 returned 0 for an isolated failed plain fetch versus
100 with `apt-get --error-on=any update`; no native sources/trust were changed.

Reports:
- `docs/reports/2026-10-29-bootstrap-portability-report.md`
- `docs/reports/2026-10-29-bootstrap-ponytail-review.md`
- `docs/reports/2026-10-29-bootstrap-qualification-review.md`
- `docs/reports/2026-10-29-bootstrap-fresh-apt-metadata.md`
- `docs/reports/2026-10-29-bootstrap-apt-strict-refresh.md`
- `docs/reports/2026-10-30-bootstrap-git-resolver.md`
- `docs/reports/2026-10-30-bootstrap-real-qualification.md` (complete)

Actual qualification scratch: `/tmp/atlas-bootstrap-qualification-20261029/`.
Keep that run identity although the local date is now October 30. Root and
independent reviewer approved the frozen harness: controller hash starts
`5c60ca9793bcd79a`, inside `ad83cb737a9877343`, preparation `44381e85613790f3`;
full hashes are in `qualification-scripts.sha256`. Artifact and copied-harness
receipts are checked before execution. No production helper overrides are used.

Root cleared the entire reviewed matrix on the four pinned official images:
distinct gate/root/sudo/failure roles, fixture-user and narrow sudo-rule setup,
actual package operations, verified fault cleanup/recovery, isolated unprivileged
public HTTPS cloning and owned-container shutdown. **No further per-step approval
is needed.** At most two active network/package jobs; do not time-limit or kill
package transactions. Preserve failures before repairs, and continue unaffected
work. No host mounts, credentials, keys, host package/service changes or pushes.

Current real results and handles (evidence agent owns polling):
- All four no-network gate roles passed 9 checks each (36 total), stopped.
- All four genuine Git-absent root roles passed 62 checks each (248 total), stopped.
- Fedora sudo: denied 7/0, user lifecycle 62/0, public HTTPS 9/0; stopped.
- Debian and both Ubuntu sudo roles each passed missing sudo 7/0, denied 7/0,
  user lifecycle 62/0 and public HTTPS 9/0; all stopped.
- All three APT controlled partial-failure/recovery roles passed 12/0 each,
  with hook absence verified and recovery skipping packages; stopped.
- Fedora failure role **37403** ended with a fixture assertion failure: excluding
  only `git` still allowed native `git-core` (17 packages), so bootstrap correctly
  succeeded. The original log and installed state are preserved; its DNF config
  was restored with a matching hash. This is not passing failure-path evidence.
  Original Fedora keepalive is now stopped; all 16 original role containers
  are stopped, and their valid stages total **653 passing checks**.
- Separate fresh r2 fixture under `/tmp/atlas-bootstrap-qualification-20261029-r2/`
  uses `excludepkgs=git*`. Root and reviewer approved its narrow correction:
  controller `865e2cce…`, inside `60b4a383…`, precheck `84530b18…`, unchanged
  candidate. Native precheck returned 1 with explicit DNF5 excluded-provider
  refusal and no transaction plan. Its helper also returned 1 because it expected
  DNF4 wording; preserve this mismatch, do not count it as automated PASS.
  Root read the real diagnostic and separate Git-absence/config/RPM-DB hash
  receipts and accepted the required condition manually. No extra probe was
  needed. Actual r2 candidate failure/recovery passed **9/0**, session 88110
  terminal 0, with exact config restoration and normal 91-package recovery.
  Root inspected that log. The valid matrix totals **662 passing assertions**
  across 27 successful case logs; both failed fixture attempts remain separate.
  All 17 owned role containers are stopped and all handles terminal. Final
  cleanup copies verify all three APT hooks absent and both Fedora configs
  restored. `final-verification.json` records the results; the 136-file evidence
  manifest SHA is `30abf0bc2b4bc6e0b0940f1bb46b82fdfa6c0f6bd82b80a0ed8442e7a144932f`.
  Production remains unchanged pending final evidence review/promotion.

All four completed public clones fetched main commit
`2379b11c443e3b06155be9327814aa5d247a4831`, with canonical origin and managed
marker/launcher assertions passing. Published checkout bytes are distinct from
the unpublished candidate installer. No downloaded code was executed. Local
fixture clones cover conflicts/failures without remote credentials.

All metadata/resolver-only inventories are terminal/stopped. Initial Fedora
metadata reached its 180-second deadline (124) before any package operation;
the preserved versioned 600-second metadata-only retry succeeded. Native DBs
remained unchanged. Root reviewed the complete package sets: Fedora Git 91 new /
37 MiB archive estimate; Debian Git 55 /29,061,260 bytes; Ubuntu 24 Git 46 /
18,892,596 bytes; Ubuntu 26 Git 53 /22,595,876 bytes. Sudo/default dependencies
are separately recorded, including Ubuntu 26's normal sudo-rs/Python chain.
No upgrades/removals or trust/default changes were proposed. Completed actual package counts/downloads matched these reviewed bounds, as
recorded in the real qualification report.

Promotion is prepared, **not applied**:
`docs/reports/2026-10-30-bootstrap-promotion-checklist.md` and
`/tmp/atlas-bootstrap-promotion-20261030/promotion.patch`, staged files and
before/staged checksum manifests. Root reviewed the docs, linked quick-start
correction and bootstrap/module boundary. Seven actual declaration tests were
rehearsed in scratch: empty table 3 pass/4 fail, candidate 7/0. Public HTTPS
wording is conditional on actual passing results. Recheck source fingerprints
before applying, preserve exact candidate bytes, then run focused/full checks
and independent promotion review. No support claim is cleared until every
required real stage passes review.

## Completed foundations and installed skills

Compatibility metadata and whole-selection preflight passed independent Ponytail
and scoped gstack review, 36 focused checks and the then-full 1,427/0 suite.
Reports: `2026-10-29-preflight-{brief,report,ponytail-review,gstack-review}.md`
under `docs/reports/`. Do not reimplement this completed foundation.

Native adapters passed 286 focused checks and the then-full 1,620/0 suite.
Actual unchanged API evidence passed 155 queries, 80 root/sudo transaction
assertions, 18 APT partial-failure assertions and four policy-failure checks.
The prior native-validation `internal/os.sh` snapshot was 94fd81dd, before the
later bootstrap detector correction; those receipts are not executions of the
new whole-file hash. Native API implementation/review and r3 query/transaction
reports in `docs/reports/2026-10-29-native-*` preserve all failed attempts and
repairs. Actual DNF partial mutation remains untested, with unit coverage only.
See `docs/native-package-api.md` for the reviewed contracts.

Cloudflare security audit, gstack and Ponytail are installed at pinned revisions;
69 entries were verified, with provenance/checks in
`docs/reports/2026-10-29-requested-skills.md`. Codex was restarted and all three
families are visible. The reported skill-catalog warning is separate from the
conversation context: inspection found 321 local skill files plus plugins and
a bounded catalog budget. No skills were disabled/deleted/reconfigured.
The full gstack pre-landing workflow and final Cloudflare audit remain open;
the scoped gstack report records runtime/fingerprint limitations honestly.

## SSH backup verification

RFC-0038 is accepted under the user's authorization conditional on independent
review PASS. Backup verification, shared archive validation, restore writer,
live guard and public CLI integration are implemented. Independent specification
and quality reviews passed; root reviewed the integration. Root inspected the
SSH-phase full-suite result: **1,345 passed, 0 failed**, and real Fedora CLI logs.

On Fedora 44 x86_64, a synthetic-key rehearsal using the actual module backup
producer and public CLI passed twice. Live and artifact bytes, modes, inodes and
mtimes remained unchanged; private staging was empty afterward, and the fixture
GPG home tree was unchanged across rehearsals.
This establishes recovery of the tested artifact, not current-state coverage,
off-box availability or universal private-key usability. Detailed evidence and
limitations are in `docs/reports/2026-10-27-backup-verification.md`. Review results are in
`docs/reports/2026-10-27-rfc-review.md`; the implementation brief is in
`docs/reports/2026-10-27-backup-implementation-brief.md`.

## Portability

RFC-0039 is accepted. The candidate platform detector passed independent review
and is now called by the independently reviewed runner preflight. No
compatibility tuple is enabled. Native package query validation is complete;
transaction validation is complete within the reported headless scope. Bootstrap implementation, real qualification and exact promotion passed independent closeout; core/git implementation is now active. No non-Fedora module is qualified. The
next-stage matrix and unresolved backend/database questions are in
`docs/reports/2026-10-27-portability-implementation-brief.md`.

Actual headless backend probes now supplement the earlier environment inspection.
They are adapter research evidence, not module qualification.

## Final validation, CI and security

Historical Git checkpoint: the reviewed Git candidate and GitHub CLI dependency
fixture correction passed **2,030/0**. Newer completed validation is recorded in
the active/checkpoint sections above, including Plymouth layout **2,623/0** and
Plymouth read safety **2,689/0**. The earlier isolated post-repair bootstrap
snapshot passed **1,942/0**, with targeted188/0 and independent closeout PASS.
Historical pre-promotion bootstrap validation passed1,931/0, focused378/0 and
34 independent credential/control probes. Exact promotion is complete.
Earlier native package implementation passed **1,620/0** full-suite
checks and **286/0** focused checks. Independent review passed after each concrete
repair. Actual query APIs passed **155/155** on all four clean userspaces at the
same source hash. Transaction/privilege validation passed 80 normal assertions,
18 APT partial-failure assertions and four policy-failure checks. Earlier
preflight review and its **1,427/0** suite are preserved in their own reports.

Earlier baseline: root ran `bash tests/run.sh > /tmp/atlas-final-combined-suite.log 2>&1` after
the SSH, CI and platform changes: **1,391 passed, 0 failed**. The CI correction
passed independent specification and quality review with six focused tests.
The platform detector passed independent specification and quality review with
55 focused assertions: 27 identity/layout, 15 probes and 13 legacy. Its
conservative limitations are recorded in
`docs/reports/2026-10-27-platform-detection.md`.

A narrow ignore rule covers `core-ssh.tar.gpg` and its `.tmp.*` candidates at
any depth; checks confirmed unrelated GPG and public-key files remain unaffected.

Remote security settings were independently verified across 19 eligible
personal repositories with zero reported issues. Four have CI gates; 15 have
coverage gaps. Paid secret scanning was not enabled for nine private
repositories; no organization repositories were changed. Local policy, CI
and report files remain unpublished. Private repository details stay in the
private `/tmp/atlas-personal-security-20261027/` artifacts; only aggregate
results are recorded here.

Continue one module at a time under the repository's required test-first,
review and validation workflow. No additional approval is needed absent a
material scope change. Meaningful local commits are authorized; publication
remains pending the user's milestone review.
