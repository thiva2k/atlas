# Module Authoring

A module is a self-contained workstation capability. Adding one should not
require a runner change, a shared framework change, or a new global registry.
Discovery is automatic.

If a module cannot fit the existing contract, stop and write an RFC. Do not work
around the engine.

## Authoring workflow

1. Read `docs/architecture.md`, `docs/conventions.md`, this guide, and the
   relevant RFCs.
2. Create an RFC if the module does not already have one.
3. Define ownership boundaries before writing code.
4. Design the validation matrix.
5. Add tests before implementation.
6. Implement the smallest module-local change that satisfies the RFC.
7. Run syntax checks, `git diff --check`, module tests, and the full suite.
8. Perform real Fedora validation for modules that install or configure system
   software.

## Directory layout

```text
modules/<category>/<name>/
├── module.sh
├── recovery.sh    # optional module-local helper
├── backup-verify.sh # optional module-local helper
├── README.md
└── config/        # optional module-owned templates/data
```

Categories in v1 are `core`, `development`, `apps`, and `desktop`. The category
is the directory. Do not declare it separately.

Files that change together live together. A module's templates, repository
files, signing keys, fragments, or static assets belong beside the module that
owns them.

## Required metadata

```bash
#!/usr/bin/env bash
MODULE_NAME="example"
MODULE_DESCRIPTION="One line: what this capability is."
MODULE_DEPENDS=() # e.g. ("core/git")
```

Dependencies use `category/name` identifiers. The runner resolves and orders
them; modules must not call sibling modules directly.

Top-level initialization must be side-effect-free and explicitly propagate
failures, including failures while sourcing module-local helpers. The runner
reads metadata in isolated subshells before hooks, clears inherited module
metadata and suppresses source stdout. Do not rely on `set -e`: an ignored
failure followed by success cannot reliably be detected by checking `source`.
Dependency metadata or source initialization failures stop resolution before
any hook.

## Optional platform metadata

RFC-0039 defines `MODULE_PLATFORMS` as an indexed Bash array of exact
`id:version_id:arch:flavor` tuples. Each field must match
`[a-z0-9][a-z0-9._-]*`; wildcards and `ID_LIKE` family matching are not supported.

```bash
# Syntax illustration only; this does not establish Debian support.
# MODULE_PLATFORMS=('debian:13:x86_64:mutable')
```

Omitting the declaration preserves only successfully detected mutable Fedora
legacy behavior, without qualifying an exact release. `MODULE_PLATFORMS=()`
supports no platforms. A scalar, associative array or any malformed entry
rejects the declaration even if another entry matches.

For `install`, `update`, `activate` and `deactivate`, the runner detects the host
once and preflights the complete resolved dependency closure. Any unsupported
member in an explicit or default/all selection causes exit `5`, reports all
unsupported members and executes zero hooks, including `check`.

`verify`, `doctor`, `status`, `backup`, `restore` and `backup-verify` remain
independent of installation qualification. Modules must apply their own health,
ownership, artifact and conflict rules: verification of unmanaged state succeeds,
owned broken or unverifiable state fails, and compatibility metadata alone never
proves that a module is installed or healthy. The runner does not inspect
ownership markers or infer artifact compatibility from a host tuple.

## Required hooks

```bash
module::check()   { ...; }
module::install() { ...; }
module::verify()  { ...; }
```

Hook contract:

- `check` returns `0` only when the module is already satisfied.
- `install` makes the module satisfied and must be safe to repeat.
- `verify` returns `0` for healthy managed state and for unmanaged or
  never-installed state.
- `verify` returns non-zero only when Atlas owns the module and managed state is
  broken.

Optional hooks:

The `backup_verify` contract is defined by RFC-0038.

```bash
module::update()  { ...; }
module::remove()  { ...; }
module::backup()  { ...; }
module::backup_verify() { ...; }
module::restore() { ...; }
```

If an optional hook is meaningful, implement it. If the module owns no
restorable state, document the hook as a no-op so the lifecycle is explicit.
For `backup-verify`, an absent hook is skipped. An optional hook with nothing to
verify may return zero and emit the exact `__SKIP__` token on stdout; diagnostic
and user-facing text goes to `log::*`. Follow RFC-0038 for artifact validation,
isolation and failure reporting. Module-local recovery helpers may be sourced
from `module.sh`; the runner interacts only with hooks.

## Ownership rules

Every module must answer:

- What does Atlas own?
- What remains user-owned?
- What is installation state?
- What is configuration state?
- What is runtime state?
- What is disposable state?
- What does `verify` prove?
- What does Atlas refuse to manage?

Atlas never infers ownership from a command, package, service, or file existing.
Use markers or an explicit RFC-approved adoption path.

Removal must touch only Atlas-owned resources. Backups must capture only
irreplaceable Atlas-owned or explicitly adopted state.

## Shell discipline

Module hooks run under the runner's hook invocation pattern. Do not rely on
`set -e` to abort a hook. Every fallible mutation needs an explicit check:

```bash
if ! os::dnf_install example; then
  log::error "failed to install example"
  return 1
fi
```

Rules:

- quote expansions;
- keep user-facing output on `log::*`, not stdout;
- validate before mutating;
- use same-directory temporary files before `mv`;
- clean temporary files with module-scope cleanup helpers;
- never log secrets;
- never pass secrets in argv;
- avoid runtime dependencies unless an RFC justifies them.

See `docs/conventions.md` for the detailed shell and secret rules.

## README requirements

Each module README must document:

- what the module provides;
- what Atlas owns;
- what Atlas does not own;
- dependencies;
- install, verify, update, remove, backup, and restore behavior;
- security notes;
- known limitations.

The README is part of the module contract. If behavior changes, update the
README in the same change.

## Test requirements

Add tests under `tests/test_<area>.sh`. Use the existing pure-Bash test harness
and assertions in `tests/lib/assert.sh`.

Cover at least:

- fresh Fedora / never-installed state;
- externally installed but unmanaged state;
- Atlas-managed healthy state;
- broken Atlas-managed state;
- repeated install;
- repeated verify;
- doctor and status behavior;
- remove/update/backup/restore hooks where applicable;
- permission and package failure paths;
- regressions for every bug discovered.

Run:

```bash
bash -n modules/<category>/<name>/module.sh
git diff --check
bash tests/run.sh
```

For system-modifying modules, also validate on real Fedora:

```bash
atlasctl install <category>/<name>
atlasctl verify <category>/<name>
atlasctl doctor <category>/<name>
atlasctl status <category>/<name>
atlasctl install <category>/<name>
```

The second install must perform no unintended work.

Before enabling any RFC-0039 tuple, repeat the lifecycle matrix on clean real
Fedora and the exact target distribution release and architecture. Include
failure recovery and record the module, tuple, trusted source, versions,
commands, date and results for review. Mocks and package-manager detection do
not qualify a release. No exact module/platform tuple is currently qualified.
Bootstrap qualification covers mutable x86_64 Fedora 44, Debian 13, Ubuntu 24.04
and Ubuntu 26.04; its [headless package/checkout evidence](reports/2026-10-30-bootstrap-real-qualification.md)
does not qualify any module. Module qualification remains separate.
Use the [native package helper contract](native-package-api.md) for new portable
package queries and transactions, preserving its tri-state results, reviewed
module-local mappings and direct-mutator cache rule.
