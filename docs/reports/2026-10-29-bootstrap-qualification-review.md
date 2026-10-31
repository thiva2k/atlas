# Bootstrap qualification — independent evidence review

What this change does: The qualification harness runs the reviewed standalone
bootstrap artifact on clean pinned Fedora, Debian and Ubuntu userspaces. It
tests actual package/privilege behavior and checkout ownership, using disposable
Git fixtures plus a separately authorized default public HTTPS download.

Plan reviewed 2026-10-29; frozen harness and final results reviewed 2026-10-30.
**Final verdict: promotion-readiness PASS for the exact bootstrap candidate.**
All 662 qualifying checks and final cleanup receipts are reviewed below; two
failed fixture attempts remain explicitly excluded and preserved. Earlier
checkpoint statements record review history, not current outstanding blockers.
This reviewer has made no container, package, network or host changes. Root
owns execution authorization and tracking; the evidence agent owns the harness.

## Required scope

Accepted RFC-0039's Bootstrap/module qualification and Validation/release gates
require exact platform identity, real root/non-root paths, Git-present and
Git-absent behavior, failed/partial transactions and recovery. RFC-0027 retains
fresh canonical-main-only enrollment, existing-checkout preservation, private
marker modes and Git transport. Bootstrap evidence does not qualify modules,
desktop sessions or the full newcomer milestone.

The staged plan covers the applicable boundary without adding a universal VM
gate: exact frozen candidate bytes, empty-table refusal, real Git installation,
file/stdin entrypoints, repeated runs, actual sudo refusal/success, source and
ownership checks, conflicts, failure recovery and no execution of cloned code.
Separate clean roles preserve genuinely missing Git where required.

Local bare fixtures and an isolated URL rewrite safely exercise ownership and
failure cases. They do not establish the default HTTPS/TLS/CA first-download
path. Root has explicitly authorized one public default GitHub clone per target,
with Git already installed, a fresh unprivileged HOME/configuration, no rewrite
or credentials, HTTPS-only transport and no execution of downloaded code. The
published checkout commit must be recorded separately from the unpublished
installer hash. Other fixture cloning remains local and file-only.

## Resolved refinements

1. The existing nonempty-destination case returns at bootstrap's destination
   guard. Keep it, but add an actual Git clone failure using an absent/unusable
   local repository and an absent destination, asserting failure before
   ownership or cloned-code execution.
2. An unchanged dpkg status hash does not prove APT metadata refresh was skipped.
   Add captured-output evidence for no refresh/install on Git-present repeat
   and applicable recovery, without replacing the native package executables.
3. Recheck copied artifact hashes against the supplied reviewed hashes before
   producing `artifacts.sha256`. Checking sources only before copying could
   otherwise record self-consistent receipts for changed bytes.
4. Root identified a permissions-coverage gap: existing marker-file/link cases
   return before examining their mode-755 parent. Add an existing unsafe parent
   with no marker, preserve its mode/owner/inode and assert no marker or new
   launcher. This exercises the actual new permissions boundary.

No architecture conflict found in this plan. These are evidence corrections
within the accepted matrix, not additional module or service requirements.

## Frozen harness assessment

All four refinements above are present in the reviewed scripts. Additional
final checks require the public HTTPS clone's actual origin to be the canonical
URL, its branch to be main, and its marker/launcher to satisfy the same managed
checkout assertions as the fixtures. The public commit is recorded separately;
no published code or modules are invoked by this path.

The host controller uses digest-pinned images, distinct gate/root/sudo/failure
roles, ordinary rootless containers, no host mounts, no host networking or
privileged mode, and disabled proxy inheritance. The gate role has networking
disabled and no-new-privileges; sudo roles intentionally permit actual sudo.
Only package commands receive a narrow container-local sudo rule. Actual
non-root phases run as `atlasboot`; each case uses a disposable HOME owned by
that user. Package installation has no killing timeout. Keepalive stops are
explicit steps, separate from harness exits.

Copied installer hashes and the inside/prepare script receipt are checked in
the container before execution. Host script receipts are checked before new
container creation. Image identity, role label and running state are checked
before continuing a known container; existing logs refuse silent replacement.
The artifact staging script now compares copied bytes against the reviewed
hashes before publishing its receipt.

