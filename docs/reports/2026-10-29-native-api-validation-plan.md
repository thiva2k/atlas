# Actual native API container validation — staged execution plan

Date: 2026-10-29. **Prepared, not executed.** Independent native-API review and
root's explicit execution go are prerequisites. No API probe, container creation,
metadata download or package installation was performed while staging this plan.

## Staged artifacts and code receipt

Scratch directory: `/tmp/atlas-native-api-validation-20261029/`.

- `run-host.sh`: explicitly selected query, metadata, transactions, partial or
  stop stage for one exact distro; refuses an existing container at creation and
  never restarts unknown/live work. Requires `ATLAS_API_REVIEW_CLEARED=1`.
- `bundle/run-inside.sh`: actual API assertions, exact stdout/stderr/status
  receipts, query corruption recovery, privilege and transaction cases.
- `bundle/{os,log,error}.sh`: unchanged production bytes copied for execution
  inside the container; `source-sha256.txt` records their repository hashes.
- `refresh-bundle.sh`: local staging refresh after any reviewed source change;
  no container or network actions. Host runner refuses source-hash drift.
- `bundle/rpm-empty-basenames.sqlite` plus `rpm-fixture-baseline.sha256`: earlier
  proven alternate RPM index fixture; used only if the fresh image native DB
  hash exactly matches its baseline.

Frozen staging receipt:

```text
5e0baff1d5da41028443986ec22b84452b095a9ae582306bbf0e3939fba33459  internal/os.sh
46d4d28e2a6aca680db707c62d356a63bd56aa8c2015a3dd3cc79987f6caed81  internal/log.sh
ac9b646413ec88c9a9274969449b0825f1b5f75689248386a5391a45b45a5c55  internal/error.sh
```

Only `bash -n` was run on staged scripts. Static syntax passed; this is not a
runtime result. Root should inspect scripts after review, refresh snapshots if
code changed, and record final hashes. No production function, public path or
backend command is overridden by the harness.

## Isolation and authorization scopes

Use existing digest-pinned official images listed in the
[environment report](2026-10-29-portability-environment.md), with `--pull=never`.
Targets: `fedora44`, `debian13`, `ubuntu2404`, `ubuntu2604`, all x86_64. Create new
names `atlas-api-20261029-TARGET-query` and `atlas-api-20261029-TARGET` rather than
changing retained `atlas-qual-*` databases or unrelated containers.

Query containers: rootless, `--network=none`, no-new-privileges, default ordinary
capabilities, pids limit 256, no host mounts, no host networking, no privileged
flag. Production source bytes enter through `podman cp`, not a writable host
mount. API code is sourced normally. Query work/log state is inside container
`/tmp`; normal unprivileged queries run as numeric UID/GID 65534.

Only these newly created, explicitly marked query containers permit **temporary
native database injection**. Root copies/backups the native file, corrupts it
in place to test public APIs without a path override, restores it, and compares
its hash. Fedora's copied secondary-index fixture is similarly temporary;
dpkg's `bash.list` is temporarily removed/restored. No package transactions run
in those query containers. Traps attempt restoration on ordinary exit/signals;
SIGKILL/power loss can leave only this disposable test container damaged.

Transaction containers: same rootless/no-mount/no-host-network boundaries, but
ordinary default isolated rootless networking is required for official signed
repositories. Omit no-new-privileges specifically so real sudo can elevate to
mapped **container** root. No `--privileged`, added capabilities or host service
configuration. A test account and one exact-command sudoers rule are created
only inside this disposable container. No credentials or user keys are supplied.

Network and package-manager changes require their own reviewed stage go after
the query results. Metadata preparation uses existing distro sources and trust,
never signature bypass or a new repository. The APT partial-failure stage adds
one disposable-container post-invoke hook and removes it afterward; separately
approve that narrow fault injection. This is not a production recovery method.

## Intended cases and evidence

Every case logs expected and actual status, exact stdout/stderr, PASS/FAIL and
final failure count. Source hashes, platform tuple, UID, cache contents and
native database restoration receipts are recorded. Each invocation uses one module-like subshell; direct API calls run
in the shell that owns its cache. Capture is outside the API (redirection), not
command substitution of mutators. All expectations below remain unexecuted.

Query stage on each release:

- actual detector tuple; bash present 0; nonexistent package absent 1; repeated
  0/1 and actual cache-map contents; `/usr/bin/bash` one correct owner;
- caller-created unowned files with plain/space/colon paths and an unowned final
  symlink to bash return 1; glob input returns 2; Fedora native alias behavior;
  dpkg alias/no-owner, multiowner directory 2 and qualified libc6 presence;
- root corrupt native DB: probe/owner 2, errors absent from cache; restore then
  probe 0 **without flushing after the error**; DB hash restored;
- Fedora inconsistent file index: native path owner 2 via header crosscheck,
  observed `/bin/bash` positive and dot-parent negative diagnostic rules,
  unowned final symlink still 1; omit this fixture if baseline hash differs;
