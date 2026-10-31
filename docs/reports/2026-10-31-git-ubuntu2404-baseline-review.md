What this change does: A fresh owned Ubuntu fixture records the actual
normal-user and root prerequisites for the conditional offline APT route.
It reuses the accepted image/setup and adds a read-only inventory plus graceful
cleanup for the new guest identity.

Independent Ponytail review, 2026-10-31. **Scoped executable PASS; no unresolved
findings.** Frozen `review-bindings-baseline.json` SHA-256:
`2a7936a9d1aa20ece6c92c7c1affd804acb99ac6d1e949884aafe3b7a99599fd`.
All ten entries, the implementation report and all five dependency pins match.
Adapter `baseline.py` is
`cd48204f982210ed97f2dbe43e0e6cee345198360013d0c3e8998ccdf8959a76`;
collector is
`a0c973388c884054cc91413a512237c99c4828b011e1f06113fb229189cabf5b`;
control is
`5b8cfd35b1cfc08bf6e47574a1f061085ddde9d8c63855f342a6162cecd50ddf`.

Read the connected adapter, collector, unchanged setup entry point, cleanup
delta, tests and runbook. The old worker's `baseline` action is not called:
only `inspect` and the separate inventories run. Normal/root identity checks
preserve normal loginuid and require the correct HOME; root observation does
not rewrite the nonroot sentinel. Authentication files are not read, rejected
credential-bearing text is suppressed, output is bounded, and missing tools,
access gaps, unexpected sources/proxies and changed package history remain
explicit holds. APT cache-generation suppression is command-local; there is no
index refresh, resolver transaction, installation or trust/default edit.

Before claim archival, the adapter matches both accepted successful terminal
hashes, original launch bytes and recorded VM/supervisor absence. It renames
the claim intact and records its hashes rather than deleting evidence. Fresh
source/root/action gates and resource checks precede the new owned no-NIC VM.

One independent draft finding is fixed: the sudo matcher originally missed
Bash's bracketed-paste control prefix followed by carriage return. The retained
regression fails with that actual terminal shape, then passes after exact-token
matching accepts carriage return/start/newline. Password transmission remains
prompt-dependent and single-use, with transcript redaction; cached sudo sends
none. Initial getty observation is 180 seconds, while subsequent authentication
bounds remain unchanged. These observation limits do not kill guest processes.

The new cleanup derives MainPID from the native unit, rechecks PID/start across
two samples and retains exact packaged helper/argv/hash/version/configuration,
empty children/locks and refusal of active or unknown peers. The previous
invalid no-argument APT clear call is absent. Same-guest QMP identity, one
graceful ACPI request and original-supervisor terminal evidence remain required.

Read fifteen saved passing private-environment pure/stub tests, including the
actual embedded cleanup collector, strict native API stubs, dynamic PID/start,
claim archival, failed-stage refusal, sudo paths and getty ordering. No reviewer
test, runtime probe, VM action or package command was executed.

Verdict: Ship the frozen prerequisite sequence for root-controlled execution:
prepare, fresh-resource launch, normal login, provisioning, inspect, normal/root
inventory and graceful cleanup. Actual receipts need independent review.

Not checked: real baseline execution or new native output/serial behavior.
Inventory exit 0 does not clear its holds or authorize cache transport/packages.
No Git lifecycle, final-path policy behavior or support promotion is approved.

## Same-guest collector v2 correction

**Scoped PASS for corrected normal/root observations only.** Original native
queries exited successfully, but the unstructured secret filter suppressed
public `passwd` package and `1password` profile names; source scanning also
counted a documentation URL in a comment. Original receipts remain preserved.
Normal-user AppArmor access and cache limitations are not erased by this fix.

All eight entries in `review-bindings-baseline-v2.json`, five dependency pins
and the saved-root fixture hash match. Freeze SHA-256:
`71f4fe0449b45b814b7ba3489d2437c983d7df362f696487f49c5ac2edd82b84`.
Collector SHA-256 is
`a9fc1aee4ce4e93f56955e5e5d80404c4ab5c8b317f60b1c98fdffd513c32144`;
adapter is
`dd441613691ac7ab4de0d5709a6bbe89fb449093619b90e6ce9a06fc52d857a0`.

