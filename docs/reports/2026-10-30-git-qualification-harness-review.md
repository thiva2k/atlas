# Git qualification harness independent review

Date: 2026-10-30. Reviewer: independent implementation reviewer, separate from
the harness author and root executor. Applied `ponytail-review` to the concrete
frozen files and their connected production code.

What this change does: This harness prepares real package and user-configuration
checks for Git on Fedora 44, Debian 13, Ubuntu 24.04 and Ubuntu 26.04. It runs one
explicit stage at a time inside copied-source, rootless containers and retains
the evidence for each operation.

**PASS for the frozen harness preparation. No remaining confirmed findings.**
This verdict permits root to clear the separate execution gate for these exact
artifacts. It does not execute the harness, qualify a tuple or approve production
metadata changes.

## Scope and evidence

Reviewed the qualification plan, README, host controller, guards, snapshot and
bound preparers, sealing script, all inside workers, root receipt collector,
configuration/state/fault cases, fault shims, fixture and immutable target table.
Traced the public CLI and direct remove-hook calls into the previously reviewed
Git module, state helper, native API and runner. The expected load is one operator
and one live qualification workload, with 16 roles completed sequentially.

The review used file reads and independent checksum/inventory comparisons only.
It launched no tests, containers, package commands, network requests or desktop
programs, and sourced no shell code. Author syntax-check receipts are inspected
preparation evidence, not runtime evidence.

Independently verified all 48 entries in `harness.sha256`, all 35 entries in
`bundle/bundle.sha256`, and the exact 36-file bundle including its manifest.
There are no symlinks or nonregular bundle files. All 11 production runtime files
match both the current worktree and the accepted `full-git-snapshot-r2.sha256`.
The candidate is byte-identical except for one `MODULE_PLATFORMS` declaration
containing the four complete `x86_64:mutable` tuples. The declaration exists only
in the ignored qualification copy.

The accepted full-suite source and result were independently inspected in the
[implementation review](2026-10-30-git-portability-implementation-review.md):
2030 passing assertions, zero failures, terminal exit 0. The candidate declaration
itself has not yet been exercised in the target containers. At this review
checkpoint neither `execution-gates.json` nor a `roles/` result directory exists.

## Boundaries and assertions checked

The controller pins immutable images and their configuration IDs, uses
`--pull=never`, rejects conflicting names and unexpected mounts, and preserves
default confinement. It copies an exact allowlist rather than mounting the host
repository. Workers receive clean environments and private HOME/XDG paths; the
sudo cases require an actual nonzero UID and GID. The fixture sudo rule permits
only the exact native Git install invocation. No host credentials, session bus,
GUI or broad cleanup command is part of the flow.

A durable controller handle prevents overlapping stages. Entry and completion
checks require only the keepalive process to remain. An uncertain process result
retains the handle and blocks further work; it does not stop a possibly live
package transaction. No package deadline or automatic killing limit is used.
Stopping addresses only the recorded container after terminality and fault
restoration checks.

Each transaction needs a separately reviewed resolver bound. The bound ties
the role and stage to exact resolver receipts, native package/configuration/cache
fingerprints, package versions and expected additions. Current Podman storage,
evidence storage and host memory are checked immediately before entry. The
preparer, guard and README agree on at least **2 GiB available memory** and free
disk covering the archive estimate plus installed-size estimate plus **1 GiB**.
These are capacity checks, not hard limits on package-process consumption or
network transfer. Changed native resolution is detected by the resulting package
comparison and must stop subsequent work for review.

Root-readable package and history receipts surround user stages. Unprivileged
history observations are explicitly nonauthoritative. Repeated assertions retain
each raw invocation in a numbered call directory. Native absence queries are
flushed before checking a subprocess's installation result.

The cases assert actual managed state, effective Git values and preservation,
not only command exit codes. They cover install/repeat/update/remove, never-owned
inspection, native/external identity, real nonroot sudo paths, user overrides,
empty and included identity, XDG-only targeting and dual-file refusal, supported
symlinks and relative-origin refusal, active conditional includes, unsupported
owned-include spelling, strict and pending markers, legacy Fedora authority,
lock ownership, and publication failures with recovery.

File and Git fault wrappers return ordinary nonzero statuses. They do not inject
crash signals or replace production shell functions. APT's post-invoke hook is
separately identified as a real backend partial-transaction fixture. Fedora's
exclusion refusal and later explicit `git-core` preparation are honestly labeled
as resolver failure and manual prerequisite repair. Fault ownership is recorded
before mutation; terminal arm failures still reach narrow restoration. The DNF
backup is hashed and compared on restoration, and only the owned APT hook is
removed.

## Frozen identity

