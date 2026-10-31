# Ubuntu 24.04 Git root-install validation

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: The candidate installs native Git in Ubuntu 24.04,
creates its owned configuration and synthetic identity, verifies it, and
preserves that state on a repeated install.

**PASS: 30 product assertions, nine individual CLI exits 0, native-install
controller exit 0 and stop exit 0.** No remaining confirmed finding in this
stage. The reviewer inspected saved evidence only; the operator ran the workload.
This is root/headless installation evidence, not complete Git qualification.

## Target and boundary

Exact tuple: `ubuntu:24.04:x86_64:mutable`. Official image:
`docker.io/library/ubuntu@sha256:78d4744ead1f5b19b04d0df558ab182a5300903900755e515b2ca4d10eb2044d`.
Exact container:
`14a43069a11b6b904cf1abecc71f7b275abd8132e87569195efb267a7756a67d`.
The rootless container's worker used container UID/GID 0/0, private HOME/XDG
paths and isolated pasta networking, with no host mounts, credentials or desktop
session. Inspected image identity and confinement match the reviewed harness.

Execution used the accepted additive terminal-v2 host controller. All 91 frozen
hashes remain exact; the inside bundle and production source are unchanged.
All qualification workers record 22 passing production/candidate source checks. The private
candidate's only production delta is its four platform entries; no tuple is
enabled in the working tree by this test.

## Prerequisites and actual transaction

Create, production-gate, fresh-cache, refresh, resolve-git, native-install and stop
all have terminal controller receipts of 0. The first four operational prechecks
preserved the 92-package baseline. Production install/update returned 5 before
mutation. The candidate's actual empty-cache installation returned 4 with APT's
`Unable to locate package git`, leaving no native Git, owned state or locks.
Only after explicit fixture metadata refresh did the actual installation run.
This does not claim that the module refreshes APT indexes itself.

The reviewer independently matched all 46 selected name/architecture/full-version
rows and archive metadata to the role-local bound. Estimates totaled 18,892,596
archive bytes and 90,522 KiB installed size. The 64 MiB archive/256 MiB installed
capacity bound and 2 GiB disk/memory floors were satisfied immediately before
execution: 122,503,811,072 bytes free on storage/evidence and 10,110,963,712 bytes
available memory. Native repository/trust/defaults were retained.

Native installation ran **09:25:11Z–09:25:25Z**. Independent package comparison
confirms **92 → 138 installed packages**, exactly the 46 reviewed additions,
with no changed or removed original packages. All resulting dpkg records have
installed/ok status. Git is `git:amd64`, version `1:2.43.0-1ubuntu7.4`, runtime
`git version 2.43.0`; `/usr/bin/git` resolves to the native executable and its
ownership query returns `git`. The selected package is from the official
noble-updates/security repositories.

## CLI behavior, ownership and cleanup

All nine separately numbered calls returned 0: unmanaged verify/doctor/status,
install, immediate verify, managed verify/doctor/status and repeat install.
Status changes from not installed to installed. The worker checked a mode-600
`atlas-git-v1` ready marker with the exact Ubuntu tuple and native source.
Real Git returned the synthetic email `atlas-qualification@example.invalid`.

Repeat install reported already satisfied. Independent before/after comparison
shows identical global-config, fragment and marker bytes, permissions, ownership
and device/inode identities. Package lists and captured history also match across
the repeat, and no Atlas or Git configuration lock remained.

The worker-terminal and stop-entry process receipts both contain only the sleep
keepalive; there was no orphan-zombie exception in this run. The revised controller
completed normally. Native-install session 30864 and stop session 9834 are
reported terminal 0, consistent with the saved receipts. Final inspection at
**09:25:45Z** confirms the exact container exited with PID 0. The keepalive's
separate exit 137 is not a failed package command.

## Evidence binding

Raw paths are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/ubuntu2404-root/`.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/native-install.json` | `e5bfa0c3a093275b759f9601ae2babcee37893080e3337e4dd6182d9290bc9d5` |
| `native-install.log` | `fdb339482e1f33a830ec22acfd4d65fc219799e930e1121149de7b45728dcdbb` |
| `native-install.package-comparison.json` | `bea3e188daa67ac04ab96a6c324095ffaeac0c60ca21cef7cb5a360c0e7920fd` |
| `native-install.after.packages` | `6029f3621477128b728912b9bdae2061b9643262c930594d90f2f1d1cfac0e44` |
| `stopped.inspect.json` | `ccf27eeea6db72e1d4900976b73bea278232e94f3145bde609ae85f757fdca8a` |

**Verdict: Accept this completed root stage and continue the remaining matrix.**
Not checked: nonroot sudo, existing user preferences, external Git reuse,
update/remove, injected package/file failures and recovery, native booted-policy
behavior, desktop/newcomer journey or host crash notifications. No full-module
support claim follows from this stage.
