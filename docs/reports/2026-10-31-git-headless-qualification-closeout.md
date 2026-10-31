# Git headless qualification closeout

Date: 2026-10-31. Independent file-only engineering review using
`ponytail-review`; execution belonged to the sole runtime operator.

What this change does: The candidate declares four exact Git platform tuples
and exercises native acquisition, nonroot operation, configuration ownership,
repeat runs and recovery in isolated containers. The production implementation
has not been promoted or changed by this closeout.

**Recommendation: accept the specific headless evidence below. HOLD tuple
promotion pending applicable native-policy and file-label acceptance.** All
16 planned headless roles have accepted scoped evidence. This is not completion
of Git's real-system qualification or the broader Linux newcomer milestone.

## Completed evidence

All targets are `x86_64:mutable`, using the official digest-pinned images in
[targets.tsv](../../.local/state/atlas/git-qualification-20261030-r3/targets.tsv).
The four independent inventories passed with unchanged installed packages;
[inventory review](2026-10-30-git-inventory-review.md) and
[inventory validation](2026-10-30-git-inventory-validation.md) contain their
source, native trust, resolver and isolation evidence. Inventory estimates are
not package-installation results. Each linked role report defines its exact
image, container, package versions, bounds and receipt paths.

| Target | Inventory baseline | Root native role | Nonroot/lifecycle role | Package failure/recovery role |
| --- | ---: | --- | --- | --- |
| Fedora 44 | 147 packages | [30 assertions; 91 additions](2026-10-31-git-fedora-root-validation.md) | [UID 1000; 798 assertions / 265 invocations](2026-10-31-git-fedora-sudo-validation.md) | [10 refusal + 23 recovery assertions](2026-10-31-git-fedora-failure-validation.md); separate 17-package manual fixture |
| Debian 13 | 78 packages | [30 assertions; 55 additions; controller recovery](2026-10-31-git-debian-root-validation.md) | [UID 1000; 750 assertions / 251 invocations](2026-10-31-git-debian-sudo-validation.md) | [10 failure + 26 recovery assertions](2026-10-31-git-debian-failure-validation.md); actual 55 additions before backend error |
| Ubuntu 24.04 | 92 packages | [30 assertions; 46 additions](2026-10-31-git-ubuntu2404-root-validation.md) | [UID 1001; 750 assertions / 251 invocations](2026-10-31-git-ubuntu2404-sudo-validation.md) | [10 failure + 26 recovery assertions](2026-10-31-git-ubuntu2404-failure-validation.md); actual 46 additions before backend error |
| Ubuntu 26.04 | 87 packages | [30 assertions; 53 additions](2026-10-31-git-ubuntu2604-root-validation.md) | [UID 1001; 750 assertions / 251 invocations](2026-10-31-git-ubuntu2604-sudo-validation.md) | [10 failure + 26 recovery assertions](2026-10-31-git-ubuntu2604-failure-validation.md); actual 53 additions before backend error |

Each root role records nine successful CLI calls, native owner/version checks,
managed health and repeat preservation. Actual Git versions were Fedora 2.56.0,
Debian 2.47.3, Ubuntu 24.04 2.43.0 and Ubuntu 26.04 2.53.0. Actual package sets
matched their independently reviewed resolver bounds, without upgrades or
removals of baseline packages. APT's initially empty metadata cache produced a
preserved ordinary refusal; strict native metadata preparation was a fixture
step. Atlas does not acquire responsibility for refreshing package indexes.
The unpromoted production declaration refused unsupported APT targets before
mutation; the isolated candidate supplied the proposed tuple declaration.

