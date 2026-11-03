# Login-canvas read-safety repair

Date: 2026-11-03. Phase A source review, native replay and full isolated suite
passed.

## Problem and scope

Login-canvas captured two privileged KConfig reads without checking their exit
status. Under the runner's conditional hook invocation, a failed read could
still reach system-copy deployment or a settings write and could save an invalid
prior. Plain command substitution also removed terminal value newlines before
the line-based restore record could reject them. An installed marker alone did
not prove the staged image was healthy enough to deploy.

This repair covers main Ponytail audit finding 6 only within login-canvas, plus
the connected activation asset precondition. It preserves the existing schema-1
activation record, lifecycle boundaries and two-key restoration rules. It does
not repair findings 7 (privileged copy ownership) or 11 (partial restore retry).
Those require the separately proposed
[RFC-0041](../rfcs/RFC-0041-login-canvas-safe-recovery.md). RFC-0036 is unchanged.

## Implementation

- Check configuration type and traversal/read access through the same privileged
  identity used by KConfig. A genuinely missing file is valid; unreadable or
  non-regular input and dangling links are refused. Readable symlinks remain
  supported. This is necessary because native KConfig can return zero plus its
  default for an unreadable file.
- Check every read status and retain output framing until stripping exactly
  KConfig's final newline. Reject empty, CR/LF-containing or ambiguous reserved
  sentinel values before writes. A checked second-default read distinguishes
  genuine absence from a literal sentinel and refuses unexpected results.
- Complete both reads before any deployment, activation-state write or config
  write. Require both reader and writer tools for deactivation while preserving
  absent/inactive no-op behavior.
- Require regular, readable, non-symlink source and installed assets and compare
  their bytes with checked native `cmp`. Comparison errors cannot look like two
  equal empty checksums. Remove the now-unused checksum helper. The existing
  installation/update repair policy remains; deactivation does not require a
  healthy installed user image.

The full module, callers of the asset predicate, README, both existing test
files, new tests/fixture, relevant fonts/wallpaper capture and recovery patterns
and accepted RFC-0029/0030/0036 were read before the change. Karpathy's smallest
complete change rule and Ponytail connected-code checks guided the scope.

## Tests-first evidence

Root executed the reviewed tests-only snapshot before production edits in the
private `ponytail-login-canvas-fix-20261103/red-r1` enclosure. Its isolation probe
passed (exit 0, chunk `6b09a8`). The targeted run finished with **61 passed,
77 failed, 138 total**, exit 1 (session `61171`, final chunk `58c815`). Root checked
all 77 failure labels against the agreed prediction. The 44 original assertions
remained; 94 new assertions supplied the regressions and controls.

Evidence digests:

- RED log: `319e9eac9f37d78c557579211a3b71792ba8e95e15498820c03a593090533819`
- Frozen-source manifest: `6be22fd640435265f76c782c6492f0f368996f03346807972c7d142234732654`
- New safety tests: `004d73471060483857d70b72f0e8e406eaa59035d466770144b5052eb3c4fff4`
- Shared fixture: `0d50e62a6e254c2c24f053187c2baebd1f5e3dbff38d321a6d74d5eb59a79944`

New cases cover failed first/second reads with empty or plausible stdout,
fresh/inactive/active/interrupted state, terminal LF/CR and empty values,
literal-sentinel collisions and confirmation faults, exact scalar and independent
absence round trips, source/staged-image faults, comparison errors, required
tools, restore without the user asset, and same-privilege config access/type
checks. The raw per-key fixture preserves empty and terminal-newline values.

Each fixture has private HOME, all XDG roots, GPG/runtime/temp directories and
nonexistent private D-Bus addresses. Display, session and agent variables are
removed. Config/system paths are private; privileged and KConfig commands are
substituted and mutations are logged. Nonroot preflight tests require evidence
that the access probe used the privileged adapter. Ordinary nonzero exits model
faults; no intentional crash signals are used. Root's enclosure supplies the
outer host-filesystem and session boundary.

## Source review and native validation

The independent [Ponytail implementation review and scoped audit
follow-through](2026-11-03-login-canvas-read-safety-review.md) found no remaining
Phase A correctness, safety or scope finding. The reviewed module is pinned at
`b9c48f1f9f0a78641540cd53e03b0f51f6f38f3e5dfbaae7a921d73533439c3e`.
All four test files remain unchanged from the RED snapshot.

Root's isolated native replay passed **35 cases, 0 failures**, using
`kf6-kconfig 6.31.0-1.fc44`. The isolation probe returned 0 (chunk `e4a658`);
the replay returned 0 (session `51080`, terminal chunk `cc69ae`). Native log
digest: `423fd347f84a8604e9928c97217fd1ae47c4a1698f675185b6e7ae07c802a460`.
The frozen native/full-suite source manifest is
`d7778a57a96c938b771cadff23cb2a19da11adcb3eb60e56770eeb0fa6361de4`.

This headless replay exercised native output framing for both nested greeter
keys, absence/empty/literal-sentinel behavior and effective access failures
through the production helpers against private files. It confirmed that an
unreadable regular config can return zero and the absence default while the
module correctly refuses before mutation. Readable-symlink coverage reaches
capture and stops at the first writer with ordinary exit 77; it does not claim
native writer symlink preservation. No actual system deployment, host desktop
session, greeter rendering or exact distro qualification was exercised.

## Full-suite evidence and recommendation

Root's full isolated suite completed with **2,369 passed, 0 failed**, exit 0
(session `13321`, terminal chunk `283182`). Its isolation probe returned 0
(chunk `8d0715`). The suite includes all **138 login-canvas assertions**: 44
existing cases and 94 additions. No duplicate focused GREEN run was needed.
Root confirmed all 2,369 passing labels and zero failure labels. The suite-log
digest is `21b41a915fb3a0643346f1448a641be5efb2316d41f2cf2bcc821b0046250541`;
the frozen source manifest matches the native replay manifest recorded above.
Root's scoped syntax and diff checks also passed. Both validation processes are
terminal; no live process is needed to resume this checkpoint.

The 394-file runtime snapshot excludes unrelated `.superpowers` history and its
local untracked ignore rule, as well as the new RFC/reports. The known 51
live-checkout ignore matches and unrelated files were preserved. This snapshot
pass is not a clean ignore-policy result for the live checkout; see the
[CI review's isolation boundary](2026-11-03-ci-git-review.md#evidence-and-isolation).
The author executed no workload, privileged/package/desktop operation, staging
or commit.

Root final review accepted the source, regression design, native replay and
reconciled reports. It also applied the relevant gstack review checklist to
input validation, data preservation, test integrity and connected callers. This
is a scoped checklist review, not the full gstack release workflow.

Recommendation: commit this reviewed Phase A repair as a scoped local
checkpoint. Findings 7 and 11 remain open pending maintainer acceptance of
RFC-0041 and its separate tests-first implementation. RFC-0040 and RFC-0041
remain **Proposed**. This checkpoint grants no publication approval, exact distro
qualification or live greeter support claim. The complete newcomer journey,
whole-repository milestone review and final Cloudflare audit remain separate
work.