Paths below are relative to
`.local/state/atlas/git-qualification-20261030/` unless stated otherwise. The
manifest binds the individual controller, guard, worker, case and fixture hashes.

| Artifact | SHA-256 |
| --- | --- |
| harness.sha256 | 59ab56f352dea4cf79a38da93952ebcf76a1e0e4fd8bfcd91f09c24942e4a336 |
| bundle/bundle.sha256 | ef0d7669f53f84e0e047096ec524aeb8e0d4047f761cf0e824978b96c97d5f3d |
| accepted-source-binding.json | 7a8f202457fd54b10a317d2974a1964e2b762e84494a3aa3d04f8f4923a752b2 |
| candidate-only.patch | 621db438f5d9d77f97adfc93b5f19789cfd470dec8b2c8a0f4b1df66129614bc |
| bundle/candidate/modules/core/git/module.sh | ffe9edba5e3ca1de2bf6eeaef36489768f6d5125072e72147b203b2954c75fc2 |
| Accepted full-git-snapshot-r2.sha256 | ea341f1ec0e6377b3c15aa04a7009e1f57e5456e02009fb271ce4248413ca736 |
| Accepted full-git-r2.log | ada42e67742dabd7292ac57d2ed6a6c0d86f13035f74dc22d8ed9c92ddd66424 |
| docs/reports/2026-10-30-git-real-qualification-plan.md | 2630ceda7769f19dd777cded4684b58903260f92f92c7e958282e0e65f7650e0 |

Verdict: Ship the prepared harness to the separately cleared execution stage.

Not checked: actual local image identity, current resolver sets/resources,
container execution, package transactions, four-target results, desktop crash
notifications, booted native-security enforcement or the full newcomer workstation
journey. These remain execution and product-qualification gates; this file-only
review supplies none of those results.

## r2 review after the first create attempt

**PASS for the frozen r2 harness**, located at
`.local/state/atlas/git-qualification-20261030-r2/`. The initial PASS above is
historical and binds only the original preparation. Real execution exposed two
CLI-output assumptions that the initial file review missed; the initial attempt
is a failed create, not qualification evidence.

Podman wrote the CID as 64 hexadecimal bytes without a final newline. The
controller's bare `read` assigned the CID but returned 1, triggering errexit
before inspection, copying or workers. The same defect existed at all three CID
read sites. r2 captures the file with checked command substitution and validates
the complete resulting value as exactly 64 lowercase hexadecimal characters.
Missing files and malformed values still fail.

The original terminal guard also rejected the actual process table because
Podman padded `/bin/sleep infinity` with a trailing space. r2 strips surrounding
command-column whitespace before the same exact command/PID check. It still
rejects additional processes and unexpected executables, arguments or PID.

Read the author-run synthetic regression source and all 31 result entries.
The original raw-CID reads fail at each of the three sites; corrected reads pass
with and without a newline and reject short, long, nonhexadecimal, multiline and
missing inputs. The original guard rejects the saved actual padded table. The
corrected guard accepts that table and surrounding whitespace while refusing
an extra process and wrong command, arguments or PID. These are extracted CID
statements and file-only guard checks in a private environment. They do not
exercise Podman or the qualification workers. The reviewer did not run them.

Independently read the original raw CID, empty create stderr, process table and
root cleanup receipts. The sole process was PID 1 `/bin/sleep infinity`. Root's
stop receipt is 0 and the saved inspection binds the exact original CID
`79559e2f1e96c3f5b10542f58c1578c264bad6f8dabb0794a40071223f2af483`
to `Status=exited`, `Running=false` and the expected keepalive command. Root
reported standard stop's SIGTERM wait and SIGKILL fallback for this idle
keepalive; no package or worker had started. This is not a graceful-shutdown
claim or an intentional crash fixture.

The new base directory, container names and ownership label use `r2`. No old
role ledger or execution gate is inherited. Before every new create, the
controller requires that exact original CID to be exited, then applies its
normal sequential-role checks. The retry therefore does not bypass the previous
attempt's terminality by changing directories.

Verified all **62 r2 manifest entries**, all **48 original frozen entries**, and
the eight original attempt/cleanup hashes in the preservation receipt. The
original harness and evidence remain unchanged. The complete inside bundle,
its file/directory inventory, all production/candidate code and all case workers
are byte-identical to the first reviewed bundle. The only preexisting file
changes are the controller/guard correction, retry names/labels, README, sealing
bookkeeping and syntax receipt. Reviewed the new regression and revision files
as well. At this review checkpoint r2 has no gate file or role results.