Public structured decoding applies only to the exact fixed dpkg/aa-status
commands. Package fields, JSON keys, modes, labels, executable paths and PID
strings are validated; unknown shapes are suppressed. The unstructured
credential filter and authentication-file nonreads remain unchanged.
Independently read [AppArmor 4.0.1 source](https://gitlab.com/apparmor/apparmor/-/blob/v4.0.1/binutils/aa_status.c):
its version-2 JSON uses the reviewed profile/process fields, string PIDs and
modes. This corroborates the parser shape, not installed-output proof.
Active-source parsing uses enabled deb822 URI fields and active `.list`
repository fields; comments/disabled stanzas do not establish origins.

Seven saved focused tests pass, with earlier false-suppression RED retained.
Fixtures use actual saved source/profile data and the signed image package
version; constructed AppArmor JSON remains explicitly source-based. The
trimmed adapter exposes only normal/root collection, requires prior terminal
same-UUID evidence and writes distinct v2 receipts. Sudo, identity, source,
output and prepared-root gates remain intact. No runtime or tests were run by
this reviewer.

Verdict: Ship the frozen v2 correction for one freshly gated normal/root pair
on the same guest, followed by result review and previously approved cleanup.
No cache transport, package action or policy/support qualification is cleared.

## Actual corrected prerequisite result

**Accepted for the conditional offline-APT prerequisite decision only.**
Independently rehashed root inventory
`3cb5296f283938fb3d25c1a67c84aab5112fa8968c29941fad86ec99bb4a1b98`
and normal inventory
`3f21dd71b15fe75f8553fab0913ed1063b5daee9ac570b57ab2a47d01c89b088`.
Each parsed object equals the single result in its hash-bound console, with
terminal exit 0 for UUID `b7e79273-43da-4db0-a5d9-d4d51050879c`.
Normal UID/HOME are 1000 and `/home/atlasqual`; root UID/HOME are 0 and `/root`,
both preserving loginuid 1000.

Both inventories contain 284 identical package rows and establish Git package
and executable absence. APT is 2.8.3, architecture amd64, with no foreign
architectures. Active repositories are exactly the approved HTTP archive and
security origins, using `/usr/share/keyrings/ubuntu-archive-keyring.gpg`;
source/keyring bytes and effective configuration are recorded. Loopback is up,
the source ISO is read-only, and required native tools and Python HTTP/socket
modules are available. No credential/proxy/source hold remains in root output.

Root reports no holds. Normal-user AppArmor exit 4 and unreadable root-owned
cache lock files remain visible; separate root observations resolve those
inventory gaps without changing permissions. AppArmor reports 112 loaded
profiles (18 enforce, 4 complain, 90 unconfined) and zero process groups in that
snapshot. This does not establish Git attachment or lifecycle policy behavior.
Root cache inventory contains only empty lock files, no indexes or archives;
empty `apt-cache policy git` output supplies no resolved package candidate.

Sources, keyrings, caches, state and policy-file inventories match the original
observations; native status/history remain unchanged around each collector.
Original false-hold receipts are preserved. The effective APT update pre-hook
starts native `apt-news.service` and `esm-cache.service` asynchronously. Later
preparation must preserve those defaults and account for their work in its
receipts/idle checks, rather than silently disable them.

These facts satisfy the observed baseline conditions for developing/reviewing
the bounded static-transport integration. Actual authenticated native update,
complete strong-hash resolver manifest, archive acquisition/cache reuse, state
effects and subsequent Atlas lifecycle remain unproved. Cleanup terminality is
separate and is not inferred from successful inventories.

## Final baseline closeout

**Accepted: bounded prerequisite inventory and graceful cleanup complete.**
Final operator report SHA-256:
`c47aff4f7ee02d2470be2f7d48feba87696c6e5c86df58b70b5b864faa99866b`.
All 60 final checkpoint bindings independently match; checkpoint SHA-256:
`7debf8d6e91b8932d8c8f22cf2bd4c55c178bbc796b5c5e3d8c9e8bbdbb659ab`.
Independently compared saved native package rows with the vendor manifest:
all 284 names/versions and qualified architecture suffixes agree, without
collisions, after mapping suffixes to the separate native Architecture field.

Fresh cleanup evidence binds the same UUID, native helper PID 614/start 12544
in both samples, false shutdown-install configuration, no children, no held
locks and no scan errors. Exactly one recorded `system_powerdown` received
QMP acknowledgment. Original QEMU PID 543047/supervisor 543036 match the launch;
the original supervisor's terminal receipt records exit 0, SHA-256
`76acc4cf75d6aa4425714c1b4ac8867f309bdd859f1ce3583bb6465a3f5d1587`.
Saved actual-host evidence confirms those processes and observer 546655 absent;
its three embedded receipt hashes and values match. No forced-stop inference
or unavailable-tool-session inference is used. The former firstboot claim was
preserved through the explicit archive mapping.

No runtime action or test was performed by this reviewer. Full Git lifecycle,
native authenticated cache preparation and support promotion remain open.
