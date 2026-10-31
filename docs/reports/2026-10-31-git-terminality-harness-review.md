# Git qualification terminality correction review

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: The host qualification controller now reads process
state before deciding whether a container still has work running. It accepts
already-exited orphan children, while continuing to refuse every live worker.

**PASS for the frozen additive correction. No remaining confirmed finding.**
This review ran no containers, package operations or test workloads. It read the
exact source/diff, synthetic results and saved actual Debian process evidence,
verified hashes, and performed compile-only Python syntax checks.

## Scope and behavior

The complete controller diff changes only its manifest/gate filenames and the
terminality call: collect PID, PPID, STATE and COMMAND, then use the new
`guard-terminal-v2.py`. Every other guard mode still calls the original guard.
Package bounds, identity/confinement checks, source validation, fault handling,
stage ordering, unresolved-handle behavior and explicit stop stages are unchanged.
There is no package timeout, kill instruction, runtime setting change or product
code change in this correction.

The new guard requires the expected live sleep keepalive at PID 1 with parent 0.
Every additional process must have runtime state `Z` and parent 1. Such a process
has exited and cannot execute package or file operations. Brackets around a
command name are not evidence of exit: a bracketed live process is still refused.
Unknown/live states, nonorphan children, wrong keepalive identity, duplicate PIDs,
missing or malformed columns and control bytes fail closed.

This addresses the concrete Debian failure: an exited `dpkg-preconfigu` child
remained unreaped by sleep PID 1. The original two-column guard refused it and
returned 75 after the worker completed. That original failure, its missing
normal-stage exit receipt and its separate recovered evidence remain unchanged.
The correction does not relabel or rerun the Debian stage.

## Regression evidence and preservation

The author ran 27 synthetic process-table cases in a private environment, without
containers or signals. The new guard passed **27/0**. Cases cover idle and running
keepalive states, one/multiple orphan zombies, unbracketed zombie names, live
R/S/D/T workers, deceptive bracketed names, nonorphan zombies and malformed input.
The saved actual four-column Debian process receipt also passed the new guard;
its hash matches the recorded acceptance receipt.

The old guard returned **21 passed / 6 failed** against the new four-column
contract. This is interface-regression evidence, not six independently discovered
old bugs: five intended accepted cases use columns the old parser did not expect,
and the old parser accepts its former two-column input. The real production-like
reproducer is the separately preserved Debian controller failure and process
state evidence.

Independently verified all **82 original frozen hashes**, all **91 new manifest
entries**, the complete unchanged inside bundle and the 11 live runtime files
against the accepted source binding. The new manifest contains exactly the
original 82 entries, the original manifest itself and eight additions: controller,
terminal guard, controller diff, regression source, RED/GREEN results, notes and
saved actual-receipt acceptance. The diff file exactly matches the two controllers.
Named Fedora/Debian execution and recovery artifacts retain their reviewed hashes;
Debian still has no `native-install.exit`, and its historical unresolved receipt
remains. No new execution gate was present at this review checkpoint.

## Exact binding

Paths below are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/`.

| Artifact | SHA-256 |
| --- | --- |
| `harness-terminal-v2.sha256` | `dd30ca3ca1841d3d4fbf07ccadc107a2bffb86b66e5c5adf51470c6494770d52` |
| `run-host-terminal-v2.sh` | `8cf5f0f500b5239446783ad88ff7b0b7dbb1cd3f1ebd733565b1eaf543231e2d` |
| `guard-terminal-v2.py` | `fd863b35f9ec4afa7a3aeee70b6dbceb0cfa5681070736e92ee96bcf954180ed` |
| Original `harness.sha256` | `1e0ff8aa278007bc86fe450a958234d36f4a4e379f3b102be2f1cd94b084cf25` |
| Unchanged `bundle/bundle.sha256` | `6b4d7e28fe2948ca785a68101e542563eab2448618ad5c71d1052294c5212cb9` |

**Verdict: Ship this correction to root's next explicitly selected stage.**
Root must bind the new gate to these reviewed artifacts before execution. Fresh
role-local transaction bounds and actual package/lifecycle evidence remain
required. No distro tuple is qualified by this host-side correction.

Not checked: a live run of the revised controller, other distro installations,
remaining Git qualification cases, desktop behavior or host crash notifications.