The nonroot matrices include native install, lifecycle, 20 configuration cases,
managed-state repair, ordinary file-operation faults and writer/lock conflicts.
They cover user preferences, supported global paths/symlinks, externally located
Git, no-op backup/restore and removal of only owned configuration. Repeat checks
preserve bytes, modes, ownership and inode identity. Full controller-root
package inventories and history fingerprints remain equal across post-install
workers. Recorded invocations include remove hooks and a fixture query, not
only CLI calls. Constructed pending markers are not crash or power-loss tests.
Fedora's state worker covers five legacy forms; the APT targets instead exercise
the foreign legacy-marker refusal, explaining their lower assertion count.

Privilege preparation is separate from those main counts. Fedora already had
sudo and passed nine pregrant refusal assertions. Each APT nonroot role passed
18 assertions across missing-sudo and pregrant refusals, both expected CLI exit
4. Debian and Ubuntu 24.04 required two sudo preparation packages each. Ubuntu
26.04 retained its native 21-package sudo dependency set and actual
`sudo-rs 0.2.13-0ubuntu1.2`; its recorded refusal was
`I'm sorry atlasqual. I'm afraid I can't do that`. This is not a separately
authenticated policy-denial test. The checked grant authorized only the exact
native Git-install command. Ubuntu 26.04's subsequent Git transaction added 48
packages, because five of the root role's 53 were already sudo dependencies;
its final inventory was 156, versus 140 in the separate root/failure roles.

Failure evidence is deliberately different across package managers. Fedora's
temporary container-only `excludepkgs=git*` caused an ordinary resolver refusal,
zero package changes and no owned publication. DNF configuration was restored
exactly. A separately bounded manual `git-core` fixture added 17 packages while
leaving the `git` metapackage absent; nonroot Atlas recovery reused that runtime.
Its preparation checks are separate from the 10/23 assertion counts. This does
not demonstrate a DNF post-transaction partial failure. Each APT failure role
really installed its full bound Git set before the unique container-local
`DPkg::Post-Invoke` `/bin/false` hook caused CLI exit 4. Atlas published no owned
configuration. Hook and armed marker removal were checked before recovery in
the same failed private HOME. These APT recovery workers ran as fixture root;
all ten recovery calls succeeded and full package/history receipts stayed
identical. No intentional crash, package interruption or power loss was used.

## Preserved exceptions and terminality

Debian root's original native worker recorded 30 passing assertions and nine
successful CLI calls, but its controller returned **75** on an exited orphan.
The original worker-exit receipt was not persisted and remains absent. The
separately reviewed collection/package-comparison/stop recovery is accepted;
it does not turn that original controller result into zero. Its historical
`unresolved-handle` marker is retained as history, not interpreted as a current
live worker. See the [Debian root report](2026-10-31-git-debian-root-validation.md)
and [terminality harness review](2026-10-31-git-terminality-harness-review.md).

Earlier fixture failures are preserved in three container attempts: r1 CID
`79559e2f…` (CID-read/process-output assumptions), r2 `03889e75…` (missing `cmp`),
and original Debian sudo `68ed6957…` (restricted PATH missed existing useradd).
This is a count of containers, not failed operations. Their exit receipts and
preservation manifests remain in the evidence base. The reviewed additive
[admin-path correction](2026-10-31-git-fixture-admin-path-review.md) uses explicit
administration executable paths in the harness; it changes no product source.
No blanket claim that all controller stages exited zero is made.

The operator's [read-only closeout](../../.local/state/atlas/git-qualification-20261030-r3/headless-closeout-20261031.json)
at `2026-10-31T11:21:15.689597Z` records all **19 exact containers** exited,
`Running=false`, PID 0, no shared controller lock and no live container workers.
That covers the 16 planned roles and three preserved earlier attempts. This
review independently checked 170 saved path/hash references, all 148 frozen
artifacts, all 11 live production files, and all 19 CID/image/terminal-state
selections against final raw inspection receipts. Thirteen inspection stdout
hashes also match earlier raw receipts byte-for-byte; time-separated raw
inspections are not generally asserted identical. The runtime's container exit
status is not a substitute for each stage's recorded result. No conclusion is
made about unrelated host processes.

