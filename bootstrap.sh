#!/usr/bin/env bash
# Standalone first touch: prepare Git and download Atlas; never run its modules.
set +x # Repository URLs may contain credentials; never inherit shell tracing.
set -uo pipefail

ATLAS_REPO="${ATLAS_REPO:-https://github.com/thiva2k/atlas.git}"
ATLAS_HOME="${ATLAS_HOME:-$HOME/atlas}"
ATLAS_REMOTE_IDENTITY="github.com/thiva2k/atlas"

# The checkout is not available yet. Bootstrap logging writes only to stderr;
# it never sources or executes downloaded code or creates preflight log files.
log::info() { printf '%s\n' "$*" >&2; }
log::warn() { printf 'Warning: %s\n' "$*" >&2; }
log::error() { printf 'Error: %s\n' "$*" >&2; }

usage() {
  cat <<'EOF'
Atlas bootstrap

Checks this platform, installs Git if needed, then downloads Atlas.
No workstation modules are installed. Next, from the checkout:
  ./atlasctl --help
See docs/installation.md for the platform and module support matrix.

Usage: bootstrap.sh [--help]
EOF
}

# Canonical source: internal/os.sh. A contributor test enforces byte parity.
# BEGIN ATLAS PLATFORM DETECTOR COPY
# RFC-0039 candidate detection. This identifies a host; it does not qualify a
# module or authorize a package transaction. Private arguments support fixtures.
_os_platform_command_available() { command -v "$1" >/dev/null 2>&1; }
_os_platform_rpm_native() {
  local db
  db=$(rpm --eval '%{_dbpath}' 2>/dev/null) || return 1
  [ "$db" = /usr/lib/sysimage/rpm ]
}
_os_platform_mount_mutable() {
  local path options
  _os_platform_command_available findmnt || return 1
  for path in / /usr /var; do
    options=$(findmnt -n -T "$path" -o OPTIONS 2>/dev/null) || return 1
    [[ -n $options && $options != *[[:space:][:cntrl:]]* ]] || return 1
    case "$options" in ,*|*,|*,,*) return 1 ;; esac
    case ",$options," in *,rw,*) ;; *) return 1 ;; esac
    case ",$options," in *,ro,*) return 1 ;; esac
  done
}
_os_platform_detect_at() {
  local root="$1" arch="$2" release="$1/etc/os-release" line value key id='' version='' size nul_free_size
  local -A seen=()
  local LC_ALL=C
  [[ $arch =~ ^[a-z0-9][a-z0-9._-]*$ ]] || return 1
  [ -f "$release" ] && [ -r "$release" ] || return 1
  size=$(stat -L -c %s -- "$release") || return 1
  ((size <= 65536)) || return 1
  # Bash read discards NUL bytes; refuse them before parsing.
  nul_free_size=$(set -o pipefail; tr -d '\000' < "$release" | wc -c) || return 1
  [[ $nul_free_size =~ ^[0-9]+$ ]] && [ "$nul_free_size" -eq "$size" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    ((${#line} <= 4096)) || return 1
    case "$line" in ''|\#*) continue ;; esac
    [[ $line = *=* ]] || return 1
    key=${line%%=*}; value=${line#*=}
    [[ $key =~ ^[A-Z][A-Z0-9_]*$ ]] || return 1
    [ -z "${seen[$key]+x}" ] || return 1
    seen[$key]=1
    case "$value" in
      \"*\")
        value=${value#\"}; value=${value%\"}
        case "$value" in *\"*|*\\*|*\$*|*\`*|*[[:cntrl:]]*) return 1 ;; esac ;;
      \'*\')
        value=${value#\'}; value=${value%\'}
        case "$value" in *\'*|*[[:cntrl:]]*) return 1 ;; esac ;;
      *) [[ $value =~ ^[A-Za-z0-9._-]*$ ]] || return 1 ;;
    esac
    case "$key" in
      ID|VERSION_ID)
        [[ $value =~ ^[a-z0-9][a-z0-9._-]*$ ]] || return 1
        if [ "$key" = ID ]; then id=$value; else version=$value; fi ;;
    esac
  done < "$release"
  [ -n "$id" ] && [ -n "$version" ] || return 1
  case "$id" in
    fedora)
      _os_platform_command_available rpm && _os_platform_command_available dnf || return 1
      [ -f "$root/usr/lib/sysimage/rpm/rpmdb.sqlite" ] && [ -r "$root/usr/lib/sysimage/rpm/rpmdb.sqlite" ] || return 1
      _os_platform_rpm_native || return 1 ;;
    debian|ubuntu)
      [ -z "${DPKG_ROOT:-}" ] && [ -z "${DPKG_ADMINDIR:-}" ] && [ -z "${APT_CONFIG:-}" ] || return 1
      _os_platform_command_available dpkg && _os_platform_command_available apt-get || return 1
      [ -f "$root/var/lib/dpkg/status" ] && [ -r "$root/var/lib/dpkg/status" ] || return 1 ;;
    *) return 1 ;;
  esac
  [ ! -e "$root/run/ostree-booted" ] && [ ! -L "$root/run/ostree-booted" ] || return 1
  [ ! -e "$root/run/transactional-update" ] && [ ! -L "$root/run/transactional-update" ] || return 1
  [ ! -e "$root/etc/initrd-release" ] && [ ! -L "$root/etc/initrd-release" ] || return 1
  # Until rpm-ostree hosts can be qualified, availability alone is unsupported.
  # No status result can authorize this host, so do not run a potentially hung
  # service query. This refusal is not a claim that the host is immutable.
  _os_platform_command_available rpm-ostree && return 1
  _os_platform_mount_mutable || return 1
  printf '%s\t%s\t%s\tmutable\n' "$id" "$version" "$arch"
}
os::platform_detect() {
  [ "$#" -eq 0 ] || return 1
  local arch
  arch=$(uname -m 2>/dev/null) || return 1
  _os_platform_detect_at '' "$arch"
}
# END ATLAS PLATFORM DETECTOR COPY

bootstrap_platform_qualified() {
  # Entries are enabled only after reviewed real-bootstrap qualification.
  # BEGIN ATLAS BOOTSTRAP QUALIFIED PLATFORMS
  case "$1" in
    fedora:44:x86_64:mutable|debian:13:x86_64:mutable|ubuntu:24.04:x86_64:mutable|ubuntu:26.04:x86_64:mutable) return 0 ;;
    *) return 1 ;;
  esac
  # END ATLAS BOOTSTRAP QUALIFIED PLATFORMS
}

