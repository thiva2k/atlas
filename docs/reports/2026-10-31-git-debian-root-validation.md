# Debian Git root-install validation and controller recovery

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: The candidate installs native Git in Debian 13, records
its configuration ownership, verifies the installation and preserves it on a
repeat run. A harness process check stopped evidence collection after the worker
finished; a separately reviewed recovery collected the missing receipts without
rerunning the installation.

**Product assertions PASS: 30 assertions and nine individual CLI exits 0.**
**Original controller FAILED with exit 75. Recovered package comparison and
cleanup both passed.** The original worker's final process exit was not persisted;
there is no normal `native-install.exit` receipt. These distinctions are retained,
not replaced with a fabricated successful controller run. No remaining finding
in the recovered product evidence; the terminality harness defect needs repair
before subsequent APT runs.

## Target, source and prerequisites

Target: `debian:13:x86_64:mutable`, official image
`docker.io/library/debian@sha256:e2914ec98e08b24b4cee3cefcb9f90dfb5519f8d215a2ccf0c9a49b10b6e43de`.
Exact rootless container:
`031c1e3690d0c50b63dfedffed3e6fa041dcd12ace0069ee446f956ddd37df1c`.
The worker ran as container UID/GID 0/0 with private HOME/XDG paths, no host mounts
or desktop/session/credential access, isolated pasta networking and the reviewed
default confinement. Saved inspections match the expected image and identity.

All 82 r3 harness hashes and the accepted runtime source binding remain intact.
Each stage records 22 passing production/candidate source checks. The candidate
only adds the four reviewed platform declarations; production is unchanged and
no new tuple is enabled. This work does not change the 2,030/0 isolated-suite
baseline or substitute it for actual installation evidence.

Create, production-gate, fresh-cache, refresh and resolve-git completed with
controller exit 0. Before fixture refresh, production install/update correctly
returned 5 without changing user files or the 78-package baseline. The candidate
then encountered the real empty APT cache: `Unable to locate package git`, exit 4,
no native Git, no owned marker/fragment and no leftover locks. After the explicit
fixture metadata refresh, the same unchanged package baseline resolved Git.
This is not a claim that the module refreshes APT indexes itself or succeeds on
an untouched empty-cache image.

## Actual installation and repeated run

The reviewer independently matched all 55 resolver additions to raw package
metadata, including full versions, architectures, filenames and checksums.
Metadata totals were 29,061,260 archive bytes and 131,609 KiB installed size.
The reviewed bound allowed estimates of 64 MiB archives and 256 MiB installed
size, with 2 GiB minimum disk and available memory. Before execution, receipts
show 124,766,842,880 bytes free on storage/evidence and 11,034,943,488 bytes
available memory. Native trust/defaults were retained; no package timeout or
kill limit was introduced.

The actual command began at **09:12:20Z** and its individual install receipt
returned 0. Git's package is `git:amd64`, version `1:2.47.3-0+deb13u1`, runtime
`git version 2.47.3`, at `/usr/bin/git`; the native ownership query returned `git`.
Recovered root package receipts show **78 → 133 installed packages**, all with
installed/ok status. The exact 55 additions match the bound, with no changed or
removed original package. APT's one not-upgraded baseline package stayed untouched.

All nine numbered CLI receipts returned 0: unmanaged verify/doctor/status,
install, immediate verify, managed verify/doctor/status and repeated install.
Status changed from `not installed` to `installed`. The worker checked the
mode-600 `atlas-git-v1` ready marker, exact Debian tuple and native source.
Real Git returned the synthetic email `atlas-qualification@example.invalid`.
Repeat install reported `already satisfied`; independently compared snapshots
preserve global config, fragment and marker content, modes, owners and device/
inode identities. Captured package lists and history also match before/after
repeat, and neither Atlas nor Git configuration lock remained.

## Controller failure and recovered evidence

After all 30 assertions and `MODULE_STAGE_COMPLETE=native-install`, the original
controller's process guard found PID 1795, `[dpkg-preconfigu]`, alongside PID 1's
sleep keepalive. It had no state field, so it conservatively refused terminality
and returned **75** before final root receipts, copying or `native-install.exit`.
The global ownership lock and unresolved role receipt were correctly retained.

Fresh saved `top` and `/proc/1795/{status,stat}` evidence showed that exact child
was **state Z, parent PID 1**: already exited but unreaped by sleep. The separately
reviewed recovery script allowed only the known sleep plus this exact zombie,
rechecked identity/source/processes and collected root packages, history and
individual worker receipts. It then compared the actual package set against the
original bound. Collection completed **09:16:35Z, exit 0**; installation was not
rerun. The original controller exit 75 and unpersisted worker exit remain explicit.

Cleanup again verified that only the keepalive and exact zombie remained and no
fault hook was armed, then stopped only the recorded container. Recovery stop
completed **09:17:07Z, exit 0**. The final inspection confirms exited, PID 0.
The keepalive's separate exit 137 is not the package-command result. Only after
that confirmation did recovery archive and release the matching stale global
controller lock. The original unresolved role receipt and failed-run evidence
remain intact. No ordinary stage exit 0 was created.

## Evidence binding and remaining scope

Raw paths are under ignored
`.local/state/atlas/git-qualification-20261030-r3/roles/debian13-root/`.
Recovered output is in `recovery-20261031/collect/`; cleanup is in the sibling
`stop/`. The reviewer checked all numbered calls, complete package sets,
comparisons, process proofs and final stopped inspection directly.

| Artifact | SHA-256 |
| --- | --- |
| `bounds/native-install.json` | `e0b14028314c767a60caa3e321550fe28dc3b5cd5d9faafd5f4e95f382922bc3` |
| `native-install.log` | `85216578d017c1b47c464343f7b549204180664ac10042bd975d4839d232c908` |
| `recovery-20261031/recover.py` | `3db77dad207c34ea86da5eea50785f62284b6193f8ca953922300b1e1d7f5a23` |
| `recovery-20261031/collect/package-comparison.json` | `0f2f68562a6e19fa0a196cae0b67d9b5a84ec38b5a16b5e8dffbb224e7506ebc` |
| `recovery-20261031/collect/root-packages.stdout` | `ecebced42c6763f833430182aa5396713e8d847a53cc27c238210f30705b9088` |
| `recovery-20261031/stop/stopped-inspect.stdout` | `2171320ae19dc971a2cbda7ae3d12f541ddffe6c317fe7f0fbcb28ecbfa4c59d` |

**Verdict: Accept the recovered product evidence and preserve the controller
failure. Repair the process-state check before continuing APT qualification.**
Not checked here: nonroot sudo, external source reuse, existing user preferences,
update/remove, package-failure recovery, other distro installations, booted
native-security policy, desktop/newcomer behavior or host crash notifications.
The full Git matrix and tuple promotion remain open.
