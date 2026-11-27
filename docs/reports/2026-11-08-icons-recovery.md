# Icons exact recovery

Status: **Closed.** The scoped icons read and restore findings are closed
within the limits below. The final full isolated suite, which ran on the
reviewed green-r2 snapshot, passed **3,028 / 0** with exit 0.

- The first full suite failed 1 non-icons row. That failure was traced to an
  SSH test fixture and corrected in the test only.
- Two later reruns were interrupted without a result.
- RED, focused GREEN, the static checks, the final review and all suite runs
  are recorded below.

- Date: 2026-11-08, updated 2026-11-27. Base: `c76d6ac`.
- Contract: RFC-0042 (accepted 2026-11-08), which amends RFC-0030 §5.1.
- Author: t10. This is a report, not an independent review.

## Flaws at `c76d6ac`

**Unchecked reads.** `kreadconfig6 --file kdeglobals` ran with no status check
and no access preflight. A failed or fallback read could:

- become the recorded prior;
- pass the active no-op;
- finalize an active record.

**Restore through `plasma-changeicons`.** Per the upstream source at
plasma-workspace v6.7.5, KConfig v6.31.0 and Qt v6.11.2, the tool cannot
restore every name exactly:

- it keeps only the text after the last `/`;
- `QApplication` processes Qt startup options before the tool checks its
  arguments;
- for the kcfg default `breeze`, it removes the key when no lower layer
  supplies it. Atlas then reported "restored breeze" falsely;
- it ignores its save result and exits 0, and Atlas trusted that.

**Activation could abort.** With no usable Qt platform, Qt calls `qFatal`, and
the process aborts with a crash rather than an ordinary failure.

## Repair (RFC-0042, implemented)

Production changes are in `modules/desktop/icons/module.sh` and `README.md`.

**Checked capture, copied from the reviewed helpers.**

- `_icons_config_candidate_ok` and `_icons_config_access_ok` copy theme's
  preflight. They check `kdeglobals` and `system.kdeglobals` in each root, and
  `/etc/kde5rc` unless `KDE_SKIP_KDERC` is set.
- `_icons_capture` copies cursor's read: it is status-framed, strips exactly
  one newline, applies the predicate, and confirms absence.
- When this pre-write capture fails, either hook refuses before any write and
  changes nothing.

**Recordable names.** Refused: empty, LF, CR, `-qmljsdebugger=` and
`--qmljsdebugger=`. These are checked at capture and when a record is loaded.
`/` and other leading-`-` names restore verbatim.

**Activation** runs `QT_QPA_PLATFORM=offscreen QT_QPA_OFFSCREEN_NO_GLX=1
"$_ICONS_CHANGEICONS" Papirus-Dark`.

- Both settings are scoped to that one command, and nothing is exported.
- The caller's bus, display, platform-theme and input-method settings are
  inherited.
- This is not a guarantee against crashes or GPU access.

**Deactivation** never runs the tool.

- A named prior is restored with `kwriteconfig6 … -- "$prior"`, and an absent
  prior with `--delete ""`.
- It applies at **next login**.
- It works without the tool installed.

**Save check.** `_icons_verify_saved` does one exact read-back before `active`
or `inactive` is recorded.

- Confirmed absence counts only when the recorded prior is
  `__ATLAS_ABSENT__`.
- On a failed or mismatched read-back, the record is kept as `activating` or
  `active`, and the user is told the setting may already have changed.

**Unchanged:** the schema, the marker key `prior_icontheme`, ownership,
install, update, verify and remove, and the tool-path indirection.

## Tests and RED (observed)

The icons block of `tests/test_activation_look.sh`
(`1904c07453738568a43539f46def3dfc86324d746b193643a69a3441cadcb637`), written
by t5, covers:

- read, confirmation, predicate and access faults;
- silent, wrong and failed writes, and failed post-write reads;
- the state-specific retries, and a reset guard for the write flag;
- exact restore through the writer;
- the command-scoped QPA pair, plus direct checks of the caller's environment.

Fixture isolation:

- private HOME and XDG directories;
- no display;
- a non-existent bus socket;
- no QPA or input-method variables;
- `KDE_SKIP_KDERC=1` by default;
- a synthetic `/etc` spy.

The tool is a temporary executable behind `ATLAS_ICONS_CHANGEICONS`. Two
existing rows were renamed for wording only (`… restores prior via
kwriteconfig6 …` and `… restore of a removed-package prior writes the recorded
name`), and the vacuous "not installed" row was replaced with one that
actually asserts. The cursor and fonts blocks were confirmed
unchanged by root.

RED evidence (root):

- the isolation probe passed on 418 files;
- syntax mode: 299 / 0 (the earlier prediction of 297 was off by 2);
- focused run: **195 passed / 104 failed**, exit 1, all 104 failures in
  icons;
- frozen manifest `bb35fb5fe4098a4cd51343bb5c158cc387ade1302fcb552e7112c031c95e6aec`;
- logs: private `implementation/harness/syntax.log` and `red.log`.

Gemini's Ponytail test review accepted the tests.

## GREEN, review and suite

- **Snapshot.** 418 files, manifest
  `fed6d1b84946288ee1b950c82d3186e864ea26911d173abead7fb2e44458cbca`.
  - Executable pins: `module.sh` `3573b4da…935b`, tests `1904c074…b637`.
  - README at that time: `08339cc2…95f1`.
