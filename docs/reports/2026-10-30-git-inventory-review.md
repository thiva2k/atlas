# Git inventory evidence independent review

Date: 2026-10-30. File-only review by the independent implementation reviewer.

What this change does: The r3 inventory runs refresh repository metadata and
ask each native package manager for proposed Git, sudo and combined dependency
sets. They establish fresh planning evidence while leaving installed packages
unchanged.

**PASS for the four completed inventory roles and the exact validation report
below.** No remaining confirmed evidence or reporting finding. This is not Git
module qualification, an installation approval or permission to enable tuples.

## Evidence inspected

Read the [validation report](2026-10-30-git-inventory-validation.md), frozen
controller and inventory-worker flows, each role's create/inventory/stop exit
receipts, container inspections, process tables, worker logs, source checks,
before/after package lists, refresh logs, complete resolver output, native trust
configuration, APT policies and selected archive metadata. Read the delegated
resource preflight files and checked their reported values. Root ran Fedora;
the inventory operator ran Debian and both Ubuntu targets sequentially.

Independently verified all **231 inventory evidence hashes**, all **82 frozen r3
harness hashes**, and the 11 live production files against the accepted full-suite
source binding. All 22 production/candidate file checks report OK in each worker.
The private candidate still differs only by the reviewed four-tuple declaration;
the inventories did not run an install hook against that declaration.

The reviewer launched no workload and made no product or harness edits. Checks
here were file reads, checksum/inventory verification and parsing of saved data.
No package, container, network or desktop command was run by this review.

## Outcomes and isolation

| Target | Create / inventory / stop | Unchanged installed package rows | Git / sudo / combined proposed additions |
| --- | --- | ---: | --- |
| Fedora 44 | 0 / 0 / 0 | 147 | 91 / 0 / 91 |
| Debian 13 | 0 / 0 / 0 | 78 | 55 / 2 / 57 |
| Ubuntu 24.04 | 0 / 0 / 0 | 92 | 46 / 2 / 48 |
| Ubuntu 26.04 | 0 / 0 / 0 | 87 | 53 / 21 / 69 |

For every target, the root package receipts and worker package receipts are
byte-identical before and after. All dpkg rows have installed/ok status. Each
worker records two successful native-absence assertions. Tracing the frozen
helper shows these use the real `os::native_pkg_probe` after cache flushing,
alongside PATH and `/usr/bin/git` absence checks; no query mock or installed Git
executable is involved.

Each inspected image configuration ID matches its immutable official pin in
`targets.tsv`, and recorded os-release agrees with the intended tuple. The
inspections show no mounts, added capabilities, devices, published ports or
privileged mode. Pasta networking, PID limit 256 and inventory
no-new-privileges remain set. Workers use copied source, clean environments and
private HOME/XDG directories, with container UID/GID 0/0. No nonroot sudo result
is implied.

Entry, worker-terminal and stop-entry process receipts contain only PID 1's
sleep keepalive. All final saved inspections are exited with PID 0. Successful
stop-command exit 0 is separate from the keepalive's exit 137; this does not
claim graceful sleep shutdown or an interrupted package operation.

| Target | Exact stopped r3 container ID |
| --- | --- |
| Fedora 44 | fe03edacd22dff7b2e0dfc0851e76ff519b086784cb5b10bc5425e7fe4cf3c7a |
| Debian 13 | bd87f3ff510809c3b412b8b518c9094336a79ca2f472424e263c10fa6ead4ba7 |
| Ubuntu 24.04 | e218e1091881ce7b994109af2b7f9c381f9f9e1ccc7c5567b7d076c3d7494400 |
| Ubuntu 26.04 | 0d9ef00c660e31576237f3ccb3437d8127fd1c4136518048de900d551d661afd |

## Resolver and trust checks

Independently matched every APT proposed package version and architecture to its
saved archive metadata, then recomputed archive-byte and Installed-Size sums.
All report totals match. Every summary package field, including filename and
SHA-256, matches the raw metadata. Ubuntu 26.04's separate Git/sudo sets share
five packages, explaining the combined count of 69. Fedora's complete tables
contain 91 distinct proposed Git additions, 91 combined additions and 17 distinct
git-core additions. Its rounded native estimates are 37 MiB archive / 142 MiB
installed for Git and 22 MiB / 86 MiB for git-core; sudo is already installed.

No resolver plan proposes an upgrade or removal. Debian's one package not
upgraded remains untouched. DNF's assume-no exit 1 accompanies complete plans
and deliberate cancellation; the sudo no-op returns 0. APT simulations complete
under the worker's checked error handling. The report correctly treats archive
bytes and installed sizes as metadata estimates, not measured transfers or disk
usage, and does not convert these inventories into transaction bounds.

Fedora retains official metalinks and package `gpgcheck=1`, while its existing
`repo_gpgcheck=0` is explicitly distinguished from signed repository metadata.
APT retains official sources, Signed-By keyrings, recommendations and settings
that disallow insecure, weak and downgraded repositories. Strict metadata refresh
completed. No source or command adds a repository/key or disables trust checks.
Recorded checksum fields are metadata evidence; no package archive was fetched
and checked for this inventory, and installed-package authenticity is not proved.

## Preserved failures and remaining gates

The original failed create and r2 failed inventory remain failed, with their
frozen artifacts and exact stop receipts preserved. They are documented in the
[harness review](2026-10-30-git-qualification-harness-review.md); none is counted
as an r3 success. The r3 retry used fresh role identities after checking both
previous container IDs were exited.

These userspaces share the host kernel. This evidence does not establish booted
SELinux/AppArmor enforcement, desktop behavior or the newcomer workstation
journey. It does not execute Git install/update/remove, nonroot sudo, identity
preservation, ownership recovery or fault cases. Each later transaction requires
its own fresh role-local resolver evidence, reviewed exact additions and resource
bound, plus root's stage clearance. No other role is approved by this review.

## Exact review binding

Raw artifact paths are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/` unless noted otherwise.

| Artifact | SHA-256 |
| --- | --- |
| docs/reports/2026-10-30-git-inventory-validation.md | 4a45e04ed11151cf642fc2a2282dfcc7e35ffd3a55145f39bb0244042eae94d4 |
| inventory-evidence.sha256, 231 files | dad244f85b73b342f90f0f90e8c431fa0ea14fa5e1d69b91ce78e55d0f9a420a |
| inventory-summary.json | 09b47cfc3bd5bf5c55e64953382e1769a3c5880f8ec3534e5655fb9bf1510d59 |
| harness.sha256, 82 files | 1e0ff8aa278007bc86fe450a958234d36f4a4e379f3b102be2f1cd94b084cf25 |
| bundle/bundle.sha256 | 6b4d7e28fe2948ca785a68101e542563eab2448618ad5c71d1052294c5212cb9 |
| Accepted full-git-r2 source manifest | ea341f1ec0e6377b3c15aa04a7009e1f57e5456e02009fb271ce4248413ca736 |

Verdict: Ship the inventory report as planning evidence for the separately
cleared next role. No tuple is qualified or enabled.

Not checked: live desktop notifications, independent host crash metadata,
actual package archives or installs, or any later qualification stage.
