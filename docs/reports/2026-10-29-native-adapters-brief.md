# RFC-0039 native adapters — implementation and RED-test brief

Date: 2026-10-29. Design only; no production change or new backend probe.

## Decision and boundary

Implement the three accepted native APIs in `internal/os.sh`, retaining the
legacy Fedora helpers. Use a few private helpers for validated platform/backend
selection, bounded command capture and record validation. Do not introduce a
backend registry, package-name translation, generic database-integrity framework,
new parser dependency or runner ownership logic. Add focused tests and concise
API documentation. Bootstrap and module migration remain subsequent increments.

This implements RFC-0039 under the existing architecture and RFC-0028 cache
constraints. No tuple becomes qualified. Native package/file evidence never
creates an Atlas ownership marker. The supported-platform preflight does not
substitute for the adapter checking its own runtime prerequisites.

## Public decisions

| API | Input and output | Result |
| --- | --- | --- |
| `os::native_pkg_probe name` | Exactly one validated native name; no stdout | 0 present, 1 established absence, 2 invalid input/unavailable or unverifiable backend/query |
| `os::native_pkg_owner path` | Exactly one absolute path; one validated native identity plus newline only on success | 0 one owner, 1 established no owner, 2 error or ambiguity; no stdout for 1/2 |
| `os::native_pkg_install name...` | At least one validated native name; no machine-readable stdout | 0 transaction success, 2 all failures; clear package caches around attempted transactions |

Public helper result 2 is a local API result, not the CLI's global meaning of
exit 2. Callers explicitly propagate or translate it through module logging.
Never write `if ! probe; then absent...`: distinguish 1 and 2 before deciding
whether installation or verification can proceed.

Validate all install arguments before invoking a backend or sudo. Use quoted
arrays/arguments, never `eval`, interpolated shell commands, glob expansion,
repository specs, URLs, paths, version constraints or option-like names. Native
names remain selected by the module's explicit platform case.

Initial accepted name grammar:

- RPM: `[A-Za-z0-9][A-Za-z0-9+._-]*`, maximum 255 bytes. A supplied token is an
  exact package **name**, not a DNF provides expression or implicit arch/version
  selector. Dots inside names are literal.
- dpkg/APT: `[a-z0-9][a-z0-9+.-]+`, optionally `:architecture`, with architecture
  `[a-z0-9][a-z0-9-]*`; maximum total 255 bytes. Reject special selectors
  `:any` and `:native`. Architecture qualification is explicit native syntax.
- Owner input: nonempty absolute path, at most 4096 bytes; reject control
  characters (including tab/newline) and dpkg pattern characters `*`, `?`, `[`,
  `]`, and backslash rather than implementing an escaping language. Spaces and
  colons are permitted. Do not canonicalize a path and accidentally query the
  target's package when the caller supplied a symlink's own pathname.

These deliberately narrow accepted inputs cover the upcoming Git/SSH/Python
module names and normal executable paths. Unsupported syntax returns 2 rather
than manufacturing absence. The module qualification report must state which
native paths were actually checked.

## Platform and practical backend health

Use the existing `os::platform_detect` result and select only Fedora→RPM/DNF and
Debian/Ubuntu→dpkg/APT. Validate detector output as one expected four-field row.
Do not infer a distribution from executable existence, use `ID_LIKE`, or source
`os-release`. Unknown platform or invalid native layout returns 2.

Before querying, require the native query executable and expected readable,
nonempty regular database file; recheck prerequisites before returning a cached
answer. For dpkg reject `DPKG_ROOT`, `DPKG_ADMINDIR` and `APT_CONFIG`, as candidate
detection already does. Query the native database, without alternate roots or
ad-hoc caller-supplied database switches. Do not run a privileged query.

A fresh complete inventory is the minimal reliable way to establish package
absence without interpreting localized RPM “not installed” text:

```bash
LC_ALL=C rpm -qa --qf '%{NAME}\t%{ARCH}\n'
LC_ALL=C dpkg-query -W '-f=${binary:Package}\t${db:Status-Status}\t${db:Status-Eflag}\n'
```

