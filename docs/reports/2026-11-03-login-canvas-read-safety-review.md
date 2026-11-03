# Login-canvas read safety: independent implementation review

Date: 2026-11-03

What this change does: Login-canvas now checks configuration access and both setting reads before changing settings or activation state. It rejects values its existing restore record cannot preserve, and activation requires a healthy installed image. Deactivation remains available when the installed image is missing or changed.

Review basis: `ponytail-review`, scoped `ponytail-audit` follow-through, and Karpathy's smallest-complete-change principles. The assumed workload is one operator on a Linux workstation, including repeated actions and interrupted activation. This is Phase A of the login-canvas audit repair, covering finding 6's login-canvas read sites and the connected image-health precondition. It is not a whole-repository audit, milestone release review, or distro qualification.

## Connected implementation review

Read the complete module, README, both existing test files, the new safety suite and fixture, relevant architecture/conventions/module-authoring documents, and RFC-0029/0030/0036. Traced every caller of the asset comparison helper and both settings readers. No new correctness, safety, or unnecessary-scope finding remains in the reviewed Phase A candidate.

- Configuration access checks run through the same privilege adapter as KConfig. Parent traversal, file readability/type, and explicitly confirmed absence are distinct. A readable config symlink remains supported; a dangling or nonregular target is refused. The access preflight is necessary because native KConfig can return a successful default for unreadable input.
- Checked capture preserves terminal newlines until validation and removes only the reader's framing newline. Empty, CR/LF-containing and literal reserved-sentinel values fail before mutation. A checked second-default read distinguishes genuine absence; a failed or changed confirming result fails closed. Ordinary spaces, equals signs and backslashes remain unchanged.
- Both hooks explicitly propagate capture failures in the runner's conditional invocation context. Deactivation requires both tools but returns early for absent/inactive state and does not require the installed image.
- Native `cmp -s --` replaces unchecked hash-output equality. It requires readable regular non-symlink source and installed files, and propagates comparison errors. Check, verify, remove and the install/update write fast path retain their existing roles; explicit update repair and source-upgrade-safe marker parsing remain intact. The removed hash helper has no remaining callers.
- The change retains schema 1 and existing privilege, activation, deployment and restoration mechanisms. It adds no engine branch, dependency or platform declaration.

## Tests and isolation review

The new suite contains 94 cases, alongside 44 existing login-canvas cases. It covers read failures with empty and plausible output across activation states, unrepresentable values, exact ordinary-value round trips, independent absent keys, ambiguous/failed/changed sentinel confirmation, unhealthy assets, comparison failure, missing tools, interrupted escrow reuse, configuration access and valid absence/symlinks.

All new hook calls use explicit conditional wrappers; assertions propagate failure. Refusal cases compare key values/presence, activation marker bytes/mode, and system-copy bytes/mode/type or absence, and require zero recorded mutations. Malformed-value deactivation uses `activating` state so the old active-state drift guard cannot hide the defect. Nonroot access cases prove the probe used the privilege adapter before any KConfig read.

Each case has private HOME, XDG configuration/data/state/cache/runtime roots, GPG home and temp storage. Display/session/agent variables are cleared; bus addresses point at nonexistent private sockets. KConfig and privilege tools are substituted, file mutations use private paths, and faults return ordinary nonzero statuses. Permission tests do not assume mode 000 denies root. The two existing test PREs now use the shared isolated environment without changing their assertions.

Root's frozen RED enclosure was independently reviewed against the accepted CI enclosure. Its only wrapper/worker changes were the evidence directory and focused three-test list. Runtime/source binds are read-only; writable roots are private tmpfs; network/PID namespaces are isolated; the copied source receives a synthetic Git index without host history, remotes, hooks or credentials.

## Evidence at this review checkpoint

Root's isolated baseline run completed after a successful enclosure probe: **61 passed, 77 failed, 138 total**, exactly matching the independent static prediction. The production module was unchanged during RED. The reviewer read the execution receipt and did not run workloads.

| Reviewed artifact | SHA-256 |
| --- | --- |
| Phase A module | `b9c48f1f9f0a78641540cd53e03b0f51f6f38f3e5dfbaae7a921d73533439c3e` |
| Module README | `d9ab1184dd72fabb4f86118febf25aa5a1dd3370ba3be233c79d1af840ebc79f` |
| New safety suite | `004d73471060483857d70b72f0e8e406eaa59035d466770144b5052eb3c4fff4` |
| Shared fixture | `0d50e62a6e254c2c24f053187c2baebd1f5e3dbff38d321a6d74d5eb59a79944` |
| Existing lifecycle tests | `bfb165a187fe4322eb9d4f12189427d3e338e4ce6914ff0bbbeccf901e7bff1e` |
| Existing activation tests | `94e34efbf34a484de14aef6df2788556ab66dbbb2b2513aa36ade4625cb762e6` |
| RED source manifest | `6be22fd640435265f76c782c6492f0f368996f03346807972c7d142234732654` |
| RED result log | `319e9eac9f37d78c557579211a3b71792ba8e95e15498820c03a593090533819` |
| Native result log | `423fd347f84a8604e9928c97217fd1ae47c4a1698f675185b6e7ae07c802a460` |
| Full-suite result log | `21b41a915fb3a0643346f1448a641be5efb2316d41f2cf2bcc821b0046250541` |

