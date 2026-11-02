# SSH key publication repair — validated checkpoint

## Scope and recommendation

Part B of the SSH writer repair stages newly requested identities privately inside
`.ssh`, validates both halves and their permissions, and preserves the encrypted-key
empty-passphrase rejection check. It publishes each final name through an exclusive
same-filesystem hard link, private half first. A losing invocation cannot overwrite
the winner. Public-half failure rolls back only a private name whose device/inode
still matches this invocation's staged file; replacement objects are preserved.

Cleanup is checked and removes only the invocation's stage. A complete published
pair survives cleanup or ownership-recording failure, remains unclaimed, and receives
recovery guidance. No engine, recovery helper, global cleanup mechanism, manifest
format or pinned-file writer changed.

RFC-0004 private-presence check convergence remains unchanged. A regular external
private-only identity is valid: direct install can refresh a missing/drifted pin
and succeed without generation/adoption. Verify/doctor explain that the public half
must be recovered before import, without introducing an unmanaged-state failure.
Public-only, linked or nonregular generation obstructions are preserved and refused
when installation reaches the generation branch.

Recommendation: accept this reviewed local checkpoint. Independent connected-code
review passed, and the coordinator's corrected full suite passed all 2,136
assertions. Together with Part A (`92df6f7`), this completes the scoped repair of
writer audit finding 2. Do not push: publication remains pending the user's full
milestone review. This is not clearance of all SSH behavior or the release.

## Accepted RED evidence

The original 39-assertion regression file was independently reviewed before production
changes. The coordinator's isolated RED run exited `1`: **108 passed, 35 failed**.
All 35 predicted new assertions failed, while four new controls and 104 existing
SSH assertions passed. Subsequent validation exposed a fixture classification bug:
the `private_link_fail` assertion failed before its intended publication boundary.
That original result does not establish the private-link regression. The controls
preserve complete external pairs, private-only identities with healthy or
never-installed pin state, and safe existing directory
permissions. The isolation probe exited `0` and confirmed the private source copy,
separate namespaces and synthetic Git index for 376 source files.

Receipts are under
`.local/state/atlas/ponytail-audit-20261102/ssh-key-fix/`:

| Evidence | SHA-256 or value |
| --- | --- |
| `focused-red.log` | `5c32b17f1003c8511cdd939998cf27039f2bde0f7f28dca4ff8ce1ffd61fdce6` |
| `focused-red.exit` | `1` |
| `probe-red.log` | `4ea564b05b37cc85e6b8ec06384804db3f5e4c6732a284f33f8425dcafa98d67` |
| `probe-red.exit` | `0` |
| Unchanged production module at RED | `ad7d968fe8537915d9d16539eb54e7df2bfb28edd6d873e7849f4dc334bbbca8` |
| Original `tests/test_ssh_key_writer.sh` | `701a26abf439f7d7c12f1f9bef4616b18ef0360c0f417c63437fbdd858473564` |
| Approved test-design matrix | `b90b906ee989789f01ea7e8938823fb7a6e1bac365dfc3e1f976aab4b8008710` |

Tests exercise actual runner skip/install/verify paths and conditional hook calls.
They use synthetic keys and isolated HOME, XDG, runtime and temporary paths, with
package, GitHub and network commands substituted. Deterministic command-boundary
interleavings model a winning and losing generator without sleeps, crash signals or
scheduler timing. Injected failures return ordinary nonzero statuses. Sibling key
and staging sentinels prove cleanup does not remove another invocation's objects.
No operator credentials, writable host configuration or desktop/session bus is used.

## First full suite and fixture correction

The coordinator's first full suite finished with **2,135 passed, 1 failed**, exit
`1`. The sole failure was `private_link_fail`; all 38 other new assertions and
existing assertions passed. The author and independent reviewer traced it to the
test's `private_*` no-generation classifier, which unintentionally included the
publication-failure fixture. Its keygen shim exited `97` before the intended
`ln` injection. The required injection marker was absent, so the assertion correctly
failed. This classification overlap was missed during author and independent review.

The authorized correction replaces that wildcard with the six explicit external
private-key fixture names. It changes no assertion, fault marker or production
behavior. The corrected test SHA-256 is
`0f13367086646fc1b9dc2c295727368d241d1ef70d57b7b523d52c1bddf62634`.
All 39 assertions remain. The original RED and failed full-suite receipts are
preserved; neither is relabeled GREEN.

