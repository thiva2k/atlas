#!/usr/bin/env bash
# Isolated dispatch fixture. Production code has no environment bypass.
set -uo pipefail
source "$ATLAS_ROOT/bootstrap.sh" --help >/dev/null
ATLAS_HOME="$HOME/checkout with spaces"
ATLAS_STATE_DIR="$HOME/state/atlas"
ATLAS_REPO=https://github.com/thiva2k/atlas.git
fixture_git=1
fixture_root=1
fixture_platform=$'fedora\t44\tx86_64\tmutable'
fixture_branch=main
fixture_backend=ok
fixture_update=ok
fixture_sudo=ok
fixture_clone=ok
fixture_git_broken=0
fixture_no_backend=0
fixture_missing_sudo=0
fixture_events="$HOME/events"
: > "$fixture_events"
_bootstrap_is_root() { [ "$fixture_root" = 1 ]; }
bootstrap_platform_qualified() {
  case "$1" in fedora:44:x86_64:mutable|debian:13:x86_64:mutable|ubuntu:24.04:x86_64:mutable|ubuntu:26.04:x86_64:mutable) return 0 ;; *) return 1 ;; esac
}
os::platform_detect() { printf '%s\n' "$fixture_platform"; }
command() {
  if [ "${1:-}" = -v ]; then
    case "${2:-}" in
      git) [ "$fixture_git" = 1 ]; return ;;
      sudo) [ "$fixture_missing_sudo" = 0 ]; return ;;
      dnf|apt-get) [ "$fixture_no_backend" = 0 ]; return ;;
    esac
  fi
  builtin command "$@"
}
git() {
  case "${1:-}" in
    --version) [ "$fixture_git_broken" = 0 ] || return 1; printf 'git version fixture\n' ;;
    clone)
      printf 'clone\n' >> "$fixture_events"
      [ "$fixture_clone" = ok ] || return 1
      [ "${2:-}" = -- ] && shift
      [ "$#" = 3 ] && [ "$3" = "$ATLAS_HOME" ] || return 1
      mkdir -p "$3/.git" || return 1
      printf '#!/usr/bin/env bash\nprintf executed > "%s/executed"\n' "$HOME" > "$3/atlasctl" || return 1
      chmod +x "$3/atlasctl" || return 1 ;;
    -C) [ "$#" = 5 ] && [ "$3:$4:$5" = 'symbolic-ref:--short:HEAD' ] || return 1; printf '%s\n' "$fixture_branch" ;;
    *) return 1 ;;
  esac
}
_fixture_package() {
  printf '%s\n' "$*" >> "$fixture_events"
  if [ "${2:-}" = update ] || { [ "${2:-}" = --error-on=any ] && [ "${3:-}" = update ]; }; then
    # Model APT's partial failure: plain update can return zero; strict cannot.
    if [ "$fixture_update" = partial ]; then [ "${2:-}" != --error-on=any ] && [ "${3:-}" != --error-on=any ]; return; fi
    [ "$fixture_update" = ok ]; return
  fi
  case "$fixture_backend" in
    fail) return 1 ;;
    partial) fixture_git=1; return 1 ;;
    success_missing) return 0 ;;
    broken) fixture_git=1; fixture_git_broken=1; return 0 ;;
    *) fixture_git=1 ;;
  esac
}
dnf() { _fixture_package dnf "$@"; }
apt-get() { _fixture_package apt-get "$@"; }
sudo() { printf 'sudo %s\n' "$*" >> "$fixture_events"; [ "$fixture_sudo" = ok ] || return 1; "$@"; }
case "$1" in
  unknown) fixture_platform=$'unknown\t1\tx86_64\tmutable' ;;
  unknown_missing) fixture_platform=$'unknown\t1\tx86_64\tmutable'; fixture_git=0 ;;
  release) fixture_platform=$'fedora\t999\tx86_64\tmutable' ;;
  arch) fixture_platform=$'fedora\t44\taarch64\tmutable' ;;
  immutable) fixture_platform=$'fedora\t44\tx86_64\timmutable' ;;
  malformed) fixture_platform=$'fedora\t44\tx86_64\tmutable\nextra' ;;
  detector_fail) os::platform_detect() { return 1; } ;;
  debian) fixture_platform=$'debian\t13\tx86_64\tmutable' ;;
  ubuntu24) fixture_platform=$'ubuntu\t24.04\tx86_64\tmutable' ;;
  ubuntu26) fixture_platform=$'ubuntu\t26.04\tx86_64\tmutable' ;;
  root_install) fixture_git=0 ;;
  apt_install) fixture_git=0; fixture_platform=$'debian\t13\tx86_64\tmutable' ;;
  user_install) fixture_git=0; fixture_root=0 ;;
  apt_user) fixture_git=0; fixture_root=0; fixture_platform=$'debian\t13\tx86_64\tmutable' ;;
  update_partial|update_partial_user)
    fixture_git=0; fixture_update=partial; fixture_platform=$'debian\t13\tx86_64\tmutable'
    [ "$1" != update_partial_user ] || fixture_root=0 ;;
  update_fail) fixture_git=0; fixture_update=fail; fixture_platform=$'debian\t13\tx86_64\tmutable' ;;
  no_sudo) fixture_git=0; fixture_root=0; fixture_missing_sudo=1 ;;
  denied_sudo) fixture_git=0; fixture_root=0; fixture_sudo=fail ;;
  no_backend) fixture_git=0; fixture_no_backend=1 ;;
  backend_fail|backend_partial|backend_success_missing|backend_broken) fixture_git=0; fixture_backend=${1#backend_} ;;
  partial_retry)
    fixture_git=0; fixture_backend=partial
    first_rc=0; main || first_rc=$?
    [ "$first_rc" = 1 ] && ! grep -qx clone "$fixture_events" || exit 98 ;;
  repeat)
    main || exit 97
    first_marker=$(sha256sum "$ATLAS_STATE_DIR/installed/atlas-self")
    main || exit 96
    [ "$first_marker" = "$(sha256sum "$ATLAS_STATE_DIR/installed/atlas-self")" ] || exit 95
    exit 0 ;;
  broken_git) fixture_git_broken=1 ;;
  clone_fail) fixture_clone=fail ;;
  existing) mkdir -p "$ATLAS_HOME/.git"; printf keep > "$ATLAS_HOME/user-file" ;;
  existing_file) printf keep > "$ATLAS_HOME" ;;
  custom) ATLAS_REPO=https://example.com/atlas.git ;;
  branch) fixture_branch=feature ;;
  launcher) mkdir -p "$HOME/.local/bin"; printf keep > "$HOME/.local/bin/atlasctl" ;;
  dangling_launcher) mkdir -p "$HOME/.local/bin"; ln -s nowhere "$HOME/.local/bin/atlasctl" ;;
  launcher_race)
    ln() {
      case "${1:-}" in -s|-sT) mkdir -p "$HOME/.local/bin/atlasctl" ;; esac
      builtin command ln "$@"
    } ;;
  marker|dangling_marker|parent_mode|safe_parent|marker_race)
    mkdir -p "$ATLAS_STATE_DIR/installed"; chmod 700 "$ATLAS_STATE_DIR/installed"
    case "$1" in
      marker) printf keep > "$ATLAS_STATE_DIR/installed/atlas-self" ;;
      dangling_marker) ln -s nowhere "$ATLAS_STATE_DIR/installed/atlas-self" ;;
      parent_mode) chmod 755 "$ATLAS_STATE_DIR/installed" ;;
      marker_race) ln() { if [ "${1:-}" = -T ]; then printf concurrent > "$ATLAS_STATE_DIR/installed/atlas-self"; fi; builtin command ln "$@"; } ;;
    esac ;;
  ssh_password) ATLAS_REPO=ssh://user:synthetic-token@example.invalid/atlas.git; fixture_git=0 ;;
  upper_http_credentials) ATLAS_REPO=HTTPS://user:synthetic-token@example.invalid/atlas.git; fixture_git=0 ;;
  url_control) ATLAS_REPO=$'https://example.invalid/atlas.git\nextra'; fixture_git=0 ;;
  ssh_user) ATLAS_REPO=ssh://git@example.invalid/atlas.git ;;
  ssh_port) ATLAS_REPO=ssh://git@example.invalid:22/atlas.git ;;
  ssh_ipv6) ATLAS_REPO='ssh://git@[::1]:22/atlas.git' ;;
  http_path_at) ATLAS_REPO=https://example.invalid/path@tag/atlas.git ;;
  scp_user) ATLAS_REPO=git@example.invalid:atlas.git ;;
  token_url) ATLAS_REPO=https://user:synthetic-token@example.invalid/atlas.git; fixture_clone=fail ;;
  help) main --help; exit $? ;;
  invalid) main --unknown; exit $? ;;
  extra) main --help extra; exit $? ;;
  present) ;;
  *) exit 99 ;;
esac
main
