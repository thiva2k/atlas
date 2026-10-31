# Actual native API queries — r2 staged plan

Date: 2026-10-29. Staged only; independent review/full-suite completion and root's
explicit execution go remain pending. No r2 container, API probe, network request,
metadata download or package transaction was launched while preparing this run.

Purpose: rerun the unchanged approved query matrix against the repaired API
snapshot, including the Fedora44 minimal image that lacked `cmp` in r1. The
repair uses checked `tr`/`wc` byte counts rather than adding that prerequisite.
The [r1 evidence](2026-10-29-native-api-query-validation.md), scratch, logs and
containers remain unchanged and identify the prior snapshot only.

New scratch directory: `/tmp/atlas-native-api-validation-20261029-r2/`.
New container prefix: `atlas-api-20261029-r2-`; new validation label suffix: r2.
Scripts: `run-host.sh`, `refresh-bundle.sh`, `bundle/run-inside.sh`. The logic is
identical to the approved r1 harness except run identity/source snapshot and
printed pre/post native database SHA256 comparisons. Root scope remains
**query only**, no network, metadata or package stage.

Staged reviewed-candidate receipts:

```text
1535b872b3a058dd7aa357e38968c645cc20a99d7687d1824cce24f386ad0be1  internal/os.sh
46d4d28e2a6aca680db707c62d356a63bd56aa8c2015a3dd3cc79987f6caed81  internal/log.sh
ac9b646413ec88c9a9274969449b0825f1b5f75689248386a5391a45b45a5c55  internal/error.sh
e30268cf13c5cc1befb5dd139363d89a1bf49a2274e8074ba54e681f69d6d465  run-host.sh
332bcf10e4471e76fdb4fad98fc6af14208a8ae0deb0efb744e815a2b985308d  bundle/run-inside.sh
```

All three r2 shell scripts passed `bash -n`. Root runner checks both repository
source hashes and snapshot byte equality before creating anything. It uses the
same existing digest-pinned official images and `--pull=never`; query containers
remain rootless/no-network/no-new-privileges with no host mounts or privileged
flag. Only newly owned query containers permit the reversible database faults.
The native DB is restored and pre/post digest equality checked before completion;
r2 also prints both compared values twice in the root stage.

After the review/full-suite go, run the r2 `query` target for Fedora44, Debian13,
Ubuntu24.04 and Ubuntu26.04 with at most two concurrent targets. Preserve exact
logs and fresh per-target case counts; do not carry r1 passes into r2 results.
The controller stops keepalives afterward; distinguish their stop status from
API-exec statuses. Report every failure or omission, inspect saved handles after
a timeout rather than restarting, and confirm final container statuses.

No live process handle exists from staging. No production code/tests or
root-owned plan/progress were edited by this staging task.
