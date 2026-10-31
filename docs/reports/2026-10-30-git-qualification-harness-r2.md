# Git qualification harness r2: observed format repairs

Date: 2026-10-30. **Prepared for independent review; retry has not executed.**
The original Fedora inventory create attempt failed before any inventory,
package or qualification worker ran. Its result is retained as a failed harness
attempt, not qualification evidence. No product or engine code changed.

Root's create attempt produced container
`79559e2f1e96c3f5b10542f58c1578c264bad6f8dabb0794a40071223f2af483`, then exited 1.
Podman's cidfile was exactly 64 hexadecimal bytes with no newline. Bash `read`
assigned the value but returned 1 at EOF, so controller errexit stopped before
inspection and source copying. The same bare read existed at the previous-ledger
and existing-role sites. All three now capture the file through checked command
substitution and retain exact 64-hex validation; read failures still stop.

Root's first cleanup check found a second format mismatch: `podman top pid args`
included trailing table whitespace after `/bin/sleep infinity`. The old guard
rejected this harmless formatting before it could call stop. The revised guard
strips surrounding command-column whitespace, then applies the same exact PID 1
and command/argument checks. It still rejects additional processes, other PIDs,
executables or arguments.

The authorized synthetic regression completed **31 checks, zero failures, exit
0**. It reproduces all three original CID failures and the actual padded process
row failure, accepts raw/newline CID forms and table padding after repair, and
rejects short/long/nonhex/multiline/missing CIDs and unexpected process rows.
Only the three extracted shell read/assignment lines and file-only Python guard
ran, with private HOME/XDG and no desktop/session environment. No controller,
Podman, package, network, GUI or service workload was executed by this revision.

Root separately inspected and stopped the exact original idle container. Copied
receipts show create exit 1, stop-command exit 0 and final `exited` state. Root
reported Podman waited 10 seconds for SIGTERM, then killed the sole sleep
keepalive; its exit 137 is keepalive cleanup, not graceful shutdown, a package
interruption or a crash-injection fixture. Original logs and observations remain
under `.local/state/atlas/git-qualification-20261030/roles/fedora44-inventory/`.

The retry is isolated in `.local/state/atlas/git-qualification-20261030-r2/`.
Names are `atlas-git-20261030-r2-<target>-<role>` with a matching r2 run label.
Before any new create, the controller requires the exact original CID to be
`exited`, then checks its own sequential role ledger. It inherits neither an
execution gate nor a role ledger and cannot silently resume the failed attempt.

| Frozen artifact | SHA-256 |
| --- | --- |
| Original 48-file harness manifest, unchanged | `59ab56f352dea4cf79a38da93952ebcf76a1e0e4fd8bfcd91f09c24942e4a336` |
| r2 62-file harness manifest | `98de00c5b52275471b72c9e31279926daf2e3633593ab8f107ddaed4dfbfdd07` |
| Complete inside bundle manifest, unchanged | `ef0d7669f53f84e0e047096ec524aeb8e0d4047f761cf0e824978b96c97d5f3d` |
| Candidate module, unchanged | `ffe9edba5e3ca1de2bf6eeaef36489768f6d5125072e72147b203b2954c75fc2` |

`revision.patch` records every changed previously frozen file: controller, guard,
README, seal bookkeeping and syntax receipt. Additional files contain the narrow
regression, revision explanation and preserved original evidence. All 48 original
hashes were checked unchanged; all 11 runtime source files and the four-tuple-only
candidate delta remain bound to the accepted full-git-r2 snapshot. The worker
bundle, package/resource safeguards and qualification matrix are unchanged.

Syntax checks passed. Independent r2 harness review and root acceptance remain
required before creating its execution gate or running a retry. Root retains
plan.md, progress.md, cleanup, workload execution and support-promotion decisions.
