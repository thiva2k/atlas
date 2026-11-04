# Fastfetch detached reinstall: independent review

Date: 2026-11-04

What this change does: Reinstalling detached Fastfetch now refuses a system
configuration created after Atlas released ownership. The refusal happens before
writing an installing marker or invoking the package adapter, preserving the
user's file and the detached state.

Review basis: `ponytail-review`, scoped follow-through on repository audit
finding 10, Karpathy guidelines, and relevant gstack data-safety, gate-integrity
and completeness checks. The assumed load is one workstation operator running
sequential lifecycle actions. This is not a complete gstack release review,
whole-repository audit, milestone approval or distro qualification.

## Connected review

Read the complete Fastfetch module, source config, README and tests; the runner's
conditional hook invocation, package adapter and assertion library; the existing
login-canvas absent/detached preflight; architecture, conventions, module-authoring
and contribution documents; and accepted RFC-0010/0034. Reviewed the design and
tests before production changed, then reviewed the actual repair freshly.

The two changed case lines in `module::install` at `module.sh:187` route
`absent|detached` through the existing `_fastfetch_preflight_absent` guard.
That helper at `module.sh:167` refuses existing
paths and dangling symlinks. Its failure returns explicitly before marker writes,
package operations or config writes, including under the runner's suspended
`errexit` behavior. The unchanged `check` requires installed state, so a detached
installation cannot bypass the guard even when the new file matches Atlas bytes.

The `installing|installed` reconciliation path, source-upgrade behavior,
privilege adapter and schema stay unchanged. Detached verify/update/remove retain
their existing no-ownership semantics. README recovery guidance explains how to
preserve the conflicting config or keep the module detached. No engine change,
dependency, abstraction or platform declaration was added.

No unresolved correctness, safety or unnecessary-scope finding remains in this
repair. Concurrent mutation after preflight is outside this sequential guarantee.

## Tests and isolation

Five new regressions follow actual mocked install/remove hooks with a custom
regular file, byte-identical file, regular-target symlink, dangling symlink or
directory at the released system-config path. Conditional hook calls reproduce
the runner's behavior. Each assertion script expects exit zero only after
refusal and preservation checks; a failed preservation assertion cannot count as
the expected hook failure. Checks cover marker bytes/mode, config bytes/type/mode
or link identity, target preservation and unchanged package/Fastfetch call logs.
Detached verification remains successful. A sixth control proves clean detached
reinstallation reaches installed, matching and healthy state.

The existing 28 assertions remain intact. The fixture now uses private HOME,
XDG homes and lookup directories, Atlas/GPG/runtime/temp paths, a nonexistent
private bus and no display discovery. Package/Fastfetch commands are substitutes;
unexpected privilege calls return ordinary failure 97. No crash signals are used.

Independently reviewed the frozen enclosure against the previous accepted
login-canvas enclosure: the base path and focused test list are its only changes.
Read-only runtime/source binds, private writable tmpfs roots, fresh PID/network
namespaces, a cleared environment and synthetic /etc isolate host configuration,
credentials and desktop/session paths. The worker verifies source hashes and
creates a synthetic Git index without host history, remotes or hooks. Root alone
operates workloads; this reviewer performs source and evidence checks.

## Evidence

Independently verified all 397 frozen RED source entries and read the complete
RED log. Root's enclosure probe exited 0; focused RED exited 1 and reported
**29 passed, 5 failed**, exactly the five predicted conflict regressions. The
clean reinstall control passed. Production was pinned to unchanged HEAD for RED.

| Artifact | SHA-256 |
| --- | --- |
| Reviewed repaired module | `9123dfe3802173ee6305ed0c69b5268edb34fcac5134364f02b2a766ccad5d1e` |
| Reviewed README | `b7650cca8fc0f1f4097a9d28d944b2f8990dd64c3fe4924ef8ee016162942a75` |
| Tests, unchanged since RED | `7ad6908a18e24149df39cb497237b6389e237f8b5e17f2863c989d9a2a7dc3c6` |
| RED source manifest | `5b61db0d85141aa9d526c1d516ec7e26143421a092e2914a233005939cd459b3` |
| RED focused log | `444744b8c4d7e10cfdc09a9c3c8b1c1b7dc3f88aa8e7f02182362351cb2ac162` |
| GREEN source manifest | `8ca0e1e4f98605500052525c62c62603a53818825304fafb9cf7a8caeb276a8d` |
| GREEN full-suite log | `876af24877e13478c32dc152a4e00720f0d42820f7a7a10b375e72276b9177af` |

The GREEN freeze is independently accepted: all 397 manifest entries verify,
and module/README/test hashes match the reviewed pins above. The worker is
unchanged from RED; the wrapper changes only its evidence base path and hashes
to `1422a9ad0842f72b86e411bfb1aaf9d0522aad28631830911c9e939bb71fd7f7`.
Only module, README, plan and progress content differs from the frozen RED set.
Root ran the probe and full suite on this snapshot.

Root's GREEN enclosure probe exited 0. Full-suite session `31720` terminated
with exit 0 and reports **2,375 passed, 0 failed**, including all **34 Fastfetch
assertions**. The reviewer independently checked the final log hash and terminal
summary, counted 2,375 passing assertion lines and zero failing lines, and read
the complete Fastfetch section. All five original failures now pass. Module
contract validation and recursive repository shell syntax also pass in the suite.
The final module/README/test hashes still match the reviewed pins. All 397 GREEN
manifest entries were independently rechecked after execution. No duplicate
focused GREEN run was needed; the full suite supplies that evidence.

Module/test Bash syntax and scoped `git diff --check` pass. The synthetic index
establishes the frozen candidate's checks only; it does not establish that the
live checkout's 51 historical ignored tracked files are clean.

Verdict: Ship as a scoped local commit. Connected review is clear, tests-first
RED is established, and the reviewed repair passes the full isolated suite.
Publication and milestone acceptance remain pending the user's review.
Not checked: native privileged deployment, real package
installation, Fastfetch rendering, distro qualification, the full newcomer
journey or final milestone/Cloudflare review. This guard-only checkpoint does
not establish any of those claims.
