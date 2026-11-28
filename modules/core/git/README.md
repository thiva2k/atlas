# Git

Atlas makes Git available and places its defaults underneath your global
preferences. It depends on no other Atlas module. Design:
[RFC-0001](../../../docs/rfcs/RFC-0001-git-module.md) and
[RFC-0039](../../../docs/rfcs/RFC-0039-linux-portability.md).

Atlas owns its configuration fragment, the include directive it creates and its
installation record. It never owns your Git package, repositories, identity,
credential helpers, signing keys or other global settings.

## Installation and platform scope

**On Ubuntu 24.04**, run `git --version` in Terminal to see whether Git is
already available. If it prints a version, you can keep using that Git. If the
command is missing and you need Git now, follow the Debian/Ubuntu instructions
in [Git's Linux installation guide](https://git-scm.com/downloads/linux).
Atlas setup for this module must wait until Ubuntu support is
enabled. If you already tried `atlasctl install core/git` and saw an
unsupported-platform message, Atlas stopped before running the Git module. Leave
your Git settings and credentials in place. On a fresh account,
`atlasctl verify core/git` can succeed even before installation.

The module has candidate mappings for mutable x86_64 Fedora 44, Debian 13,
Ubuntu 24.04 and Ubuntu 26.04. **No exact module/platform tuple is qualified or
enabled yet.** The production module retains the runner's legacy Fedora metadata
behavior. Candidate mappings and mocked tests do not enable Debian/Ubuntu support;
real module qualification and independent review are required first.

Where the module is enabled, install it and then check its health:

```sh
atlasctl install core/git && atlasctl verify core/git
```

A working `/usr/bin/git` with the expected native owner is reused. Fedora's
runtime package is `git-core` (`git-core.x86_64` owner); Debian/Ubuntu use native
`git` (`git` or `git:amd64`). A missing `git` metapackage does not invalidate
working Fedora Git. Only established native absence permits the native package
adapter to install `git`, using normal administrator privileges. Query errors,
broken installations and an installed Git hidden from PATH stop with guidance.
Atlas does not add repositories, bypass signatures or remove packages after a
failed transaction.

A working external executable in PATH is also reusable. Atlas records its exact
resolved path as external; its installation and updates remain user-managed.
An unexpected native owner, shell function/alias, broken executable or change
from the recorded source is a conflict. Restore the recorded source before
retrying; package existence never grants Atlas ownership.

## Defaults and identity

The managed fragment is `${ATLAS_CONFIG_HOME:-$HOME/.config/atlas}/git/gitconfig`
(with the normal XDG configuration fallback). Atlas places its include first in
the selected global file: an explicit `GIT_CONFIG_GLOBAL`, otherwise an existing
`~/.gitconfig`, or an existing `$XDG_CONFIG_HOME/git/config` when `~/.gitconfig`
is absent. If neither exists, it creates `~/.gitconfig`. This matches Git's normal
single-file write selection. If both implicit global files exist, Atlas refuses
before mutation: review the settings and explicitly select `GIT_CONFIG_GLOBAL`.
It does not silently override one file's identity or preferences with the other.

For example:

```ini
[include]
    path = "/home/you/.config/atlas/git/gitconfig"

# Your settings remain below this block and take precedence.
```

The [fragment](config/gitconfig) provides `init.defaultBranch`, `pull.rebase`,
`push.default`, `push.autoSetupRemote`, `fetch.prune`, `rebase.autostash` and
`color.ui`. Your overrides win. Verification checks that the managed fragment
still supplies `init.defaultBranch=main` and is resolved through the include;
it does not require Atlas's defaults to override your preferences.

Optional identity comes from `ATLAS_GIT_USER_NAME` and `ATLAS_GIT_USER_EMAIL`,
first in the environment, then in Atlas's `atlas.env` file:

```sh
ATLAS_GIT_USER_NAME="Ada Lovelace"
ATLAS_GIT_USER_EMAIL=ada@example.com
```

Missing inputs produce a warning and do not fail installation. Existing values,
including explicitly empty values and values from included files, remain yours.
Requested identity writes occur in a staged global configuration while the real
file remains locked. A query or write error fails before live publication; it
is never treated as an unset key. Atlas never edits an included identity file.
Update and removal do not write identity.

## Ownership and recovery

The existing state path is
`${ATLAS_STATE_DIR:-$HOME/.local/state/atlas}/installed/core-git`, with normal XDG
state fallback. New records are private mode 600 and bind the platform, source,
executable and configuration paths. They contain no identity or credentials.

| State | Meaning and recovery |
| --- | --- |
| No marker or Atlas configuration | Verification succeeds as unmanaged; installation may create fresh configuration. |
| Empty legacy Fedora marker | Existing configuration ownership is retained. Install/update can repair missing, empty or malformed owned defaults and misplaced includes. Read-only commands do not migrate it. |
| Fragment/include without a marker | Healthy legacy configuration can still verify, but these remnants do not authorize overwrite or deletion. Preserve and inspect them; Atlas will not silently adopt them. |
| `installing` | Repeat `atlasctl install core/git` to finish. |
| `updating` | Repeat `atlasctl update core/git` to finish. |
| `removing` | Repeat the same remove-hook invocation to finish. Install/update will not reverse removal. |
| `ready` | Source and configuration health are checked. Update can regenerate owned defaults, including user-edited defaults. |

Pending installation/update records recognize only their recorded before or after
fragment bytes. A retry can safely use a changed template after checking that old
transition; unrelated replacement bytes stop recovery. Removal retains its record
until the include and owned fragment are removed, and accepts already-completed
steps. A compatible pending installation/update can also be cancelled by the
remove hook. Records for another platform, malformed records, changed bound paths
and unsafe files are left untouched. Do not delete a record simply to bypass a
conflict: doing so also removes the evidence needed for safe repair or removal.

A package failure can leave native packages partially installed. Atlas leaves
them in place, reports failure and rechecks native state on retry. Configuration
publication begins only after Git and the staged configuration validate.

## Lifecycle and file safety

| Hook | Behavior |
| --- | --- |
| `check` | Requires a healthy recorded source and resolving include-first configuration; pending state is unsatisfied. |
| `install` | Reuses or installs Git, stages defaults and optional identity, then records a completed configuration. Healthy ready installations are unchanged. |
| `verify` | Succeeds for healthy managed or never-installed state; fails on broken or conflicting managed state. |
| `update` | Regenerates owned defaults and repairs their include; never upgrades packages or writes identity. |
| `remove` | Removes only the owned include, fragment and marker; preserves Git and your identity. |
| `backup` / `restore` | Explicit successful no-ops: defaults are regenerable, and user configuration is not Atlas-owned. |

`remove` is a hook only. There is no `atlasctl remove` command; a future platform
verb requires its own accepted architecture decision.

Mutations take the module-state lock and then the resolved global configuration's
`.lock`, even for absent or empty files. They never steal another writer's lock.
Existing user directories are not chmodded. Global file modes and supported
symlinks are preserved by staging in the target directory and atomically renaming
onto the target. An unsupported path, unsafe parent, foreign-owned file, lock,
invalid user configuration or unowned fragment stops before live configuration
writes. Absolute paths with ordinary spaces work; controls, quotes and backslashes
are currently refused with guidance. Fragment and marker paths must not traverse
symlinks; a global config symlink may point to a safe regular user-owned target.
When that target is in another directory, relative include paths are refused: staging there could change their meaning. Use absolute
include paths, or review the layout and explicitly select the
intended direct configuration file. An existing owned include with unsupported
spelling (such as a trailing comment or uppercase `PATH`) is also refused before
publication; normalize that directive to the documented block before retrying.
Foreign includes and their comments remain untouched.

Each file publication is atomic; the operation spans several files, so interruption
can leave a pending record. Retry the recorded operation after resolving the
reported failure. A leftover lock must be inspected before removal; Atlas never
assumes it is stale.

## Validation

[Implementation evidence](../../../docs/reports/2026-10-30-git-portability-implementation.md)
records the exact isolated test scope and remaining review gates. The Git tests use
private HOME/XDG/configuration/state paths, real Git on disposable user files and
mocked native package boundaries. Faults use ordinary command failures. They run
through the reviewed Bubblewrap enclosure, without host credentials, desktop
sessions, package transactions or network access. Follow the repository's
[validation safety rules](../../../AGENTS.md#validation-safety). Unit results do
not establish distro support or complete newcomer-workstation qualification.
