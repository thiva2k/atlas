# Bootstrap real qualification

Date: 2026-10-30; preserved run identity `20261029`. The reviewed matrix is
complete: **662 passing assertions**, with two preserved fixture limitations
reported below. No production tuple was promoted by this evidence task.

## Exact artifacts and isolation

The unchanged private candidate is SHA256
`ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`.
The production snapshot is
`6af027a5699f35131860de4f2f65ca2001a559b05393e2752e90cbc707f802d2`;
its qualification table is empty. The candidate differs only in its four exact
qualification tuples. Frozen host controller `5c60ca97…`, inside runner
`ad83cb73…`, user preparation `44381e85…` and staging `6a806b41…` were reviewed
by root and an independent reviewer before execution. Full receipts, table-only
diff, scripts, fixtures and unedited per-stage logs are retained under
`/tmp/atlas-bootstrap-qualification-20261029/`.

Each target uses the official immutable pin recorded in the
[resolver report](2026-10-30-bootstrap-git-resolver.md). New rootless containers
have no host bind mounts, host home, credentials, host network or privileged
mode. At most two package/network roles run concurrently. Actual transactions
have no killing deadline. Native repository, signature, CA and recommendation
defaults remain enabled; no host package or service configuration is changed.

## What the matrix measures

The actual candidate runs unchanged from a script file and through stdin. Fresh
root and non-root roles establish that Git is absent before installation. An
isolated local bare repository supplies synthetic canonical/non-main/custom
clones with executable sentinels; downloaded code must never execute. The matrix
checks repeat preservation, marker/launcher conflicts including dangling links,
an unsafe existing marker parent, a true missing-repository clone failure, a
nonempty destination, and an uncommitted preexisting checkout without adoption.
Git-present repeats and recovery explicitly check captured output for absence
of bootstrap/native refresh or install messages, alongside package-DB hashes.

Separate unprivileged public-HTTPS cases use the real default
`https://github.com/thiva2k/atlas.git`, an empty HOME/configuration, HTTPS-only
transport and no credential prompt or URL rewrite. They assert canonical origin,
`main`, managed marker/launcher modes and invoking-user ownership. They never
run the published checkout. The published checkout is distinct from the
unpublished candidate installer under qualification.

A separate fresh failure role uses a unique APT post-invoke false hook to prove
that a partially successful package transaction stops bootstrap before cloning,
then verifies hook removal and Git-present recovery. Fedora instead uses a
temporary Git exclusion, verifies exact DNF configuration restoration, and
retries normally. That Fedora case measures resolver failure and recovery,
not a real DNF post-transaction partial failure.

Detailed stage counts, actual dependency receipts, final source commits, cleanup
and terminal-state results are recorded below. The
[execution plan](2026-10-29-bootstrap-real-qualification-plan.md) and
[independent harness review](2026-10-29-bootstrap-qualification-review.md) define
the reviewed boundaries. These are headless bootstrap/API results; they do not
qualify desktop modules, a booted workstation or an end-to-end newcomer journey.

## Preserved unexpected fixture result

The first Fedora failure role did not produce the intended backend failure.
With only `excludepkgs=git`, native DNF selected the `git-core` provider and
installed 17 packages successfully. The actual candidate returned 0 and cloned
the synthetic repository; the harness expected 1 and halted with exit 1. This
is an inadequate failure injection, not evidence that bootstrap ignored a
package-manager failure. No production or frozen original harness change was
made. Logs `fedora44-failure-install-failure.log` and
`fedora44-failure-controller.log` retain the result.

The EXIT cleanup restored `/etc/dnf/dnf.conf` to SHA256
`925151c8e1f2b1dd097877f3b53c9a8e236fe5b391ca091e2da3164305b30faf`,
and a separate read-only query confirmed that digest. After the diagnostic inspection, the preserved owned
container was explicitly stopped; `rpm -q` reports `git` absent and
`git-core-2.56.0-1.fc44.x86_64` installed. This original failed role cannot establish the planned Fedora failure/recovery
claim; the separately reviewed fresh r2 role is recorded below.

## Completed original matrix receipts

All four gate roles passed 9 checks each. All four fresh root roles and four
fresh sudo-user roles passed 62 checks each. Each APT target passed both the
missing-sudo and denied-sudo cases (7 checks each); Fedora, whose image already
contains sudo, passed its denied-sudo case (7). All four independent unprivileged
public HTTPS cases passed 9 checks each. The three APT partial-transaction and
recovery roles passed 12 checks each, with explicit `APT_FAULT_HOOK_ABSENT=1`
receipts. These completed original stages contain 653 passing assertions.
The original failed Fedora injection is retained separately, as described above.