The 35-case native KConfig replay was reviewed against the candidate's actual privileged calls before execution. Its adapter accepts only the known private commands and unary access predicates, including explicit negation. Raw output is compared through files, preventing the oracle itself from hiding trailing newlines. Nonregular config attempts cannot reach a native FIFO read. Readable-symlink coverage reaches production capture and then stops at the first configuration writer with ordinary exit 77; it does not claim native writer symlink preservation. Body hash: `576c1b4690c0d7b5c21f8dd0f956d04098d5761ff4dd6cd32125a3b5e56d836e`.

Root's native run completed successfully after its isolation probe: **35 passed, 0 failed**, using `kf6-kconfig 6.31.0-1.fc44`. The reviewer read the full log and result receipt, verified all N1–N35 labels and the log hash, and confirmed the production candidate hash remained unchanged. N30 independently observed an unreadable regular config returning status 0 and the absence default followed by one newline; the module's access preflight correctly refused without mutation. This is headless native KConfig evidence against private files, not real greeter, host privilege or distro qualification.

Root's full-suite run completed successfully after its isolation probe: **2,369 passed, 0 failed**, with terminal exit 0. The reviewer read the final receipt and complete login-canvas sections, independently verified the log hash and counted all **138 passing login-canvas cases**: 25 activation, 94 safety and 19 lifecycle cases. Module, README and all four test-source hashes still match the reviewed candidate. No duplicate focused GREEN run was started; the full suite supplies the connected GREEN evidence.

The frozen GREEN and native snapshots share source manifest `d7778a57a96c938b771cadff23cb2a19da11adcb3eb60e56770eeb0fa6361de4` (394 files). The GREEN worker is byte-identical to RED; its wrapper changes only the evidence base path. The native worker changes only the focused branch to the exact reviewed replay body; its outer isolation/source-copy logic is unchanged. Independently checked pins:

| Enclosure | Worker SHA-256 | Wrapper SHA-256 |
| --- | --- | --- |
| Full suite | `9a25ee6664bbfdcc316a79c5093a167662c83b2e77871b28af3d527a69c67e78` | `a3671f26386063fbc6adf19107cc2ad3f8ffc222e764d8cc719c0c929024eb9f` |
| Native replay | `08bf72bca36ca0fc9bad2445953746ec7a1b3d12f4bb8d2975c329c684a17adf` | `711de2dbb564b4c27af9a221a13a55b3db00c3a33de26baeb8cc2337fac217ef` |

## Separate Proposed RFC-0041 design review

Read the complete revised proposal at SHA-256 `6963511c65090600296cfcb5f70258bbb3963a19c492eb8d85e6c882e7bb72b6`. Three findings from the initial design review are resolved:

1. Arbitrary absolute recorded paths could direct privileged cleanup at unrelated files. The revision fixes the production destination, rejects any other recorded path, and removes the undocumented environment override in Phase B only.
2. A loaded schema-2 prior referencing the system target could bypass fresh activation's refusal and leave restoration pointing at a deleted image. The parser must now reject that impossible combination.
3. A path/content record cannot detect byte-identical file replacement. The revision expressly promises content/type drift detection, not continuous inode identity.

The conservative legacy/no-adoption policy, manual recovery of a published-but-unrecorded orphan, exact-prior-first per-key restoration, checked cleanup before escrow consumption, and immutable-copy upgrade sequence are coherent for the stated workload. Source-release mismatch is checked before reuse/no-op paths. No further design finding remains in this revised proposal.

Recommendation: maintainer acceptance of the revised proposal's explicit decisions. Status remains **Proposed**; this recommendation neither accepts the RFC nor authorizes Phase B implementation. The proposed behavior requires its own tests-first implementation and review after acceptance.

Final index check found one RFC-0041 row in `docs/rfcs/README.md`, correctly marked Proposed and linked to the reviewed file; the proposal hash is unchanged.

## Remaining scope

Audit findings 7 (privileged system-copy ownership) and 11 (partial two-key restore) remain open. Phase A does not change the existing pre-drift deployment or unchecked copy cleanup. Proposed RFC-0041 defines those separately; it is not accepted or implemented.

Verdict: Phase A is approved for a scoped local commit: connected review is clear, tests-first RED is established, the full suite passes 2,369/0 and native KConfig passes 35/0 at the reviewed hashes. This is not milestone release or publication approval. Not checked: live greeter rendering/readability, real privileged system deployment, cross-distro support, Phase B implementation, or the final milestone/Cloudflare review.