Require exit 0, empty stderr, nonempty output and complete valid records before
using this inventory. An empty result on these expected regular Linux systems
is unverifiable backend state (2), not absence of every package. Validate every
row, not only the target row; reject NULs before Bash reads them, unexpected
fields, blank/truncated records and oversized output. Do not cache the inventory
or a “database healthy” bit. RFC-0028 forbids caching `rpm -qa`.

Bound capture with a private temporary directory and a child process file-size
limit; validate at most 8 MiB per captured stream, at most 100,000 rows and at
most 4096 bytes per inventory record. Give read-only backend commands a 15-second
`timeout` (coreutils); truncation, signal, timeout, allocation/read/cleanup failure
is 2. No partial output may escape. Keep the implementation small: one capture
helper and direct record loops, explicit status handling even when called in
an `if` condition. Do not replace a module's EXIT trap. Remove temporary files
before returning; these contain package metadata, not user secrets. The exact
`ulimit -f` block units must be accounted for and tested when implementing.

These are practical checks on a trusted native package database, **not proof
against hostile or coherently falsified database contents**. Native-reported
errors, malformed/truncated output and the observed corruption/empty-database
cases must fail closed. Do not expand this into a database verifier.

## Presence and architecture rules

RPM: compare the exact NAME field; never prefix-match. Multiple installed
architectures or versions of the same name still establish boolean presence
(0). This preserves normal RPM name-presence meaning; it does not prove the
host-architecture executable is installed. Do not reinterpret a final `.arch`
substring in the requested name. Exact file owner and module-local executable
checks supply the architecture/path evidence required by a module.

dpkg: parse binary identity into package and optional architecture; preserve the
qualifier in native identities. Qualified input matches that exact architecture.
For unqualified input use dpkg's validated `--print-architecture` result and match
the native architecture identity or the unqualified identity; do not let a
foreign-only qualified record satisfy the native request. Actual multilib cases
must verify this rule before implementation is considered validated. A normal
non-Multi-Arch native package prints no suffix; a Multi-Arch `same` package such
as libc6 prints `libc6:amd64` in all three observed images.

Only `installed` + error flag `ok` establishes healthy present state. Matching
`not-installed` or `config-files` is absence (1). Matching unpacked,
half-installed, half-configured, triggers-awaited/pending or `reinstreq` is
unverifiable/broken state (2), not a reason to report a healthy installation or
cache absence. Accept only documented status/error-field tokens; reject unknown
values. The implementation must use the actual dpkg token `triggers-awaited`
(not an English paraphrase). If multiple matching rows disagree, return 2.
Non-target packages in recognized transitional states need not make an unrelated
healthy target fail, provided native inventory parsing itself succeeds cleanly.

No matching record after a complete clean inventory establishes 1. Errors are
never put into the presence cache.

## File ownership and ambiguity

Run a fresh inventory/prerequisite check before a native owner query; do not
cache owner results or depend on command-substitution cache writes.

Fedora: query `rpm -qf` with a fixed machine format containing NAME and ARCH.
On one well-formed row, emit native identity `NAME.ARCH` (for example
`bash.x86_64`). Require its fields to be consistent with the checked inventory.
More than one row is ambiguous (2), including multiple versions that happen to
produce the same name/architecture; do not silently deduplicate it. The existing
`os::pkg_owner` continues to emit its existing versioned RPM identity unchanged.

A Fedora negative owner query is 1 only after the inventory passed and the
native query returns the observed no-owner form without backend stderr.
Set `LC_ALL=C` and recognize only the precise expected no-owner diagnostic for
the supplied existing path; unexpected stdout/stderr is 2. Observed nonexistent
path queries emit an error on stderr and therefore return 2 conservatively.
Do not suppress errors and translate every nonzero result into unowned.

Debian/Ubuntu: use `dpkg-query -S` on the validated literal path. Split at the
first `: ` delimiter, **not** the first colon (which can belong to a package's
architecture). Require the returned path to equal the requested database path.
One validated binary identity is success. Multiple output rows, comma-separated
owners even on one row, diversion records, path mismatch and malformed output
are 2. Require the owner identity to correspond to a healthy installed package
in the checked inventory. Exit 1 with no stdout and only the documented
no-matching-path diagnostic is 1; other diagnostics or exit statuses are 2.

