# Ubuntu 24.04 native-policy fixture first boot — 2026-10-31

Status: normal serial login and read-only identity probe observed; graceful shutdown completed with QEMU exit code 0. The VM and its original supervisor are absent from the host process table. Two earlier shutdown checks refused before powerdown and remain preserved. This is fixture bring-up and cleanup evidence, not Git lifecycle or native-policy qualification.

## Scope and identity

One owned VM was launched from the accepted prepared root `.local/state/atlas/git-native-policy-20261031/ubuntu2404-media-v1`, UUID `4e3a2c5d-eafb-4242-8cb7-6327811bf383`, prepared receipt SHA-256 `1ca2038855a0dfcf533eda000e3eeeb8ee16108a0ee40c9d440cdc02c8eaf7be`. The unchanged reviewed host controller is SHA-256 `dce4ebacbfae46f158717e38e797696679f2c52c26d54a134124f7eb573b23cf`; control helper is `368e5ccdb3048c29e73debe460f2ff13f441f28e78ae9dbbf9fcb54e428d47f5`.

The launch used KVM, machine `pc-q35-10.2`, 2 vCPUs, 2 GiB RAM, private firmware/overlay, a read-only NoCloud ISO, `-nodefaults`, and `-nic none`. Caller environments contained explicit private HOME/XDG/TMPDIR and no inherited desktop bus, agent, proxy or credential variables. No guest setup worker, Atlas lifecycle, native package command, root login or policy mutation was executed.

Fresh actual-host preflight recorded 8,091,708 kB MemAvailable, 121,217,724,416 bytes filesystem free, zero recent memory pressure averages, load 0.70/0.76/0.72, eight available logical CPUs, no competing QEMU process, and accessible `/dev/kvm`. The 6.5 GiB memory and 90 GiB disk floors passed. No finite ancestor memory/CPU quota was found.

## Actual observations and preserved failures

1. The first login helper timed out at the getty stage while the serial output showed native network wait-online progress. It sent only the initial newline: no username, password or probe command. The VM was preserved, not restarted.
2. Separately authorized passive observation received zero bytes. A separately authorized single newline redraw then received the actual `atlas-policy login:` prompt. These captures are preserved, including the passive deadline failure.
3. A fresh gated second probe completed through a normal PAM serial login as `atlasqual`: UID/GID 1000, loginuid 1000, tty `/dev/ttyS0`, groups `atlasqual`, `adm`, `sudo`. The exact fixture product identity matched its UUID. All fixed probe commands and the final frame completed.
4. The guest reports Ubuntu 24.04.5 LTS and its own `6.8.0-147-generic` kernel. Active LSM output was `lockdown,capability,landlock,yama,apparmor`; the login shell task context was `unconfined`. These observations do not establish loaded AppArmor attachments, final-path labels, enforcing coverage, or policy behavior of Atlas/Git processes.
5. `command -v git` returned 1. This is command lookup evidence, not a complete native package absence audit. Cloud-init reported `done` / extended status `done`, return code 0, no errors and no recoverable errors, using the NoCloud seed.
6. The separately gated shutdown helper confirmed terminal cloud-init and normal login identity, but found guest PID 615 with comm `unattended-upgr` in both process-name snapshots. The helper refused with `native package process present or unknown`, exit 1, and sent no powerdown request. Process-name evidence alone cannot distinguish a transaction from a persistent shutdown helper; no such distinction is claimed.

## Preserved intermediate live-state checkpoint

At the intermediate pre-correction checkpoint the original QEMU PID was `523061`, start time `1176967`; supervisor PID is `523059`, execution session `60548`. The QMP/serial directory is `/tmp/atlas-policy-4e3a2c5d-eafb-4242-8cb7-6327811bf383`. The supervisor was then active and no terminal receipt existed. No forced quit, restart, package-process termination or host configuration change has been attempted. That checkpoint was superseded by the reviewed correction and actual terminal evidence below; all failed receipts remain preserved.

## Evidence bindings

All paths below are relative to `.local/state/atlas/git-native-policy-20261031/ubuntu2404-media-v1/`.

