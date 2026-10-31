# Focused native owner and dpkg architecture probes

Date: 2026-10-29. Follow-up to the [environment evidence](2026-10-29-portability-environment.md)
and [adapter design brief](2026-10-29-native-adapters-brief.md).

## Scope and resumption

Revalidated all four retained `atlas-qual-*` containers: all were exited before
reuse. Image config IDs and digests exactly matched the environment report.
Reused the containers with their existing no-network, no-new-privileges,
rootless settings. No new images, package downloads, host mounts or native
package-database changes. All injected metadata lived under `/tmp` inside the
disposable container. RPM fixtures were copies made from its stopped native
SQLite database, edited in host scratch, then copied into container `/tmp`.
No secret or home directories were mounted.

The earlier Ubuntu26 approval cancellation was a review failure before execution.
The newly authorized focused Ubuntu26 runs completed normally. They are separate
runs, not a claim that the cancelled action executed.

Scripts and exact command/status/stdout/stderr logs:
`/tmp/atlas-native-evidence-20261029/`:

- `probe-focused-dpkg.sh` and `{debian13,ubuntu2404,ubuntu2604}-focused.log`;
- `probe-focused-dpkg-v2.sh` and the corresponding `*-focused-v2.log`;
- `probe-focused-rpm.sh`, `probe-focused-rpm-v2.sh`, and `fedora44-focused*.log`;
- `rpmdb-native-copy.sqlite` and `rpm-index-fixtures/` (copies only).

## dpkg owner error versus absence

The following results were identical on dpkg-query 1.22.22 (Debian13), 1.22.6
(Ubuntu24.04) and 1.23.7 (Ubuntu26.04). Fixtures had complete warning-free status
records, including Maintainer, Version, Architecture and Description.

Given installed `atlas-owned`, a valid status file and no `info` directory:

```bash
dpkg-query --admindir=/tmp/atlas-focused-dpkg -W \
  '-f=${binary:Package}\t${Architecture}\t${db:Status-Status}\t${db:Status-Eflag}\n'
# rc0; stdout: atlas-owned<TAB>all<TAB>installed<TAB>ok; stderr empty

dpkg-query --admindir=/tmp/atlas-focused-dpkg -S /tmp/atlas-fixture/owned
# rc1; stdout empty; stderr (two lines):
# dpkg-query: warning: files list file for package 'atlas-owned' missing; assuming package has no files currently installed
# dpkg-query: no path found matching pattern /tmp/atlas-fixture/owned
```

Creating an empty `info` directory without the `.list` produced the same results.
`-L atlas-owned` returned 0 and human-readable “does not contain any files”
stdout, but still emitted the missing-list warning. Inventory success is thus
insufficient to establish file-search health; `-L` exit status alone is also
insufficient.

With the list present but mode 000, a query executed as `nobody` returned 2:

```text
dpkg-query: unrecoverable fatal error, aborting:
 loading files list file for package 'atlas-owned': cannot open /tmp/atlas-focused-dpkg/info/atlas-owned.list (Permission denied)
```

Its package inventory still returned 0, expected metadata, and empty stderr.
With a readable valid list, owned lookup returned 0/one correct owner row;
unowned lookup returned 1/no stdout/only the exact no-matching-path diagnostic.

**Minimum guard:** accept dpkg owner absence only for rc1, empty stdout and
stderr equal to the single expected C-locale no-matching-path diagnostic for
the validated path. Any extra warning or error is 2. This handles the actual
missing/unreadable metadata cases without a separate metadata-integrity scan.
Reject malformed success output and all stderr on success.

## dpkg architecture and state semantics

All three native `dpkg --print-architecture` commands returned 0/`amd64`/no
stderr. All three had no foreign architectures configured. An absent native
`/var/lib/dpkg/arch` file is normal when no foreign architecture is configured;
do not require that file as a backend-health prerequisite.

An alternate status database containing native/foreign `Multi-Arch: same`
records yielded this warning-free inventory (rc0):

```text
atlas-all          all     installed  ok
atlas-foreign:i386 i386    installed  ok
atlas-multi:amd64  amd64   installed  ok
atlas-multi:i386   i386    installed  ok
atlas-native      amd64   installed  ok
```

Here spaces render the actual tab delimiters. Commands and results:

| Query against alternate database | Status | Stdout |
| --- | ---: | --- |
| `-W '-f=${binary:Package}\t${Architecture}\n' atlas-multi` | 0 | two rows: `atlas-multi:amd64`, `atlas-multi:i386` with their architectures |
| same format, `atlas-multi:amd64` | 0 | native row only |
| same format, `atlas-foreign` | 0 | foreign-only `atlas-foreign:i386` row |
| same format, `atlas-foreign:amd64` | 1 | empty, with expected no-package stderr |