_bootstrap_is_root() { [ "$EUID" -eq 0 ]; }

_bootstrap_package_command() {
  if _bootstrap_is_root; then
    "$@"
  else
    command -v sudo >/dev/null 2>&1 || {
      log::error "Git is missing and sudo is unavailable. Ask your administrator to install Git, then rerun bootstrap."
      return 1
    }
    sudo "$@"
  fi
}

_bootstrap_repository_safe() {
  local scheme authority LC_ALL=C
  [[ $ATLAS_REPO != *[[:cntrl:]]* ]] || {
    log::error "Repository URLs containing control characters are refused. Correct ATLAS_REPO and rerun bootstrap."
    return 1
  }
  case "$ATLAS_REPO" in
    *://*)
      scheme=${ATLAS_REPO%%://*}
      authority=${ATLAS_REPO#*://}
      authority=${authority%%/*}; authority=${authority%%\?*}; authority=${authority%%\#*}
      case "${scheme,,}:$authority" in
        http:*@*|https:*@*)
          log::error "HTTP repository URLs with embedded user information are refused. Configure a Git credential helper and use a URL without credentials, then rerun bootstrap."
          return 1 ;;
      esac
      case "$authority" in
        *:*@*)
          log::error "Repository URLs with embedded passwords are refused. Use a username-only SSH URL or a configured Git credential helper, then rerun bootstrap."
          return 1 ;;
      esac ;;
  esac
  return 0
}

_bootstrap_ensure_git() {
  local platform="$1" backend
  if command -v git >/dev/null 2>&1; then
    git --version >/dev/null 2>&1 || {
      log::error "Git is present but cannot run. Repair your Git installation, then rerun bootstrap."
      return 1
    }
    return 0
  fi
  case "$platform" in fedora:*) backend=dnf ;; debian:*|ubuntu:*) backend=apt-get ;; *) return 1 ;; esac
  command -v "$backend" >/dev/null 2>&1 || {
    log::error "Git is missing and the native package manager is unavailable. Repair the native package manager, then rerun bootstrap."
    return 1
  }
  log::info "Git is missing. Bootstrap will install it using $backend; sudo may request your password."
  if [ "$backend" = apt-get ]; then
    log::info "Refreshing the configured APT package indexes before installing Git."
    _bootstrap_package_command apt-get --error-on=any update || {
      log::error "APT package-index refresh failed. Check the native error and your network/repository configuration, then rerun bootstrap. Git was not installed by this run."
      return 1
    }
  fi
  _bootstrap_package_command "$backend" install -y git || {
    log::error "Git installation failed. Package state may have changed. Resolve the native package-manager error, then rerun bootstrap; Atlas will not remove packages or repair the database automatically."
    return 1
  }
  command -v git >/dev/null 2>&1 && git --version >/dev/null 2>&1 || {
    log::error "The package command finished, but Git cannot run. Repair Git or your PATH, then rerun bootstrap."
    return 1
  }
}

remote_identity_from_url() {
  local url="$1" rest host path
  url="${url%.git}"
  case "$url" in
    git@*:*)
      host="${url#git@}"
      host="${host%%:*}"
      path="${url#*:}"
      printf '%s/%s\n' "$host" "$path"
      ;;
    ssh://*|https://*|http://*)
      rest="${url#*://}"
      rest="${rest#*@}"
      host="${rest%%/*}"
      path="${rest#*/}"
      printf '%s/%s\n' "$host" "$path"
      ;;
    *)
      printf '%s\n' "$url"
      ;;
  esac
}

canonical_path() {
  local p="$1" dir base resolved
  if [ -d "$p" ]; then
    ( cd -P "$p" >/dev/null 2>&1 && pwd ) || return 1
    return 0
  fi
  dir="$(dirname "$p")"
  base="$(basename "$p")"
  dir="$(cd -P "$dir" >/dev/null 2>&1 && pwd)" || return 1
  if command -v readlink >/dev/null 2>&1; then
    resolved="$(readlink -f "$dir/$base" 2>/dev/null)" && [ -n "$resolved" ] && {
      printf '%s\n' "$resolved"
      return 0
    }
  fi
  [ -e "$dir/$base" ] || return 1
  printf '%s/%s\n' "$dir" "$base"
}

install_self_launcher() {
  local target launcher_dir launcher target_c launcher_c
  target="$ATLAS_HOME/atlasctl"
  launcher_dir="$HOME/.local/bin"
  launcher="$launcher_dir/atlasctl"

  [ -x "$target" ] || {
    log::warn "Atlas executable is not runnable at $target — not recording self-management marker." >&2
    return 1
  }

  mkdir -p "$launcher_dir" || {
    log::warn "cannot create Atlas launcher directory: $launcher_dir" >&2
    return 1
  }

  if [ -e "$launcher" ] || [ -L "$launcher" ]; then
    target_c="$(canonical_path "$target")" || return 1
    launcher_c="$(canonical_path "$launcher")" || {
      log::warn "atlasctl launcher already exists at $launcher — not recording self-management marker." >&2
      return 1
    }
    [ "$launcher_c" = "$target_c" ] || {
      log::warn "atlasctl launcher already exists at $launcher — not recording self-management marker." >&2
      return 1
    }
    printf '%s\n' "$launcher"
    return 0
  fi

  ln -sT -- "$target" "$launcher" || {
    log::warn "cannot create Atlas launcher at $launcher" >&2
    return 1
  }
  printf '%s\n' "$launcher"
}

record_self_management_marker() {
  local identity state_dir marker dir tmp branch launcher mode
  identity="$(remote_identity_from_url "$ATLAS_REPO")"
  [ "$identity" = "$ATLAS_REMOTE_IDENTITY" ] || {
    log::info "Custom Atlas repository: checkout remains unmanaged."
    return 0
  }
  branch="$(git -C "$ATLAS_HOME" symbolic-ref --short HEAD 2>/dev/null)" || {
    log::warn "Cannot determine the Atlas branch; checkout remains unmanaged."
    return 0
  }
  [ "$branch" = main ] || {
    log::info "Atlas branch is not main; checkout remains unmanaged."
    return 0
  }
  state_dir="${ATLAS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/atlas}"
  marker="$state_dir/installed/atlas-self"
  dir="${marker%/*}"
  if [ -e "$marker" ] || [ -L "$marker" ]; then
    log::warn "An Atlas self-management marker already exists. It is unchanged; this checkout remains unmanaged."
    return 0
  fi
  if [ -e "$dir" ] || [ -L "$dir" ]; then
    mode=$(stat -c '%a:%u' -- "$dir") || return 0
    if [ ! -d "$dir" ] || [ -L "$dir" ] || [ "$mode" != "700:$EUID" ]; then
      log::warn "The existing marker directory must be owned by you with mode 700. Its permissions are unchanged; checkout remains unmanaged."
      return 0
    fi
  else
    (umask 077; mkdir -p -- "$dir") || {
      log::warn "Cannot create the self-management marker directory; checkout remains unmanaged."
      return 0
    }
    [ "$(stat -c '%a:%u' -- "$dir")" = "700:$EUID" ] && [ ! -L "$dir" ] || {
      log::warn "The marker directory is not private; checkout remains unmanaged."
      return 0
    }
  fi
  launcher="$(install_self_launcher)" || return 0
  tmp="$(mktemp "$dir/.atlas-self.XXXXXX")" || {
    log::warn "Cannot create a self-management marker; checkout remains unmanaged."
    return 0
  }
  if ! {
    printf 'schema=1\nstate=installed\nsource=git\n'
    printf 'path=%s\n' "$ATLAS_HOME"
    printf 'remote=origin\nremote_identity=%s\n' "$ATLAS_REMOTE_IDENTITY"
    printf 'branch=main\nref=refs/heads/main\n'
    printf 'launcher=%s\nexecutable=%s/atlasctl\n' "$launcher" "$ATLAS_HOME"
  } > "$tmp" || ! chmod 600 "$tmp"; then
    rm -f -- "$tmp" || log::warn "Cannot remove the incomplete marker temporary file."
    log::warn "Cannot write the self-management marker; checkout remains unmanaged."
    return 0
  fi
  # Publish atomically without replacing any existing file or dangling symlink.
  if ! ln -T -- "$tmp" "$marker"; then
    log::warn "Cannot publish the self-management marker without a conflict; checkout remains unmanaged."
  fi
  rm -f -- "$tmp" || log::warn "Cannot remove the marker temporary file."
  return 0
}

main() {
  case "$#:${1:-}" in
    0:) ;;
    1:-h|1:--help) usage; return 0 ;;
    *) log::error "Unknown or extra arguments. Run bootstrap.sh --help for usage."; return 2 ;;
  esac
  local identity platform launcher target_c launcher_c
  identity=$(os::platform_detect) || {
    log::error "This Linux installation cannot be identified as a supported mutable platform. See https://github.com/thiva2k/atlas/blob/main/docs/installation.md before making changes."
    return 5
  }
  if [[ ! $identity =~ ^(fedora|debian|ubuntu)$'\t'[a-z0-9][a-z0-9._-]*$'\t'[a-z0-9][a-z0-9._-]*$'\t'mutable$ ]]; then
    log::error "Platform detection returned an invalid identity. See docs/installation.md; bootstrap has made no changes."
    return 5
  fi
  platform=${identity//$'\t'/:}
  bootstrap_platform_qualified "$platform" || {
    log::error "Bootstrap is not yet qualified for $platform. See https://github.com/thiva2k/atlas/blob/main/docs/installation.md for supported platforms; bootstrap has made no changes."
    return 5
  }
  [[ $ATLAS_HOME = /* && $ATLAS_HOME != *[[:cntrl:]]* ]] || {
    log::error "ATLAS_HOME must be an absolute path without control characters. Correct it and rerun bootstrap."
    return 1
  }
  _bootstrap_repository_safe || return 1
  _bootstrap_ensure_git "$platform" || return 1
  if [ -e "$ATLAS_HOME" ] || [ -L "$ATLAS_HOME" ]; then
    if [ ! -d "$ATLAS_HOME/.git" ] && [ ! -f "$ATLAS_HOME/.git" ]; then
      log::error "The checkout destination already exists and is not a Git checkout. Choose an unused ATLAS_HOME path; existing files are unchanged."
      return 1
    fi
    log::info "Atlas is already present at $ATLAS_HOME; leaving it unchanged and unmanaged by this run."
  else
    log::info "Downloading Atlas into $ATLAS_HOME."
    if ! git clone -- "$ATLAS_REPO" "$ATLAS_HOME"; then
      log::error "Atlas download failed. Check Git's error and network access. Inspect the destination before retrying; bootstrap will not delete a partial checkout."
      return 1
    fi
    record_self_management_marker
  fi
  log::info "Atlas downloaded; no workstation modules have been installed."
  log::info "Checkout: $ATLAS_HOME"
  log::info "From that directory, run: ./atlasctl --help"
  log::info "Choose modules using the platform support matrix in docs/installation.md."
  launcher="$HOME/.local/bin/atlasctl"
  if [ -x "$ATLAS_HOME/atlasctl" ] && [ -e "$launcher" ]; then
    target_c=$(canonical_path "$ATLAS_HOME/atlasctl") && launcher_c=$(canonical_path "$launcher") && [ "$target_c" = "$launcher_c" ] &&
      log::info "Launcher: $launcher (use atlasctl only if this directory is on PATH)."
  fi
  return 0
}

# bash file, bash < file and curl | bash run main; sourcing only defines helpers.
if [ "${BASH_SOURCE[0]:-}" = "$0" ] || [ -z "${BASH_SOURCE[0]:-}" ]; then
  main "$@"
fi
