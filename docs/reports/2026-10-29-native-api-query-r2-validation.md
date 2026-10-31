# Actual native API queries — r2 results

Date: 2026-10-29. **Current snapshot passes Debian13 and both Ubuntu query
matrices (114/114), but Fedora44 has 26 failing assertions. Do not proceed to
metadata/transaction stages or claim all-four adapter qualification.**

## Snapshot and execution

Executed after root's explicit r2 query go, following independent repair review
and the recorded full suite. Unchanged production bytes were copied/sourced
inside new rootless no-network containers; no helper/backend/path overrides.

```text
1535b872b3a058dd7aa357e38968c645cc20a99d7687d1824cce24f386ad0be1  internal/os.sh
46d4d28e2a6aca680db707c62d356a63bd56aa8c2015a3dd3cc79987f6caed81  internal/log.sh
ac9b646413ec88c9a9274969449b0825f1b5f75689248386a5391a45b45a5c55  internal/error.sh
e30268cf13c5cc1befb5dd139363d89a1bf49a2274e8074ba54e681f69d6d465  run-host.sh
332bcf10e4471e76fdb4fad98fc6af14208a8ae0deb0efb744e815a2b985308d  bundle/run-inside.sh
```

All four root and UID65534 sections printed the expected production hash. The
[staged r2 plan](2026-10-29-native-api-query-r2-plan.md) documents differences
from r1: separate run identity/source snapshot and printed DB restoration digests.
[r1 evidence](2026-10-29-native-api-query-validation.md), scripts/logs/containers
were preserved; r1 passes are not counted as current-snapshot results.

Commands used the r2 host runner's `query` stage for `fedora44`, `debian13`,
`ubuntu2404`, `ubuntu2604`, at most two concurrently, with
`ATLAS_API_REVIEW_CLEARED=1`. Existing official digest-pinned images were used
with `--pull=never`, network none, no-new-privileges, pids limit256, no mounts,
no host network and no privileged flag. No package transaction, metadata fetch,
repository/image download or host package/service change occurred.

## Counts and outcomes

| New container suffix under `atlas-api-20261029-r2-` | Root | UID65534 | Total | Host runner exit |
| --- | --- | --- | --- | ---: |
| `fedora44-query` | 9 pass / 15 fail | 6 pass / 11 fail | 15 pass / 26 fail | 1 |
| `debian13-query` | 21/21 pass | 17/17 pass | 38/38 pass | 0 |
| `ubuntu2404-query` | 21/21 pass | 17/17 pass | 38/38 pass | 0 |
| `ubuntu2604-query` | 21/21 pass | 17/17 pass | 38/38 pass | 0 |

Total155 assertions:129 marked pass,26 failed. Fedora's expected-error assertions
can match coincidentally while healthy queries also return2; they do not prove
that the intended corruption/index path was reached. Do not treat its15 passing
assertions as an independently qualified Fedora native matrix.

Debian/Ubuntu all exercised actual present0/absent1/no stdout, unique bash owner,
unowned plain/space/colon/final-symlink paths, glob refusal2, dpkg merged-/usr
path semantics, multiowner directory2, qualified libc6, zero-argument install2,
root corruption2/no-error-caching/recovery0, missing bash-list owner2/recovery0,
and UID65534 missing-sudo2 with cache clearing. Exact cases/output are in the
per-target logs. These are actual API results, with native synthetic metadata
faults confined to the newly owned query containers; not real package failures.

## Fedora failure, preserved verbatim

The missing-cmp platform blocker from r1 is repaired: both current Fedora
platform cases returned0 and `fedora<TAB>44<TAB>x86_64<TAB>mutable` newline.
Healthy native API calls then returned2 with **empty stdout and stderr**, for
root and UID65534. Representative exact logged case:

```text
CASE present-first
EXPECTED_RC=0
RC=2
STDOUT
STDERR
RESULT=FAIL
```

All failing labels and actual statuses (no output/diagnostic in these cases):

| Label | Expected | Actual | Context |
| --- | ---: | ---: | --- |
| present-first / present-repeat | 0 | 2 | root and UID65534 |
| absent-first / absent-repeat | 1 | 2 | root and UID65534 |
| owner | 0 | 2 | root and UID65534 |
| unowned-plain / unowned-space name / unowned-colon:name | 1 | 2 | root and UID65534 |
| unowned-final-symlink | 1 | 2 | root and UID65534 |
| merged-alias / dot-parent-alias | 0 | 2 | root and UID65534 |
| recovered-query-without-flush | 0 | 2 | root |
| inconsistent-index-bin-alias | 0 | 2 | root |
| inconsistent-index-unowned-link | 1 | 2 | root |
| index-recovered-owner | 0 | 2 | root |

Both actual native and legacy cache maps were empty when printed after the
initial presence/absence cases. The legacy owner worked in both contexts:
status0 and `bash-5.3.9-3.fc44.x86_64` newline, no stderr. Thus the healthy failure
is specific to the new native query path and is not resolved by the platform
repair. The exact internal failing operation is not established by this run;
root/implementer were notified, without production or harness adjustments to
turn these failures into passes.

Fedora UID65534 native install returned2 as expected, but the actual diagnostic
was **no-new-privileges**, not missing sudo or sudoers denial:

```text
sudo: The "no new privileges" flag is set, which prevents sudo from running as root.
sudo: If sudo is running in a container, you may need to adjust the container configuration to disable the flag.
```

