# Native package adapter engineering report

Date: 2026-10-29. Status: RPM signing-key record repair validated locally; independent review and fresh actual API runs pending.
Authority: accepted RFC-0039, RFC-0028 and the
[implementation brief](2026-10-29-native-adapters-brief.md).

## Changes and boundary

- `internal/os.sh`: adds native presence, owner and installation APIs; preserves
  the legacy RPM helpers and platform detector. The existing shared flush now
  clears both independently maintained presence maps.
- `tests/test_os_native_timeout.sh`: real TERM-ignoring query regression, with
  bounded watchdog and fixture process-group cleanup.
- `tests/test_os_native.sh`: external-command fixtures and private fixed-path
  database overrides; no host package manager is invoked. Covers tri-state
  results, malformed output, capture faults/bounds, architecture, privilege,
  native/legacy cross-invalidation and sibling/cache isolation.
- `docs/native-package-api.md`: new API contract, limits and qualification caveats.
- `docs/architecture.md` and `docs/module-authoring.md`: update implementation
  status and link the API contract, preserving earlier preflight/SSH changes.
- This report. No module, bootstrap, tuple, ownership marker or runtime
  dependency/framework changes. No commits or pushes.

The adapter selects only validated mutable Fedora→RPM/DNF and
Debian/Ubuntu→dpkg/APT. Inventory parsing is fresh on a presence-cache miss and
for every owner query; errors, inventories, ownership and health are not cached.
Prerequisites are rechecked before cached presence answers. Only final 0/1
presence is memoized by platform tuple and exact request.

All install names are validated before the transaction. Native install clears
both maps before checking transaction prerequisites and immediately after an
attempt, including failures that change package state. Root runs directly;
non-root uses ordinary sudo. Backend stdout goes to stderr; no signature,
repository, configuration-replacement, rollback or repair flags were added.

## Design evidence and limits

Context7 GNU Bash documentation confirms `ulimit -f` uses 1024-byte blocks
normally and 512-byte blocks in POSIX mode. Capture explicitly disables POSIX
mode in its child before applying a fixed file-size limit and disables core
dumps. It preserves the module's EXIT trap and removes staging explicitly.
Queries send termination after 15 seconds and force-kill after a two-second
grace (`timeout --kill-after=2s 15s`), subject to ordinary process scheduling,
not an absolute wall-clock guarantee. Limits are 8 MiB per stream, 100,000 package rows and
4096 bytes per row. NUL, warnings, malformed/truncated data and
allocation/read/cleanup failures return 2 without leaking partial stdout.

Context7 DNF5 documentation confirms NAME.ARCH matching precedes NAME and
`install-n` was removed. Syntax validation therefore cannot guarantee literal
DNF name selection. RPM presence compares exact NAME; reviewed module-local
install mappings and post-install validation remain necessary.

Fresh [owner metadata probes](2026-10-29-native-owner-probes.md) established:

- dpkg missing/unreadable file-list metadata can leave inventory clean but
  produces extra diagnostics during owner search. Absence requires only the
  exact expected no-path stderr, so those warnings/errors are rejected.
- Removing RPM Basenames index entries can leave inventory clean and owner
  search misleadingly negative. Only after a clean negative owner result, the
  adapter checks exact paths from `rpm -qa --qf '[%{INSTFILENAMES}\n]'`. A
  matching header path returns 2. This uncached file scan has a separate
  **64 MiB per stream / 1,000,000 file rows / 4096 bytes per row** bound;
  package inventory bounds do not constrain a normal larger file inventory.
- RPM `/bin/bash` remains owned in the tested damaged-index case; a dot-parent
  negative diagnostic differs from the supplied path and is rejected. A final
  unowned symlink remains unowned. No new path normalization or final-symlink
  dereference was added, and no generalized alias or database-integrity proof
  is claimed.

The dpkg inventory includes Architecture explicitly alongside binary identity,
status and error flag. Qualified presence compares the package part and
Architecture, so normal unsuffixed `bash` satisfies `bash:amd64` on amd64.
Unqualified presence filters foreign-only records and permits native or `all`.

## RED evidence

Initial new-API RED run against unchanged production APIs: **0 passed, 110
failed**, with missing native APIs (exit 127). Log: `/tmp/atlas-native-red.log`.
Owner fixture statuses/stderr were then separated from inventory statuses so
healthy-inventory + negative/error-owner branches are actually exercised.

