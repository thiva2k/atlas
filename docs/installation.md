# Installation

Atlas supports two execution modes:

- `atlasctl` — the managed global launcher installed at `~/.local/bin/atlasctl`;
- `./atlasctl` — repository-local execution from inside the checkout.

The global launcher is named `atlasctl` because Fedora already has unrelated
software that may provide `/usr/bin/atlas`. Atlas does not compete for that
command name.

## Platform qualification

Atlas is being extended to help people moving from Windows establish a Linux
workstation. Linux must already be installed; bootstrap does not repartition
storage, install an operating system or migrate Windows files.

The bootstrap script pinned in the download examples was qualified for these
platforms. The installer on the public `main` branch uses DNF when Git is
missing.

| Distribution | Release | Architecture | Installation |
| --- | --- | --- | --- |
| Fedora | 44 | x86_64 | mutable |
| Debian | 13 | x86_64 | mutable |
| Ubuntu | 24.04 | x86_64 | mutable |
| Ubuntu | 26.04 | x86_64 | mutable |

`x86_64` means 64-bit Intel/AMD systems. A `mutable` installation allows normal
system package changes; immutable or image-managed editions remain unsupported.

The [bootstrap qualification report](reports/2026-10-30-bootstrap-real-qualification.md)
records actual native package operations, root and non-root execution, local
fixture clones, public default HTTPS clones, repeat runs and failure recovery
in clean official container userspaces. This qualifies downloading Atlas only;
it does not qualify a booted desktop or a complete workstation setup.

Other platforms stop with status 5 before changes; `bash bootstrap.sh --help`
is available on any platform. No exact module/platform entries are qualified
yet. The existing Fedora modules retain legacy behavior, subject to platform
preflight; that is not exact-release qualification.
Arch, openSUSE, immutable installations and other architectures remain future
qualification work. A package manager being present does not establish support.

## Requirements

- An explicitly qualified Linux release and architecture from the table above.
- Bash, GNU core utilities and `findmnt` from the distribution's base utilities.
- The native package manager and database in their standard system locations.
- Git, or permission to install it from the distribution's configured repositories.
- curl for the one-line download command below.
- Network access to those repositories when Git is missing, and to `github.com`
  for the default download and self-update path.

Atlas has no Python, Ansible, YAML parser, `jq`, `make`, or framework runtime
dependency. An administrator must install missing base utilities before bootstrap.
Bootstrap refuses hosts with `rpm-ostree` available until those installations
can be qualified; it does not query that service or claim the host is immutable.

## First download

On Ubuntu 24.04, if you only need Git, start with the
[Git guide](../modules/core/git/README.md). To download Atlas as well, use
the qualified installer below. The URL selects the installer revision. The
installer itself clones the default branch (`main`). On Ubuntu, you can open
the command guide in that checkout. Atlas Git module setup is still unavailable.

Review the platform table before running bootstrap. The script first checks
support, even when Git is already available. If Git is missing, it announces a
native package installation. On Debian/Ubuntu it refreshes the configured APT
package indexes first using `apt-get --error-on=any update`, so even partial
refresh failures stop the download path. It preserves the distribution's repository trust and
package defaults. A non-root user may see sudo's password prompt; Atlas does
not read or store the password. Only package commands use sudo, so the checkout
and launcher belong to the user who runs bootstrap. Run it as your normal user
for a personal workstation.

```bash
curl -fsSL https://raw.githubusercontent.com/thiva2k/atlas/a987ff66f027f156dc4477ef78aba8bc3c5fe563/bootstrap.sh | bash
```

A successful bootstrap means Atlas was downloaded;
**no workstation modules have been installed**. From the printed checkout path:

```bash
cd "$HOME/atlas"
./atlasctl --help
```

Choose modules only after reviewing their exact platform qualification. Do not
run an all-modules installation on a partially qualified platform. The runner on this feature branch
rejects a selection with any unsupported dependency before running module hooks.
Desktop/session support requires its own evidence beyond headless bootstrap.

The default download target is:

