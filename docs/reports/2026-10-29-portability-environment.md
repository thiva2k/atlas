# Native package backend environment evidence — 2026-10-29

## Scope and recommendation

Proceed with RFC-0039 adapter test design using these actual container results.
Do not enable a module compatibility tuple from this report. These are clean
headless userspaces, sharing the Fedora host kernel; they do not qualify a fresh
booted OS, desktop, systemd integration, the newcomer lifecycle, or any Atlas
module. The candidate native adapter has not yet been implemented or executed.
No host packages, services, user files, keys, repositories or unrelated containers
were changed.

The material finding is that RPM exit status 1 does **not** prove absence. A
corrupt RPM database produced both the normal “not installed” stdout message
and database errors on stderr. Empty/missing alternate package databases also
look like package absence on both backends. Query health, valid native database
presence, complete expected output and errors must be checked independently.

## Runtime and isolation

Sandboxed Podman failed before running: it could not set the sticky bit on
`/run/user/1000/libpod` because that filesystem was read-only. Sandboxed Docker
could not connect to `/var/run/docker.sock`. Approved escalated inspection
worked: rootless Podman and Docker are available; Docker reported Fedora Linux
44 KDE, Docker 29.9.1, 13 images and 3 containers. Existing images were unrelated
applications, unsuitable as clean distro evidence. None was reused or changed.

The four official base images below were pulled into rootless Podman. Each
container used `--network=none --security-opt=no-new-privileges --pids-limit=256`,
no host mounts, no host network and no privileged flag. Input scripts entered
through stdin. The root within these containers is mapped rootless container
root, not host root. Image pulls required network; subsequent probes did not.

| Container | Official image digest (platform manifest) | Image config ID | Observed identity |
| --- | --- | --- | --- |
| `atlas-qual-fedora44` | `registry.fedoraproject.org/fedora@sha256:351d714a39c16fda7f3d266c0e41b4f34b51e8dfc62f12ae83b8169d7a3c5c64` | `10c7d78e3a353d0b391bfea02b700ab152560d2967253ed3d77b0ecd3cbcc3f0` | Fedora 44 Container Image |
| `atlas-qual-debian13` | `docker.io/library/debian@sha256:e2914ec98e08b24b4cee3cefcb9f90dfb5519f8d215a2ccf0c9a49b10b6e43de` | `e94e0ef014004824e778a450941b2d74896bd1be7ebd5b31f0465134797c38c8` | Debian 13.7 trixie |
| `atlas-qual-ubuntu2404` | `docker.io/library/ubuntu@sha256:78d4744ead1f5b19b04d0df558ab182a5300903900755e515b2ca4d10eb2044d` | `d9b8c34d61a9b9a3c44cab883d7d2f2619d674966ab520186f799cf32e3e0377` | Ubuntu 24.04.5 LTS noble |
| `atlas-qual-ubuntu2604` | `docker.io/library/ubuntu@sha256:157dc3d6e4a3e4f2c68d12df9df9ed6e808b59af6d4c3757b432b4f519916725` | `febc1a2eec1fdaad5db7e542ce1fefaee9656b6e3a177f0c703d616e77b86a62` | Ubuntu 26.04.1 LTS resolute |

All images report `amd64`; `uname -m` reports `x86_64`. Native database files
were present and readable: Fedora `/usr/lib/sysimage/rpm/rpmdb.sqlite`, Debian
and Ubuntu `/var/lib/dpkg/status`. Fedora `rpm --eval '%{_dbpath}'` returned
`/usr/lib/sysimage/rpm`.

| Userspace | Native query version | Installer version | Complete inventory rows |
| --- | --- | --- | ---: |
| Fedora 44 | RPM 6.0.2 | DNF5 5.4.6.0 | 147 |
| Debian 13 | dpkg-query 1.22.22 | apt 3.0.3 | 78 |
| Ubuntu 24.04 | dpkg-query 1.22.6 | apt 2.8.3 | 92 |
| Ubuntu 26.04 | dpkg-query 1.23.7 | apt 3.2.0 | 87 |

## Commands and observations

The script logged each command, exit code, stdout and stderr (first 12 lines per
stream, plus total stdout line count for the initial probes). Complete scripts,
pull logs and probe logs are in `/tmp/atlas-native-evidence-20261029/`.

Initial command pattern, substituting the digest and container name above:

