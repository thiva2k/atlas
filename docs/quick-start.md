# Quick Start

Atlas helps people moving from Windows establish a Linux workstation. Linux
must already be installed. Atlas does not repartition disks, install an
operating system or migrate Windows files.

## 1. Check your platform and download Atlas

Read the [installation guide](installation.md) first. Bootstrap is qualified on
mutable x86_64 Fedora 44, Debian 13, Ubuntu 24.04 and Ubuntu 26.04. This covers
downloading Atlas and preparing Git; module and desktop support are separate.
On Ubuntu 24.04, if you only need Git, follow the [Git guide](../modules/core/git/README.md).
It explains how to check your installation and where to get Git if it is missing.

To download Atlas, use the qualified installer pinned below. It prepares Git and
clones the default branch (`main`). On Ubuntu, stop after opening the command
guide in step 2. Git module installation on Ubuntu is still under review.
Run as your normal user:

```bash
curl -fsSL https://raw.githubusercontent.com/thiva2k/atlas/a987ff66f027f156dc4477ef78aba8bc3c5fe563/bootstrap.sh | bash
```

Bootstrap checks platform support before changing anything. If Git is missing,
it uses the native package manager; Debian/Ubuntu also refresh package indexes.
A non-root user may need sudo authorization for those package commands.

The default checkout is `~/atlas`. A fresh canonical checkout on `main` can be
self-managed when no marker or launcher conflict is reported. Bootstrap reports
a validated launcher at `~/.local/bin/atlasctl` when available. Existing clones,
custom repositories and non-main branches are not adopted. Follow any reported
warning before relying on self-management.

## 2. Open the command guide

From the checkout path printed by bootstrap:

```bash
cd "$HOME/atlas"
./atlasctl --help
```

Repository-local execution works without a global launcher. If bootstrap
reported the launcher and your shell does not find it, add its directory:

```bash
export PATH="$HOME/.local/bin:$PATH"
command -v atlasctl
readlink -f "$(command -v atlasctl)"
```

For the default checkout, the expected paths are:

```text
/home/<user>/.local/bin/atlasctl
/home/<user>/atlas/atlasctl
```

Check whether the checkout is managed:

```bash
./atlasctl self-verify
```

An unmanaged checkout can still run repository-local commands; self-update
requires valid self-management state.

## 3. Choose supported modules

Bootstrap has not installed workstation modules. No exact module/platform
entries are qualified yet. Existing Fedora modules retain legacy behavior,
subject to platform preflight; Debian and Ubuntu module installation remains
unsupported until individual modules are qualified.

Read each module's README and platform evidence before selecting it. Do not run
an all-modules installation on a partially qualified platform. The runner on this feature branch
rejects an unsupported selection or dependency before running module hooks.
Desktop and login-session support require their own validation.

For a supported selection, validate that same selection with `verify`, `doctor`
and `status`, then repeat its installation to check that no unintended work
occurs. Verification alone does not prove installation: never-installed state
is valid and can pass verification.

## 4. Update Atlas itself

For a managed checkout:

```bash
atlasctl self-verify
atlasctl self-update
```

To run the full test suite after updating:

```bash
atlasctl self-update --verify
```

Self-update refuses a dirty checkout, a wrong remote or branch, an update that
is not fast-forwardable, or a launcher that does not match the managed marker.
For package, download or ownership conflicts, follow the
[recovery guidance](installation.md#existing-checkout-and-recovery).