**Minimum rule:** use the native `--print-architecture` value when satisfying an
unqualified native request; plain `-W package` success does not establish a native
installation. Preserve architecture-qualified identities. The inventory's
`${Architecture}` field can validate identity matching; do not strip `:arch`
blindly. `Architecture: all` is an unqualified valid match.

For warning-free multilib owner fixtures, an alternate `arch` file containing
`amd64` and `i386`, and copied native `info/format` (`1`) accompanied both
architecture-qualified `.list` files. Search returned rc0, no stderr and one row:

```text
atlas-multi:i386, atlas-multi:amd64: /tmp/atlas-fixture/multi
```

The initial fixture omitted the alternate arch record and native info format,
so its multilib owner lookup warned that lists were missing; that result is a
fixture setup issue, not a dpkg multiowner behavior. The corrected fixture above
was confirmed on all three releases. A single output line can contain multiple
architecture-qualified owners; split the owner/path delimiter at `: `, preserve
internal architecture colons, and reject comma-separated ambiguity as 2.

Complete status fixtures gave warning-free rc0 results for `config-files`,
`unpacked`, `half-installed`, `half-configured`, and `installed/reinstreq`.
A `not-installed`-only status record was omitted from unqualified complete `-W`
output (rc0/empty), so the adapter should still refuse an entirely empty native
inventory. Proper `triggers-awaited` and `triggers-pending` records also returned
0 and their exact state tokens after adding `Triggers-Awaited: atlas-target`
and `Triggers-Pending: atlas-test-trigger`, respectively. Without those required
fields, dpkg rejects those records with rc2; do not use incomplete trigger
fixtures as evidence of healthy transitional state.

## Exact paths, globbing and diversions

All three releases returned one exact owner row and rc0 for paths containing a
space (`/tmp/atlas-fixture/space name`) or colon (`/tmp/atlas-fixture/colon:name`).
Paths in the metadata need not exist on disk for dpkg ownership lookup.

`-S '/tmp/atlas-fixture/*'` matched four distinct records, while
`-S '/tmp/atlas-fixture/literal\*name'` matched the literal asterisk pathname.
The proposed simple adapter policy of rejecting pattern/backslash input avoids
this search-language ambiguity; no escaping subsystem is necessary.

An alternate `diversions` record for `atlas-owned` produced rc0 and these two
stdout rows, for either queried diversion endpoint:

```text
diversion by atlas-owned from: /tmp/atlas-fixture/diverted
diversion by atlas-owned to: /tmp/atlas-fixture/diverted.real
```

No ordinary owner row existed for those fixtures. Treat these records as
unverifiable/ambiguous owner result 2, not as a package identity or absence.

## RPM file-index fault and a narrow crosscheck

On Fedora44/RPM6.0.2, copied SQLite fixture edits were:

```python
# Each operation was committed against a separate /tmp copy, never the native DB.
connection.execute('DROP TABLE Basenames')
connection.execute('DELETE FROM Basenames')
```

Dropping the table caused complete inventory and owner queries to return 1 with
SQLite readonly/cannot-open-index stderr. The owner query additionally printed
normal no-owner stdout. Existing clean-inventory/stderr checks catch this.

Emptying the Basenames table preserved all package headers and returned:

| Command against `--dbpath /tmp/rpm-index-fixtures/empty-basenames` | Status | Output/error |
| --- | ---: | --- |
| `rpm -qa --qf '%{NAME}\t%{ARCH}\n'` | 0 | 147 well-formed rows, empty stderr |
| `rpm -qf --qf '%{NAME}\t%{ARCH}\n' /usr/bin/bash` | 1 | `file /usr/bin/bash is not owned by any package`, empty stderr |
| `rpm -ql bash` | 0 | 135 paths including `/usr/bin/bash`, empty stderr |

This is an intentionally inconsistent copied secondary index. It demonstrates
that a successful name inventory plus a clean no-owner diagnostic does not
cover this specific file-index fault; it is not a hostile-database proof.

A targeted header query succeeds independently of that file index:

```bash
rpm -qa --qf '[%{INSTFILENAMES}\n]'
```

Both healthy native and empty-index alternate databases returned 0/no stderr,
25,135 path rows/746,438 bytes, with exact `/usr/bin/bash` present and no non-path
rows. `FILENAMES` instead returned 26,537 rows/794,454 bytes, including paths not
installed from the headers; prefer `INSTFILENAMES` for this check. The native
owner query remained rc0/`bash<TAB>x86_64` afterward.

**Minimum targeted recommendation:** after an otherwise-clean RPM owner
negative, use the existing bounded capture mechanism for an uncached installed
filename header scan. If the queried path appears exactly, return 2 for the
inconsistent query rather than false absence. Validate all scan output and
errors; limits/timeouts fail 2. This is a fallback for a concrete observed fault,
not an inventory cache or generic database verifier. Symlink aliases against
an inconsistent index were not probed; callers should use qualified native paths
and no alias-resolution guarantee is claimed. Coherently falsified headers and
arbitrary database consistency remain outside this practical query boundary.