- **Focused GREEN (root).** **299 passed / 0 failed**, exit 0.
- **Static checks (root).** `bash -n` passed on 134 frozen shell files.
- **Final review (t10, ponytail-review).** No must-fix or should-fix
  findings. Verdict: ship, subject to GREEN and the full suite. Private
  `implementation/final-review.md`.
- **Full isolated suite (root, session 10295).** Exit 1: **3,027 passed / 1
  failed.** The log is private `implementation/green/suite.log`.
  - The single failure is the SSH recovery archive validation, with
    diagnostic "FAIL parser mode" (log line 3157). It is outside icons.
  - All icons rows passed.
  - **Diagnosis.** The failure is a deterministic flaw in the test fixture,
    consistent with a randomly generated input that failed and was then
    discarded. The exact failing input and its hash were not recovered, so
    this is a consistent explanation rather than a proven one.
  - **Fixture correction (test only).** Root corrected
    `tests/test_ssh_recovery_archive.sh` to
    `e99e6ab87fd86594a939f5213acb86dff156f06d2ddf86a4c7816067026b543e`, with no
    SSH production change. t5's independent fixture review accepted it with no
    blockers (private `ssh-fixture-independent-review.md`, `2f2230e…`).
- **green-r2 freeze (root).** 418 files, manifest
  `214778e0f105b36517c17f352723a684ac833ce1f81188929973d979eb3968f9`.
  - All production code is unchanged from the GREEN snapshot.
  - Changed from it: the SSH fixture, the docs-only README (`03f6524a…`) and
    the trackers.
- **Focused isolated SSH check (root).** **1 passed / 0 failed**, exit 0, and
  every internal case passed. The log is private `implementation/green-r2/ssh.log`.
- **First full-suite rerun: interrupted** (session 74782, private
  `implementation/green-r2/suite.log`). The session no longer exists. Its log
  ends partway through the SSH tests with no summary or exit status, so it is
  **neither a pass nor a failure**. The first run's 3,027 / 1 result above
  stands as recorded.
- **Second rerun (root, 2026-11-27): interrupted** (session 66464, private
  `implementation/green-r2/suite-resume-20261127.log`). The terminal runtime
  restarted; root verified that the session disappeared and no Atlas
  bubblewrap process remained. The log stops partway through the Git tests
  with no summary or exit status, so it is **neither a pass nor a failure**.
  Both interrupted logs are preserved.
- **Third rerun (root, 2026-11-27): passed.** It ran as durable Herdr job
  `t1j` on the same reviewed, immutable green-r2 snapshot. Exit 0: **3,028
  passed / 0 failed**, `FULL_SUITE_EXIT=0`, confirmed by root.
  - The private log is `implementation/green-r2/suite-herdr-20261127.log`,
    SHA-256
    `e9265d1058e75a3ef06529688bdab7407c8fc504a02f95fe4342fe2243de59bd`.
  - The working-tree icons module and README, both tests and RFC-0042 match
    the green-r2 snapshot hashes.
- **Docs-only change after the snapshot.** t5 applied the review's
  nice-to-have to the README after the snapshot was taken. Final README:
  `03f6524a591caea221917d86e344f1636bdfd928f01b718fc455b2a79cb7c6db`.
  - The author diffed it against the snapshot copy. The only change is
    Activation step 2: "applies live" became "may apply live … (running
    applications may not react)".
  - `module.sh` is byte-identical to the snapshot.
  - The first GREEN and suite therefore tested README `08339cc2…`. The
    green-r2 snapshot, which passed the final suite, includes the reworded
    README `03f6524a…`. Tests do not execute the README text.

## Limits

- **Native behaviour was not executed.** The tool's behaviour is derived from
  upstream release-tag source. Fedora's `qt6-qtbase` patches were checked and
  do not touch these paths. The `plasma-workspace` and `kf6-kconfig` patches
  were not checked. No native validation of the apply or restore was run.
- **Not guaranteed:**
  - offscreen + `NO_GLX` does not guarantee that the tool cannot crash or touch
    the GPU;
  - inherited theme and input-method plugins are outside the guarantee.
- **One read at one moment.** There is no durability or atomicity guarantee.
  A prior that came from a system file is restored as an explicit user key.
- **Absent prior shadowed by a later system value.** It cannot read back as
  absent. Atlas keeps the record and the user can disown it.
- **Out of scope:**
  - live Plasma refresh, next-login checks and the theme module's own apply
    tool;
  - no distro or module tuple is qualified.

## Recommendation

**Closed.** The final green-r2 full suite passed 3,028 / 0. The icons read and
restore findings are closed within the limits above.

The reviewed SSH fixture correction, `tests/test_ssh_recovery_archive.sh`, is
already its own local commit, `13587f0`. Root makes a separate, scoped and
reviewed icons checkpoint as thiva2k containing:

- `modules/desktop/icons/module.sh` and `README.md`;
- `tests/test_activation_look.sh`;
- `docs/rfcs/RFC-0042-icons-exact-recovery.md`;
- this report.

Do not push.

This does not complete the cross-distro milestone, which remains pending the
user's review.

Process: the author applied `karpathy-guidelines` and ran no workload for this
report.