```bash
podman run --name atlas-qual-fedora44 --network=none \
  --security-opt=no-new-privileges --pids-limit=256 -i \
  registry.fedoraproject.org/fedora@sha256:351d714a39c16fda7f3d266c0e41b4f34b51e8dfc62f12ae83b8169d7a3c5c64 \
  bash -s < /tmp/atlas-native-evidence-20261029/probe.sh
```

### Presence and backend errors

Fedora commands:

```bash
rpm -q --qf '%{NAME}\t%{ARCH}\n' bash
rpm -q --qf '%{NAME}\t%{ARCH}\n' atlas-qualification-no-such-package
rpm -qa --qf '%{NAME}\t%{ARCH}\n'
rpm --dbpath /tmp/bad-rpm -q bash
rpm --dbpath /tmp/bad-rpm -qa --qf '%{NAME}\n'
rpm --dbpath /tmp/empty-rpm -q bash
rpm --dbpath /tmp/empty-rpm -qa --qf '%{NAME}\n'
```

`bash` returned 0, `bash<TAB>x86_64`, no stderr. Missing package returned 1,
localized human-readable “not installed” stdout, no stderr. A temporary alternate
database containing `broken database` returned 1 for both target and inventory
queries, with SQLite/cannot-open errors. The target query nevertheless printed
`package bash is not installed`. An empty alternate database returned 1 for the
target and 0 with empty stdout for inventory. Alternate databases are deliberate
real-backend error injections; the image's native database was left intact.

Debian/Ubuntu commands, identical results on all three releases:

```bash
dpkg-query -W '-f=${binary:Package}\t${db:Status-Status}\t${db:Status-Eflag}\n' bash
dpkg-query -W '-f=${binary:Package}\t${db:Status-Status}\t${db:Status-Eflag}\n' atlas-qualification-no-such-package
dpkg-query -W '-f=${binary:Package}\t${db:Status-Status}\t${db:Status-Eflag}\n'
dpkg-query --admindir=/tmp/bad-dpkg -W bash
dpkg-query --admindir=/tmp/empty-dpkg -W bash
```

Healthy `bash` returned 0 and `bash<TAB>installed<TAB>ok`. Missing package
returned 1, no stdout and a no-matching-package stderr diagnostic. Corrupt
alternate status returned 2 and a parsing error. Empty alternate admin directory
returned 1 for `bash`, while complete inventory returned 0 with empty stdout.
`libc6` returned native binary identity `libc6:amd64`, not simply `libc6`.

Additional Debian13 and Ubuntu24 tests used temporary valid-enough status
records: `config-files`, `unpacked`, and `installed` with `reinstreq` each
returned query exit 0. Output status/error fields distinguished them. The fixture
omitted Maintainer and dpkg emitted warnings, so this demonstrates parser behavior,
not healthy database qualification. These extra state fixtures were not run on
Ubuntu26 because the approval review failed before execution (see below).

### File ownership

```bash
rpm -qf --qf '%{NAME}\t%{ARCH}\n' /usr/bin/bash
rpm -qf --qf '%{NAME}\t%{ARCH}\n' /tmp/atlas-real-unowned
dpkg-query -S /usr/bin/bash
dpkg-query -S /bin/bash
dpkg-query -S /usr/bin
dpkg-query -S /tmp/atlas-real-unowned
```

Fedora `/usr/bin/bash` and `/bin/bash` returned 0, identity `bash/x86_64`.
An existing unowned `/tmp` file returned 1, “not owned” stdout and no stderr.
A nonexistent file instead returned 1 and a file-not-found stderr error.
Corrupt alternate RPM ownership query returned 1, “not owned” stdout **and**
database errors: stdout and return status alone are unsafe absence evidence.

On Debian and both Ubuntus, `/usr/bin/bash` returned `bash: /usr/bin/bash` with
0; `/bin/bash` returned 1/no owner despite `/bin -> usr/bin`. Native database
paths are significant; do not guess ownership by stripping or adding `/usr`.
`/usr/bin` returned 0 with **multiple comma-separated owners on one line**
(27–32 packages). Checking only line count would accept ambiguous ownership.
An unowned path returned 1, no stdout and a no-matching-path stderr diagnostic.
Debian13/Ubuntu24 ownership against corrupt alternate status returned 2.

