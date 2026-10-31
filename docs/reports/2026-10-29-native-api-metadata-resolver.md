# Native API installation prerequisites — metadata and resolver review

Date: 2026-10-29. **All four metadata/resolver stages completed successfully;
no packages were installed.** Root must review the dependency sets below before
any transaction. Ubuntu26.04's default sudo recommendations expand its planned
set to24 new packages, materially above the original tiny-package estimate.

## Scope and exact controller

The reviewed r3 API/query evidence remains unchanged. Production hash:
`94fd81ddb40647604bc91366379067035ca90f45105a9179aa4b335b95d2bf07`.
Root approved metadata/resolver-only execution, with at most two active metadata
jobs. No sudoers/user setup, failure hook, package transaction, trust change,
production edit or further API qualification was performed.

Preserved query controller:
`6aa5fd9c12b3271ab3ff49320d48fb90e5cde6f64796606efbfbe0b764500664`.
Copied metadata controller `run-host-metadata.sh`, syntax checked:
`017c7017744556c860c1babfa295179f3a0adb8b5afed34000ec3ec19f91e6dd`.
Its only change is metadata refresh timeouts to
`timeout --kill-after=5s 180s`; no timeout was added to package transactions.
No timeout fired.

From `/tmp/atlas-native-api-validation-20261029-r3/`, invoked this copied
controller's `metadata` stage for `fedora44`, `debian13`, `ubuntu2404`,
`ubuntu2604`, with `ATLAS_API_REVIEW_CLEARED=1`. New transaction containers use
r3 names without `-query`; images remain existing official digest pins and
`--pull=never`. All four host-stage commands exited0. DNF assume-no's deliberate
abort returned1 and was logged distinctly; it is not an error or installation.

Native commands: Fedora `dnf makecache`, then
`dnf --assumeno install sudo tree ed`; Debian/Ubuntu
`apt-get -o Acquire::Languages=none update`, then
`apt-get --simulate install sudo tree ed hello`. Additional `apt-cache show
--no-all-versions` reads extracted cached candidate archive sizes/checksums and
Installed-Size values; they caused no downloads or transactions.

## Resolver totals and exact package sets

All simulations select **zero upgrades and zero removals**. Fedora sudo is
already installed (`1.9.17-10.p2.fc44.x86_64`). No arbitrary replacement package
was chosen. Fedora's two new packages come from `fedora`:

| Package | Architecture | Version | Native reported installed size |
| --- | --- | --- | ---: |
| ed | x86_64 | `0:1.22.5-2.fc44` | 149.7 KiB |
| tree | x86_64 | `0:2.2.1-4.fc44` | 120.0 KiB |

DNF reports **148 KiB total archive download,270 KiB extra disk**, then
`Operation aborted by the user.` No further dependencies were selected.

APT simulations do not print aggregate sizes in this invocation. The totals
below are calculated from the exact simulated candidates' cached `Size` bytes
and `Installed-Size` KiB fields, including their new dependencies. These are
metadata estimates, not actual download or post-maintainer-script disk usage.
Candidate archive paths and SHA256 fields are preserved in the raw package
metadata logs and structured resolver-summary JSON.

| Target | New packages | Archive bytes | Installed-Size sum |
| --- | ---: | ---: | ---: |
| Debian13 | 5 | 2,304,452 | 7,344 KiB |
| Ubuntu24.04 | 5 | 1,129,888 | 3,912 KiB |
| Ubuntu26.04 | 24 | 11,231,904 | 37,961 KiB |

Debian13/Ubuntu24.04 select only `sudo`, `tree`, `ed`, `hello` and dependency
`libapparmor1`. Exact candidate versions/sizes appear below.

Ubuntu26.04's chain is explicit in cached metadata: `sudo` Recommends `sudo-rs`;
`sudo-rs` Depends on `python3:any` and `sudo-common`. The Python3.14 standard
library depends on its native libraries, media-types, netbase and tzdata;
`python3.14` Recommends ca-certificates, which Depends on openssl. The default
native recommendation policy therefore selects the full24-package set below.
This is a real distro resolver outcome, not Atlas's Python module installation
or Atlas ownership of those dependencies. Do not remove recommendations or
change sudo alternatives/security defaults merely to hide this overhead.

### Debian13 exact new candidates