- dpkg missing bash file list: owner 2 from warning, then healthy owner 0 after
  restoration; do not reinterpret a missing list as absence;
- same ordinary query cases as UID65534; attempted install of existing bash
  returns 2 because clean Debian/Ubuntu lack sudo or Fedora's user is denied;
  failed privilege attempt clears native/legacy maps.

Repeated real queries plus maps show actual memoization state, not a measured
backend fork count; focused unit tests establish the exact fork/cache model.
Prior warning-free alternate-status/multilib/diversion backend probes remain
separate evidence, not newly installed multiarch packages.

Transactions after metadata review:

- root installs sudo if needed and tree, repeats tree, validates stdout/status,
  fresh presence and both maps cleared after each API transaction;
- real nonexistent-package backend failure returns 2, clears both maps, retains
  healthy state; Fedora legacy/native queries cross-check both mutation
  directions, including legacy `os::dnf_install bash`;
- create `atlasapi` user with a passwordless sudo rule restricted to the exact
  manager argv `install -y ed`; execute actual API as that user to add ed and
  verify 0 plus cache invalidation. No privileged shell is authorized by rule;
- record preexisting packages as such; if tree/ed already exists, the harness
  records a failure against the intended fresh-add expectation rather than
  falsely claiming an addition or choosing arbitrary replacement packages.

APT partial failure, separately selected:

- start with signed repository package hello absent; inject
  `DPkg::Post-Invoke { "/bin/false"; };` in a uniquely named container-only file;
- expected API 2 after dpkg has installed hello; check caches clear and actual
  hello presence 0, remove hook, repeat installation successfully;
- this post-transaction outcome is an **unverified expectation** until logs
  establish it. If the hook fails earlier or hello remains absent, record the
  different result. Do not count unit-test injected failure as this real case.

No safe standard DNF partial-transaction fault is staged. Fedora real failed
lookup and cache invalidation are included; deterministic stateful unit tests
cover partial-failure mutation. Report that gap rather than constructing an
unsigned/scriptlet-failing RPM or changing repository trust.

## Downloads and proposed execution sequence

Tentative compressed package estimates: tree 40–100 KiB, ed 40–150 KiB, hello
40–150 KiB; sudo approximately 1–2 MiB on Debian/Ubuntu, already present in the
observed Fedora image. Dependencies can increase these totals. These are budget
estimates, **not current verified repository sizes**. Metadata is the larger
cost: allow roughly 10–100 MiB per release initially; no exact byte cap is
claimed. Do not approve unexpected large dependency sets without inspecting the
resolver output. No package transaction has a killing timeout.

The metadata-only stage has a 180-second outer timeout (safe to stop metadata
fetching), logs native download/resolver estimates, APT simulation or DNF
assume-no output, and metadata directory footprint. Footprint is not network
bytes. Root reviews that output before transactions; if sizes exceed the intended
small-package scope, stop and revise. Native signature checks remain enabled.

After independent review/root go, proposed commands for each target are:

```bash
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029/run-host.sh query fedora44
# Repeat query for debian13, ubuntu2404, ubuntu2604; inspect all logs first.
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029/run-host.sh metadata fedora44
# Inspect trust/download/resolver output before the next command.
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029/run-host.sh transactions fedora44
# For Debian/Ubuntu only, with separate fault-injection go:
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029/run-host.sh partial debian13
ATLAS_API_REVIEW_CLEARED=1 bash /tmp/atlas-native-api-validation-20261029/run-host.sh stop fedora44
```

These commands are staged examples, not permission to skip normal tool approval
review. Query containers stop automatically. Metadata/transaction containers
stay running for the next explicit stage; record their names and state/PID after
each call, and stop each when its selected stages finish. If a call times out,
inspect its existing process/container and resume the saved handle; never launch
a replacement blindly. Retain containers/logs for inspection, remove only owned
resources later, and never prune unrelated storage.

## Gates and limitations

Run the final reviewed APIs unchanged; fix harness setup failures separately
and document them. A missing base prerequisite such as `findmnt` is a recorded
qualification limitation, not a reason to override detection in the harness.
Do not quietly install prerequisites in query-only containers or turn a failure
into support. Network/privilege/package stage outcomes remain pending.

Actual API headless qualification establishes only exercised adapter behavior.
It does not enable a module tuple or qualify bootstrap, booted distro lifecycle,
desktop/session behavior, the newcomer journey or arbitrary DB integrity. Root
still owns plan/progress, independent review and the final security audit.
No process handle was created by staging this plan.

Query-stage execution go received after independent repair review and root validation; snapshot refreshed to the receipt above. Only query execution is authorized at this checkpoint; metadata and transactions remain gated. Actual results will be recorded separately.

Query execution results are now recorded in [the actual API query report](2026-10-29-native-api-query-validation.md): Debian/Ubuntu114 passing assertions; Fedora blocked by missing cmp. Metadata and transaction stages remain unexecuted and gated.