Review regression RED replay for qualified dpkg used an isolated pre-fix copy
in `/tmp/atlas-native-qualified-before.sh`, never reverting shared production:
`dpkg/qualified_native status=1 expected=0`.
Log: `/tmp/atlas-native-qualified-red.log`.

Focused test command:

```bash
ATLAS_ROOT="$PWD" ATLAS_STATE_DIR="$PWD/.local/state/atlas" bash -c '
  source tests/lib/assert.sh
  ATLAS_TESTS_PASS=0 ATLAS_TESTS_FAIL=0
  for test_file in tests/test_os_native.sh tests/test_os_native_timeout.sh \
    tests/test_os.sh tests/test_os_dnf.sh \
    tests/test_os_pkg_cache.sh tests/test_os_platform.sh \
    tests/test_platform_preflight.sh tests/test_modules.sh; do
    ATLAS_MODULES_DIR="$ATLAS_ROOT/modules"; export ATLAS_MODULES_DIR
    source "$test_file"
  done
  printf "== %s passed, %s failed ==\n" "$ATLAS_TESTS_PASS" "$ATLAS_TESTS_FAIL"
  [ "$ATLAS_TESTS_FAIL" = 0 ]'
```

## Validation checkpoint

- Intermediate focused native matrix: **158 passed, 0 failed**.
- Intermediate scoped native/legacy/platform/preflight/module-contract run:
  **262 passed, 0 failed** (`/tmp/atlas-native-focused.log`).
- Final focused run: **266 passed, 0 failed**, including **173 native API
  assertions**; exec `39278` completed with exit 0.
  Log: `/tmp/atlas-native-final-focused.log`.
- `bash -n internal/os.sh`, `bash -n tests/test_os_native.sh` and
  `git diff --check`: exit 0 before final focused validation.
- Pre-review full suite: **1600 passed, 0 failed**, exec `60427` completed
  with exit 0; log `/tmp/atlas-native-final-full.log`. No live test handle remains.
- Independent review confirmed that the prior TERM-only timeout left a real
  TERM-ignoring child executing beyond 17 seconds. The real-process regression
  against isolated pre-fix `/tmp/atlas-native-timeout-before.sh` failed as
  intended: **0 passed, 1 failed** (`/tmp/atlas-native-timeout-red.log`). Its
  20-second watchdog explicitly killed the fixture group and reaped its worker;
  no executing query or worker remains from RED exec `52223`.
- The minimal fix adds `--kill-after=2s` to the 15-second deadline. The regression
  checks API result 2, no partial stdout, staging cleanup, preservation of the
  module's EXIT trap and no executing query. A killed orphan may briefly remain
  a zombie awaiting the container init's reaper; the test does not claim it can
  reap a process it does not parent. The post-fix focused matrix passed
  **267 assertions, 0 failed**, including
  the actual TERM-ignoring query. Log: `/tmp/atlas-native-postreview-focused.log`;
  exec `31265` completed. The shell display wrapper ended with a no-match
  `rg` status 1; the test harness itself completed successfully with 267/0.
  Context7 GNU timeout documentation confirms that kill-after starts after
  the initial termination signal and that forced KILL is status 137.
- Final post-review full suite: **1601 passed, 0 failed**, exec `23401` exit 0.
  Log: `/tmp/atlas-native-postreview-full.log`. Final scoped matrix has
  **174 native assertions** within 267 total. No live test handles remain.
- Final `bash -n` on `internal/os.sh`, `tests/test_os_native.sh` and
  `tests/test_os_native_timeout.sh`, plus `git diff --check`: exit 0.

## Actual API snapshot and minimal-image repair

The [actual API query report](2026-10-29-native-api-query-validation.md) records
**114 passed assertions** across Debian13, Ubuntu24.04 and Ubuntu26.04 for the
previous `internal/os.sh` SHA256
`5e0baff1d5da41028443986ec22b84452b095a9ae582306bbf0e3939fba33459`.
Those results remain valid only for that snapshot. Fedora44 official minimal
lacked `cmp`, so platform detection failed before any Fedora API matrix case;
there is no Fedora API qualification from that run.

The root-approved repair removes `cmp` from the detector and native capture
NUL checks. Both now measure `tr -d '\000' | wc -c` under explicit `pipefail`,
require a valid decimal count and compare it with the already measured file
size. Removing only NUL bytes preserves the byte count exactly when none exist.
`tr`, `wc`, input read or count-format errors fail closed. Capture limits,
private paths, output handling, legacy results and transaction code are unchanged.
No `cmp` package or replacement binary was installed.