| Package | Version | Archive bytes | Installed KiB |
| --- | --- | ---: | ---: |
| sudo | `1.9.16p2-3+deb13u2` | 2,086,456 | 6,705 |
| tree | `2.2.1-1` | 59,392 | 129 |
| ed | `1.21.1-1` | 61,688 | 115 |
| hello | `2.10-5` | 53,228 | 280 |
| libapparmor1 | `4.1.0-1` | 43,688 | 115 |

### Ubuntu24.04 exact new candidates

| Package | Version | Archive bytes | Installed KiB |
| --- | --- | ---: | ---: |
| sudo | `1.9.15p5-3ubuntu5.24.04.4` | 948,984 | 3,472 |
| tree | `2.1.1-2ubuntu3.24.04.2` | 47,360 | 108 |
| ed | `1.20.1-1` | 56,062 | 108 |
| hello | `2.10-3build1` | 26,006 | 104 |
| libapparmor1 | `4.0.1really4.0.1-0ubuntu0.24.04.9` | 51,476 | 120 |

### Ubuntu26.04 exact new candidates

| Package | Version | Archive bytes | Installed KiB |
| --- | --- | ---: | ---: |
| ca-certificates | `20260816ubuntu0.26.04.1` | 137,978 | 330 |
| ed | `1.22.4-1` | 58,690 | 113 |
| hello | `2.10-5build1` | 26,068 | 104 |
| libapparmor1 | `5.0.2-0ubuntu1~26.04.1` | 51,292 | 122 |
| libexpat1 | `2.7.4-1ubuntu0.2` | 98,836 | 420 |
| libffi8 | `3.5.2-4` | 26,348 | 87 |
| libpython3-stdlib | `3.14.3-0ubuntu2` | 8,476 | 26 |
| libpython3.14-minimal | `3.14.4-1ubuntu0.2` | 916,446 | 5,643 |
| libpython3.14-stdlib | `3.14.4-1ubuntu0.2` | 2,415,042 | 10,120 |
| libreadline8t64 | `8.3-4` | 164,290 | 494 |
| libsqlite3-0 | `3.46.1-9ubuntu0.3` | 719,538 | 1,784 |
| media-types | `14.0.0build1` | 31,434 | 99 |
| netbase | `6.5build1` | 13,036 | 35 |
| openssl | `3.5.5-1ubuntu3.7` | 1,242,886 | 2,523 |
| python3 | `3.14.3-0ubuntu2` | 22,938 | 80 |
| python3-minimal | `3.14.3-0ubuntu2` | 25,808 | 110 |
| python3.14 | `3.14.4-1ubuntu0.2` | 830,272 | 913 |
| python3.14-minimal | `3.14.4-1ubuntu0.2` | 2,579,044 | 7,395 |
| readline-common | `8.3-4` | 61,514 | 81 |
| sudo | `1.9.17p2-1ubuntu3.2` | 955,094 | 3,472 |
| sudo-common | `1.2ubuntu` | 4,034 | 26 |
| sudo-rs | `0.2.13-0ubuntu1.2` | 596,110 | 2,505 |
| tree | `2.3.1-1` | 53,550 | 122 |
| tzdata | `2026e-0ubuntu0.26.04.1` | 193,180 | 1,357 |

## Repositories and trust retained

Fedora enabled the image's `fedora`, `updates` and `fedora-cisco-openh264`
repositories. Mirror selection uses HTTPS official metalinks at
`https://mirrors.fedoraproject.org/metalink`, with repo IDs `fedora-44`,
`updates-released-f44`, `fedora-cisco-openh264-44`, architecture x86_64. All
package `gpgcheck=1`; image-default `repo_gpgcheck=0` remains unchanged. Public
package key resolves from
`file:///etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-44-x86_64`. Testing/debug/source
repositories remain disabled. Metadata refresh alone does not test future RPM
package-signature verification; no signed-package-download success is claimed.

Debian official image source configuration:

- `http://deb.debian.org/debian`, suites `trixie`, `trixie-updates`, component main;
- `http://deb.debian.org/debian-security`, suite `trixie-security`, main;
- Signed-By `/usr/share/keyrings/debian-archive-keyring.pgp`.