| Evidence | SHA-256 / result |
| --- | --- |
| `boot/launch.json` | `63b3c21883da9c1c3ad8697dc23f9b5cac4f0fb7fe218796d180d1815fc23544` |
| First probe console `boot/serial-probe-856146f41114ec754ad9a83e384934a6.log` | `5fa2b6fabb8accdd6cb2ffef73115e0f4170a48e7d81b0a5293cb4699c025595` |
| Passive console `firstboot-observations-v1/passive-01.log` | empty; SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| Prompt redraw `firstboot-observations-v1/redraw-01.log` | `3a87fff57e166fd69825c04d9505e2b87b9a924286e242ed6ea7e52263de75c9` |
| Successful probe `boot/serial-probe-f62ba8efdd0b07ce8c11d3802914cf25.log` | `0b979951afa9f6e27e366ae91e0f38e9e3b4a7dd5102056f30ac8496aee931e6` |
| Refused shutdown idle console `boot/shutdown-idle-3ece27937f26accac2dcebf4855eee37.log` | `341c5b1eeccda241564870d8d1d5fbef54534f268c4e0d0cdd0654c4a45e6535` |

Corresponding JSON receipts retain outcomes, errors, identity and bounded-capture counts. `firstboot-observations-v1/stage-checkpoint-01.json` hashes the controller, prepared receipt, launch and observation receipts. Private invocation stdout/stderr/exit files and mode-0600 action gates preserve each attempt. Console secrets and seed user-data are deliberately excluded from this report. The original acquisition and preparation reports remain the upstream artifact provenance.

## Scoped idle-refusal diagnosis

Three separately authorized read-only diagnostic commands completed with ordinary exit 0 in the same normal authenticated guest shell. They used source-pinned controller identity/serial helpers and retained bounded framed captures. No root authentication or privilege escalation was used.

Guest PID 615 has start time 12436, root UID, parent 1 (`systemd`), sleeping state, and argv `/usr/bin/python3 /usr/share/unattended-upgrades/unattended-upgrade-shutdown --wait-for-signal`. Its cgroup is `/system.slice/unattended-upgrades.service`. Native unit queries report MainPID 615, ControlPID 0, active/running, Result success, and that exact shutdown-helper invocation. All threads observed (615 and 639) have no children. The exact process executable symlink was inaccessible (`PermissionError`); wchan returned 0. Those access limitations remain explicit.

The helper is a plain root-owned mode-0755 file, 15,565 bytes, SHA-256 `8fbf4e278c4ad457e82cc05586631b1a0550dd9d10892a70487ef74c623066e0`. Native package queries identify owner `unattended-upgrades`, installed version `2.9.1+nmu4ubuntu1`. The captured script shows that `--wait-for-signal` waits for shutdown and that shutdown-triggered upgrades depend on `Unattended-Upgrade::InstallOnShutdown`. A separate native `apt_pkg.init_config()` / `config.find_b(..., False)` read returned **false**, using the actual helper's initialization semantics. The query reports apt library version 2.8.3, library ABI version 6.0.0, and extension SHA-256 `47ff56f60f35dd926a52324c2bfecd2d85dca4cebbe2f7c0260996bd7811a25a`; it did not dump configuration or authentication data.

Observed `/proc/locks` was empty. Metadata was recorded for the dpkg backend/frontend and apt list/archive lock files; `/var/run/unattended-upgrades.lock` was absent. PID 615 was the only matching package-related process name. Together these observations support a waiting native shutdown helper rather than an active package transaction. They are snapshots, not a reservation against future timers. No guard exemption or shutdown retry had been executed at that diagnostic checkpoint; later reviewed execution is recorded below.

| Diagnostic capture token | Console SHA-256 |
| --- | --- |
| `6e3d5ad408ee36e64e4a4c52bdc5fea8` — process/locks | `e50a0ad2e512b0dc3f534c66ad72176e71d952242e97a729dd6ed2e25c7920df` |
| `c2a8a7ee3bce2a5c0b624888b34dcb20` — helper/unit/package | `51b4b934297dac5b95f0cd2a5b20a8475aec18723f6ebfa13027b4a426713a92` |
| `2b91b983e7440a5a738a89216f952dec` — effective boolean/threads | `27d3ae26d36bd49643503aa8a908f1e24c6c3da6c91e45c33d41499d5f860d89` |

Each diagnostic has `firstboot-observations-v1/idle-diagnostic-<token>.json/.log` and invocation stdout/stderr/exit receipts. The captured helper bytes are in `firstboot-observations-v1/guest-unattended-upgrade-shutdown.py`; this file is evidence and was never executed on the host. `stage-checkpoint-02.json` binds all diagnostic receipts and source files. The original failed idle proof is retained unchanged.

## Resume and reviewed-candidate preparation