The API logged the attempted action/failure and both maps were empty afterward.
This proves handling of that specific privilege execution failure only; no DNF
transaction or normal authorized/denied sudo behavior was exercised. Debian and
Ubuntu correctly reported missing sudo instead.

## Restoration receipts

Each root section printed and compared native database before/after digests
immediately after basic corruption recovery and again after the owner fault
fixture. Both comparisons succeeded on every target:

| Target | Equal pre/post SHA256 |
| --- | --- |
| Fedora44 RPM DB | `47d2c4ab83b526a283e96b62862883f1621b28f296ac51da508cba5b30625fff` |
| Debian13 status | `9787551c4f5aef2fc1b41d33805c9f8d63a6688be4c1eeb2d3951f32e0952bbf` |
| Ubuntu24.04 status | `2a15ffae5c7538bd7cbf0d30fd45ba6304719b8bce916c8a1d7ab7899e4f2c7f` |
| Ubuntu26.04 status | `80e5a1dd88a53028ead1a45eaecae2830831d8ad6fbfd27144f5f031d6ef7210` |

Fedora's copied index fixture baseline matched and its API cases ran; synthetic
native DB changes were restored even though assertions failed. The dpkg list
files were restored from saved `cp -p` backups. No retained r1 or raw-backend
qualification-container database was altered.

## Logs and authoritative final state

Scratch: `/tmp/atlas-native-api-validation-20261029-r2/`. `logs/summary.json`
contains parsed counts and digests; full exact streams remain authoritative.
Per-target case logs:

```text
b1c306c1df705e9afbf6c6e66793d4997761fb6a37df012a1a259b6957cc39be  logs/fedora44-query.log
b15e9dc2d3843d85a26ece2ab04ad79decd554ac347f1eeeef2f23802d6ff939  logs/debian13-query.log
19a9a08b88e6abe920e43f2e902a28726cc19ce1f7bae2b6c886c40f5c942939  logs/ubuntu2404-query.log
5bb60959069ff67e54f653c43e2e30319ff0cff3c46f252a44c75d13796e5f7b  logs/ubuntu2604-query.log
```

Host wrapper logs alongside these contain creation/source/stop receipts. Sessions
62804(Fedora),5364(Debian),76459(Ubuntu24) and92066(Ubuntu26) completed; no live
process/tool handle remains. Final read-only Podman state confirmed all four
r2 query containers `exited` / `Exited (137)`, matching config prefixes
`10c7d78e3a35`, `e94e0ef01400`, `d9b8c34d61a9`, `febc1a2eec1f`.

Container exit137 is the controller-stopped `sleep infinity` keepalive. API exec
outcomes are separately recorded in the count table (root/user Fedora1, all
Debian/Ubuntu0). Do not interpret keepalive137 as API timeout or incomplete DB
restoration. Resources were retained, with no unrelated cleanup.

## Next gate

Diagnose the actual Fedora native-query failure, reproduce it in regression
tests, review any repair, then rerun the current reviewed matrix with separate
run identity. Do not infer root cause from this report's failure location alone.
No metadata/network/transaction stage is authorized by these results. Successful
transactions and cross-invalidation, final security audit, bootstrap and module/
booted-desktop qualification remain future gates; no support tuple is enabled.

## Authorized follow-up diagnosis: legitimate RPM signing-key row

After the four matrix runs, root authorized narrow read-only diagnosis in the
known stopped r2 Fedora container. Its stopped state/config ID was revalidated;
only its known keepalive was explicitly started for the diagnostic and stopped
afterward. No network, database/package mutation, helper override or production
change. This is separate diagnostic evidence, not another qualification pass.

Raw `rpm -qa --qf '%{NAME}\t%{ARCH}\n'` returned0,147 rows,2597 bytes and no
stderr. Its final row was the legitimate signing-key pseudo-package:

```text
gpg-pubkey<TAB>(none)
```

Actual private helper statuses, with normal local calling context:

```text
SELECT_RC=0 BACKEND=rpm PLATFORM=fedora:44:x86_64:mutable
PREREQS_RC=0
CAPTURE_RC=0 BACKEND_RC=0 OUT_BYTES=2597 ERR_BYTES=0
CAPTURE_STDERR=''
INVENTORY_RC=2 RECORDS=146
PUBLIC_PROBE_RC=2
```

A trace sent through `BASH_XTRACEFD=3` (separate from backend stderr) confirmed
row147 passed package-name validation, assigned architecture `(none)`, failed
`^[a-zA-Z0-9][a-zA-Z0-9_-]*$`, and returned2. This establishes the native parser
rejection as the concrete root cause; it supersedes the earlier matrix-only
statement that the internal operation was not yet established. Normal capture
and platform selection succeed on this snapshot.

The first diagnostic attempt used ordinary xtrace, which contaminated the
captured backend stderr and was explicitly discarded as parser-location proof.
The corrected separate-FD diagnostic above retained empty backend stderr and
reached the row rejection. Both logs are preserved, not silently overwritten.

Evidence: `logs/fedora44-diagnostic-separated.log` and the full147-record raw
inventory within that log; script `debug-inside-separated.sh` in r2 scratch.
Source hash remained1535b872…; native DB hash remained47d2c4ab… throughout.

Root and implementer received the exact row/status/trace. The narrow repair must
distinguish `gpg-pubkey` with missing architecture from malformed ordinary
package rows; accepting arbitrary `(none)` architectures would weaken the guard.
Whether this special record is skipped or represented explicitly needs reviewed
API semantics and a regression test before a new matrix run. No such production
repair or rerun is claimed in this report.