Ubuntu sources use `http://archive.ubuntu.com/ubuntu/` and
`http://security.ubuntu.com/ubuntu/`, suites noble/noble-updates/noble-backports/
noble-security for24.04 and resolute/resolute-updates/resolute-backports/
resolute-security for26.04, image-default components main/universe/restricted/
multiverse. Signed-By `/usr/share/keyrings/ubuntu-archive-keyring.gpg`.
No extra repositories, trust overrides or signature-bypass flags were used.
APT accepted the ordinary InRelease metadata without signature warnings/errors;
HTTP source transport is the image's existing configuration, with the native
signed-metadata trust chain preserved.

Public distro key-file SHA256 receipts (not user keys):

```text
93642aec521a1e5e96dd715f7ae0ec0850ebc9de09a94ce03cae5263f26cc18a  Fedora44 package public key
506b815cbb32d9b6066b4a2aa524071e071761e7e7f68c3ac74f3061ba852017  Debian archive keyring
80a36b0a6de2f69f49d2df75ef473ccde121e9e190b9ea01d20a4f63778d5c31  Ubuntu archive keyring (both images)
```

No resolver/refresh warnings, signature failures, missing repositories or
unexpected errors were observed. All actual archive fetch/package-signature
checks remain future transaction evidence.

## Metadata downloads, native state and live handles

| Target | Native reported metadata downloaded | Metadata directory footprint |
| --- | --- | ---: |
| Fedora44 | 36.4 MiB fedora +12.2 MiB updates +5.3 KiB openh264 | 110,414,786 bytes `/var/cache/libdnf5` |
| Debian13 | 10.2 MB | 21,575,621 bytes `/var/lib/apt/lists` |
| Ubuntu24.04 | 33.6 MB | 54,766,725 bytes `/var/lib/apt/lists` |
| Ubuntu26.04 | 26.9 MB | 43,815,031 bytes `/var/lib/apt/lists` |

Metadata footprints are on-disk totals, not additional network downloads.
All native DB hashes still equal the corresponding fresh r3 query baselines:
Fedora `47d2c4ab…`, Debian `9787551c…`, Ubuntu24 `2a15ffae…`, Ubuntu26
`80e5a1dd…`; full values are in `*-metadata-db-trust-hashes.log`. This is
consistent with the no-install scope. No fault was injected into these new
transaction containers.

Metadata exec sessions82394(Fedora),64579(Debian),26669(Ubuntu24),83857(Ubuntu26)
all completed0. No metadata/resolver job or tool-session handle remains.
The following **keepalive containers are intentionally still running** for a
reviewed next stage, confirmed by final read-only inspect:

| Container | Current keepalive host PID |
| --- | ---: |
| `atlas-api-20261029-r3-fedora44` | 852769 |
| `atlas-api-20261029-r3-debian13` | 852572 |
| `atlas-api-20261029-r3-ubuntu2404` | 854230 |
| `atlas-api-20261029-r3-ubuntu2604` | 854774 |

All inspect as `network=pasta`, `privileged=false`, `mounts=0`, expected official
image config IDs. Revalidate names/PIDs/state before any follow-up; do not
restart or duplicate unknown jobs. Query containers remain separately stopped.
No unrelated containers/storage were changed or pruned.

## Evidence and recommendation

Scratch `/tmp/atlas-native-api-validation-20261029-r3/logs/` contains exact
`*-metadata.log`, wrapper logs, source configs, public trust/native DB hashes,
`*-package-metadata.log` and `*-resolver-summary.json` (APT candidates).
Metadata log SHA256:

```text
f639c78e581b4d92ca9ffad069a5146e59083f82ad20b02f435ff5fd197d8306  fedora44-metadata.log
2d6b6a7acf276e255def2b1993ed28388c43f5035669b5baad5e0a409a0da096  debian13-metadata.log
26ab6406808dccdffe07cdbacf15669879044689dcd6661b58ae64de6e2f389a  ubuntu2404-metadata.log
c42ac11fb9e3d8a815e0bcc7b0e2823e761e1a4052f721df1a7bf96a5401f8b9  ubuntu2604-metadata.log
```

Recommend root review the exact sets before transaction go. Fedora, Debian13
and Ubuntu24.04 stay within the intended small-package scope. Ubuntu26.04 is
still bounded (11.23 MB archive metadata sum/37,961 KiB installed estimate), but
requires an explicit decision to include its24-package default dependency set
or narrow/defer its sudo-success test. Do not silently proceed or alter native
security/recommendation defaults. Root/sudo installs, cross-invalidation,
partial-failure injection and all module/booted-system qualification remain
unrun. No module tuple is enabled by resolver success.
