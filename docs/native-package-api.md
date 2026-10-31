# Native package helpers

RFC-0039 defines these helpers in `internal/os.sh`. Module code chooses reviewed
native names, sources and executable paths for an explicitly qualified platform;
the adapter does not translate names or establish Atlas ownership.

| Helper | stdout | Return values |
| --- | --- | --- |
| `os::native_pkg_probe name` | None | 0 present, 1 established absence, 2 invalid input or unverifiable query/backend |
| `os::native_pkg_owner /absolute/path` | One native identity and newline on success; otherwise none | 0 one healthy owner, 1 established no owner, 2 error or ambiguity |
| `os::native_pkg_install name...` | None; package-manager output goes to stderr | 0 successful transaction, 2 invalid input, unavailable prerequisites or transaction failure |

Result 2 is an API result, not the CLI usage-error status. Inspect query status
explicitly; do not turn every nonzero query result into absence. Installation
success does not permit adopting existing files or writing an ownership marker
without the module's own validation.

## Inputs and native identities

RPM names match `[A-Za-z0-9][A-Za-z0-9+._-]*`. dpkg names match
`[a-z0-9][a-z0-9+.-]+`, optionally followed by `:architecture`, where architecture
matches `[a-z0-9][a-z0-9-]*`. `:any` and `:native` are refused. Names are at most
255 bytes; globs, options, paths, repository syntax and version constraints are
not accepted. Every install argument is checked before a package transaction.

RPM presence compares exact NAME fields across installed architectures and
versions. Inventory accepts `(none)` architecture only for the exact
`gpg-pubkey` signing-key pseudo-package. Its presence is retained, including
normal multiple-key rows; it proves neither key trust nor Atlas ownership.
Other packages with `(none)` are invalid, and `(none)` never establishes a file
owner. Presence does not reinterpret a `.arch` suffix. DNF itself can interpret
valid-looking tokens as NAME.ARCH or NEVRA selectors; syntax validation cannot
promise literal-name selection. Reviewed module-local install mappings and
post-install source/path checks remain necessary. DNF5 removed `install-n`;
there is no cross-version literal-name switch assumed by this adapter.

For dpkg, unqualified presence requires the native architecture or `all`;
qualified input matches the package name and explicit Architecture field. Only
`installed` with error flag `ok` is healthy. `not-installed` and `config-files`
are absent; recognized transitional states or `reinstreq` are errors for the
matching package. An unrelated package in a recognized transitional state does
not invalidate a healthy target.

Owner input is an absolute path of at most 4096 bytes. Control characters,
`*`, `?`, `[`, `]` and backslash are refused; spaces and colons are allowed.
The adapter queries the supplied pathname without resolving its final symlink.
RPM native identity is `NAME.ARCH`; dpkg retains its binary package identity,
including an architecture qualifier when reported. Multiple owners, diversions,
path mismatch or an owner inconsistent with the checked inventory return 2.
The legacy `os::pkg_owner` retains its versioned RPM output.

## Query checks and limits

Only successfully detected mutable Fedora, Debian and Ubuntu native layouts
select a backend. Queries require the expected readable, nonempty regular native
database and query tools. dpkg alternate-root/configuration environment overrides
are refused. No query uses administrator privileges.

A cache miss and every owner query validate a fresh complete inventory. Each
query has a 15-second termination deadline with a two-second forced-kill grace,
a strict less-than-8-MiB limit per output stream, a 100,000 package
row limit and a 4096-byte row limit. NULs, incomplete records, warnings, unknown
fields/statuses, empty inventory and command/capture/cleanup failures return 2.
Capture uses private temporary files and a child file-size limit; it does not
replace module EXIT traps. This is a 15+2-second termination window subject to
normal process scheduling, not an absolute wall-clock guarantee. The child disables POSIX mode so `ulimit -f` units
are explicitly 1024 bytes, and disables core dumps. It ignores `SIGXFSZ` only in
that child so file-limit exhaustion returns a write error rather than a process
crash notification. Captures that reach the file-size ceiling are rejected even
if the query suppresses the write error and exits successfully. The caller's
signal handling is unchanged.

RPM's filename index can report no owner while package header file lists still
contain the requested native path. After an otherwise clean negative owner
query, a fresh `INSTFILENAMES` header scan checks exact equality. That separate
scan requires less than 64 MiB per stream and 1,000,000 file rows, each at most 4096
bytes. A matching header path, malformed or unavailable list returns 2. dpkg
absence requires only the exact no-path diagnostic; additional missing-list or
permission warnings are errors even if inventory was clean.

These are practical native database checks, not a comprehensive integrity
verifier or proof against coherent corruption. Exact native paths and merged
`/usr` aliases may differ. Real alias probes do not establish a generalized
alias guarantee; a differing negative diagnostic is rejected conservatively.

## Caches and transactions

Native presence results 0/1 are cached by detected platform tuple and exact name
in a separate module-subshell map. Backend prerequisites are rechecked before
cached answers. Errors, inventories, owner results and health decisions are not
cached. Neither runner nor entrypoint may populate either presence map before
module subshells. Each new invocation starts fresh.

`os::pkg_cache_flush` clears both native and legacy presence maps. Native install
clears them before checking transaction prerequisites and immediately after every
attempt, including failed transactions that may have changed package state.
Legacy `os::dnf_install` also clears both after its transaction. Invalid input
performs no transaction. Call mutators directly in the shell that owns cached
state, never in command substitution, a pipeline or a detached subshell.
A caller that queries signing-key presence must also flush after every attempted
key import, including failure, before reusing cached answers. Existing signing-key
modules do not query key pseudo-package presence; this adds no import workflow.

Transactions use `dnf install -y` or `apt-get install -y`, directly as root or
through normal sudo. They impose no transaction timeout, repository changes,
signature bypass, forced configuration replacement, database repair or rollback
package removal. Native configuration/maintainer interactions remain native
behavior. Failures retain actual state for the module's recovery rules.

## Qualification and references

No module/platform tuple is enabled by these APIs. Mock tests and headless query
evidence do not qualify an actual release, module lifecycle, desktop or bootstrap.
Record real adapter execution and the module lifecycle matrix before enabling
support under RFC-0039.

Current CLI documentation was checked through Context7 and official sources:
[DNF5 package specifications](https://github.com/rpm-software-management/dnf5/blob/main/doc/misc/specs.7.rst),
[dpkg-query](https://manpages.debian.org/trixie/dpkg/dpkg-query.1.en.html),
[RPM query formats](https://rpm.org/docs/latest/manual/queryformat.html), and
[Bash resource limits](https://www.gnu.org/software/bash/manual/html_node/Bash-Builtins.html), and
[GNU timeout](https://www.gnu.org/software/coreutils/manual/html_node/timeout-invocation.html).
Observed owner-metadata behavior is recorded in
[the focused native owner probes](reports/2026-10-29-native-owner-probes.md).