No `/usr` alias guessing: actual dpkg queries returned owner for `/usr/bin/bash`
and no owner for `/bin/bash` despite merged-/usr symlinks. Ownership describes
the native database path, not every filesystem alias. A successful native owner
query does not verify file bytes or grant Atlas ownership.

Unverified additional metadata cases must be probed before accepting the owner
implementation: missing/unreadable dpkg `info`/`.list` data and an unavailable RPM
file index. A package inventory alone may not detect these. If native search
misclassifies these as no owner without errors, add the smallest specific
native-layout guard justified by that result or return 2 when that metadata is
unavailable. Do not claim comprehensive database integrity from the current
report or invent a generic integrity framework to address the hypothesis.

## Cache and legacy compatibility

Keep the native presence map distinct from `_OS_PKG_INSTALLED`, because the
legacy helper's historical 0/1 coercion is weaker than native 0/1/2 semantics.
Never seed native answers from the legacy map. Key the native map by validated
platform tuple/backend plus exact requested name; cache only final 0 or 1.
Caches are module-hook-subshell-local, never populated by the runner or
entrypoint before module forks. Do not add persistent files or a cache in the
parent; owner subprocesses may read a snapshot but never populate a durable
owner or health cache. Bootstrap scope will be designed separately so its query
memory cannot become state inherited by later module execution.

Extend the existing `os::pkg_cache_flush` to clear **both** presence maps. This
is the one shared invalidation point. Existing `os::dnf_install` continues its
unconditional call after its transaction; consequently legacy install invalidates
native queries. New native install also calls that helper, so native DNF/APT
transactions invalidate legacy queries. Do not change legacy probe result/output
contracts or make old callers consume the new native identity.

Call mutators directly in the shell that owns cached state, never through
`$(...)`, a pipeline or a detached subshell. Preserve the documented
RFC-0028 direct-mutator rule and audit new call sites. No direct package mutation
may bypass invalidation. External package-manager activity during one invocation
is outside this bounded memoization model; each new invocation re-queries.

## Install and privilege behavior

After validating all arguments, clear caches before checking transaction runtime
prerequisites and again immediately after the attempted backend invocation,
before evaluating its result. This covers missing sudo/backend as well as a
failed/partially successful backend; invalid or zero-argument calls do no work
and return 2. Existing legacy zero-argument install remains its historical no-op.

Select a quoted argv array: Fedora `dnf install -y name...`; Debian/Ubuntu
`apt-get install -y name...`. Run directly when `os::is_root`; otherwise require
sudo and invoke the same argv through sudo. Preserve normal sudo authentication;
do not add password handling or a privileged shell. Package-manager stdout goes
to stderr to preserve hook bookkeeping. Log action/failure using `log::*` with
platform, native packages and actionable recovery guidance; new APIs return 2
rather than calling a fatal legacy helper that exits with a different contract.

Do not impose a transaction timeout, force config replacement, change signature
checks, add repositories, auto-repair the database, or remove packages as
rollback. `-y` confirms package installation; maintainer/configuration interactions
remain native behavior. Failed transactions may have changed packages: retain
accurate state, flush and report failure. A module writes ownership markers only
after its own successful validation. Success of an already-installed package is
not consent to adopt it or its existing configuration.

## RED matrix before implementation

Add `tests/test_os_native.sh` (or small presence/owner/install files if clearer)
using the existing sourced Bash harness. Each fixture isolates functions, env,
cache maps and temporary files. Exercise functions under `if`/captured-status
patterns matching production; do not rely on errexit. Assert stdout separately
from diagnostics/status. Stub backends only at the external-command boundary;
stateful transaction fixtures should mutate a synthetic database file.

