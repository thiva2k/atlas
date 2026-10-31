# Fresh APT bootstrap metadata evidence

Date: 2026-10-29. Read-only inspection of three fresh official pinned userspaces;
no APT refresh, package installation or bootstrap execution. This stage is
separate from the prior native-adapter transaction containers, whose caches
were already populated.

## Observed fresh state

Pinned images/config IDs match the
[environment report](2026-10-29-portability-environment.md): Debian 13
`e94e0ef01400`, Ubuntu 24.04 `d9b8c34d61a9`, Ubuntu 26.04 `febc1a2eec1f`.
New names `atlas-bootstrap-cache-20261029-{debian13,ubuntu2404,ubuntu2604}` used
`--pull=never`, rootless/no-network/no-new-privileges, pids limit 256, no mounts,
no host network or privileged mode. All scripts exited0 and all three containers
are confirmed exited/`Exited (0)`; no live process/tool handle remains.

The following results were identical on all three:

| Read-only check | Status | stdout / stderr |
| --- | ---: | --- |
| `command -v git` | 1 | both empty |
| `dpkg-query -W ... git` | 1 | no stdout; `no packages found matching git` |
| `apt-cache policy git` | 0 | **both empty**; no candidate |
| `apt-cache show --no-all-versions git` | 100 | no stdout; `E: No packages found` |
| `apt-get --simulate install git` | 100 | normal reading-state stdout; `E: Unable to locate package git` |
| files under `/var/lib/apt/lists` (depth 2) | 0 | **none**; no InRelease or package index cache |

Native dpkg status hashes remained the original clean-image values:
Debian `9787551c…`, Ubuntu24 `2a15ffae…`, Ubuntu26 `80e5a1dd…` (full values in
logs). A zero exit from `apt-cache policy` alone therefore cannot establish a
usable Git candidate or populated trusted metadata.

## Minimal proposed explicit semantics

The current brief's install-only APT path is unusable on these fresh images.
Choose either a documented manual prerequisite or a reviewed explicit refresh.
For a usable newcomer first run, recommend the latter, scoped narrowly:

1. Validate the real platform and exact bootstrap-qualified tuple before any
   package, clone, launcher or marker mutation.
2. If functional Git exists, skip **all** package commands and metadata refresh.
3. If Git is missing on qualified Debian/Ubuntu, clearly announce that bootstrap
   will refresh the distribution's trusted package lists and then install Git.
4. Use the same root/sudo privilege decision for two separately checked commands:
   APT metadata refresh, followed only on success by `apt-get install -y git`.
   No upgrade, source change, trust bypass, conffile replacement or automatic
   repair. A refresh is a package-list operation, not an OS/package upgrade.
5. Stop before install/clone when refresh fails. Prefer APT's explicit
   `--error-on=any` update behavior so partial/transient fetch errors do not
   silently become a successful precondition. Preserve diagnostics and provide
   platform-specific recovery guidance. This option still needs actual
   cross-version candidate qualification; no refresh ran in this stage.
6. After successful install, require usable Git before clone; a failed install
   may already have changed package state and must not be compensated by removal.

Do not refresh repeatedly when Git is already available, enable an unqualified
platform, or install whole workstation modules automatically. Fedora's normal
DNF install behavior remains a separate fixed-Git path; this evidence does not
propose an additional Fedora makecache step.

The [official APT manual](https://manpages.debian.org/trixie/apt/apt-get.8.en.html)
documents update and error-on-any behavior. This recommendation needs root's
explicit semantics decision and candidate tests; it is not an implemented change.

## Exact evidence

Scratch `/tmp/atlas-bootstrap-qualification-20261029/`; the actual stdin script
is `inspect-fresh-apt.sh` (SHA256
`2914c35e382c77977c7f812c5847b78952e60bc01c1c24d46eebb59902e859ff`).
Case logs preserve every command, status, stdout/stderr and database digest:

```text
d424f666057fa91beec66390b2994f8be28acd480debdf8ac4897a294c260ec5  debian13-fresh-cache.log
4e5d768dcd44041fde66a93617afc26262e77acfca7dc673652c894b9851466f  ubuntu2404-fresh-cache.log
e4e6a11a9d68bfa6ee69996108c22338ef276d9fa0f7609417036d14bbf40e25  ubuntu2604-fresh-cache.log
```

No production or root-owned plan/progress change. Candidate bootstrap/module
qualification tables remain empty. Separate real-bootstrap scripts are being
staged for review; none was executed by this evidence stage.

Root accepted the explicit announced metadata-refresh design after reviewing this evidence. Implementation and exact candidate qualification remain separate; this report records no refresh or installation.
