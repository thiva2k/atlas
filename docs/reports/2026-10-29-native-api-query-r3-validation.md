# Actual native API queries — r3 results

Date: 2026-10-29. **155 assertions passed, zero failures**, against the current
reviewed native API snapshot on Fedora44, Debian13, Ubuntu24.04 and Ubuntu26.04
x86_64 headless userspaces. This completes the selected query-stage matrix only;
no module/support tuple or booted workstation is qualified.

## Reviewed snapshot and separate evidence

The exact reviewed production files were copied and sourced unchanged inside
new containers. Every root and UID65534 section printed the same code receipts:

```text
94fd81ddb40647604bc91366379067035ca90f45105a9179aa4b335b95d2bf07  internal/os.sh
46d4d28e2a6aca680db707c62d356a63bd56aa8c2015a3dd3cc79987f6caed81  internal/log.sh
ac9b646413ec88c9a9274969449b0825f1b5f75689248386a5391a45b45a5c55  internal/error.sh
6aa5fd9c12b3271ab3ff49320d48fb90e5cde6f64796606efbfbe0b764500664  run-host.sh
332bcf10e4471e76fdb4fad98fc6af14208a8ae0deb0efb744e815a2b985308d  bundle/run-inside.sh
```

r3 preparation changed only run identity and source snapshot from the approved
r2 harness; the inside script was byte-identical and retained the same155 cases
and printed restoration digests. All staged scripts passed `bash -n`. Snapshot
byte equality and repository source hashes were checked before each run.

[r1](2026-10-29-native-api-query-validation.md) and
[r2](2026-10-29-native-api-query-r2-validation.md) scripts, logs, failures and
containers remain intact. Their results identify older snapshots. r3 is fresh
actual execution, not a carry-forward of those passes. The independent full
repository suite was running separately under root's supervision; its completion
and result are not asserted by this container report.

## Execution and isolation

Root explicitly authorized r3 query execution after independent signing-key
regression review. Commands, with at most two targets concurrently:

```bash
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029-r3/run-host.sh query fedora44
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029-r3/run-host.sh query debian13
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029-r3/run-host.sh query ubuntu2404
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029-r3/run-host.sh query ubuntu2604
```

All four host runners exited0. Existing official digest-pinned images from the
[environment evidence](2026-10-29-portability-environment.md) were used with
`--pull=never`. New containers were rootless, network none, no-new-privileges,
pids limit256, without host mounts, host network or privileged mode. No helper,
backend command or production database-path override was introduced.

| Container under `atlas-api-20261029-r3-` | Image config prefix | Root | UID65534 | Total |
| --- | --- | ---: | ---: | ---: |
| `fedora44-query` | `10c7d78e3a35` | 24/24 | 17/17 | 41/41 |
| `debian13-query` | `e94e0ef01400` | 21/21 | 17/17 | 38/38 |
| `ubuntu2404-query` | `d9b8c34d61a9` | 21/21 | 17/17 | 38/38 |
| `ubuntu2604-query` | `febc1a2eec1f` | 21/21 | 17/17 | 38/38 |

No omitted fixture, unexpected output, setup failure or failed assertion was
found. The original minimal Fedora image required no added package or copied
host utility; current code handles its legitimate signing-key inventory record.

## Actual behavior established

On all four, as container root and UID65534:

- exact native platform tuple detected successfully;
- bash presence0 and nonexistent-package absence1, both repeated with empty
  stdout; actual tuple-keyed native maps contained only the expected0/1 values;
- `/usr/bin/bash` owner0 with exact `bash.x86_64` (Fedora) or `bash` (dpkg), each
  plus newline; existing unowned plain/space/colon files and an unowned final
  symlink to owned bash returned1/no stdout;
- pattern input returned2; zero-argument install returned2 without a transaction;
- Fedora native aliases `/bin/bash` and `/usr/bin/../bin/bash` returned owner0;
  legacy owner preserved `bash-5.3.9-3.fc44.x86_64` output;
- dpkg `/bin/bash` correctly remained unowned in its native database, multiowner
  `/usr/bin` returned2 and qualified `libc6:amd64` presence returned0.