| Area | Required RED cases |
| --- | --- |
| API boundary | Missing/extra args; empty names; leading option; whitespace; newline/NUL/backend-output controls; globs; URL/version/repo/path names; overlong name/path; unsupported platform; unavailable executable or database |
| Capture | allocation/read/cleanup failure; rc126/127; signal/timeout; stderr despite rc0; empty inventory; excessive bytes/rows/line; truncated and malformed fields; no partial stdout |
| RPM presence | exact present/absent; prefix mismatch; multiple architectures; duplicated/malformed records; observed corruption returns1 AND misleading absence stdout; corrupt complete inventory; missing/empty database; no error caching |
| dpkg presence | installed/ok; absent; config-files; not-installed; unpacked/half-installed/half-configured/triggers states/reinstreq; unknown status; qualified libc6; native plus foreign; foreign-only; conflicting duplicate records; corruption2; empty database; no error caching |
| Owner | unique identity; existing unowned path; missing path native error; errors with misleading no-owner stdout; multirow RPM; single-row comma-separated dpkg owners; architecture colon; path containing spaces/colon; wrong returned path; glob input; diversion; corrupt backend; lost metadata; exact database alias behavior |
| Install | root bypasses sudo; nonroot uses sudo; absent/denied sudo; backend absent; all names validated before action; quoted argv; stdout redirected; success/failure normalized; no-arg2; no unsupported-platform mutation; no implicit repositories/security/config flags |
| Cache | repeated0/1 memoized; error not cached; cache misses after success and failure that changed synthetic state; missing sudo/backend clears existing native and legacy entries; legacy install→native requery and native install→legacy requery; sibling module isolation; fresh invocation; owner command substitution does not create persistent cache |
| Legacy regression | current `test_os.sh`, `test_os_dnf.sh`, `test_os_pkg_cache.sh` unchanged observable behavior, including legacy owner identity/output and no-arg install |

Run the focused matrix first and record intended failures caused by missing
native APIs, not fixture mistakes. Implement minimally, then rerun focused tests,
Bash syntax, `git diff --check`, module validation and the complete suite. An
independent review must audit correctness, parsing, stdout/error handling,
privilege and cross-invalidation. Final security audit remains a milestone gate.

## Actual evidence and remaining real validation

The [environment report](2026-10-29-portability-environment.md) records completed
four-release base probes and extra Fedora/Debian13/Ubuntu24 probes. Observed:
RPM corruption ambiguity; clean inventory; dpkg query status/exit fields;
architecture-qualified libc6; merged-/usr path differences; many owners on one
line; APT already-installed success and missing-package failure. The synthetic
dpkg transitional-status fixture emitted warnings; it is evidence of parser
semantics, not healthy state. No new evidence was collected for this brief.

The following remain hypotheses/plans, not completed evidence: capture limits,
multilib matching/ambiguity, missing owner metadata, path patterns/diversions,
actual adapter cache behavior, successful Fedora root/sudo installation, package
addition and partial transaction recovery. The Ubuntu26 extra run was cancelled
before execution by automatic approval review due to authorization changing;
that is neither an OS incompatibility nor a security finding.

Next real run, after implementation/review:

1. Revalidate the retained `atlas-qual-*` containers and image digests from the
   environment report; do not restart an unknown live process. Current saved
   checkpoint has all four exited and no live handle.
2. Run the actual new APIs from checked repository files supplied over stdin or
   a small read-only source mount; no home/SSH/GPG mounts, host network,
   privileged mode or host package changes. Capture per-case status/stdout/
   stderr and exact code revision/hash.
3. Run native presence/absence/error and owner matrix on all four. Corrupt only
   temporary alternate databases or disposable-container metadata; restore or
   recreate the disposable container before subsequent healthy cases. Add the
   missing metadata, multilib and warning-free dpkg state cases above.
4. Exercise actual root and nonroot sudo success/denial separately. The clean
   Debian/Ubuntu images lack sudo; Fedora lacks `su`. Use appropriate container
   user execution rather than claiming those failed prerequisites test sudo.
   Successful sudo requires an isolated container where `no-new-privileges` is
   deliberately omitted; retain ordinary rootless isolation and all other host
   boundaries. Any sudo/package setup stays only inside that disposable scope.
5. For a bounded actual mutation, install one small signed repository package
   with dependency/download totals recorded, repeat it, test a controlled
   backend failure, and show both cached APIs requery afterward. Fedora's prior
   cache-only commands failed because the image lacked repository metadata;
   they are not evidence of success. Do not disable signatures to obtain it.
   Use stateful unit fixtures for deterministic partial-failure mutation;
   distinguish this from any actual failure that changes real packages.
6. Record commands, image/version identities, every result and omissions.
   Headless adapter validation does not enable a module tuple. Bootstrap,
   sequential module lifecycle/recovery, booted-system and desktop qualification
   still follow the active plan.
