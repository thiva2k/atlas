# Docker repository ownership review

Date: 2026-11-04. Baseline: `4d2a2b2`. Scope: Docker repository ownership and interrupted recovery following the runtime repair checkpoint.

What this change does: Docker verification recognizes an unchanged Atlas-owned repository from an earlier source revision. Installation updates only a proven owned repository, preserves edited or unowned files, and records enough evidence to recover an interrupted publication without adopting another file that merely has matching contents.

Independent connected review accepted the implementation for isolated validation. The reviewer read the complete Docker module, README, existing and added tests, both runtime preflight callers, marker parser/writer, repository publication and cleanup paths, lifecycle hooks, package-query helpers and runner conditional semantics. The review used Ponytail review/audit, Karpathy guidelines and the scoped gstack critical/informational checklist. Expected load is one lifecycle operation at a time; this is not a complete release or milestone audit.

The design keeps the work inside RFC-0005's existing module-private writer and recoverable installing state. Two optional installing-marker fields record the pending hash and a constrained candidate basename. A retained hard link lets recovery prove that the destination is the actual candidate Atlas published. The marker commits ownership before candidate cleanup, and a distinct committed-cleanup state permits retry after unlink or marker-clear failure. Source policy and desired hash come from one validated private snapshot before pending authority is recorded. No engine interface, lifecycle hook, runtime dependency, package authority or platform declaration changes.

Historical verification checks the recorded live hash and actual repository policy; current checkout differences alone do not make the live installation unhealthy. Explicit install can converge to the current template. State-only marker writes preserve `repo_created`, and an unowned existing file cannot gain ownership through byte equality. Confirmed missing repositories use a new non-owning creation intent until publication is proven. Detachment uses recorded ownership and refuses unfinished recovery. Privileged reads check their statuses; install's privilege selection remains confined to its repository subshell, while remove uses a local selector.

The review identified and resolved these concrete issues before GREEN:

- Hash-only pending recovery could adopt an external equal-byte file after a known creation collision. Retained candidate identity now distinguishes it, including when cancellation writes are unavailable.
- Source policy validation and hashing needed to apply to the same bytes before pending authority existed. A private validated source snapshot now supplies publication.
- Candidate cleanup needed an explicit recorded ownership commit phase. Tests cover publication, ownership-commit, unlink and pending-clear failures, including commands that report failure after writing.
- Refusal tests initially missed witness/alias and symlink-referent preservation, and an unavailable marker writer could mask attempted adoption. The final tests check these artifacts, refuse first with a working writer, and prove retry after the external conflict is removed.
- Pending refusals needed actionable diagnostics. The outer install error now names the repository and installation record and explains inspection and retry.
- The source-stage EXIT trap initially ignored cleanup failure and could allow downstream package/service work. A separate failing regression preceded a checked trap that reports the retained stage, preserves an existing failure status and converts prior success into failure. Retained publication witnesses are excluded from this trap.

The final Docker file contains **249 assertions**: all **137** from the runtime checkpoint, **111** repository ownership/recovery assertions, and **one** source-stage cleanup regression. Fixtures retain private HOME, XDG, Atlas configuration, runtime, GnuPG and temporary paths, with package, systemd, Docker and privilege commands substituted. Private hard links exercise actual inode identity. Faults use ordinary nonzero exits; new recovery regressions invoke lifecycle hooks with explicit conditional status handling rather than relying on Bash errexit.

Root executed two reviewed RED stages, and the independent reviewer checked the saved evidence:

- Against unchanged runtime production: **169 passed, 79 failed**. The actual failed labels matched the complete pre-execution prediction, with no extras or omissions. Log SHA-256: `c826b61b19494b106aa1588f4d357fad3b0194c9147b853b48dcdb00ab03151e`.
- Against the reviewed pre-cleanup-fix candidate: **248 passed, 1 failed**. The sole failure was `docker repo source staging cleanup failure stops downstream work and recovers`. Log SHA-256: `5710755d0d1435fba4a335f7fb4f2c39c9e7bf844259d379f8328b950250a9b9`.

Final reviewed pins:

| Artifact | SHA-256 |
| --- | --- |
| Docker module | `bfdfc8a5eb28bcd129d63d5188988de0232bd98ed01b5ea0c17e2282c5bb09cc` |
| Docker README | `8395806e60a1c9aa6075b3ad3083a79dfacf70912d35ab71296224cb201ea856` |
| Docker tests | `beb61d7b02a3bd4f460fab81d38347f24eade6a41ca3f6c666d608a0f8253839` |
| Frozen GREEN 405-file manifest | `7803a53084a9f271b4a29ca0c2cc29ec194032623d57a5bf53fef22801f69e7d` |

The independent reviewer checked the prepared enclosures, actual frozen source and helper pins. The isolation probe passed (chunk `d7d52f`). Root's completed full isolated suite passed **2,613 assertions with zero failures**, including all **249 Docker assertions**. Session `86342` ended with exit **0**, final chunk `46cee9`, and `FULL_SUITE_EXIT=0`. The reviewer independently counted the saved pass/fail labels, confirmed the footer and rechecked unchanged module/README/test pins. The GREEN log SHA-256 is `23f60a2f7f0644c7001bd530fd1ed17fad08d0ca709c2ffaefe070c23212207b`. Root alone executed validation; the independent reviewer ran no workloads.

The enclosure clears ambient environment, isolates user/IPC/PID/network/UTS namespaces, and uses private writable temporary roots with read-only source and system-tool mounts. It excludes operator HOME, credentials, session buses and writable host configuration. Its private synthetic Git index covers the selected 405-file snapshot, excluding `.superpowers`, `.git`, `.local`, `.codex`, `.agents` and `.aws`; it does not audit the excluded history or real operator index. This new report was written after the freeze and is outside that tested source selection.

Verdict: Ship as a scoped local checkpoint for the reviewed Docker repository correction and regressions. All concrete findings from this review are resolved and the isolated full suite passes. This does not qualify a native platform or complete the cross-distro milestone or publication review.

Not checked: real Fedora Docker/systemd/package lifecycle, exact distro/module qualification, power-loss durability, concurrent malicious root modification, complete newcomer journey, final milestone security/release review or publication readiness. The retained-file protocol covers process interruption and reported command failures, not power-loss durability.