```text
Repository: https://github.com/thiva2k/atlas.git
Path:       ~/atlas
Launcher:   ~/.local/bin/atlasctl
Branch:     main
```

A launcher is created only for a fresh canonical checkout on `main`, with no
conflicting marker or launcher and a private marker directory. Bootstrap reports
whether the launcher is available. If it exists, add `~/.local/bin` to PATH in
your shell before using `atlasctl`; repository-local execution remains available.

## Custom checkout path

Export `ATLAS_HOME` before the pipeline so the Bash process receives it:

```bash
export ATLAS_HOME="$HOME/src/atlas"
curl -fsSL https://raw.githubusercontent.com/thiva2k/atlas/a987ff66f027f156dc4477ef78aba8bc3c5fe563/bootstrap.sh | bash
```

Alternatively, put the assignment on the Bash side:

```bash
curl -fsSL https://raw.githubusercontent.com/thiva2k/atlas/a987ff66f027f156dc4477ef78aba8bc3c5fe563/bootstrap.sh | ATLAS_HOME="$HOME/src/atlas" bash
```

Use an absolute path. Existing checkouts, files and self-management markers are
left unchanged; bootstrap never adopts an existing checkout. Custom repositories
and branches other than `main` remain unmanaged. Repository URLs with embedded
HTTP(S) user information, password-bearing URI authorities and control
characters are refused. Username-only SSH URLs and configured Git credential
helpers remain available.

## Existing checkout and recovery

For a checkout you already trust:

```bash
cd /path/to/atlas
./atlasctl --help
```

`atlasctl self-update` refuses an unmanaged checkout. Atlas does not guess that
an arbitrary repository is safe for engine self-management.

If a package command fails, read its native diagnostic and resolve the cause
before rerunning bootstrap. A failed transaction can still install packages;
bootstrap does not roll them back or force database repair. A failed APT refresh
stops before the Git installation. A successful package command must also leave
Git runnable before bootstrap downloads anything.

If download fails, inspect the destination and choose a new unused path or
resolve the partial checkout yourself. Bootstrap does not delete it. A marker
or launcher conflict leaves the checkout unmanaged and preserves the conflicting
file. An existing marker directory with a mode other than 700 is left unchanged;
inspect its ownership and contents before changing its permissions yourself.

## Updating Atlas

Use:

```bash
atlasctl self-update
```

Optional validation levels:

```bash
atlasctl self-update --verify     # includes the full Atlas test suite
atlasctl self-update --full-test  # alias for full test validation
```

Before mutating the checkout, self-update validates:

- the managed marker exists and is parseable;
- the running executable matches the recorded managed launcher;
- the remote identity is `github.com/thiva2k/atlas`;
- the branch is `main`;
- the working tree and index are clean;
- the update is fast-forward-only.

If any precondition fails, Atlas refuses the update. It does not recover,
rewrite history, switch branches, or adopt another checkout.

## Uninstalling Atlas

Atlas v1 does not provide an engine uninstall command. If you want to remove the
checkout and launcher manually, inspect what exists first:

```bash
ls -l "$HOME/.local/bin/atlasctl"
ls -ld "$HOME/atlas"
```

Then remove only those Atlas-owned paths if they match your installation:

```bash
rm "$HOME/.local/bin/atlasctl"
rm -rf "$HOME/atlas"
```

Do not remove `~/.local/state/atlas` or `~/.config/atlas` blindly if you have
backups, logs, module state, or user-managed configuration you still need.

## Troubleshooting

### `atlas` runs the wrong program

Use `atlasctl`, not `atlas`.

```bash
command -v atlas
command -v atlasctl
```

On Fedora, `/usr/bin/atlas` may be a different package. Atlas intentionally uses
`atlasctl` globally to avoid that conflict.

### `atlasctl self-update` refuses managed state

Run:

```bash
atlasctl self-verify
git -C "$HOME/atlas" status --short --branch
git -C "$HOME/atlas" remote -v
```

Refusal usually means the checkout is dirty, not on `main`, has the wrong
remote, was not created by bootstrap, or the launcher points somewhere else.
