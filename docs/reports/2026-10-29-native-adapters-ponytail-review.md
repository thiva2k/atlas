# Independent Ponytail review: native package adapters

Date: 2026-10-29. Reviewer: `/root/native_ponytail_review`, independent of the
implementation author. Method: `~/.codex/skills/ponytail-review/SKILL.md`.

Status: **PASS after repair**, with no unresolved findings in this scoped review.
This is not distro qualification, a final security audit or publication approval.

What this change does: Atlas gains native package presence, file-owner and
installation helpers for detected Fedora, Debian and Ubuntu layouts. Queries
distinguish absence from errors, and package transactions invalidate both the
new and legacy presence caches without changing module ownership.

## Finding resolved after review

1. **A query can run past its advertised timeout** (`internal/os.sh:192`).
   - **What this is:** The capture helper runs every native query through
     `timeout 15` to stop a stalled package query.
   - **Problem:** This sends SIGTERM but has no forced-stop deadline. A child
     that ignores SIGTERM remains running, so the helper does not return the
     promised query error and cannot finish cleanup. I reproduced this with
     the actual capture helper and a synthetic child: both helper and child
     were still alive 17 seconds after the child initialized.
   - **Fix:** Applied `timeout --kill-after=2s 15s`, documented the 15+2-second
     termination window, and added a real TERM-ignoring child regression. The
     earlier fixture that exits 124 tested status handling, not termination.
     Independent verification of the repair is recorded below.
   - **If we skip it:** The prior implementation lets a stuck query stall an
     Atlas check or installation indefinitely despite the documented limit.

The reproduction used only a reviewer-created Python process and scratch files.
No package manager or native database was touched. At 17 seconds I explicitly
killed the fixture child and waited for the capture invocation; it then recorded
command status 137. The process session completed with exit 0. Scratch evidence
is `/tmp/atlas-native-timeout-review.A2NSe6/` (`ignore-term.py`, child PID and
capture result). No reviewer workload remains running.

## Review scope and evidence

Read the complete `internal/os.sh` diff and current implementation, including
the shared `os::pkg_cache_flush` change; read all of `tests/test_os_native.sh`.
Traced current callers through repository searches and the runner's module
subshell model. Current production modules still use the legacy helpers; this
increment enables no module tuple or ownership migration. Read the API guide,
implementation brief/report, focused real-backend report, AGENTS, architecture,
conventions, module authoring, contribution guide and RFC-0039/RFC-0028.

Expected load is one user's workstation operation over the module-selected
package set. Presence caching is bounded by that set; inventories and file-owner
results are intentionally uncached. The larger RPM file-header scan is limited
to a negative owner query and addresses the actual inconsistent-index result.
No unrelated framework, persistent cache or database repair was introduced.

No other concrete defect was established in the reviewed snapshot. Checked:

- Input validation, quoted command arguments and stdout/error contracts.
- Complete inventory validation, malformed records and NUL rejection;
  RPM name/architecture handling and dpkg native/qualified/`all` matching.
- Dpkg transitional states, error flags, exact owner-path parsing and rejection
  of multiowner/diversion/missing-list-warning results.
- RPM negative-owner header crosscheck and preservation of final symlink/native
  path semantics. The recorded alias probes do not justify new normalization.
- Separate native/legacy maps, no error-as-absence cache, prerequisite rechecks,
  sibling isolation and both directions of transaction cache invalidation.
- Direct root/sudo invocation, missing-tool and failed/partially successful
  transaction paths, with no repository/signature/configuration policy changes.
- Explicit capture status, allocation/read/NUL/size/cleanup failure handling,
  POSIX file-limit units, and preservation of existing module EXIT traps.

The implementer's scoped log `/tmp/atlas-native-final-focused.log` currently
ends with **266 passed, 0 failed**; I inspected that log but did not rerun or
claim authorship of those checks. The independent execution in this pass was
the concrete timeout reproduction above. Full-suite and actual API distro
validation remain the parent's tracked gates.

