# Bootstrap promotion — restored-session review

Current verdict, 2026-10-30: **local promotion and post-promotion review PASS**.
The exact qualified bootstrap is applied and the reviewed isolated full suite
completed **1,942/0, exit 0**. Earlier pending statements below preserve the
review sequence; the closeout at the end records the current evidence and limits.

What this change does: The proposed promotion enables bootstrap on four exact
Linux platforms using the already qualified installer. It covers preparing Git,
downloading Atlas and recording eligible checkout ownership; module and desktop
support remain separate.

Reviewed 2026-10-30 using the installed `ponytail-review` skill. Expected use is
one workstation owner, including repeated or accidental concurrent bootstrap
runs. This review changes no production code and performs no package, container,
network or Git publication operation.

## Authoritative checkpoint recovered

The restored-session summary said final independent evidence review was pending.
The current repository proves that summary stale:
[the existing qualification review](2026-10-29-bootstrap-qualification-review.md)
already contains its final **promotion-readiness PASS**, dated 2026-10-30. It
records independent inspection of all 27 successful stage logs (662 individual
passing checks), both preserved Fedora fixture failures, exact candidate hashes,
the three absent APT fault hooks, both restored DNF configurations and all 17
stopped role containers. The
[completed qualification report](2026-10-30-bootstrap-real-qualification.md)
agrees with that final review and preserves the limits of its claims.

The original Fedora exclusion allowed `git-core`, so that attempted failure test
correctly failed its harness expectation. The separate r2 precheck had a wording
guard failure, although its native output established the required excluded-only
condition. Both remain recorded as failed fixture attempts. The later r2
candidate run is the nine-check failure/recovery evidence. These distinctions
must survive promotion. Fedora post-transaction partial failure is not covered;
the APT targets have that coverage.

## Current read-only verification

The worktree still has an empty bootstrap qualification table, SHA-256:

```text
6af027a5699f35131860de4f2f65ca2001a559b05393e2752e90cbc707f802d2  bootstrap.sh
0e4241160b92971d61fa7abb64c4edeadf10bcec2611eab46f5cc6c4d3fe5f6f  internal/os.sh
```

Read the current bootstrap, its existing implementation review, RFC-0039,
RFC-0027, project instructions and promotion checklist. Computed the proposed
single-line insertion in memory, without writing or running the installer:

```bash
    fedora:44:x86_64:mutable|debian:13:x86_64:mutable|ubuntu:24.04:x86_64:mutable|ubuntu:26.04:x86_64:mutable) return 0 ;;
```

Placed beneath the qualified-table `case`, this produces exactly SHA-256
`ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`, matching the
candidate identified by both completed reviews and the qualification report.
No other production change is necessary for promotion.

## Evidence availability and remaining promotion work

No `/tmp/atlas*` artifacts exist in this restored execution environment. The
candidate file, staged documentation patch, individual logs, final JSON and
cleanup snapshots cited by the historical reports cannot be re-opened here.
This is a limitation of this new review, not a newly observed failure of the
previous completed qualification. Its actual evidence inspection is recorded
in the existing final independent review; this report does **not** claim to
repeat that inspection or independently recount unavailable logs.

The code can be recovered exactly using the checked digest. Reconstruct the
lost documentation and seven declaration checks from the promotion checklist,
then review their actual new diff before accepting them. The current quick-start
still contains the old all-modules path and wrong launcher target; the checklist
already requires correcting those during promotion. Run the required focused,
syntax, contract and full-suite validation on the promoted snapshot. Preserve
both historical review reports unchanged and record newly generated validation
evidence in durable workspace storage rather than relying only on `/tmp`.

**Verdict: Ship the exact code promotion to local validation**, relying on the
persisted prior independent qualification PASS and the independently confirmed
candidate digest. No additional implementation blocker found in this checkpoint.
Reconstructed documentation/tests and post-promotion results still require
review. This verdict neither publishes the work nor completes the wider
cross-distribution milestone.

Not checked: unavailable raw historical receipts and staged patch; not yet
applied promotion, module/desktop qualification, full newcomer journey or final
security audit.

## Reconstructed promotion patch review

Subsequently reviewed the actual seven-file proposal in
`.local/state/atlas/bootstrap-promotion-20261030/promotion.patch`, SHA-256
`e57e0411a147eeed6f78eab4243e4aad08c8f08023fb897bbcdb1ce4396abc76`.
Both its current-source and staged-file manifests pass all seven fingerprints.
The staged bootstrap is exactly the qualified `ed28f135…` artifact. The code
diff consists solely of its four-tuple declaration; no module declaration or
ownership behavior changes.

README, installation, quick-start, architecture and module-authoring changes
consistently distinguish bootstrap qualification from module/desktop support.
The installation guide identifies clean official container userspaces and links
the completed evidence. It explains `x86_64` and `mutable` in plain language.
The newcomer path checks support, names curl, runs as the ordinary user and
directs the user to repository-local help without unconditional module install.
The launcher target is corrected to `atlasctl`; managed-state guidance uses
`self-verify`, whose current implementation was checked. Custom checkout-path
examples and failure-recovery guidance remain intact.

The seven new tests source the actual bootstrap declaration in a subshell;
they do not substitute a permissive qualification function. They cover the
four accepted tuples and three rejected release/architecture/flavor variants.
Read the author's new RED log (3 pass, 4 fail) against the current empty table
and GREEN log (7 pass, 0 fail) against the staged candidate. These are freshly
generated declaration receipts, not reconstructed historical execution logs.

**Verdict: Ship. Reconstructed promotion patch review PASS.** No concrete
blocking finding in the reviewed diff. Apply the checked proposal and complete
post-promotion validation; the wider milestone and final security audit remain
open. No production file was changed by this reviewer.

## Local promotion closeout

Independently compared all seven live promotion files with the durable staged
manifest: all match, including bootstrap SHA-256
`ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`.
The four exact entries are therefore the artifact bound to the prior real
qualification PASS. The historical empty-table hash and then-current native
adapter hash above are retained as checkpoint evidence, not described as the
current source. Current `internal/os.sh` is
`ac01eab7a6c8b2b81c11e1d12ebbeade9420441e34cf4cee99e32073e7fe0c18`, following
the separately reviewed native capture isolation repair; bootstrap bytes did
not change during that repair.

Read the durable post-promotion focused result **385/0** and syntax receipt in
`.local/state/atlas/bootstrap-promotion-20261030/`. The initial broader **1,938/0**
run caused desktop crash notifications and is preserved as an unsafe historical
run. It cannot substitute for the subsequent isolated validation. The
[isolation closeout review](2026-10-30-test-crash-isolation-review.md) independently
confirms targeted **188/0**, full **1,942/0**, matching exit-0 receipts, unchanged
full runner and exact production/test byte match to the 320-file r3 snapshot.
That report records the private filesystem/session boundary, existing conditional
disk-warning skip and root's no-new-coredumps observation with its journal-access
limitation. These are local regressions, not new distro qualification runs.

**Verdict: PASS for the exact local bootstrap promotion and reviewed validation.**
No unresolved blocker remains for this scope. The historical 662 real-system
checks and cleanup were independently reviewed in the persisted qualification
review; their lost `/tmp` logs were neither reopened nor rerun here. Both failed
Fedora fixture attempts and the missing Fedora post-transaction partial-failure
coverage remain explicit limitations of that historical evidence.

No commit or push was performed. Published main therefore remains distinct from
this local artifact. Next is `core/git` qualification under RFC-0039. No exact
module/platform tuple, full desktop/newcomer journey or final security audit is
completed by this closeout.
