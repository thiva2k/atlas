# Actual native API query validation

Date: 2026-10-29. Query-stage execution after independent repair review and
root's explicit go. **Debian13, Ubuntu24.04 and Ubuntu26.04 passed 114 assertions.
Fedora44 was blocked at its runtime prerequisite check; its API matrix remains
unrun.** No compatibility tuple or module is qualified by this report.

## Exact code and harness

Unchanged reviewed production bytes were copied into each new container and
sourced there. No helper/path/backend override was used. Every root and UID65534
log prints the same receipts:

```text
5e0baff1d5da41028443986ec22b84452b095a9ae582306bbf0e3939fba33459  internal/os.sh
46d4d28e2a6aca680db707c62d356a63bd56aa8c2015a3dd3cc79987f6caed81  internal/log.sh
ac9b646413ec88c9a9274969449b0825f1b5f75689248386a5391a45b45a5c55  internal/error.sh
```

Harness receipts:

```text
97484fc03dfc08383c0a977ac7e8d6383468c0f4628c3a2c0c3a9453a20cb526  bundle/run-inside.sh
3b7bd4f52e4a4a1d072f22574bcd895128443939d4daf4748f6bc84e5d4eb087  run-host.sh
```

Scripts, exact outputs and source receipts are under
`/tmp/atlas-native-api-validation-20261029/`. The
[execution plan](2026-10-29-native-api-validation-plan.md) describes the staged
harness and the distinct, still-gated metadata/transaction stages.

Commands, at most two independent targets concurrently:

```bash
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029/run-host.sh query fedora44
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029/run-host.sh query debian13
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029/run-host.sh query ubuntu2404
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029/run-host.sh query ubuntu2604
```

Fedora command exited 1 because of the prerequisite failure below; other three
commands exited 0. Exec sessions 58451, 77974, 17280 and 11079 all completed.

## Container identity and isolation

All used existing official images pinned by digest with `--pull=never`.
Complete digests/config IDs are in the
[environment report](2026-10-29-portability-environment.md). New container names,
matching expected image config prefixes:

| Container | Config prefix | Root cases | UID65534 cases | Result |
| --- | --- | ---: | ---: | --- |
| `atlas-api-20261029-fedora44-query` | `10c7d78e3a35` | 1 failed gate | 1 failed gate | prerequisites blocked; no API matrix |
| `atlas-api-20261029-debian13-query` | `e94e0ef01400` | 21 passed | 17 passed | 38/38 |
| `atlas-api-20261029-ubuntu2404-query` | `d9b8c34d61a9` | 21 passed | 17 passed | 38/38 |
| `atlas-api-20261029-ubuntu2604-query` | `febc1a2eec1f` | 21 passed | 17 passed | 38/38 |

Each was rootless, network none, no-new-privileges, pids limit 256, with no host
mounts, host network or privileged flag. Sources entered through container copy.
No host package/service/configuration changes, image pulls, repository downloads
or package transactions. Retained `atlas-qual-*` containers were not modified.

## Passed actual API behavior

The following expected status/stdout combinations were observed on all three
Debian/Ubuntu userspaces, as container root and UID65534 unless noted:

| Case | Status | stdout |
| --- | ---: | --- |
| candidate detector | 0 | exact `debian/ubuntu`, release, `x86_64`, `mutable` tab-separated row |
| bash present, repeated | 0 | empty |
| `atlas-api-no-such-package` absent, repeated | 1 | empty |
| owner `/usr/bin/bash` | 0 | `bash` plus newline |
| caller-created existing unowned plain/space/colon paths | 1 | empty |
| unowned final symlink to `/usr/bin/bash` | 1 | empty |
| pattern path `/usr/bin/*` | 2 | empty |
| dpkg database alias `/bin/bash` | 1 | empty |
| multiowner directory `/usr/bin` | 2 | empty |
| qualified `libc6:amd64` present | 0 | empty |
| zero-argument native install | 2 | empty; no transaction |

All query diagnostics above were empty. Native maps printed actual tuple-keyed
`bash=0` and nonexistent-package `=1` entries; legacy maps were empty. These are
actual repeated results/map state, not an additional measured backend fork-count
claim (focused unit tests cover the cache invocation model).