Snapshot reviewed before repair:

```text
03ec9bed5cc242b6daa1d42647e1d9d7c8fcdae5dd0c50244503b295d5e6a240  internal/os.sh
f104aa09206f31684a22f73959faec0febfae9668e0c2ec11e7a4ed24efa300e  tests/test_os_native.sh
4d08eb212c81177d0a116d1c730e2423dbf202b37e73c7e7ad1380da6dfebde6  docs/native-package-api.md
```

## Independent repair verification

Compared the author's isolated pre-fix source with current `internal/os.sh`:
the only production difference is the addition of the two-second forced-kill
grace to the existing 15-second query timeout. Read the entire new
`tests/test_os_native_timeout.sh` and revised limit documentation. The test uses
an external Bash query that ignores TERM, an outer watchdog for the old code,
and a real process-group termination check; it does not substitute a fabricated
timeout return status. It requires public API result 2, empty partial stdout,
capture-directory cleanup and preservation/execution of the module EXIT trap.
It distinguishes a terminated zombie awaiting init reaping from an executing
query and does not claim to reap a process it does not parent.

I independently ran that regression in the sourced harness: **1 passed,
0 failed**, process exit 0. Log:
`/tmp/atlas-native-timeout-independent-green.log`. No reviewer process remains
running. I also inspected the author's pre-fix RED log (**0 passed, 1 failed**)
and post-fix scoped log (**267 passed, 0 failed**); those are author evidence,
not my independent executions. Whitespace checks passed. The final repository
suite remains managed and checked by the parent/implementer.

Timeout-repair production/test hashes (superseded by the NUL-check follow-up below):

```text
5e0baff1d5da41028443986ec22b84452b095a9ae582306bbf0e3939fba33459  internal/os.sh
f104aa09206f31684a22f73959faec0febfae9668e0c2ec11e7a4ed24efa300e  tests/test_os_native.sh
2db1a46c24766d31df70c353ea692a5f8e84621393f3f875f8b5dcf99a31c184  tests/test_os_native_timeout.sh
0dff8c1ca06996f9612406ee27f86ab597a96788abdab09a82dcb8b86454b4c1  docs/native-package-api.md
```

## Coreutils-only NUL-check follow-up

The parent's real Fedora minimal-image run found that `cmp` was unavailable,
so detection failed before the API matrix could run. I independently reviewed
the narrow repair in both the detector and native capture helper: count bytes
after removing NULs with `tr -d '\000' | wc -c`, require a decimal count and
compare it with the measured file size. Removing only NULs preserves that size
exactly when no NUL exists. Each pipeline explicitly enables `pipefail` inside
its command substitution, so a producer failure cannot be hidden by a successful
counter or by the caller's shell settings.

The detector retains its existing size/line bounds. Capture retains its
per-stream size checks, private files, cleanup and repaired timeout. Read,
`tr`, `wc`, malformed-count and unequal-count failures return the existing
detector failure or native error result; no partial captured value is published
on failure. This removes the `cmp` dependency without adding a parser or runtime
framework. The timeout finding remains resolved.

I read the new detector/native regressions and independently ran **22 focused
cases, 0 failures**, exit 0. These cover valid input without `cmp`, NUL input,
failing/malformed `wc`, `tr` failure and capture read failure. Two extra
conditional-call probes disabled the caller's `pipefail`, then made `tr` or
`wc` emit the complete correct data before returning failure; both returned
error 2, preserved the unpublished output variables and removed capture files.
Log: `/tmp/atlas-native-no-cmp-independent-review.log`. The log's deliberate
broken-pipe diagnostics come from invalid counter fixtures and are expected.
No reviewer process or scratch capture remains active.

I also inspected the author's RED summary (**216 passed, 10 expected failures**)
and focused GREEN summary (**278 passed, 0 failed**), without claiming those
executions as independent runs. No new review finding was established. The
parent will rerun actual APIs on all four distro userspaces against the final
source; earlier distro evidence does not qualify this repaired snapshot.