## Documentation and limits

Context7 `/websites/debian_doc` supplied official Debian examples showing
architecture-qualified Multi-Arch packages and multiple `dpkg -S` owners.
`/rpm-software-management/rpm` supplied the
[RPM tag definitions](https://github.com/rpm-software-management/rpm/blob/master/docs/manual/tags.md),
including `INSTFILENAMES` as installed per-file paths, and the
[query format manual](https://github.com/rpm-software-management/rpm/blob/master/docs/man/rpm-queryformat.7.scd).
Exact dpkg exit and path syntax remains grounded in the
[official dpkg-query manual](https://manpages.debian.org/trixie/dpkg/dpkg-query.1.en.html).

These are actual native query/parser results over synthetic alternate metadata,
not actual multiarch package installations, Atlas API validation or module
qualification. No new root/sudo installation or transaction/cache evidence was
collected. Production changes, plan/progress and compatibility tuples were not
modified by this work.

Final read-only checkpoint: `atlas-qual-fedora44`, `atlas-qual-debian13`,
`atlas-qual-ubuntu2404` and `atlas-qual-ubuntu2604` all report `exited` / `Exited
(0)`, with config prefixes `10c7d78e3a35`, `e94e0ef01400`, `d9b8c34d61a9` and
`febc1a2eec1f`. All tool calls completed; no live process handle remains. Probe
scripts intentionally continue after individual cases, so script exit 0 is not
an assertion that every injected case succeeded. No unrelated resource cleanup
was performed.

## Follow-up: RPM parent aliases and final symlinks

A further requested narrow probe reused the exited Fedora container and the same
alternate `empty-basenames` copy. No native database change. Exact commands and
outputs are in `probe-rpm-alias.sh` / `fedora44-alias.log` under the evidence
scratch directory. Fedora `/bin` is a symlink to `usr/bin`; `/usr/bin/sh` is a
package-owned final symlink to `bash`.

All ownership commands used `rpm -qf --qf '%{NAME}\t%{ARCH}\n' path`, with
`--dbpath /tmp/rpm-index-fixtures/empty-basenames` for the faulty copy:

| Requested path | Healthy native result | Empty Basenames result |
| --- | --- | --- |
| `/usr/bin/bash` | 0, `bash<TAB>x86_64` | 1, no-owner stdout naming `/usr/bin/bash` |
| `/bin/bash` | 0, same owner | **0, same owner**, despite missing index rows |
| `/usr/bin/../bin/bash` | 0, same owner | 1, no-owner stdout naming **normalized `/usr/bin/bash`** |
| `/usr/bin/sh` | 0, same owner | 1, no-owner stdout naming `/usr/bin/sh` |
| `/bin/sh` | 0, same owner | **0, same owner** |
| `/tmp/atlas-unowned-link-to-bash` → `/usr/bin/bash` | 1, no-owner stdout naming the link | 1, same no-owner result |

Every listed case had empty stderr. The installed-header filename scan listed
`/usr/bin/bash` and `/usr/bin/sh`, without `/bin` aliases or the unowned link.
The surprising clean-positive `/bin` results mean the originally hypothesized
false-negative `/bin/bash` did not reproduce in this exact fixture. The dot-parent
case does return a negative, but RPM normalizes its diagnostic path; an adapter
requiring the diagnostic to match the literal supplied path already rejects it
as 2 rather than accepting absence.

Parent-only normalization is an **optional, unimplemented inference**, not a
required guard established by these probes. Root reviewed the results and
declined additional normalization without a concrete false-absence reproduction:
the current native lookup returns owner 0 for `/bin/bash`, and its exact
diagnostic comparison already returns 2 for the dot-parent negative. No added
normalization implementation is required or authorized by this evidence.

If a future concrete case justifies normalization, one candidate is to resolve
**only the parent directory** and retain the final component:

```bash
parent=$(realpath -e -- "$(dirname -- "$path")") || return 2
# Join parent and unchanged basename; special-case parent / to avoid //.
```

This actual command mapped `/bin/bash` and `/usr/bin/../bin/bash` to
`/usr/bin/bash`, while keeping `/usr/bin/sh` and the unowned final symlink as
themselves. That demonstrates the candidate command output, not a need to
change the current adapter. Any future proposal would need to define path
validation, root joining, unresolved parents and final `.`/`..` or trailing
separator behavior, and prove that it preserves native lookup semantics.
The current adapter retains native path handling and exact diagnostic checks.

Do **not** call `realpath -e` on the entire path: the unowned link then resolves
to `/usr/bin/bash`, although actual RPM correctly reports that the link itself
is unowned. A package-owned final symlink must likewise retain its own path.
This normalization rule is RPM-specific; dpkg exact database-path behavior from
the earlier probes remains unchanged.