Container-root synthetic faults, only in these explicitly owned fresh query
containers, now have healthy controls before and after:

1. Back up native DB, flush maps, replace bytes with invalid metadata. Native
   bash probe and owner both returned2/no stdout; neither populated a cache.
2. Restore DB; without another flush after the error, bash probe returned0.
3. Fedora: temporarily substitute the proven copied empty-Basenames index DB.
   Native `/usr/bin/bash` owner returned2 via inconsistent-index protection;
   `/bin/bash` remained owner0; dot-parent negative returned2; unowned final
   symlink remained1. Restore native DB and recover bash owner0.
4. Debian/Ubuntu: save/remove native bash file list; owner returned2 rather than
   treating missing metadata as absence. Restore list from `cp -p` backup and
   recover exact bash owner0.

These are actual public APIs over real native backends with synthetic metadata
faults. They are not failed package transactions. Repeated results and printed
map state establish actual cache contents; unit tests separately establish
backend fork counts and sibling-module isolation.

UID65534 install attempts on existing bash returned2 and cleared both maps.
On Debian/Ubuntu the diagnostic was missing sudo. On Fedora it was explicitly
sudo's no-new-privileges failure:

```text
sudo: The "no new privileges" flag is set, which prevents sudo from running as root.
```

Do not describe Fedora's case as a sudoers denial or successful privilege path.
No package manager transaction ran. Successful root/sudo installation and
transaction cross-invalidation remain separate planned stages.

## Native database restoration receipts

Every root section printed two before/after comparisons, after basic corruption
and after the owner fault. All four values per target were identical:

| Target native database | Equal pre/post SHA256 |
| --- | --- |
| Fedora44 `/usr/lib/sysimage/rpm/rpmdb.sqlite` | `47d2c4ab83b526a283e96b62862883f1621b28f296ac51da508cba5b30625fff` |
| Debian13 `/var/lib/dpkg/status` | `9787551c4f5aef2fc1b41d33805c9f8d63a6688be4c1eeb2d3951f32e0952bbf` |
| Ubuntu24.04 `/var/lib/dpkg/status` | `2a15ffae5c7538bd7cbf0d30fd45ba6304719b8bce916c8a1d7ab7899e4f2c7f` |
| Ubuntu26.04 `/var/lib/dpkg/status` | `80e5a1dd88a53028ead1a45eaecae2830831d8ad6fbfd27144f5f031d6ef7210` |

No prior query/research-container native DB was modified. There were no package
transactions, repository/image downloads, metadata network stages, host package
or service/configuration changes, credentials or user-key mounts.

## Evidence and authoritative final state

Scratch: `/tmp/atlas-native-api-validation-20261029-r3/`; exact case stdout/
stderr/status logs and host-wrapper creation/hash/stop receipts are retained.
`logs/summary.json` records parsed counts/digests. Case-log hashes:

```text
3c3cd23b2183adcbeff9c7dec8084d549bcbfa76bb541ffe0bc696b2982e98d3  logs/fedora44-query.log
cb7601e21fe62a10fab50df9b12b887e4d186187c6e16a1aeb04d1971e311568  logs/debian13-query.log
bdea4f806d6abcce760a1524a10c170c59083ad0a5402bdfcdd747e4c861e28f  logs/ubuntu2404-query.log
f2592270b9474befbede58dd5a16451e807c84f35f21527f0fad32ea92169b08  logs/ubuntu2604-query.log
```

Exec sessions77839(Fedora),34878(Debian),97608(Ubuntu24),65536(Ubuntu26) all
completed0. Final read-only Podman inspection confirmed all four named r3
containers `exited`, status `Exited (137)`, with expected image config prefixes.
That137 belongs to the controller-stopped `sleep infinity` keepalive after all
API execs completed0; it is not an API failure or timeout. No live process/tool
handle remains. Resources were retained; no unrelated cleanup was performed.

Metadata/resolver review, signed root/sudo package additions, real transaction
failure/cache cross-invalidation, optional APT post-transaction failure, final
security audit, bootstrap and sequential module/booted-desktop qualification
remain. Network/package stages were not automatically started. Root retains
plan/progress ownership; this task changed only scratch harness artifacts and
this report, with no production code/test edits.
