# Fedora Git root-install validation

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: Atlas installs native Git in the pinned Fedora 44
userspace, creates its owned defaults and synthetic identity, verifies that
installation, and leaves it unchanged on a second install.

**PASS for this root-install stage: 30 assertions, nine individual CLI calls,
terminal exit 0.** Root executed the workload; this reviewer read and independently
checked its saved evidence. No remaining confirmed finding in this stage.
This does not complete the Git module's qualification matrix or enable a tuple.

## Execution and evidence

The exact target is `fedora:44:x86_64:mutable`, using official image
`registry.fedoraproject.org/fedora@sha256:351d714a39c16fda7f3d266c0e41b4f34b51e8dfc62f12ae83b8169d7a3c5c64`.
The rootless container runs the fixture as container UID/GID 0/0. It has no host
mounts, desktop/session sockets, credentials, added capabilities or privileged
mode. It uses isolated pasta networking and the previously reviewed private
HOME/XDG environment. The reviewer rechecked the saved runtime inspections.

The frozen r3 harness remains unchanged: all 82 manifest entries, all 36
bundle-listed files and the 11 live runtime files match their accepted hashes.
The private candidate differs from production only by its four exact platform
entries. All 22 worker source checks passed. The accepted isolated full-suite
baseline remains 2,030/0; no production or test code changed for this execution.

Raw evidence is under ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/fedora44-root/`.
The installation ran from **09:04:40Z to 09:07:46Z**. Root reported session 30888
terminal 0; the controller's `native-install.exit` independently records 0.

The prior create, refresh and role-local resolver had completed successfully
before the session interruption. On resumption, the exact recorded container
was exited with PID 0, exit 137 and `OOMKilled=false`; these facts do not establish
why it stopped. No native-install attempt or unresolved controller handle existed.
Root restarted only that container's configured `/bin/sleep infinity`. Saved
restart receipts confirm the same identity, image and confinement, with only
the keepalive before the next stage. No stage or earlier receipt was overwritten.

## Actual package transaction

The reviewed resolver was approximately 15 hours old. The unchanged controller
revalidated its package/configuration/cache-byte fingerprint and current resource
floors before installation. That fingerprint does not cover cache ages and does
not prevent native metadata refresh or resolver drift. DNF did refresh the
updates metadata during the actual command; its complete transaction proposal
still matched all 91 reviewed package names, architectures and full epoch/version
strings. The final RPM database independently confirms the same result:

- 147 packages before; 238 after; exactly 91 additions.
- No removed packages or changed versions among the original 147.
- Git and git-core version `0:2.56.0-1.fc44`; executable `/usr/bin/git`, native
  owner `git-core.x86_64`, reported runtime `git version 2.56.0`.
- Native package/repository defaults remained unchanged. The transaction log
  records package-file verification; git-core's RPM information records its
  Fedora signature. This review did not independently reverify every archive.

The bound allowed estimates of 64 MiB archives and 256 MiB installed size,
with 2 GiB minimum free disk and available memory. Actual pre-start receipts show
124,863,770,624 bytes free on storage/evidence and 11,011,682,304 bytes available
memory. These were capacity checks, not transaction-killing limits. The saved
proposal's rounded estimates were 37 MiB archives and 142 MiB installed size.

## CLI, ownership and repeat behavior

All nine separately numbered command receipts returned 0: unmanaged verify,
doctor and status; install; immediate verify; installed verify, doctor and
status; and repeated install. Status changed from `not installed` to `installed`.
The initial state genuinely lacked native Git and Atlas's marker/fragment.

The worker checked a mode-600 marker with schema `atlas-git-v1`, state `ready`,
the exact Fedora tuple and `source=native`. Real Git returned the requested
synthetic email `atlas-qualification@example.invalid`. The repeated install
reported `already satisfied`. Its before/after snapshots are byte-identical for
the global config, Atlas fragment and marker, including their content hashes,
modes, owners and device/inode identities. Package lists and captured package
history also remained identical across the repeat. No module or Git config
lock remained. The reviewer checked these comparisons directly, not only the
controller's success summary.

## Cleanup and exact binding

Both the worker-terminal and stop-entry process receipts contain only PID 1's
sleep keepalive. Root's stop session 46529 terminated 0; `stop.exit` is 0 and
the final inspection confirms exact container
`96fdfd8b8d68659f168ee50c1b2ae83425f836d6bc7aa4511b2537ce3e0a457e`
is exited with PID 0. The keepalive's separate exit 137 is not a package failure.

| Artifact relative to the role directory | SHA-256 |
| --- | --- |
| `bounds/native-install.json` | `3e88224a8675d6ca1fe14a6071add6a33199fbe22684f688cdaa2bf21cf40963` |
| `native-install.log` | `156ab339d9312bfefc2fb2b7174157006c452cfd740cbab67f98d37012ca1f54` |
| `native-install.package-comparison.json` | `0ac8af6078e7339cca6db75da37c777ca41223e52ff8429cc85156cbaef27494` |
| `native-install.after.packages` | `2fa2a537bfe55aefff21652813859f2470b2e2d6e7e7ffe5ae649250ae83df61` |
| `collected/native-install/native/calls/4-install.stderr` | `4c4c57356af5c27778ece07358035d9765dd3287a4c1344927eb5d41db5b8a20` |

**Verdict: Ship this stage's evidence to the remaining qualification work.**
Not checked here: real nonroot sudo, external Git reuse, existing user preferences,
update/remove, failure recovery, other distro installations, native booted
SELinux/AppArmor policy, desktop/newcomer behavior or host crash notifications.
Those retain their separate gates; no full-module support claim follows.
