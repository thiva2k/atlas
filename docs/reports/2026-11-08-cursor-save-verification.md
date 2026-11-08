# Cursor save verification

Status: **complete for this scoped cursor recovery fix.** RED, the
implementation review, focused GREEN, the static checks and the full isolated
suite are all recorded. Date: 2026-11-08. Base: `ebb2c84`. Author: t10, the
probe and test author. This is a report, not an independent review.

## Flaw: false success from `kwriteconfig6`

- **Source.** `kwriteconfig6` refuses with exit 2 only before saving. It then
  calls `KConfig::sync()`, ignores the result and returns 0
  (KDE/kconfig `kwriteconfig.cpp`).
- **Where the gap is.** For an existing file, writability is judged from the
  file alone. `sync()` first creates `<file>.lock` in the same directory and
  returns false if it cannot (KConfig source).
- **Effect at `ebb2c84`.** The cursor module trusts exit 0:
  - **Activate** records `active` and reports success while `kcminputrc
    [Mouse] cursorTheme` still holds the prior.
  - **Deactivate** records `inactive` and gives up ownership while the key is
    still `Adwaita`, for both a named and an absent prior. The exact restore
    required by RFC-0029 is lost without any error.

## Native evidence (tool level only)

Root ran a reviewed probe in private namespaces:

- **Enclosure:** read-only `/usr`, a synthetic `/etc`, private HOME and XDG
  directories, `kdialog` masked, no session bus, no `--notify`.
- **Build:** KConfig 6.31.0 and Qt 6.11.2, with pinned tools.
- **Run:** log `result-20261108T091821Z.log`, SHA-256
  `cf180c3516c8d7eb96ce475963b4b179dcc71cb3490dc786dbe16051fbfa03e1`. It covered
  5 cases, 5 writes and 10 reads, with no timeout.
- **Review:** the observations were independently accepted.

| Row | Setup | Writer exit | Bytes | Readback |
| --- | --- | --- | --- | --- |
| C0 | directory 700, file 600 | 0 | changed to `Adwaita` | `Adwaita` |
| F1a / F1b / F1c | directory 500, existing file 600: activation, `-- name` restore, `--delete ""` | **0** | **unchanged** | old value |
| F2 | directory 500, no file | 2 | still absent | default |

stderr was empty in every row, so the run cannot say whether locking or saving
failed. This is tool-level evidence on one build. It is not Atlas lifecycle,
live Plasma or distro evidence.

## Repair (design r2, implemented)

Production changes are limited to cursor `module.sh`
(`c399b75faa65c4006553b98a0ccbbe7014d6494e7fd7ce0a505e8a10ad84c026`) and its
`README.md` (final documentation SHA-256
`e3f597ff9a07694d4b6dfe2a94f3237c9443f6c1766b65a983a790dff9af0e5a`).
The frozen GREEN README was `ee200ebd…6572`; after validation, root reviewed a
documentation-only correction distinguishing `active` from `activating` retries.
Production shell code and tests remain byte-identical to the validated snapshot.
Root reviewed the change, and an independent t6 Ponytail review accepted it.

- **Verify the write.** After each write, one effective read through the
  existing read-safety capture (`_cursor_capture`) must return the expected
  value before a terminal record is written:
  - `Adwaita` after activation;
  - the recorded prior after a restore;
  - confirmed absence after `--delete`.
  If the value does not match or the read fails, the hook refuses, keeps the
  record and its prior, and names the kept state.
- **Truthful errors.**
  - The shared read and access messages drop "no settings/state changed".
  - Only refusals before any write add "no cursor setting or activation
    record was changed".
  - A failed or mismatched readback after the write says the setting "may
    already have been written".
- **Retry states.**
  - A failed activation stays `activating` with the original prior; the next
    activate writes again.
  - After a silent restore, the record is unchanged and the next deactivate
    restores again.
  - After a wrong stored value, the next deactivate refuses as drift **only
    when the record is `active`**. From an `activating` record, it retries
    the recorded restore.
  - After a healthy restore with an unconfirmed read, the next deactivate
    finalizes without writing again **only when the record is `active`**.
    From an `activating` record, it retries the recorded restore and verifies
    it.