Container-root error/recovery cases, in **only these newly owned disposable
query containers**:

1. Copy native `/var/lib/dpkg/status` to a private backup and flush caches.
2. Replace its bytes with a synthetic invalid database. Actual native probe of
   bash returned 2 and native owner returned 2, both without stdout.
3. Assert both maps empty: neither error became cached absence.
4. Restore the database and compare pre/post SHA256 results for equality.
5. Without another flush after the error, actual bash probe returned 0.
6. Save/remove native `info/bash.list`: actual owner returned 2, preserving the
   missing-list warning/error distinction instead of treating it as unowned.
7. Restore the list from backup: actual owner returned 0/`bash` newline; restore
   and compare native status hash again before concluding the root stage.

The script's explicit restoration/hash-equality guards completed successfully
and root sections ended `TOTAL_FAILURES=0`. Individual native DB hash values
were compared inside the harness rather than printed; the source/harness/log
hash receipts here identify the executed evidence. The list was restored with
its original metadata via `cp -p`. These are synthetic metadata faults exercised
through real public APIs/native tools, not actual failed package transactions.

As UID65534, native install of already-present bash returned 2 and logged
`sudo is unavailable; install it or run with the required administrator
privileges`. Both native/legacy cache maps were then empty. No package manager
ran. This proves the **missing-sudo** failure/cache path on these three clean
images; it does not prove sudo denial, successful escalation or a transaction.

## Fedora prerequisite blocker — preserve the failure

The exact Fedora44 official minimal image contains no `cmp`. Both root and
UID65534 platform checks returned 1, empty stdout and:

```text
/opt/atlas-api/os.sh: line 103: cmp: command not found
```

The harness deliberately stopped those sections at the platform gate. No native
presence, ownership, cache, privilege or injected-database case ran there.
In particular, the staged secondary-index API fixture was **not executed**.
Earlier raw RPM backend probes remain separately valid evidence; they do not
substitute for actual API validation.

This is a real minimal-image prerequisite limitation, not a harness syntax
failure or evidence that Fedora44 workstation APIs are incorrect. It was not
hidden by a mock, path override, copied host binary, detection bypass or an
unapproved package install. Root selected a code repair: replace the unnecessary
`cmp` dependency in detector/capture NUL checks with checked coreutils byte
counts, preserving NUL and read/error rejection. That change requires regression
tests, independent review and a new all-four query run. These logged results
remain evidence only for the source hash above; no extra package was installed.

## Log receipts and final state

Exact case/stream logs, SHA256:

```text
3f189468cdf937a820cb2c49267274f8226a5c944fd3a4b360565feb8b1466b1  logs/fedora44-query.log
e84898ba0423ad5653c1d0cac5a1a338117e77c789905d8b9ccb63fa03490048  logs/debian13-query.log
5f71984e8e802ed279354f1ab7c105f1ddc99f1ef0e4509feaa1e5c83e346640  logs/ubuntu2404-query.log
be1b86f2dee5f8120a3c519d6b46554b65293501b0f2078a4c8cba6bbab7add1  logs/ubuntu2604-query.log
```

Host wrapper logs alongside these preserve source checks, created IDs and stop
receipts. Final read-only `podman ps -a` confirmed all four query containers
`exited`, status `Exited (137)`. That code belongs to the `sleep infinity`
keepalive stopped by the controller after exec checks; the actual API harness
statuses were 0 on the three passing targets and prerequisite failure on Fedora.
It is not an API timeout/failure or evidence of incomplete restoration.

No live process/tool handle remains. Containers and logs are retained for review;
no unrelated cleanup was performed. Production code, tests and root-owned
plan/progress were not edited.

## Remaining gates

All-four actual API matrix after the reviewed `cmp`-dependency repair; successful
root/sudo package addition, real backend failure and cross-invalidation after
transactions; optional APT post-transaction failure; final independent security
audit; bootstrap and sequential module lifecycle/recovery qualification all
remain. Metadata/network/transaction stages are still gated. Headless query
results qualify only the behavior exercised here, not a booted distro, module,
desktop, bootstrap or supported newcomer workstation journey.