## Source and durable bindings

The durable evidence root is
[git-qualification-20261030-r3](../../.local/state/atlas/git-qualification-20261030-r3/).
It retains the copied source, targets, exact bounds, native package metadata,
package/history comparisons, CLI outputs, inspections, all role exits and
preserved failures. These local artifacts must accompany the reports for
reproduction; the Markdown alone is not the raw evidence archive.

| Binding | SHA-256 |
| --- | --- |
| `headless-closeout-20261031.json` | `6dc496d2f8dea9cbd193bbf5735273970125f737250f5a3da718666fd493300a` |
| `harness-useradd-v3.sha256` (148 entries) | `9ad021e49e984fb7521d7ac7ecc70d545c7dc7916129f45cf473b0534bab5cd5` |
| `accepted-source-binding.json` (11 production inputs) | `7a8f202457fd54b10a317d2974a1964e2b762e84494a3aa3d04f8f4923a752b2` |
| `candidate-only.patch` | `621db438f5d9d77f97adfc93b5f19789cfd470dec8b2c8a0f4b1df66129614bc` |
| Saved `full-git-r2.log` | `ada42e67742dabd7292ac57d2ed6a6c0d86f13035f74dc22d8ed9c92ddd66424` |
| Saved `full-git-snapshot-r2.sha256` | `ea341f1ec0e6377b3c15aa04a7009e1f57e5456e02009fb271ce4248413ca736` |

Both frozen bundles' production copies match the current 11 production inputs.
Their candidate copies differ only by this declaration in `module.sh`; all
other ten runtime files are identical:

```bash
MODULE_PLATFORMS=('fedora:44:x86_64:mutable' 'debian:13:x86_64:mutable' 'ubuntu:24.04:x86_64:mutable' 'ubuntu:26.04:x86_64:mutable')
```

Current production has no such declaration and retains its existing legacy
Fedora behavior. Production module SHA is
`745d651f4e7886515f77b7d6fbd4640e8eab85a043f976f124ded24cd4c92b60`;
candidate module SHA is
`ffe9edba5e3ca1de2bf6eeaef36489768f6d5125072e72147b203b2954c75fc2`.
The [implementation review](2026-10-30-git-portability-implementation-review.md)
accepted the isolated full suite: **2030 passed, zero failed**, with its original
327-file snapshot binding. This closeout re-read the saved log/exit evidence
and matched the current 11 runtime files to that binding; it did not rerun the
suite or claim the proposed declaration itself was part of the original suite.

## Boundary and next gate

These were rootless containers with copied allowlisted source, private
HOME/XDG/runtime paths, cleared desktop/agent environment and no host home,
credentials or desktop session mounted into the workloads. Native package
recommendations and trust defaults were retained. Transaction bounds checked
actual fresh resolver versions, baseline fingerprints and resource floors;
they were preflight limits, not timed package-transaction kill mechanisms.
The fixtures shared the host kernel. Container confinement and preserved POSIX
ownership do not establish native booted SELinux/AppArmor behavior or default
home/file labels. Actual live credentials, signing and SSH were outside scope.

The next gate is the accepted
[native-policy applicability and validation plan](2026-10-31-git-native-policy-validation-plan.md)
(SHA `159ddf0273df994a767dcf63fb377cdcd2840d65b4e713efe116de01062fe2a2`):
first establish read-only target/media/resource readiness, then review a bounded
booted-target harness and collect each applicable policy/label result with
normal security defaults intact. An unavailable observation remains open;
container limitations do not make native-policy requirements inapplicable.
That plan is not permission to launch a VM or weaken policy.

**Verdict: accept this headless closeout; HOLD tuple promotion.** No additional
confirmed defect was found in this consolidation's scope. Not checked here:
booted native-policy acceptance, VM execution, desktop/newcomer end-to-end use,
SSH or other modules. Those conclusions and the broader goal remain open.