- **Unchanged:** the marker schema, engine and ownership; install, update,
  verify and remove; the read safety, the `--` restore and the writer argv;
  the RFCs.
- **README.** Documents a single readback at one moment, which is not a
  durability or atomicity guarantee.

## Tests and RED (observed)

- **Tests.** There are 20 regressions in the cursor block of
  `tests/test_activation_look.sh`
  (`545963ef625f2d10d30fe915ba3d52b64321085ec65cf798040f415f9be5aeaa`).
  - Rows: activation A1–A6, named restore D1–D4, absent restore X1–X4,
    message truth P1, retries R1–R5.
  - The writer mock adds two failure modes: silent, which exits 0 without
    saving, and wrong, which stores `Oxygen`. The reader mock can fail or
    return malformed output after a write.
  - Each row checks the hook status, the key, the exact single writer argv,
    and the record.
- **Kept unchanged:** the 117 existing cursor rows (names and intent), the
  byte-identical icons and fonts blocks, and `tests/test_module_cursor.sh`
  (`2601ab5a…535e`).
- **RED receipt (root, session 10038):** **153 passed / 20 failed**, exit 1,
  with failing labels exactly as the author expected; syntax mode 173 / 0.
  Log SHA-256 `4fddf84334a77dc3b63fe9d6fe6139775d1261a47af2a3974cbe9b404c5abc89`;
  manifest `9f03f5820ae976bc1a666dc5d51240cae91f0292ed66ff3d6a8a1f4abc151c6a`
  (417 files); RED production `module.sh` `7a0bb47b…cf5a`, `README.md`
  `63e6ef17…f0`.
- **Lifecycle evidence is mocked.** Its match with native behaviour rests on
  the probe and the primary source.

## GREEN and full suite (observed)

- **Freeze.** 417 files, manifest
  `c3d92b71eac09253f92626b596cfa699654b0c8e3d2c6a7d23ed2408681ff7d5`.
  - The tests are byte-identical to RED.
  - Changed from RED: cursor `module.sh`, cursor `README.md`, `plan.md` and
    `progress.md`.
- **Root runs** (private receipt `sync-fault/green-r1/root-result.json`):
  - the enclosure probe passed;
  - syntax mode: 173 / 0, exit 0;
  - focused run: **173 passed / 0 failed**, exit 0, session 94626.
- **Static checks (root).** `bash -n` passed on 134 shell entry points, and
  the scoped `git diff --check` passed.
- **Full isolated suite (root, session 50047).** **2,904 passed / 0 failed**,
  `FULL_SUITE_EXIT=0`. The module contract assertion passed: every module
  satisfies the contract and has a README. Log SHA-256
  `77248ba06ad38e3b76dab69b472146ce11d0292e6aabfebf305c45cc9a5d750f`.

## Limits

- **One read at one moment.** It cannot see durability (fsync), atomicity, or
  edits made between the write and the read.
- **Absent restore and system configuration.** If a system `kcminputrc` gains
  `cursorTheme` after activation, verification refuses. The record stays in
  its existing state, `active` or `activating`, and the user can then disown
  it.
- **One native fault class.** Only a directory without write permission over
  an existing writable file was observed. Not observed: ENOSPC, read-only
  mounts, ACLs, files not owned by the user, and other privilege contexts.
- **Isolation.** Namespaces and a private HOME do not isolate the host's
  `core_pattern`, so all faults were ordinary nonzero exits and permission
  bits, with no crash signals. Mode faults are qualified only for the
  unprivileged, isolated identity.
- **Out of scope.** Other KDE writers (theme, icons, fonts), live Plasma and
  next-login checks. No distro or module tuple is qualified.

## Recommendation

Close the cursor false-success finding within the limits above, and make a
scoped, reviewed local checkpoint as thiva2k. Include the cursor `module.sh`
and `README.md`, `tests/test_activation_look.sh` and this report. Do not push.

This closes one cursor recovery fix. It does not qualify a distro or module
tuple, does not verify live Plasma, and does not complete the cross-distro
milestone, which remains pending the user's review.

Process: the author applied `karpathy-guidelines`. No workload was run for
this report.
