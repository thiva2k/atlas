# Git qualification harness preparation

Date: 2026-10-30. **Concrete harness prepared for independent review; no real
qualification execution has begun.** This task performed file reads, source
copying, checksum comparisons, report/script preparation and syntax-only checks.
It inspected no host image, created no container and ran no test, package,
network, GUI or service workload. Production source and compatibility metadata
were not changed. Root owns plan.md, progress.md and execution/promotion gates.

The [real qualification plan](2026-10-30-git-real-qualification-plan.md) is now
implemented by ignored artifacts under
`.local/state/atlas/git-qualification-20261030/`. Its README contains the exact
stage sequence, commands, transaction-bound procedure and recovery rules.

## Source and frozen artifacts

All 11 copied runtime files match the accepted `full-git-r2` snapshot manifest
`ea341f1ec0e6377b3c15aa04a7009e1f57e5456e02009fb271ce4248413ca736`.
`accepted-source-binding.json` records each comparison, the accepted exit-0
receipt and root's reported 2,030/0 result. This task did not rerun that suite.
The module/state/connected-runtime hashes also match the
[independent implementation review](2026-10-30-git-portability-implementation-review.md).

The source allowlist includes `atlasctl`, the seven required internal shell files,
and Git's module, state helper and defaults fragment. There is no Git metadata,
operator configuration, environment file, key, backup or other module in the
copy. Production and candidate copies differ only by the four exact
`MODULE_PLATFORMS` entries; `candidate-only.patch` and source manifests retain
that check. Production still has no explicit declaration.

| Frozen item | SHA-256 |
| --- | --- |
| `harness.sha256` — 48 frozen files | `59ab56f352dea4cf79a38da93952ebcf76a1e0e4fd8bfcd91f09c24942e4a336` |
| `bundle/bundle.sha256` | `ef0d7669f53f84e0e047096ec524aeb8e0d4047f761cf0e824978b96c97d5f3d` |
| Production Git module | `745d651f4e7886515f77b7d6fbd4640e8eab85a043f976f124ded24cd4c92b60` |
| Private candidate Git module | `ffe9edba5e3ca1de2bf6eeaef36489768f6d5125072e72147b203b2954c75fc2` |

`seal-preparation.py` checks exact source binding and the declaration-only delta,
then records Bash/Python syntax checks and manifests. No worker was sourced or
executed. `execution-gates.json` deliberately does not exist: a source/full-suite
PASS does not approve an unreviewed qualification controller.

## Concrete execution boundary

`run-host.sh` executes one explicitly selected stage. There is no run-all,
implicit image pull, automatic package retry, transaction timeout or broad
cleanup. Sixteen distinct roles run sequentially: four resolver inventories,
then root, sudo and failure roles for each target. The controller uses the
verified official pins, rejects unexpected mounts/capabilities/network modes,
checks exact bundle inventory before copy, and binds every exec to the recorded
owned container ID. Source is copied rather than mounted; the real non-root
fixture has a nonzero UID/GID and private HOME/XDG/session environment.

Each transaction needs a separately reviewed role-local resolver bound, not just
the earlier inventory result. `prepare-bound.py` records exact expected package
additions, full native versions (including RPM epoch), source/metadata/package
fingerprints and numerical resource estimates. The controller checks those
fingerprints immediately before execution, then compares actual additions and
rejects upgrades/removals or unreviewed changes. Native re-resolution differences
remain visible failures; there is no compensating package rollback.

Root requested a pre-start floor of **2 GiB available host memory** and free disk
covering **maximum archive + installed estimates + 1 GiB reserve**, checked on
both actual Podman storage and the evidence filesystem. These are capacity
checks, not a total memory guarantee or a hard limit that could kill a package
transaction. Default native trust, recommendations and security confinement
remain enabled.

Root-side package and complete native-history receipts surround user stages.
Unprivileged history snapshots are explicitly nonauthoritative, avoiding false
no-transaction claims from unreadable logs. Every CLI/hook invocation preserves
its own sequence-numbered stdout/stderr/exit receipt. Controller handles,
container identities, source checks and collected results remain in durable
ignored staging rather than `/tmp`.

Terminal-process checks precede every stage and follow arm/worker/disarm actions.
Uncertain transport/process state retains an unresolved ownership handle; the
controller neither starts another workload nor stops a potentially live package
transaction. After an ordinary terminal fault/arm failure it attempts only the
checked restoration it owns. Stop requires only the keepalive to remain and
records cleanup separately from worker results.

## Coverage and remaining gates

Workers exercise public install/verify/doctor/status/repeat/update/backup/restore;
remove alone uses the existing hook. The matrix includes native/external sources,
actual absent-Git root and sudo installs, existing preferences/identity, locks,
strict markers, legacy Fedora repair and recoverable pending/removing states.
Final r19 interactions are included on all four targets: implicit XDG-only
selection, two-global-file refusal, unsupported owned-include spellings,
cross-directory symlink-relative refusal and a valid active conditional include.

The file-fault matrix distinguishes synthetic pending states from actual
unmodified-hook execution with narrowly selected ordinary command failures. It
also checks real competing Git/Atlas invocations and replacement-lock cleanup.
No crash signal or disk-exhaustion fixture is used. Natural fresh-APT-cache failure,
real APT post-invoke partial failure, Fedora resolver refusal and Fedora's
separate git-core-only fixture preparation retain distinct evidence labels.

Pre-freeze review feedback already corrected harness-only stale native-query
cache reuse, version/epoch receipt precision, status parsing, repeated-log
preservation, fault restoration, terminality, exact copy inventory and resource
gates. None required a product or engine change. Final independent harness
review is still pending at this report's freeze.

Next: independent frozen-harness review and root acceptance; then create the
explicit execution-gate receipt and clear individual inventory/resolver stages.
Do not infer runtime success from syntax checks. No tuple is qualified or enabled.
Applicable native SELinux/AppArmor/default-label and newcomer desktop evidence
remain subject to the booted-system limits in the qualification plan.