The shared `restore_fault` function removes and verifies absence of the unique
APT test hook, or restores DNF configuration and compares its original hash.
It runs explicitly before recovery and from the EXIT trap on early failure;
cleanup failure forces a nonzero harness result. This is normal/early-exit
cleanup evidence, not a claim about SIGKILL or host failure.

Reviewed SHA-256 values, under
`/tmp/atlas-bootstrap-qualification-20261029/`:

```text
5c60ca9793bcd79aea2a79a5e07fb73a76f115188a98d7318df69cf8a0baef95  run-bootstrap-host.sh
ad83cb737a9877343f5d93b4b30c6b82346dc6be8e43300af5568e941211fbdc  qualify-bootstrap-inside.sh
44381e85613790f36068fdf512d0564883f70c7b1d91afa9645a061e2d862b0b  prepare-bootstrap-user.sh
6a806b41bdc8db685038da3399484a62c30ff4044f749e96b7089a52d29608d0  stage-reviewed-artifacts.sh
6af027a5699f35131860de4f2f65ca2001a559b05393e2752e90cbc707f802d2  bootstrap-production-empty.sh
ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c  bootstrap-candidate.sh
```

Verdict: Ship. **Harness-review PASS for root's staged execution decision.**
There is no remaining review blocker in the frozen harness. This does not
enable platform entries: actual outcomes, failures and restoration receipts
must still be reviewed before promoting the exact candidate bytes.

## Actual-result review checkpoint — 2026-10-30

Independently inspected completed logs under
`/tmp/atlas-bootstrap-qualification-20261029/logs/`. Parsed every individual
CHECK line in the completed selected stage logs and confirmed the totals match,
with no FAIL entries. Completed receipts at this checkpoint include all four
empty-table gates (9 each), Fedora/Debian root and sudo lifecycle matrices (62
each), Fedora/Debian public HTTPS checks (9 each), and Ubuntu 26.04 root (62).
Fedora's unauthorized-sudo case and Debian's missing/unauthorized-sudo cases
also pass (7 each). Remaining stages were still running or not yet completed;
these observations are not an all-four qualification verdict.

The root/sudo controller receipts check the approved installer and harness
digests before execution. Inspected real user phases show UID 1000, genuine
missing Git before install, native command output, and owned marker/launcher
checks. Public HTTPS receipts assert canonical origin and main, record published
commit `2379b11c443e3b06155be9327814aa5d247a4831`, and report no package work.
That published commit is not the installer revision under qualification.

Reviewed the prepared promotion patch and
`docs/reports/2026-10-30-bootstrap-promotion-checklist.md`. The proposed support
claims are limited to Git setup, checkout and ownership on the four exact
tuples; module/desktop/newcomer qualification remains open. The staged bootstrap
hash is exactly `ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`,
matching the candidate used in the runs. The checklist requires full evidence
acceptance before application, preserves the distinction from currently
published main in the handoff, and requires post-promotion checks. The patch
was not applied by this reviewer.

**Result/promotion verdict pending:** remaining target stages, transaction
failure/recovery, final cleanup receipts and the completed qualification report
must be reviewed before all-four promotion. No additional blocker found in the
completed evidence or staged support wording.

### Preserved Fedora fault-fixture failure

The original Fedora failure-injection case did **not** produce the intended
backend failure. Its `excludepkgs=git` setting still permitted the `git-core`
provider; DNF installed 17 packages, the unchanged candidate correctly returned
0 and cloned, and the harness's expected-status assertion failed. Independently
read `fedora44-failure-install-failure.log`, including the failure and verified
restoration of `/etc/dnf/dnf.conf` to SHA-256
`925151c8e1f2b1dd097877f3b53c9a8e236fe5b391ca091e2da3164305b30faf`.
This is neither a passing failure-path test nor evidence of a production bug.

Root requested a separate fresh r2 fixture using `excludepkgs=git*`, with a real
assume-no preflight demonstrating no resolvable provider and restoration on
exit. Its review/result remains pending. A nonzero assume-no status alone
would be insufficient, because declining a valid transaction can also return
nonzero; the resolver output must establish the intended failure.

Debian 13 and Ubuntu 26.04 APT post-invoke partial-failure/recovery logs each
complete 12 checks with zero failures. Both contain candidate status 1 before
clone, actual installed Git, verified fault-hook removal and successful retry
with no package refresh/install output. Ubuntu 24.04 and final cleanup were
still outstanding at this checkpoint.