Before implementation, new missing-`cmp`, failing/malformed `wc` and detector
`tr`-failure cases produced **216 passed, 10 failed** against the prior code
(`/tmp/atlas-native-no-cmp-red.log`, exec `52164`, exit 1). Existing native NUL,
read and `tr` failure cases remain; a release-file NUL regression was added.
The post-repair focused run passed **278 assertions, 0 failed** (exec `19494`,
exit 0), log `/tmp/atlas-native-no-cmp-focused.log`. Syntax checks for
`internal/os.sh`, `tests/test_os_platform.sh`, `tests/test_os_native.sh` and
`git diff --check` passed. Final full suite: **1612 passed, 0 failed**
(exec `71777`, exit 0), log `/tmp/atlas-native-no-cmp-full.log`.
No live process handle remains. The final syntax and whitespace checks were
repeated after report completion and passed.

NUL-check repair snapshot SHA256 for `internal/os.sh` (before the key-record repair):
`1535b872b3a058dd7aa357e38968c645cc20a99d7687d1824cce24f386ad0be1`.

Context7 GNU coreutils documentation confirms that `wc -c` counts bytes and a
single count is emitted without leading spaces. No parser/runtime framework or
new package dependency was introduced.

## Fedora RPM signing-key record repair

The [r2 actual API report](2026-10-29-native-api-query-r2-validation.md) preserves
**114 Debian/Ubuntu passes and 26 Fedora assertion failures** for the previous
`1535b872b3a058dd7aa357e38968c645cc20a99d7687d1824cce24f386ad0be1`
snapshot. Detection and bounded capture succeeded on Fedora after the NUL-check
repair. Inventory then rejected the legitimate final row `gpg-pubkey\t(none)`.
This explains why healthy Fedora native queries returned 2 while legacy owner
queries succeeded. These are previous-snapshot results, not current qualification.

The root-approved repair accepts `(none)` only for exact `gpg-pubkey` inventory
rows. It retains those records, so querying key presence returns 0 when present;
normal multiple-key rows also establish presence. Ordinary packages with
`(none)` or malformed key architecture still return 2. File-owner parsing stays
strict: a pseudo-key with `(none)` cannot establish ownership of a file.

Key-package presence proves neither cryptographic trust nor Atlas ownership.
Callers that query it must flush presence caches after every attempted key
import, including failure, under the existing direct-mutator rule. Existing
signing-key modules do not query pseudo-key presence, and no import/module code
was changed.

Before implementation, eight targeted tests produced **3 passed, 5 failed**
(`/tmp/atlas-native-key-red.log`). After the narrow repair all **8 passed**
(`/tmp/atlas-native-key-green.log`). Cases cover mixed bash/key inventories,
healthy target/absence/owner, key presence/multiplicity, ordinary `(none)`,
malformed key architecture and rejected pseudo-key ownership. The complete
focused matrix passed **286 assertions, 0 failed** (exec `33784`, exit 0;
`/tmp/atlas-native-key-focused.log`). Syntax checks of the changed production
and test files and `git diff --check` passed. The final full suite passed
**1620 assertions, 0 failed** (exec `62331`, exit 0), log
`/tmp/atlas-native-key-full.log`. No live process handle remains. Final Bash
syntax and whitespace checks were repeated after updating this report and passed.

The existing actual Fedora `fedora44-focused-v2.log` recorded 25,135
INSTFILENAMES path rows / 746,438 bytes and no non-path rows for both native and
indexless databases. Thus the new inventory exception does not require a broader
header-list parsing allowance in the observed image; no extra probe was run.

Frozen repair `internal/os.sh` SHA256:
`94fd81ddb40647604bc91366379067035ca90f45105a9179aa4b335b95d2bf07`.

## Recommendation and remaining gates

The key-record repair passed independent review. A refreshed source bundle at
the frozen hash above passed [155 actual query assertions on all four images](2026-10-29-native-api-query-r3-validation.md).
[Real package and privilege validation](2026-10-29-native-api-transaction-validation.md)
also passed: 80 normal assertions, 18 APT partial-failure assertions and four
policy-failure checks. Root inspected both the final transaction report and
parsed receipts. The real DNF partial-mutation case remains untested, as that
report explicitly records.

The reviewed native-adapter increment is ready for bootstrap and module
integration. Module lifecycle/recovery, bootstrap, applicable booted-system and
desktop qualification remain separate gates. No module compatibility tuple or
whole distribution support is qualified by this change. Metadata checks are
practical native-query guards, not a general database-integrity verifier.