The earlier execution-session lookup became unavailable; this was not treated as guest exit. A fresh read-only actual-host check (`firstboot-observations-v1/resume-liveness-01.json`) confirmed QEMU PID 523061 with unchanged start time 1176967 and the original Python supervisor PID 523059, start time 1176832. Source-pinned QMP status returned the exact UUID/name and `running=true`. No replacement VM or supervisor was launched.

A separate `host-draft/control-v5.py` candidate adds the narrowly evidence-bound persistent-helper exception. Before any v5 guest action, its actual embedded collector was exercised with all runtime boundaries stubbed in a private environment. A new regression reproduced an unfinished draft's query-name collision; the minimal rename corrected it, and four tests passed. Preserved `control.py` and `host.py` remain unchanged. `host-draft/CONTROL-V5.md` and `review-bindings-v5.json` describe the candidate and bind its tests. That checkpoint preceded the independently reviewed v5 attempt and v6 correction recorded below.

## Final graceful shutdown and preserved collector correction

The independently reviewed v5 helper was attempted once and refused before powerdown, token `258268b4250e2dad22588f7556906d8a`. Its fresh native collector returned `helper:TypeError` twice. The exact API diagnostic confirmed that `apt_pkg.config.clear` requires a key argument; the draft's unnecessary no-argument call caused the failure. No shutdown request was sent by that attempt. Its log SHA-256 is `6c0e08df707d67ea1d3ffdb97e4ebcc8484d18d59ea66242bf33cd9b327437ee`; the native API diagnosis log is `070cb6d9f7976406afecaa7d1d1a41f5b227c292bc521551b97ed8af91c16789`.

The separate v6 candidate removes only that unnecessary call, retaining `apt_pkg.init_config()` as used by the actual packaged helper and the prior successful diagnosis. A stricter `clear(key)` stub reproduced the actual failure before this fix; all four targeted private-environment stub tests then passed. The v5 file, earlier controller, host controller and failed receipts remain unchanged. V6 SHA-256 is `db3fa00444e5b14be9b37de27ba050fe98664b260a614bf0cd54ae17d6e3a475`; the independent review and root acceptance authorized one fresh v6-bound attempt.

The v6 attempt passed both fresh native helper samples and all identity, package, unit, child, lock, configuration and terminal cloud-init predicates. It sent **exactly one** `system_powerdown`, received QMP `{}` acknowledgment, and waited for the same recorded process to exit. The action gate SHA-256 is `e95f2ee9974fcfa7055018b1fd904073ba6c7b027f7a876a44bd6b3b7ae0d89c`. No forced quit/kill, restart, guest setup, package action, service/configuration change or Atlas lifecycle action occurred.

The original launch supervisor durably recorded `qemu_exit: 0` in both terminal receipts. Its wrapper also recorded exit 0; the v6 observer's execution session 72846 returned exit 0. A fresh actual-host check confirms QEMU PID 523061, original supervisor PID 523059 and observer PID 538549 are absent. The earlier execution-session 60548 lookup was unavailable; it was never used to infer exit. The retained runtime sockets/claim/evidence directories were not deleted or recycled.

| Final evidence | SHA-256 |
| --- | --- |
| `boot/shutdown-idle-dea242d9204291d299369a1bb6050c4b.json` | `b5d3e717166efa2f7ed7bdfe86c61b81da0f6828dd1de9ae42950326830bc33c` |
| `boot/terminal.json` — original QEMU supervisor, exit 0 | `23ced9cba127293c23f87645137fda26bedbd8680479ca83cd237c468913ddaa` |
| `../vm-active/terminal.json` — original global claim, exit 0 | `ef3974a5d94f7905f7d53b1bcdec48a927c59c573b25a76fb0ea203bbcda8e7e` |
| `boot/shutdown-terminal-dea242d9204291d299369a1bb6050c4b.json` — observer | `47b1ae277131aaec5da3f394832a7dc3b9dc713afa97eda8c81f2ca75749bda3` |
| `firstboot-observations-v1/firstboot-final-checkpoint.json` | `9c2a8ae05f3d7f8445fe8be4f6d89f5ca6749e0c049af8a33f02bb09c1e5cb9f` |

The final checkpoint hashes the actual-host terminal check, single request/response, fresh idle receipt, controllers/gate, prior refusals and API diagnosis. This closes this firstboot fixture stage only. Root/nonroot native-policy baselines, Atlas Git lifecycle, native package installation, final-path labels and cross-distro qualification remain unexecuted.