First suite receipts:
`.local/state/atlas/ponytail-ssh-key-suite-20261102/full-suite-r1.log`
(SHA-256 `a4f15dc3752b690ff9850e58b962cc9a75bb2223d59b90b464951aa79394af35`)
and `full-suite-r1.exit` (`1`).

## Corrected RED and final GREEN

The coordinator reran the 39 corrected new assertions against the unchanged old
module (`ad7d968f…`). Corrected RED exited `1` with **4 passed, 35 failed**,
including the repaired private-link case. The 104 existing assertions were not
repeated in that focused run. Its preserved receipt is
`.local/state/atlas/ponytail-audit-20261102/ssh-key-fix/r2/focused-red.log`,
SHA-256 `ccf9c34a532efd497c21b1159d458579644ac18116837538cb4b2dbc3f07063e`;
`focused-red.exit` records `1`. The corrected RED source manifest binds the old
module and the corrected test hash listed below.

The final full suite started at `2026-11-02T17:29:46Z` and completed with
**2,136 passed, 0 failed**, `FULL_SUITE_EXIT=0` and saved terminal status `0`.
All 39 new cases are individually `ok` at log lines 2166–2204, including
`private_link_fail` at line 2194. The separate isolation probe exited `0` and
confirmed a private writable source copy, isolated namespaces and a synthetic
Git index with 378 files.

Final receipts are under
`.local/state/atlas/ponytail-ssh-key-suite-20261102/r2/`:

| Receipt | SHA-256 or recorded value |
| --- | --- |
| `full-suite-r1.log` | `81fdcc84dc1d855a2c6c4cae101e2df0894f02551c382d7cbedc348cb7e8c210` |
| `full-suite-r1.exit` | `0` |
| `full-suite-r1.started` | `2026-11-02T17:29:46Z` |
| `probe-r1.log` | `7783c263ad5821b8105e42089cd06d98f20da83a56799f9f185bf7bcf3fe3ca9` |
| `probe-r1.exit` | `0` |
| `snapshot-r1.sha256` | `7e8caba0dcc1acd584b3469ddb303490ce6aa99e6432f09df2c0c220369ec4b9` |

The preparation receipt records successful syntax checks and exact 378-file source
membership. Its `PREPARED_NOT_EXECUTED` state describes preparation time; the saved
terminal receipts establish subsequent execution. The enclosure provided separate
user/PID/network/IPC/UTS namespaces, read-only `/usr` and source, and private tmpfs
HOME, XDG, work, runtime, temporary and shared-memory paths. The synthetic Git index
excluded real `.git`, `.local` and `.superpowers` data. No writable host mount,
operator credentials or desktop/session bus was available.

## Validated source binding

- `modules/core/ssh/module.sh`:
  `67cdfbfec86c732f0520e647bc4eca3f0c935ab3a330fd70efc569347bd3e7a8`.
- `modules/core/ssh/README.md`:
  `1ea608c374290febf3ff2cd10c695b25bbb5e16be125c5f2dd1218e5555710d7`.
- Corrected regression tests:
  `0f13367086646fc1b9dc2c295727368d241d1ef70d57b7b523d52c1bddf62634`.

Current module, README and corrected test hashes match the executed `source-r1/`
copy and its source manifest. Production and README did not change between the
failed first suite and final GREEN; the only code/test change was the one-pattern
fixture correction. The author read the saved receipts without launching workloads.
This report adds completed evidence to the snapshot's earlier pending report;
the coordinator owns the checkpoint commit. See the [independent review](2026-11-02-ssh-key-review.md)
for connected-code coverage and its limits.

## Limits and remaining milestone work

Two filenames cannot be published atomically together. An abrupt stop between
links can leave an unclaimed private half; a later stop can leave a complete
unclaimed pair or a private stage. A leftover stage never establishes ownership.
The repair does not promise power-loss durability or protection against malicious
same-UID ancestor replacement; the existing global cleanup boundary is unchanged.

Same-filesystem hardlink support is required; unsupported publication fails with
no overwrite fallback. Native home-filesystem support and security labels still
need real platform qualification. These fixtures do not establish distro support.
Concurrent arbitrary manifest import/registration remains outside this repair.
Audit finding 14 (GitHub lookup/JSON handling) and finding 20 (unmanaged verification
behavior) remain open; informational missing-public guidance does not repair the
existing tool or directory-permission checks covered by finding 20.
The full newcomer journey, remaining repository audit work and final Cloudflare
security audit remain separate milestone work.