### Completed original matrix and reviewed r2 correction

Subsequently parsed every CHECK line and terminal total for all completed
successful original stages: **653 checks, all passing**. Totals are Fedora 149
and Debian/Ubuntu 24.04/Ubuntu 26.04 168 each. Each includes gate, root, sudo,
public HTTPS and unauthorized-sudo results; the APT targets additionally include
missing-sudo and partial-transaction recovery. The failed Fedora fixture is
preserved separately and excluded from those successful-stage totals.

Independently reviewed the narrow r2 harness in
`/tmp/atlas-bootstrap-qualification-20261029-r2/`. It uses a fresh Fedora-only
run identity and changes the failure exclusion only to `git*`. Its precheck
requires DNF status 1 **and** the exact exclude-filtering diagnostic, rejects
a transaction plan or user-abort result, and verifies Git remains absent.
The EXIT path compares original/restored DNF hashes and unchanged RPM database
hashes. No product code or candidate bytes changed.

```text
865e2ccee6352e8daf6c910b9dbfbe31b9a2f3580d5a1a505f138218bb526e20  run-bootstrap-host.sh
60b4a38322bc452ad7a2d49223c276d0b9eb46c2e0c190d4233c7778a2343629  qualify-bootstrap-inside.sh
84530b18f15812350081cc33ed44f44db8ff62ec3229a6436ac7073a283008c4  precheck-fedora-exclusion.sh
ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c  bootstrap-candidate.sh
```

**r2 harness-review PASS.** Its actual precheck/failure/recovery outcome and the
final cleanup/report receipts remain pending review; no all-four promotion
verdict is given at this checkpoint.

## Final result and promotion-readiness verdict — 2026-10-30

Read the completed
[real qualification report](2026-10-30-bootstrap-real-qualification.md),
original and r2 per-stage logs, final verification summary and cleanup receipts.
Independently parsed all **27 successful stage logs: 662 individual PASS
checks**, with each printed total matching its CHECK lines and zero FAIL lines
within those qualifying stages. This is 653 original checks plus nine from the
corrected Fedora failure/recovery run; it is not a claim that every attempted
harness invocation succeeded.

The r2 native precheck did establish the required condition: DNF returned 1
with `Argument 'git' matches only excluded packages.`, no transaction plan,
Git still absent, and identical before/after DNF and RPM database hashes.
Its automated wording guard expected another DNF version's message and returned
1. Root manually accepted the actual refusal before clearing the candidate
run; this reviewer independently read the native output and separate post-read
receipt. The failed guard remains a failed guard, not an automated PASS.

The ensuing actual candidate run returned 1 before checkout/marker/launcher
creation, restored the DNF configuration, then recovered with status 0 and
managed checkout state. It installed the normal 91-package Git set. Both
failure and recovery ran the unchanged candidate; no product repair or source
change was necessary. This establishes native Fedora resolver-failure recovery,
not Fedora post-transaction partial-failure coverage. The latter remains an
explicit limitation; the three APT targets have actual partial-failure evidence.

Cleanup independently checked from the retained filesystem receipts:

- All three copied stopped-container APT configuration directories lack the
  unique `99atlas-bootstrap-test-failure` hook.
- Both copied Fedora DNF configurations hash to
  `925151c8e1f2b1dd097877f3b53c9a8e236fe5b391ca091e2da3164305b30faf`.
- The terminal-state receipt contains exactly the 16 expected original roles
  and the separate Fedora r2 role, all stopped. Keepalive exit 137 is distinct
  from the successful harness exits and the two preserved harness failures.
- Original candidate, r2 candidate and staged-promotion bootstrap copies all
  independently hash to
  `ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`.

**Verdict: Ship. Promotion-readiness PASS** for bootstrap on
`fedora:44:x86_64:mutable`, `debian:13:x86_64:mutable`,
`ubuntu:24.04:x86_64:mutable` and `ubuntu:26.04:x86_64:mutable` using those exact
candidate bytes. No unresolved implementation or evidence blocker remains for
that scope. The reviewed promotion checklist still governs byte-identical
application, final documentation comparison and post-promotion checks.

No production file or platform entry was changed by this reviewer. No package
transaction was repeated. This verdict does not qualify any module, desktop,
login/reboot integration, alternate platform or the full newcomer milestone,
and does not authorize publication. The final security audit remains separate.
