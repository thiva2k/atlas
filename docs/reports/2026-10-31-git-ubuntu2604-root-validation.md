# Ubuntu 26.04 Git root-install validation

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: The candidate installs native Git in Ubuntu 26.04,
creates its owned configuration and synthetic identity, verifies that state
and preserves it on a repeated install. The revised host controller handles
an actual already-exited orphan child without interrupting evidence collection.

**PASS: 30 product assertions, nine individual CLI exits 0, native-install
controller exit 0 and stop exit 0.** No remaining confirmed finding in this
root/headless stage. The reviewer ran no workload; all conclusions below come
from independently checking the operator's saved receipts and frozen source.

## Target, source and prerequisites

Exact tuple: `ubuntu:26.04:x86_64:mutable`. Official image:
`docker.io/library/ubuntu@sha256:157dc3d6e4a3e4f2c68d12df9df9ed6e808b59af6d4c3757b432b4f519916725`.
Exact container:
`6f0566650b76bd5906c075adbae74e4e35efe03591a0f92fce65e4444a24af53`.
The rootless container's fixture used container UID/GID 0/0, private HOME/XDG
paths and isolated pasta networking. Saved inspections match the expected image
and default confinement, with no host mounts, credentials or desktop session.

All 91 terminal-v2 harness hashes remain exact. The inside bundle and runtime
source are unchanged; every qualification worker records 22 passing source
checks. The candidate's only production delta remains its four platform entries.
This stage enables no tuple and makes no full-module support claim.

Create, production-gate, fresh-cache, refresh, resolve-git, native-install and
stop each have controller exit 0. Production install/update returned 5 before
mutation. The candidate's genuine empty-cache install returned 4, leaving no
native Git, owned state or locks. The initial 87-package baseline stayed unchanged
through the prechecks and explicit fixture metadata refresh. This does not claim
that the module refreshes APT indexes itself.

## Actual package and configuration behavior

The independent pretransaction review matched all 53 selected package names,
architectures and full versions to raw archive metadata and the bound. Estimates
totaled 22,595,876 archive bytes and 104,078 KiB installed size. Declared capacities
were 64 MiB archives and 256 MiB installed size, with 2 GiB free disk and available
memory floors. Immediate pre-start receipts show 122,434,654,208 bytes free on
storage/evidence and 9,821,036,544 bytes available memory. Native repository,
signature and recommendation defaults were retained.

Native installation ran **09:29:38Z–09:30:06Z**. Independently parsed before/after
dpkg inventories show **87 → 140 installed packages**, exactly the 53 reviewed
additions, no changed or removed original packages, and installed/ok status for
all entries. Git is `git:amd64`, version `1:2.53.0-1ubuntu1.1`, runtime
`git version 2.53.0`; the actual executable resolves to `/usr/bin/git` and the
native ownership query returns `git`. The selected package is from official
resolute-updates/security repositories.

All nine numbered CLI receipts returned 0: unmanaged verify/doctor/status,
install, immediate verify, managed verify/doctor/status and repeat install.
The worker checked transition from not installed to installed, a mode-600
`atlas-git-v1` ready marker with the exact tuple and native source, and real Git's
synthetic email value `atlas-qualification@example.invalid`.

Repeat install reported already satisfied. Independent snapshot comparison
confirms unchanged global config, Atlas fragment and marker bytes, permissions,
owners and device/inode identities. Captured package lists and history also
remained identical across the repeat. No Atlas or Git configuration lock remained.

## Actual terminality case and cleanup

Both worker-terminal and stop-entry receipts contain PID 1's live sleep keepalive
plus PID 2157, parent 1, state `Z`, command `[dpkg-preconfigu]`. The new guard
accepts the runtime state of this already-exited orphan; it does not infer exit
from the bracketed name. The unchanged reviewed guard therefore completed the
normal controller path, including root package comparison and final receipts.
The ordinary stage receipts were produced directly; no recovery path was needed.

Native-install session 84484 and stop session 42906 are reported terminal 0,
matching saved exit receipts. Final inspection at **09:30:25Z** confirms the
exact container exited with PID 0. The keepalive's separate exit 137 is not a
package-command failure; no live worker was stopped.

## Evidence binding and limits

Raw paths below are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/ubuntu2604-root/`.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/native-install.json` | `4ac6c6c1caa35280a26f7df7d2e8c845ba33b50308ee33d1048c7e79cbc39785` |
| `native-install.log` | `9ba38f3918fa63cff72fac11373025fa8205a3cc2550b74a84552417b1b61965` |
| `native-install.package-comparison.json` | `ed79510d1f909a554156299a4c2762c6aed05df7be5004806c1b5fd64b72b280` |
| `native-install.after.packages` | `3da8424755228b0f5f5f263c6bd847b895257828d51be9fe37511f34a2fc7269` |
| `stopped.inspect.json` | `256d702e9111f813abf45eda7ca6a2c42e405ba36bf35b215a938eeebb2fbcf7` |

**Verdict: Accept this completed root stage and continue the remaining matrix.**
Not checked: nonroot sudo, external Git reuse, existing user preferences,
update/remove, package/file-failure recovery, booted native-security policy,
desktop/newcomer behavior or host crash notifications. Those gates remain open.