The native owner API should emit one validated native identity only. Multiple
identities, mismatched paths, diversion output, malformed records, or backend
errors need error 2 rather than selecting an arbitrary owner. The dpkg manual
also documents glob behavior in path searches; validate or escape pattern
characters to preserve exact-path semantics. This report does not claim tested
diversion, alternatives, or special-character-path handling.

### Installation, privilege and cache limits

On all three Debian/Ubuntu images, as container root:

```bash
apt-get -y --no-install-recommends install bash
apt-get -y --no-install-recommends install atlas-qualification-no-such-package
```

Already-present installation returned 0 without package downloads. Debian marked
bash manually installed; no packages were added. Missing package returned 100.
Debian13/Ubuntu24 query as `nobody` succeeded; direct apt-get as `nobody` failed
100 with permission denied on the frontend lock. These images contain no sudo;
a generic adapter must report missing privilege support rather than execute a
transaction as the wrong user.

Fedora root `dnf --cacheonly install -y bash` and the missing-name variant both
returned 1: no repository cache exists in the clean image. This is real installer
failure evidence, **not** successful Fedora installation evidence. No metadata
or package downloads were attempted. Fedora contains sudo but not `su`; attempted
`su`-based privilege probes failed 127 before sudo or dnf ran. Do not count them
as sudo coverage. No successful sudo transaction, newly-installed package,
partial transaction or Atlas cache invalidation was demonstrated here.

RFC-0039/RFC-0028 still require tests of cache invalidation after every attempted
transaction, including failure and sudo/backend failure. Raw backend runs cannot
prove an adapter's cache behavior. Invalidate in the calling shell; errors must
never be cached as package absence. Native package ownership never grants Atlas
ownership.

## Documentation basis

Context7 was consulted first. RPM resolved to `/rpm-software-management/rpm`;
DNF docs came from `/rpm-software-management/dnf5`. Initial `dpkg` resolution was
irrelevant; refined `Debian dpkg-query` resolved `/websites/debian_doc`. Debian
docs described merged-/usr path mismatches but did not supply all error semantics;
the official manual supplied the precise fallback:

- [dpkg-query manual](https://manpages.debian.org/trixie/dpkg/dpkg-query.1.en.html):
  query/status fields, path syntax, multiowner output, return codes 0/1/2 and
  native admin-directory overrides.
- [RPM query-format source](https://github.com/rpm-software-management/rpm/blob/master/docs/man/rpm-queryformat.7.scd):
  machine-readable query formatting.
- [DNF5 manual source](https://github.com/rpm-software-management/dnf5/blob/main/doc/dnf5.8.rst):
  distinct success, processing-error and argument-error return values.
- [DNF5 install source](https://github.com/rpm-software-management/dnf5/blob/main/doc/commands/install.8.rst):
  install behavior for already-installed native packages.

## Remaining gates and process state

Initial pulls completed successfully (exec sessions 84948, 33039, 71415, 36554).
Initial four container probes exited 0. Fedora, Debian13 and Ubuntu24 extra
probes also exited 0; these scripts log individual failing case statuses and
intentionally continue, so script exit 0 is not a statement that every case
succeeded. No confirmed live qualification process remains. The four disposable
containers and four downloaded official images are retained for follow-up; no
cleanup of unrelated resources was attempted. A final read-only `podman ps -a`
confirmed all four named containers are `exited`, status `Exited (0)`, with image
ID prefixes `10c7d78e3a35`, `e94e0ef01400`, `d9b8c34d61a9`, and `febc1a2eec1f`
respectively. No live tool/process handle remains. Container names and complete
image IDs are listed above.

Automatic approval review rejected the Ubuntu26 extra `podman start -ai` action
before execution: “authorization changed before approval could be applied.” The
review explicitly described a review failure, not an unsafe-action determination.
The action was not retried or bypassed. Its original four-release query/owner/root
apt evidence remains valid. Any further mutation or cleanup requiring escalation
must resolve that approval condition first.

Next concrete action: implement the native adapter behind RFC-0039 tests, then
run its actual APIs and cache/privilege/failure matrix in these userspaces.
Successful Fedora root/sudo installation and actual package mutation still need
bounded isolated validation. A booted clean Fedora44/Debian13/Ubuntu24.04/26.04
module lifecycle and recovery run remains a separate gate before support claims.