| Target | Root Git additions | Sudo preparation + remaining Git additions | Exact resolver comparison |
| --- | ---: | ---: | --- |
| Fedora 44 | 91 | already-present sudo + 91 | names, architecture and versions all equal |
| Debian 13 | 55 | 2 + 55 = 57 | configured names and versions all equal |
| Ubuntu 24.04 | 46 | 2 + 46 = 48 | configured names and versions all equal |
| Ubuntu 26.04 | 53 | 21 + 48 = 69 | configured names and versions all equal |

Ubuntu 26.04 sudo preparation supplies five shared Git dependencies, explaining
the smaller subsequent Git addition count. No completed normal transaction
upgraded or removed a package. Root Git archive transfers reported 37.0 MiB
(Fedora), 29.1 MB (Debian), 18.9 MB (Ubuntu 24.04), and 22.6 MB (Ubuntu 26.04),
matching the reviewed resolver bounds. Native APT output also distinguishes
index traffic: root refresh fetched 10.2, 33.6 and 26.9 MB respectively. Mirror
throughput varied substantially; Ubuntu 24.04 root refresh took 6m35s and its
Git archives took 2m7s. Transactions were allowed to finish without a timeout.
Full per-package receipts are in `apt-actual-package-receipts.json`,
`apt-sudo-combined-package-receipts.json` and
`fedora-actual-package-receipts.json` under the scratch directory.

Every public HTTPS case downloaded published commit
`2379b11c443e3b06155be9327814aa5d247a4831` from canonical `main`. Each recorded
2,983,849 bytes in `.git` and 5,635,171 bytes for the checkout. The candidate
installer remained `ed28f135…`; no published installer or module was executed.

## Separate Fedora r2 precheck receipt

New directory `/tmp/atlas-bootstrap-qualification-20261029-r2/` and new owned
container `atlas-bootstrap-20261029-r2-fedora44-failure` preserve the original
artifacts and result. The candidate remains exactly `ed28f135…`. The inside
runner `60b4a383…` differs only by excluding `git*` instead of `git`; controller
`865e2cce…` binds the new identity and a separate precheck step. Root reviewed
these bytes before execution.

The native `dnf --assumeno install git` precheck returned 1 with empty stdout
and explicit diagnostic `Argument 'git' matches only excluded packages.` No
transaction plan was emitted. A mirror returned 503 during metadata retrieval;
native mirror handling continued and reported repositories loaded. Git remained
absent. Original/restored DNF configuration digests were both `925151c8…`, and
RPM database digests were both
`47d2c4ab83b526a283e96b62862883f1621b28f296ac51da508cba5b30625fff`.

The precheck script `84530b18…` itself returned 1 because its final guard
expected different DNF diagnostic wording. That failed guard is retained, not
counted as an automated pass. Root read the actual native refusal and separate
post-precheck Git-absence/digest receipt and manually accepted the required
no-provider condition before clearing actual candidate failure/recovery. No
precheck was edited or rerun, no package was added by it, and no production fix
was warranted by either fixture limitation.

## Final result and cleanup

The separately cleared r2 candidate role passed **9/0**. Actual DNF exclusion
returned 1; candidate returned 1 before checkout, marker or launcher creation.
The runner restored the original DNF configuration and then recovery returned
0, installed the exact reviewed 91-package name/architecture/version set
(37.0 MiB archives), and created healthy managed checkout state. This adds nine
checks to the original 653: **27 completed successful case logs, 662 individual
PASS checks**, with matching printed totals. The original injection assertion
failure and precheck wording-guard failure remain separate failed harness
attempts; neither is silently counted as passing.

All three APT partial roles configured exactly the reviewed Git versions/sets.
Independent copies of the stopped containers' APT configuration directories
confirm their unique fault hooks are absent. Copies of both original-failed and
r2 Fedora DNF configuration match original SHA256 `925151c8…`. Receipts are in
`final-cleanup/cleanup-receipts.txt`, the copied configuration snapshots, and
`final-verification.json` in the original scratch directory.

All **17 owned bootstrap role containers** are stopped with exit 137: four each
of `atlas-bootstrap-20261029-{fedora44,debian13,ubuntu2404,ubuntu2604}-gate`,
`-root`, `-sudo` and `-failure`, plus
`atlas-bootstrap-20261029-r2-fedora44-failure`. Exact expanded names, image IDs
and states are retained in `final-cleanup/container-states.txt`; the same official
immutable pins/configuration IDs apply throughout. Exit 137 is the intentionally
stopped `sleep infinity` keepalive, distinct from completed harness exit 0.
Original failed Fedora harness exit 1 and r2 precheck guard exit 1 are preserved.
There are no live package transactions, container execution sessions or handles.

The evidence supports review of the exact four bootstrap tuples in this private
candidate. Production-table promotion remains a separate root-reviewed change.
This does not qualify modules, desktop behavior, reboot integration, arbitrary
derivatives, alternate architectures or the full Windows-to-Linux newcomer
journey. Package/launcher existence establishes no ownership of unrelated user
state; the preservation and managed-state rules remain unchanged.