NUL-check repair hashes (superseded by the signing-key follow-up below):

```text
1535b872b3a058dd7aa357e38968c645cc20a99d7687d1824cce24f386ad0be1  internal/os.sh
53f3b8d56ced1dd1557fcf5c1fe7e22e35ada7d993474886cd90ba4fe4980e60  tests/test_os_native.sh
691a8c0384cae207bc8b3534cb1da9c40428e4c8a677be2725efc51715018f62  tests/test_os_platform.sh
2db1a46c24766d31df70c353ea692a5f8e84621393f3f875f8b5dcf99a31c184  tests/test_os_native_timeout.sh
0dff8c1ca06996f9612406ee27f86ab597a96788abdab09a82dcb8b86454b4c1  docs/native-package-api.md
```

## RPM signing-key inventory follow-up

The parent's [r2 actual API report](2026-10-29-native-api-query-r2-validation.md)
records the precise Fedora failure: platform selection and capture succeeded,
but the clean 147-row inventory ended with `gpg-pubkey<TAB>(none)`. The prior
parser rejected that legitimate signing-key pseudo-package. Debian/Ubuntu's
114 passing assertions and Fedora's 26 failures belong to the older r2 hash;
they are not qualification of the repaired source.

I compared current production code with the preserved r2 source and confirmed
that the entire production delta is the narrow RPM inventory exception.
Package-name validation is retained. Architecture `(none)` is accepted only
when the name is exactly `gpg-pubkey`; the row remains represented in the map,
so key presence is not silently turned into absence. Duplicate key rows still
establish boolean presence. Ordinary packages with `(none)` and malformed key
architectures fail with 2. The owner parser is unchanged and still rejects
`(none)` as evidence of file ownership.

Read the eight new cases and independently ran them: **8 passed, 0 failed**,
exit 0. They cover healthy/absent targets and ordinary ownership in a mixed
package/key inventory, key presence and duplicate keys, rejected ordinary
`(none)`, malformed key architecture and rejected pseudo-key ownership. Log:
`/tmp/atlas-native-key-independent-review.log`. The author's RED **3/5** and
GREEN **8/0** logs were inspected separately. No reviewer process remains active.

The API documentation correctly limits this result to native package presence;
it proves neither key trust nor Atlas ownership. It also retains the existing
cache rule: a caller that queries key presence must invalidate after every
attempted key import, including failure. Repository search confirms existing
modules do not query `gpg-pubkey` or call the new presence API, so this repair
does not introduce a stale-key query in an existing import path. No import or
module code was changed.

Root confirmed production and API documentation were frozen at the hashes below.
No concrete defect was found in this follow-up. The final four-distro API rerun,
full suite and later transaction/module qualification remain parent-owned gates.
The earlier timeout finding remains resolved.

Current reviewed hashes:

```text
94fd81ddb40647604bc91366379067035ca90f45105a9179aa4b335b95d2bf07  internal/os.sh
a2bf60520f6c6d92172a569cd792cf05b0bc726206fa3dacbea1ac53deeec405  tests/test_os_native.sh
691a8c0384cae207bc8b3534cb1da9c40428e4c8a677be2725efc51715018f62  tests/test_os_platform.sh
2db1a46c24766d31df70c353ea692a5f8e84621393f3f875f8b5dcf99a31c184  tests/test_os_native_timeout.sh
51c246f844d3fe1dfb84554c1a1981d9fb11fde2119834f6b01ac66a0c48dcbe  docs/native-package-api.md
```

Not checked: execution of the new APIs on real distro userspaces, actual
root/sudo package installation, bootstrap or module lifecycle qualification,
desktop behavior and the final security audit. No production/test changes,
credential access, host transactions, commits, publishing or external uploads
were performed by this review.

Verdict: Ship.

This verdict covers the implementation review increment. Actual API/distro,
full-suite and module qualification gates remain tracked by the parent; no
unresolved code-review finding remains.