| r2 artifact | SHA-256 |
| --- | --- |
| harness.sha256 | 98de00c5b52275471b72c9e31279926daf2e3633593ab8f107ddaed4dfbfdd07 |
| bundle/bundle.sha256, unchanged | ef0d7669f53f84e0e047096ec524aeb8e0d4047f761cf0e824978b96c97d5f3d |
| run-host.sh | e004c2508c057f6aaafc8892495ab0369a8657e76852b7365f39905db285a6f6 |
| guard.py | e3617ade7573069fd83e6851b4811ad183a60030b691f42b73283c28a523cd68 |
| format-regression.py | 28a4911744f0eb098712373b1b0986bacaf2379e8bb34a91a640bd984f38f217 |
| regression/results.json | bafe5cb602e6185a29c39203fe5a835aab7ca96b5904d2a6da06531e833d1b96 |
| revision.patch | 4e463fc8c67afa5b1e1ab41e2e6654b256146c15c7e2d382d0a31066eb20daef |

Verdict: Ship r2 to root's separately cleared retry stage. No remaining confirmed
finding in the reviewed correction. Resource/resolver checks and every actual
qualification result remain required. This addendum performed file-only review;
it ran no workload and makes no distro-support claim.

## r3 review after the first inventory attempt

**PASS for frozen r3**, at
`.local/state/atlas/git-qualification-20261030-r3/`. The r2 create succeeded, but
its Fedora inventory failed because the fresh image has no `cmp` command. The
earlier preparation review missed that harness prerequisite. Saved metadata and
resolver output do not turn this failed stage into a qualification pass.

Independently read r2's `inventory.log` and terminal receipts: create 0, inventory
1, stop 0. Its root before/after package files are byte-identical, with 147 rows.
The saved stopped inspection binds CID
`03889e755a0f7b62791dc0698d53de9b7e421a3ef314806d18fc06e9f4be82b7`
to exited/Running=false and the expected sleep command. No package installation
is claimed from this attempt.

The correction adds the pure harness helper `qual_bytes_equal` in
`bundle/bytes-equal.sh`. It hashes each input through stdin, explicitly returns
2 on either read/hash failure, and compares the two checksum outputs. This
preserves final newlines and binary bytes and avoids filename-dependent checksum
formatting. Explicit failure checks remain effective when `need` or an `if`
condition disables implicit errexit behavior. The helper changes no environment
or shell option and defines no replacement public command. Host sourcing occurs
after manifest verification; worker sourcing occurs through the existing common
helper. It adds no package prerequisite or production override.

Verified that all 30 comparisons across the six inside harness files are exact
mechanical replacements, with only the helper source line additionally inserted
in `common.sh`. The host controller's two comparisons use the same pure helper.
No `cmp` call remains in the runtime harness. The assertions and their failure
branches remain intact. All 22 production/candidate runtime copies remain
byte-identical to r2; the accepted production full-suite binding is unaffected.

Read the author-run regression and its 12 result entries and exit-0 receipt.
It reproduces the missing-`cmp` failure with a restricted private PATH, then
calls the real SHA-256 helper conditionally. Cases cover equal and differing
contents, empty files, final-newline differences, binary bytes, unusual filenames,
missing left/right/both inputs, and a directory read failure. These are synthetic
file checks, not runtime qualification. The reviewer executed none of them.

The r3 controller uses distinct names/labels and checks that **both** exact prior
CIDs are exited before any create. No earlier gate or role ledger is inherited.
Verified all 82 r3 manifest entries, the exact 37-file regular bundle inventory,
all 62 r2 frozen entries, all 48 original entries and the 12 r2 attempt/cleanup
hashes in the new preservation receipt. Earlier failed results remain unchanged.
At the review checkpoint r3 has no execution gate or role results.

| r3 artifact | SHA-256 |
| --- | --- |
| harness.sha256 | 1e0ff8aa278007bc86fe450a958234d36f4a4e379f3b102be2f1cd94b084cf25 |
| bundle/bundle.sha256 | 6b4d7e28fe2948ca785a68101e542563eab2448618ad5c71d1052294c5212cb9 |
| bundle/bytes-equal.sh | df2d778e9369a86cad8137fa423d45035cd5f7ffff70d8d3de6a14ce85ddd212 |
| bytes-regression.py | 2b3e04a920ae58bb4496c10b3424fa696a18797cc91b1c80c166cfa2623148e1 |
| bytes-regression/results.json | f1a5ff71166813a1b17179f355cae14d6a40d6239c1956d38aa32ff09bf4a0b4 |
| run-host.sh | 92ab852b653cb754003344f6b4d2fba1675962d9021241771bf0d1711c50f62b |
| guard.py | fe20521fc8a27f5f22c04c93a35be7add8ae44ffcadf4a03ec73e693ab8f3446 |

Verdict: Ship r3 to root's separately cleared retry stage. No remaining confirmed
finding in this correction. Resource, resolver and actual qualification gates
remain open. This review changed only its report and ran no workload.
