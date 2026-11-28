# Backup verification and Linux portability execution plan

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

The Ubuntu newcomer walkthrough now starts with a Git availability check and
explains how to handle Atlas's platform refusal. See the
[Git module guide](modules/core/git/README.md) and the
[checkout, CLI observations and support matrix](progress.md#cloud-checkpoint--2026-11-28).
Independent review accepted the README with no required corrections.

The download examples now pin the installer qualified on Ubuntu and explain
that it fetches `main`. The [installer revision checks](progress.md#installer-revision-follow-up)
record the verified download, command guide and custom-path examples. Independent
review accepted all three guides after the README clarification.

Native qualification remains open. This cloud runner has no `/dev/kvm` and
59.7 GiB free. On a persistent runner with working KVM, at least 90 GiB
free and 6.5 GiB available RAM, run the private controller readiness check,
then follow the discovery and native APT authentication steps below before the
Ubuntu Git lifecycle rehearsal.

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

## Active goal and product direction

Prepare a verified cross-distro compatibility milestone for the user's review
before merging into `main` or releasing. Atlas's purpose is to make switching from Windows
to Linux easier. The foundation, module qualification and documentation below
must produce an understandable setup and recovery journey for a newcomer.

Milestone acceptance includes an accurate supported-platform/module matrix,
fresh-system setup instructions, actionable unsupported-platform errors,
preservation of user configuration and credentials, repeated-run and recovery
evidence, independent review, and a final engineering report. Explain Linux
prerequisites and choices without assuming familiarity with package managers.
Do not claim that Atlas installs Linux itself or automatically migrates Windows
data. Desktop/session validation must use an appropriate real system; headless
container results qualify only the behavior they exercise.

Current execution (2026-11-08):

Herdr setup is complete for the user's current scope: AgentTrail's 16 upstream
mod files were reviewed, matched to Git blob hashes, installed without overwrite,
and passed `herdr-app check` plus live rendering. Claude and Gemini (`agy`) both
completed scoped reviews in visible panes. The user approved the standard `main`
layout with the orchestrator on the left and workers stacked on the right;
the experimental personal layout was rejected and is not active. Preserve this
arrangement. Atlas code remains at the checkpoint below. Next Atlas action:
delegate theme regression-test authoring against the accepted design, then run
the reviewed isolated RED enclosure before authorizing production changes.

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

- RFC-0040 remains Proposed awaiting maintainer approval after reviewed checkpoint
  `9cc873e`. Independent inventory work reproduced the scoped omissions in RED
  (21 methods, 10 passing/11 failing methods, 12 failure events), then the small
  v3 collector correction passed fresh source review and **21/21 isolated
  filesystem methods**. Native-command/forbidden-attempt counters were zero.
  Final independent evidence reconciliation and root review accepted the scoped
  candidate; documentation checkpoint `bdfc080` is committed locally as `thiva2k`. See
  `docs/reports/2026-11-03-inventory-completeness-repair.md` and its independent
  `2026-11-03-inventory-completeness-review.md`.
  Frozen v2 sources/pins/receipts remain unchanged; the tested candidate, tests and
  raw evidence remain private. Future native use still needs reviewed v3 bindings
  and new prerequisite evidence. No workload, VM or network process is live, and
  no native integration or new distro qualification is claimed. Nothing is pushed.

- The user explicitly requires `ponytail-review` and `ponytail-audit` for all
  code. The repository-wide source audit is complete, with 20 consolidated
  production finding groups and three additional validation/tooling findings.
  See `docs/reports/2026-11-02-ponytail-whole-code-audit.md`, its detailed
  supplement and coverage manifest. All 31 module entrypoints and 200 scoped
  tracked text files were covered; actual native/desktop qualification remains
  open. The audit implemented no fixes and is not a release pass. Every fix must
  receive its own connected-code review; the acquisition retry remains held.

- The audit has confirmed production defects in credential tracing, SSH path
  validation/key publication, desktop ownership and recovery, and several health
  checks. Root accepted the reports and independent coverage reconciliation.
  Git/self-update trace-path repair now passes the isolated full suite (2,067/0),
  following four reproduced RED failures and independent connected-code review.
  Committed locally as `f831c13`; its report/review record the exact scope.
  GitHub CLI's token path was subsequently closed by `ee1222f` below. SSH live-manifest/helper-load
  fix passed independent source review after 11 reproduced RED failures and its
  full isolated suite passed **2,081/0**. Final independent evidence and root
  reviews passed for local checkpoint `2092d37`. The shared SSH pin writer
  passed independent source review and the isolated full suite **2,097/0** after
  13 intended RED failures (107 other assertions passed). Final independent
  evidence and root reviews passed for local checkpoint `92df6f7`.
  Key-generation publication passed connected source review and the final isolated
  full suite **2,136/0**, including 39 new assertions. The first suite's **2,135/1**
  exposed a fixture classifier that prevented its link-failure injection. Its
  surgical correction passed independent review; corrected RED reproduced 35
  expected failures with four passing controls before final GREEN. Both failed
  and successful receipts are preserved. Final independent evidence reconciliation
  and root review pass; the local checkpoint is `dfae291`. This closes the
  scoped writer finding 2 together with the pin repair, not the other SSH findings.
  GitHub CLI's remaining token-trace leak has root/independent design approval;
  isolated RED reproduced the ten predicted leaks with 101 passing assertions.
  The scoped helper guard passed independent source review and the full suite
  **2,178/0**, including 42 new assertions. Final independent evidence and root
  reviews pass; the local checkpoint is `ee1222f`. Combined with `f831c13`, it closes
  recorded trace finding 1.
  Desktop/wallpapers data preservation/recovery now has root/independent approval
  of its module-local test matrix. Independently reviewed tests and isolation
  passed the probe; root-operated RED reproduced all 53 predicted failures with
  41 passing controls (94 assertions). Connected review found an additional asset
  health precondition bug; three supplemental tests failed before its guard was
  added. Final implementation passed fresh root/independent source review, the
  isolated native KConfig rehearsal **12/12**, and the full suite **2,247/0**,
  including all 97 wallpaper assertions. Root and independent final evidence
  reconciliation are accepted; local checkpoint `ff745cb` commits the repair.
  Proposed RFC-0040 now defines the required first-install shared-directory
  coexistence contract and validation matrix: exact-file absence, searchable/writable
  controlled directories, no adoption, and retention of every shared directory on
  remove. Independent and root design/source reviews recommend acceptance; see
  `docs/reports/2026-11-03-wallpapers-coexistence-design-review.md`. RFC-0040 remains
  Proposed awaiting maintainer (user) approval. No new code/tests or workloads;
  the passing suite/native receipts above belong to `ff745cb`, not this proposal.
  All other milestone gates remain open.
  Accepted RFCs
  remain unchanged; precise per-file/recovery limits go in README/report.
  Independent reconciliation of
  the original audit and later reviews covers 203 current scoped text paths plus
  four infrastructure files, with all twelve changed/new code hashes verified.
  See `docs/reports/2026-11-03-ponytail-coverage-reconciliation.md`; nine PNGs are
  inventoried but unrendered, and runtime qualification remains separate.
  Close remaining findings in
  separate focused changes, one module at a time, with failing regressions,
  independent `ponytail-review`, appropriate isolated validation and meaningful
  local commits. Continue with desktop data-loss/recovery
  before broader qualification. Repair the private inventory completeness check
  before making further unchanged-state qualification claims. No acquisition or
  VM operation is currently assigned; do not treat this audit as a release pass.

- Make meaningful, cohesive local checkpoints under the verified `thiva2k`
  identity, with related code/tests and reviewed evidence. The user explicitly
  ruled out activity-only or streak-only commits. Publication still follows
  milestone review. Apply relevant gstack workflows regularly with Ponytail;
  avoid duplicate broad checks without a concrete change or unresolved concern.
- Native APT request discovery on Ubuntu24.04 completed and passed independent
  actual-result review:52 URLs, unchanged state, graceful shutdown with original
  supervisor exit0. Two concrete harness defects were repaired with focused
  regressions; earlier failures are preserved. See the November2 discovery and
  review reports linked in `progress.md`; no guest remains running.
- The successful receipt is now converted into a first batch containing the4
  observed InRelease anchors only, maximum4MiB each. All52 raw/parsed rows remain
  preserved and48 indexes explicitly deferred until native APT processes the
  anchors. The initial-anchor converter passed root/independent review and4
  focused tests. The actual plan passed independent and root review. The first
  fetch failed with no completed payload; its preserved receipt and a later
  DNS diagnosis are recorded in `progress.md`. The versioned DNS-bound correction
  passed focused review, but its retry is held for the whole-code audit. Native
  authentication, index acquisition/cache preparation and Git installation remain
  required, within the existing bounded offline design.
- Apply the user-requested `karpathy-guidelines`: explicit assumptions, minimal
  complete changes and observable success criteria. Reuse existing collectors,
  parsers and validators; do not add general-purpose frameworks or repeat broad
  suites without a concrete reason. Full goal scope and independent review remain.

- The crash-fixture repair and bootstrap promotion passed independent review.
  Future tests must retain private filesystem/session isolation; no crash-reporting
  settings may be disabled. Details and limitations are in `progress.md`.
- Core/git implementation passed independent Ponytail review and 143 focused
  checks. The prior isolated full suite passed **2,030/0** after correcting a
  GitHub CLI test fixture that omitted its Git dependency.
- All four real distro inventories passed and are stopped. The original two
  harness failures remain preserved; reviewed r3 is the execution baseline.
- Fedora root installation passed **30 assertions**, with exactly91 package
  additions and no changed/removed existing packages. Install, verify, doctor,
  status and repeated installation passed. Its container is stopped; root accepted
  the independent result-review PASS.
- Debian13 prerequisite checks passed, and the actual module worker completed
  30 assertions. Its controller then exited75 because its strict process guard
  treats an exited orphan zombie as a running worker. Preserve this failure;
  root recovered evidence and cleanup through an independently reviewed exact-CID
  procedure. All nine CLI calls returned0;55 exact additions/no changed or removed
  packages. The container is stopped; the original controller75 remains recorded.
  Root accepted independent recovered-evidence review. The additive host-only
  process-guard correction passed27 synthetic checks and independent review;
  root bound its new execution gate. Ubuntu24.04 root installation subsequently
  passed30 assertions with46 exact additions/no changed or removed packages;
  its container is stopped and independent result review passed. Ubuntu26.04
  also passed30 assertions with53 exact additions and normal cleanup, including
  the real orphan-zombie case; independent review passed. All root roles
  are stopped. Debian's failed controller receipt is preserved.
- Fedora44 real nonroot installation passed29 assertions/nineCLI calls0 with91
  exact additions. Its lifecycle28/configuration154/states346/file-faults241
  checks all passed, preserving complete package/history state. Container stopped;
  independent final role review passed. Package-failure role remains open.
- Debian13 nonroot create-user fixture failed because its fixed PATH omitted
  existing `/usr/sbin/useradd`; no user/home/package change occurred. The exact
  container is stopped and failed receipts preserved. The additive versioned
  fixture correction also uses verified `/usr/sbin/visudo` for root-only policy
  validation, addressing the same restricted-PATH issue before another attempt.
  Its nine private regressions and 148-file frozen manifest passed independent
  review; root accepted and bound the distinct v3 execution gate. A fresh
  suffixed Debian role completed its real nonroot installation and all four
  post-install workers:750 main assertions/251 recorded invocations, plus18
  refusal assertions. Exact reviewed sudo/Git additions matched; all post-install
  package/history bytes unchanged. Container stopped; root accepted independent
  final result PASS. Ubuntu24.04's fresh nonroot run also completed750 main
  assertions/251invocations plus18refusal assertions, with unchanged post-install
  package/history receipts and checked stop; root accepted independent final
  result PASS.
  Ubuntu26.04 completed750 main assertions/251invocations plus18refusal checks
  through native sudo-rs, with preserved post-install package/history and checked
  stop. Root accepted independent final PASS. Fedora exclusion refusal/exact
  configuration restoration/manual git-core preparation/nonroot reuse also
  passed independent review and stopped cleanly. Debian actual APT post-invoke
  failure and same-HOME recovery also passed independent review and stopped,
  preserving packages/history on retry. Ubuntu24.04 likewise passed independent
  APT failure/recovery review and stopped. Ubuntu26.04 likewise passed its
  actual53-package partial outcome and same-HOME recovery review, then stopped.
- All16 planned headless Git roles now have accepted scoped evidence. Read-only
  closeout verified19 recorded containers stopped,148harness hashes and11 live
  source files unchanged. Root accepted the consolidated engineering report
  `docs/reports/2026-10-31-git-headless-qualification-closeout.md`; its recommendation
  is to accept scoped headless evidence and hold compatibility-tuple promotion.
- Root accepted `docs/reports/2026-10-31-git-native-policy-validation-plan.md`:
  applicable SELinux/AppArmor/default-label evidence remains open on each target.
  Bounded read-only host/VM readiness checks and official-media/harness design
  are now delegated and in progress. Root accepted the read-only readiness
  evidence: actual-host KVM access, all19 prior containers terminal and no usable
  trusted bootable media established. Resource budgeting, media selection and
  networking remain under independent review; a guest-worker draft is assigned.
  Next review and implement an isolated booted-system harness. Do not promote
  tuples before those applicable checks or
  infer a label defect from missing evidence alone.
  First implement/review a networkless boot and normal-login policy observation
  on one exact official image; offline authenticated native-package cache work
  is a separate gate before actual Git installation. This ordering preserves
  the full four-target qualification requirement while enabling concrete runs.
  Root accepted the independently reviewed first-boot design for Ubuntu24.04
  Minimal20261027. Host/guest harness implementations and isolated tests are now
  in progress. Frozen acquisition code and guest inspect/baseline passed scoped
  independent review; actual signed media acquisition completed successfully and
  root independently rehashed all5 artifacts; independent receipt review passed.
  Preparation code passed review and actual preparation completed0; root
  rehashed its4 artifacts. Prepared-result and corrected graceful-shutdown code
  reviews passed; the single prepared guest's bounded first boot is now assigned
  to the sole operator, subject to fresh resources. The Ubuntu guest booted and
  normal login/cloud-init completion were verified. Graceful cleanup initially
  refused its native persistent unattended-upgrades shutdown helper; read-only
  diagnostics established its exact identity and idle configuration. The narrowly
  bound v5 correction passed independent review and four private tests; root
  authorized one freshly gated graceful shutdown of this same VM. Actual v5
  refused before powerdown due to a native Python-APT signature mismatch missed
  by its stub. V6 removes only the unnecessary call, passed stricter regression
  and independent review. Its fresh idle check passed, one graceful request was
  acknowledged, and the original supervisor recorded QEMU exit0; the VM and
  both helper processes are confirmed absent. Independent actual-result review
  passed and root accepted the fixture-only closeout. Firstboot cleanup is complete.
  A native-APT offline-cache
  design is drafted separately, conditional on the actual guest repository baseline.

- Make reviewed local checkpoint commits while the independent cleanup proceeds.
  CI/security checkpoint `0fa5368` and foundation checkpoint `1330832` are
  complete after independent scope/sensitive-data review and exact source/staged
  checks. Preexisting `.superpowers/sdd/` changes and private runtime artifacts
  were excluded. The separate report/tracking checkpoint records the accepted
  firstboot closeout and concrete next native-policy qualification work.
  Preserve completed test evidence and
  avoid rerunning broad checks without a concrete change or unresolved concern.

- Next implementation: reuse the accepted image and guest/controller code for
  bounded actual source/trust/APT/policy prerequisite inventory. Independently
  review the concrete baseline transport/provisioning delta before runtime.
  In parallel, implement only the already-reviewed guest static HTTP transport
  with isolated tests; actual use stays conditional on the observed baseline.
  No new downloads, package operations or support promotion follow from a draft.
  The static transport candidate passed eight isolated tests and independent
  review; root accepted it for later integration only. Baseline collector and
  controller implementation passed15 focused tests and independent scoped review.
  Root accepted the frozen exact prerequisite sequence through graceful cleanup;
  sole operator is assigned execution with fresh resource checks and stage-bound
  receipts. No packages, cache transport or Atlas lifecycle actions are included.
  Actual normal/root observations completed; a reviewed collector-only fix
  resolved false keyword/comment holds without changing configuration. Corrected
  root inventory has no holds, confirms APT2.8.3, Git absence, official HTTP
  sources and unchanged native state/history. Graceful cleanup and independent
  actual-result review passed; root accepted all60 final checkpoint bindings and
  original supervisor exit0. No live guest/observer remains. Host HTTPS batch
  helper also passed scoped review after a tested IPv6 guard correction; no
  network fetch occurred. [Superseded 2026-11-08: native request capture was
  completed and passed review on 2026-11-02 (52 URLs). See the current next
  core action in the top entry.] The concrete cache-media/native-APT
  integration remains open. Preserve native APT background
  update hooks and account for their observed completion; do not disable defaults.
  Native acquisition/authentication/cache reuse and Git installation remain open.


No complete module/platform tuple is qualified or enabled. Full gstack pre-release
review, final Cloudflare audit and the newcomer journey remain required. No
push has been performed; local checkpoints `0fa5368`, `1330832`, `780fb4d` and
`0bf9c92` record reviewed code, tracking and prerequisite validation evidence.
Historical command/result details and live
operator handles belong in `progress.md`.

- [x] Record the Windows-to-Linux purpose and durable tracking requirement in `AGENTS.md`.
- [x] Install and verify the user-requested Cloudflare security audit, gstack and Ponytail skills; record provenance and checks in `docs/reports/2026-10-29-requested-skills.md`.
- [x] Complete and independently review compatibility metadata and whole-selection preflight.
- [x] Complete native package adapters and exact bootstrap promotion, with independent review and scoped real qualification.
- [ ] Qualify modules sequentially, starting with the approved core/git design and isolated TDD.
- [ ] Validate the newcomer setup/recovery journey and prepare the final review package before publication.

The earlier Sol/Terra-only preference was lifted by the user on 2026-10-29.
Choose suitable tools and agents, retain independent review, and keep this plan
and `progress.md` current after each meaningful stage. An interrupted agent with
no current handle or saved implementation is not evidence of completed work.

Restart completed: the user confirmed Codex has restarted and requested gstack
and Ponytail use, with the Cloudflare security audit at the final stage.
Independent Ponytail and scoped gstack preflight reviews passed, including the
architecture/module-authoring documentation follow-up. Full gstack pre-landing
workflow and final security audit remain later gates. Native adapters passed
independent review, 1,620 full-suite checks and 155 actual query assertions across
four clean userspaces. Real package/sudo transaction validation passed 80 normal
assertions, 18 APT partial-failure assertions and four policy-failure checks;
bootstrap implementation and real qualification passed independent review, with
sequential module qualification to follow. Query results alone
qualify no modules.

The user authorized independent review of RFC-0038 and RFC-0039 and execution if both pass. The independent reviewer passed both, and they were accepted on 2026-10-27. No further approval is required absent a material scope change. Follow `AGENTS.md`, the architecture, conventions, module-authoring guide, contribution guide and applicable RFCs. Work on one module at a time, design its validation matrix and demonstrate failing tests before implementation, then complete review and validation before the next module. Preserve preexisting changes. Publication stays pending the user's milestone review. The earlier blanket instruction to leave everything uncommitted was the orchestrator's overcautious interpretation, not a requirement of review-before-push. After safely closing the live test guest, inventory task-owned changes and make reviewed local checkpoint commits without publishing or staging unrelated user work, credentials or raw qualification artifacts.

## 1. Independent architecture review

- [x] Independently review both RFCs for ownership, lifecycle, dependencies, security, idempotency, compatibility and maintenance. Reviewer PASS recorded, including raw-header scanning and append-oriented record-order constraints, in `docs/reports/2026-10-27-rfc-review.md`.
Standing principle: keep Fedora defaults and existing ownership; never infer Atlas ownership from installed packages, overwrite user configuration, or delete unowned data. Never-installed verification remains successful.

## 2. SSH backup verification, before portability

Files: `atlasctl`, `internal/runner.sh`, `internal/module.sh` if required by the accepted hook contract, `modules/core/ssh/module.sh`, `modules/core/ssh/README.md`, `tests/test_runner.sh`, `tests/test_cli.sh`, `tests/test_module_ssh.sh`, new `tests/test_ssh_backup_verify.sh` and `tests/test_ssh_restore.sh`, `docs/architecture.md`, `docs/conventions.md`, `docs/module-authoring.md`, RFC-0038 and its index. Add only files required by the implementation. Record results in `progress.md` and an engineering report in `docs/reports/`.

The validator, shared writer and integration passed independent specification and quality review. The SSH-phase suite passed 1,345/0, and a Fedora 44 x86_64 synthetic-key rehearsal using the actual producer and public CLI passed twice. Detailed evidence is in `docs/reports/2026-10-27-backup-verification.md`. The final combined suite after CI and platform changes passed 1,391/0.

- [x] Define the state and failure matrix and add scoped tests before production changes, covering generic dispatch and real-encryption recovery fixtures.
- [x] Implement and review archive and manifest validation, shared writer and live guard, including producer compatibility and conflict regressions.
- [x] Test shared-writer rehearsal and repeat no-op, injected write and allocation failures, interruption, tmpfs absence/override, cleanup failure and secret discipline. Actual tmpfs-capacity exhaustion, power loss and SIGKILL recovery were not exercised and are not claimed.
- [x] Run scoped tests in an initialized harness and establish intended failures before implementing. Test files are sourced, never run standalone. From repository root, use:

```bash
bash -c 'set -uo pipefail; export ATLAS_ROOT="$PWD" ATLAS_STATE_DIR="$PWD/.local/state/atlas" ATLAS_MODULES_DIR="$PWD/modules"; source tests/lib/assert.sh; total_fail=0; for t in tests/test_runner.sh tests/test_cli.sh tests/test_ssh_backup_verify.sh tests/test_ssh_restore.sh tests/test_module_ssh.sh; do ATLAS_TESTS_PASS=0 ATLAS_TESTS_FAIL=0; export ATLAS_MODULES_DIR="$ATLAS_ROOT/modules"; source "$t"; total_fail=$((total_fail + ATLAS_TESTS_FAIL)); done; exit "$((total_fail > 0))"'
```

- [x] Implement the accepted verb/hook, isolation and restore hardening; complete independent specification and quality review. The full suite passed 1,345/0; record only observed validation and limitations in the engineering report.
- [x] Run repeated real Fedora isolated recovery rehearsal using synthetic generated keys only. Commands, versions and limitations are recorded in the engineering report; do not claim current-state or off-box coverage.

## 3. Portability foundation

The platform detector and compatibility preflight are implemented and
independently reviewed. Four bootstrap tuples are now enabled locally; no module
tuple is enabled. Native adapter query
and transaction validation are complete within the reported headless scope.
Bootstrap implementation, real qualification, exact promotion and post-promotion
validation passed independent review. Module qualification is now active.

Files: `internal/os.sh`, `internal/module.sh`, `internal/runner.sh`, `bootstrap.sh`, relevant `tests/test_os*.sh`, `tests/test_module*.sh`, `tests/test_runner.sh`, `tests/test_bootstrap*.sh`, `docs/architecture.md`, `docs/module-authoring.md`, and bootstrap documentation. Identify exact existing paths before edits and create narrowly scoped tests only as needed.

- [x] Add failing tests and implement candidate identity, release parsing and native-layout checks, including malformed or duplicate fields, no shell evaluation and ostree/read-only rejection; complete independent review.
- [x] Test and implement absent versus empty metadata, unsupported default selection and dependency closure with zero hooks; preserve independent read-only and backup dispatch. See the 2026-10-29 preflight brief/report. Per-module owned/unmanaged qualification remains below.
- [x] Independently review preflight and resolve findings. Ponytail and scoped gstack reviews passed; their documentation finding is fixed and independently rechecked.
- [x] Add native package probe, ownership, error, cache-isolation and cross-invalidation tests before implementation. Initial RED 0/110; final focused native/legacy/platform/contracts validation 286/286, with independent review complete.
- [x] Implement tuple declarations and runner preflight; document their contracts in architecture/module authoring. No module tuples enabled.
- [x] Implement the native package boundary; run targeted tests and full suite, review failure paths and Fedora regressions, and document the new APIs. Timeout finding repaired with a real RED/GREEN regression and independent recheck; subsequent clean-image repairs also passed review.
- [x] Resolve clean-image query findings and run the actual APIs on all four userspaces. Final r3 passed155/155 at hash94fd81dd; full suite1,620/0 and focused286/0. Reports preserve earlier missing-`cmp` and RPM-key failures, test-first repairs and independent reviews.
- [x] Validate real root/sudo transactions, failed/partial transactions and cache invalidation within the reviewed headless scope. All 80 normal assertions, 18 APT partial-failure assertions and four policy-failure checks passed; root inspected the final report and parsed receipts. Actual DNF partial mutation remains an explicit limitation. See `docs/reports/2026-10-29-native-api-transaction-validation.md`.
- [x] Complete exact bootstrap promotion and validation/review. Historical real662-check evidence and independent PASS bind exacted28 candidate; all seven promotion files match. Focused385/0 and final isolated1,942/0 passed after incident repairs. Independent closeout PASS; no module/desktop qualification implied. Lost raw/tmp artifacts remain disclosed rather than recreated.

## 4. Sequential module qualification

For each module, finish architecture review, test matrix, red tests, implementation review, repository audit and validation before starting the next. Sequence: `core/git`, `core/ssh`, `development/python`, `development/uv`, `development/node`, `development/pnpm`, `development/claude`, `development/codex`, then remaining development and desktop modules. Per cycle inspect `modules/<category>/<name>/module.sh`, its `README.md`, its existing RFC and `tests/test_module_<name>.sh` (use actual filenames). Add a module RFC amendment if the accepted contract requires it.

Claude Code and Codex already provide Linux installers/packages. Their Atlas
work is to adapt distro-specific prerequisites and installation integration,
preserve existing installations and login data, and validate Atlas ownership,
repeat runs, updates and recovery. Reuse supported upstream distribution paths;
do not rebuild or port the upstream applications.

- [ ] Verify actual package names, trusted sources, paths, services and security on each exact release and architecture; do not infer support from family or package existence. Review marker compatibility, source identity, privilege, recovery and rollback.
- [ ] Test fresh, external/unmanaged, managed healthy/broken, repeat operations, wrong platform/schema, interrupted installation and lifecycle operations; verify never-installed success and no deletion or adoption of unowned data. Run failing tests first, then implementation, module validation and full suite.
- [ ] Qualify real clean Fedora and each proposed Debian/Ubuntu target using install, verify, doctor, status, repeated install and failure recovery. Record module, exact tuple, source, date, commands and real results before enabling its entry. If a target is unavailable, leave it unsupported and report the limitation. Arch and openSUSE are future separate qualification work.

Official Fedora 44, Debian 13, Ubuntu 24.04 and Ubuntu 26.04 images have now been pulled and backend probes recorded in `docs/reports/2026-10-29-portability-environment.md`. All four containers are stopped. These headless probes establish adapter-design evidence, not module or desktop qualification, and enable no compatibility tuple. One extra Ubuntu 26.04 probe was cancelled before execution by automatic approval review; the report records that gap separately from completed evidence.

Further real owner/architecture probes completed on all four targets and are
recorded separately in `docs/reports/2026-10-29-native-owner-probes.md`, including
newly authorized Ubuntu26 runs. Native API implementation is reviewed and
validated at snapshot hash94fd81dd before the later bootstrap detector
correction; that full suite passed1,620/0 and actual r3 queries155/155.
Package/sudo stages completed with package sets matching reviewed resolver estimates.
Bootstrap design/test matrix is ready in the 2026-10-29 bootstrap portability
brief. Test-first bootstrap implementation and independent review are complete;
real qualification, promotion and independent closeout passed. Reconstructed
docs/declaration checks are applied; original scratch loss remains disclosed.

## 5. Delivery and verification

- [ ] Run the requested final Cloudflare security audit after implementation and qualification; resolve findings and report actual coverage and limitations.
- [x] Record current SSH, candidate detector and CI reviews, reports, targeted validation, Fedora synthetic rehearsal and the combined full suite (1,391/0).
- [ ] For future portability qualification, run applicable clean-system and module validation and report exact commands, results, ownership/security review and limitations. Create reviewed local checkpoints, keep publication pending user review, and preserve unrelated `.superpowers/sdd/` changes.

Historical isolated validation passed **2,097 tests, 0 failures** on
the reviewed SSH pin writer repair; the active checkpoint above records newer results. The prior **2,081/0** result covered SSH
live-manifest/helper-load safety. The prior **2,067/0** result
covered the Git/self-update credential-trace repair. The prior **2,030/0** result
covered Git's reviewed candidate plus the reviewed GitHub CLI fixture correction. The
prior **1,942/0** baseline closed bootstrap promotion and incident repairs. The earlier reviewed native-adapter suite passed 1,620/0. Remote GitHub hardening was separately verified for 19 personal repositories, with 0 reported issues; local policy and CI changes remain unpublished. The goal remains active until the complete reviewable cross-distro milestone is verified.
