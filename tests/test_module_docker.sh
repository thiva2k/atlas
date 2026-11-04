#!/usr/bin/env bash
# development/docker - RFC-0005
#
# No test touches the host Docker installation, systemd, DNF, RPM database, or
# /etc. Each case runs in a sandbox and mocks the privileged/package/runtime
# tools the module uses.

PRE='
set -euo pipefail
HOME="$(mktemp -d)"; export HOME
trap "rm -rf \"$HOME\"" EXIT
XDG_CONFIG_HOME="$HOME/config"; XDG_CONFIG_DIRS="$HOME/config-dirs"
XDG_DATA_HOME="$HOME/data"; XDG_DATA_DIRS="$HOME/data-dirs"
XDG_CACHE_HOME="$HOME/cache"; XDG_STATE_HOME="$HOME/state"; XDG_RUNTIME_DIR="$HOME/runtime"
GNUPGHOME="$HOME/gnupg"; TMPDIR="$HOME/tmp"
export XDG_CONFIG_HOME XDG_CONFIG_DIRS XDG_DATA_HOME XDG_DATA_DIRS XDG_CACHE_HOME XDG_STATE_HOME XDG_RUNTIME_DIR GNUPGHOME TMPDIR
unset DBUS_SYSTEM_BUS_ADDRESS DBUS_STARTER_ADDRESS DBUS_STARTER_BUS_TYPE DISPLAY WAYLAND_DISPLAY XAUTHORITY SESSION_MANAGER SSH_AUTH_SOCK
DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/no-session-bus"; export DBUS_SESSION_BUS_ADDRESS
ATLAS_CONFIG_HOME="$XDG_CONFIG_HOME/atlas"; export ATLAS_CONFIG_HOME
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CONFIG_DIRS" "$XDG_DATA_HOME" "$XDG_DATA_DIRS" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_RUNTIME_DIR" "$GNUPGHOME" "$TMPDIR"
chmod 700 "$XDG_RUNTIME_DIR" "$GNUPGHOME" "$TMPDIR"
ATLAS_STATE_DIR="$HOME/state/atlas"; export ATLAS_STATE_DIR
TEST_DOCKER_REPO_FILE="$HOME/etc/yum.repos.d/docker-ce.repo"; export TEST_DOCKER_REPO_FILE
TEST_DOCKER_SOCKET="$HOME/run/docker.sock"; export TEST_DOCKER_SOCKET
TEST_DOCKER_DAEMON_JSON="$HOME/etc/docker/daemon.json"; export TEST_DOCKER_DAEMON_JSON
TEST_DOCKER_DROPIN_DIR="$HOME/etc/systemd/system/docker.service.d"; export TEST_DOCKER_DROPIN_DIR
TEST_DOCKER_DESKTOP_MARKER="$HOME/opt/docker-desktop"; export TEST_DOCKER_DESKTOP_MARKER
ATLAS_DOCKER_REPO_FILE="$TEST_DOCKER_REPO_FILE"; export ATLAS_DOCKER_REPO_FILE
ATLAS_DOCKER_SOCKET="$TEST_DOCKER_SOCKET"; export ATLAS_DOCKER_SOCKET
ATLAS_DOCKER_DAEMON_JSON="$TEST_DOCKER_DAEMON_JSON"; export ATLAS_DOCKER_DAEMON_JSON
ATLAS_DOCKER_DROPIN_DIR="$TEST_DOCKER_DROPIN_DIR"; export ATLAS_DOCKER_DROPIN_DIR
ATLAS_DOCKER_DESKTOP_MARKER="$TEST_DOCKER_DESKTOP_MARKER"; export ATLAS_DOCKER_DESKTOP_MARKER
ATLAS_DOCKER_CLI="docker"; export ATLAS_DOCKER_CLI
DOCKER_ARGV_LOG="$HOME/docker.argv"; export DOCKER_ARGV_LOG
DOCKER_ENV_LOG="$HOME/docker.env"; export DOCKER_ENV_LOG
DNF_LOG="$HOME/dnf.log"; export DNF_LOG
RPMKEYS_LOG="$HOME/rpmkeys.log"; export RPMKEYS_LOG
SYSTEMCTL_LOG="$HOME/systemctl.log"; export SYSTEMCTL_LOG
SUDO_LOG="$HOME/sudo.log"; export SUDO_LOG
: > "$DOCKER_ARGV_LOG"; : > "$DOCKER_ENV_LOG"; : > "$DNF_LOG"; : > "$RPMKEYS_LOG"; : > "$SYSTEMCTL_LOG"; : > "$SUDO_LOG"
mkdir -p "$HOME/bin" "$(dirname "$TEST_DOCKER_REPO_FILE")" "$(dirname "$TEST_DOCKER_SOCKET")"

source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/modules/development/docker/module.sh"

test_docker_marker() { _docker_marker_write "$1" 1 "$(_docker_sha256 "$(_docker_repo_source)")"; }
_docker_repo_file() { printf "%s\n" "$TEST_DOCKER_REPO_FILE"; }
_docker_socket() { printf "%s\n" "$TEST_DOCKER_SOCKET"; }
_docker_cli() { printf "%s\n" "docker"; }
_docker_daemon_json() { printf "%s\n" "$TEST_DOCKER_DAEMON_JSON"; }
_docker_dropin_dir() { printf "%s\n" "$TEST_DOCKER_DROPIN_DIR"; }
_docker_desktop_marker() { printf "%s\n" "$TEST_DOCKER_DESKTOP_MARKER"; }

os::is_fedora() { [ "${FEDORA_OK:-1}" = 1 ]; }
os::dnf_install() { printf "%s\n" "$*" >> "$DNF_LOG"; RPM_INSTALLED="${RPM_INSTALLED:-} $*"; export RPM_INSTALLED; os::pkg_cache_flush; }
rpm() {
  case "${1:-}" in
    -q)
      case "${2:-}" in
        -f)
          [ "${3:-}" = "$(_docker_cli)" ] || return 1
          if [ "${DOCKER_CLI_RPM_OWNER:-docker-ce-cli}" = docker-ce-cli ]; then
            printf "docker-ce-cli-99.0.0-1.fc99.x86_64\n"
            return 0
          fi
          printf "%s-99.0.0-1.fc99.x86_64\n" "${DOCKER_CLI_RPM_OWNER:-unknown}"
          return 0
          ;;
        *) case " ${RPM_INSTALLED:-} " in *" $2 "*) return 0 ;; *) return 1 ;; esac ;;
      esac
      ;;
    -qf)
      if [ "${2:-}" = /usr/lib/systemd/system/containerd.service ]; then
        printf "%s\n" "${CONTAINERD_UNIT_OWNER-containerd.io-99.0.0-1.fc99.x86_64}"
        return "${CONTAINERD_OWNER_RC:-0}"
      fi
      [ "${2:-}" = "$(_docker_cli)" ] || return 1
      if [ "${DOCKER_CLI_RPM_OWNER:-docker-ce-cli}" = docker-ce-cli ]; then
        printf "docker-ce-cli-99.0.0-1.fc99.x86_64\n"
        return 0
      fi
      printf "%s-99.0.0-1.fc99.x86_64\n" "${DOCKER_CLI_RPM_OWNER:-unknown}"
      return 0
      ;;
  esac
  return 1
}
rpmkeys() {
  printf "%s\n" "$*" >> "$RPMKEYS_LOG"
  case "$*" in
    *"--root "*"--import "*)
      [ "${KEY_SOURCE_VALID:-1}" = 1 ]
      return
      ;;
    *"--root "*"--list"*)
      if [ "${KEY_SOURCE_VALID:-1}" = 1 ]; then
        printf "060a61c51b558a7f742b77aac52feb6b621e9f35 Docker Release (CE rpm) <docker@docker.com> public key\n"
      else
        printf "ffffffffffffffffffffffffffffffffffffffff Bad Key <bad@example.com> public key\n"
      fi
      return 0
      ;;
    "--list")
      [ "${KEY_PRESENT:-0}" = 1 ] && printf "060a61c51b558a7f742b77aac52feb6b621e9f35 Docker Release (CE rpm) <docker@docker.com> public key\n"
      return 0
      ;;
    "--import "*)
      [ "${2:-}" = "$(_docker_key_source)" ] || return 1
      KEY_PRESENT=1
      export KEY_PRESENT
      return 0
      ;;
  esac
  return 1
}
systemctl() {
  printf "%s\n" "$*" >> "$SYSTEMCTL_LOG"
  if [ "${1:-}" = "--user" ]; then
    [ "${ROOTLESS_ACTIVE:-0}" = 1 ] && return 0 || return 3
  fi
  case "$*" in
    "is-enabled --quiet docker.service") [ "${SERVICE_ENABLED:-0}" = 1 ] ;;
    "is-active --quiet docker.service") [ "${SERVICE_ACTIVE:-0}" = 1 ] ;;
    "enable --now docker.service") SERVICE_ENABLED=1; SERVICE_ACTIVE=1; export SERVICE_ENABLED SERVICE_ACTIVE ;;
    "disable --now docker.service") SERVICE_ENABLED=0; SERVICE_ACTIVE=0; export SERVICE_ENABLED SERVICE_ACTIVE ;;
    "cat docker.service") [ "${DOCKER_UNIT_EXISTS:-0}" = 1 ] ;;
    "list-unit-files docker.service") [ "${DOCKER_UNIT_EXISTS:-0}" = 1 ] ;;
    "show --property=FragmentPath --value containerd.service") printf "%s\n" "${CONTAINERD_FRAGMENT-/usr/lib/systemd/system/containerd.service}"; return "${CONTAINERD_FRAGMENT_RC:-0}" ;;
    "show --property=DropInPaths --value containerd.service") printf "%s\n" "${CONTAINERD_DROPINS-}"; return "${CONTAINERD_DROPINS_RC:-0}" ;;
    "show --property=NeedDaemonReload --value containerd.service") printf "%s\n" "${CONTAINERD_RELOAD-no}"; return "${CONTAINERD_RELOAD_RC:-0}" ;;
    "is-active --quiet containerd.service") [ "${CONTAINERD_ACTIVE:-0}" = 1 ] ;;
    "is-active --quiet crio.service") [ "${CRIO_ACTIVE:-0}" = 1 ] ;;
    "is-active --quiet kubelet.service") [ "${KUBELET_ACTIVE:-0}" = 1 ] ;;
    *) return 1 ;;
  esac
}
sudo() {
  printf "%s\n" "$*" >> "$SUDO_LOG"
  if [ "${1:-}" = "-n" ]; then
    shift
    [ "${SUDO_READY:-0}" = 1 ] || return 1
  fi
  "$@"
}
groups() { printf "%s\n" "${GROUPS_OUT:-atlas}"; }
_docker_proc_net_files() { printf "%s\n" "$HOME/proc/net/tcp"; }
_docker_proc_dirs() { return 0; }
_docker_socket_ok() { [ "${SOCKET_OK:-1}" = 1 ]; }
_docker_cli_present() { return 0; }
_docker_unmanaged_docker_present() { [ "${UNMANAGED_DOCKER:-0}" = 1 ]; }
_docker_fixed_env() {
  unset DOCKER_HOST DOCKER_CONTEXT DOCKER_CONFIG DOCKER_TLS DOCKER_TLS_VERIFY DOCKER_CERT_PATH
  "$@"
}
_docker_probe_direct() { _docker_fixed_env "$(_docker_cli)" --host "unix://$(_docker_socket)" version >/dev/null 2>&1; }
_docker_probe_sudo_noninteractive() { sudo -n "$(_docker_cli)" --host "unix://$(_docker_socket)" version >/dev/null 2>&1; }
_docker_probe_privileged() { _docker_fixed_env "$(_docker_cli)" --host "unix://$(_docker_socket)" version >/dev/null 2>&1; }
_docker_run_privileged() {
  if [ "${1:-}" = "env" ]; then
    while [ "$#" -gt 0 ]; do
      case "${1:-}" in
        env) shift ;;
        -u) shift 2 ;;
        PATH=*) shift ;;
        *) break ;;
      esac
    done
  fi
  "$@"
}
docker() {
  printf "%s\n" "$*" >> "$DOCKER_ARGV_LOG"
  local n v
  for n in DOCKER_HOST DOCKER_CONTEXT DOCKER_CONFIG DOCKER_TLS DOCKER_TLS_VERIFY DOCKER_CERT_PATH; do
    v="${!n-}"
    [ -n "$v" ] && printf "%s=%s\n" "$n" "$v" >> "$DOCKER_ENV_LOG"
  done
  case "$*" in
    *"compose version"*) [ "${COMPOSE_OK:-1}" = 1 ] ;;
    *"ps -aq"*) [ "${PS_RC:-0}" = 0 ] || return "$PS_RC"; printf "%s" "${CONTAINERS:-}" ;;
    *"version"*) [ "${API_OK:-1}" = 1 ] ;;
    *) return 0 ;;
  esac
}
true
'
PRE="${PRE%$'\n'}"

MOD_READY='
RPM_INSTALLED="docker-ce docker-ce-cli containerd.io docker-compose-plugin"; export RPM_INSTALLED
KEY_PRESENT=1; export KEY_PRESENT
SERVICE_ENABLED=1; SERVICE_ACTIVE=1; export SERVICE_ENABLED SERVICE_ACTIVE
mkdir -p "$(dirname "$ATLAS_DOCKER_REPO_FILE")"
cp "$_DOCKER_MODULE_DIR/config/docker-ce.repo" "$ATLAS_DOCKER_REPO_FILE"
'
MOD_READY="${MOD_READY%$'\n'}"

out="$(bash -c '
set -euo pipefail
export ATLAS_DOCKER_REPO_FILE=/tmp/evil-repo
export ATLAS_DOCKER_SOCKET=/tmp/evil.sock
export ATLAS_DOCKER_CLI=/tmp/evil-docker
export ATLAS_DOCKER_DAEMON_JSON=/tmp/evil-daemon.json
export ATLAS_DOCKER_DROPIN_DIR=/tmp/evil-dropins
export ATLAS_DOCKER_DESKTOP_MARKER=/tmp/evil-desktop
source "$ATLAS_ROOT/modules/development/docker/module.sh"
printf "%s\n" "$(_docker_repo_file)" "$(_docker_socket)" "$(_docker_cli)" "$(_docker_daemon_json)" "$(_docker_dropin_dir)" "$(_docker_desktop_marker)"
')"
assert_eq "docker production paths ignore ATLAS_DOCKER overrides" "$out" "/etc/yum.repos.d/docker-ce.repo
/var/run/docker.sock
/usr/bin/docker
/etc/docker/daemon.json
/etc/systemd/system/docker.service.d
/opt/docker-desktop"

assert_status "docker CLI helper accepts docker-ce-cli RPM ownership" 0 \
  bash -c '
    set -euo pipefail
    HOME="$(mktemp -d)"; trap "rm -rf \"$HOME\"" EXIT
    source "$ATLAS_ROOT/internal/os.sh"
    source "$ATLAS_ROOT/modules/development/docker/module.sh"
    _docker_cli() { printf "%s\n" "$HOME/docker"; }
    : > "$HOME/docker"; chmod +x "$HOME/docker"
    rpm() { [ "${1:-}" = -qf ] && [ "${2:-}" = "$HOME/docker" ] && printf "docker-ce-cli-99.0.0-1.fc99.x86_64\n"; }
    _docker_cli_present
  '

assert_status "docker CLI helper rejects missing RPM ownership" 1 \
  bash -c '
    set -euo pipefail
    HOME="$(mktemp -d)"; trap "rm -rf \"$HOME\"" EXIT
    source "$ATLAS_ROOT/internal/os.sh"
    source "$ATLAS_ROOT/modules/development/docker/module.sh"
    _docker_cli() { printf "%s\n" "$HOME/docker"; }
    : > "$HOME/docker"; chmod +x "$HOME/docker"
    rpm() { return 1; }
    _docker_cli_present
  '

assert_status "docker CLI helper rejects non-RPM replacement owner" 1 \
  bash -c '
    set -euo pipefail
    HOME="$(mktemp -d)"; trap "rm -rf \"$HOME\"" EXIT
    source "$ATLAS_ROOT/internal/os.sh"
    source "$ATLAS_ROOT/modules/development/docker/module.sh"
    _docker_cli() { printf "%s\n" "$HOME/docker"; }
    : > "$HOME/docker"; chmod +x "$HOME/docker"
    rpm() { [ "${1:-}" = -qf ] && printf "evil-docker-1.0-1.fc99.x86_64\n"; }
    _docker_cli_present
  '

assert_status "docker TCP detector reports normal unix-socket-only state as clean" 1 \
  bash -c "$PRE; _docker_proc_net_files() { printf \"%s\n\" \"\$HOME/proc/net/tcp\"; }; _docker_proc_dirs() { printf \"%s\n\" \"\$HOME/proc/42\"; }; mkdir -p \"\$HOME/proc/net\" \"\$HOME/proc/42/fd\"; printf \"  sl  local_address rem_address st tx_queue rx_queue tr tm->when retrnsmt uid timeout inode\n\" > \"\$HOME/proc/net/tcp\"; printf \"dockerd\n\" > \"\$HOME/proc/42/comm\"; _docker_tcp_listener_present"

assert_status "docker TCP detector reports exposed dockerd TCP listener" 0 \
  bash -c "$PRE; _docker_proc_net_files() { printf \"%s\n\" \"\$HOME/proc/net/tcp\"; }; _docker_proc_dirs() { printf \"%s\n\" \"\$HOME/proc/42\"; }; mkdir -p \"\$HOME/proc/net\" \"\$HOME/proc/42/fd\"; printf \"  sl  local_address rem_address st tx_queue rx_queue tr tm->when retrnsmt uid timeout inode\n   0: 0100007F:0943 00000000:0000 0A 00000000:00000000 00:00000000 00000000 0 0 12345 1 0000000000000000\n\" > \"\$HOME/proc/net/tcp\"; printf \"dockerd\n\" > \"\$HOME/proc/42/comm\"; ln -s \"socket:[12345]\" \"\$HOME/proc/42/fd/3\"; _docker_tcp_listener_present"

assert_status "docker verify passes before install (not installed)" 0 \
  bash -c "$PRE; module::verify"

out="$(bash -c "$PRE; UNMANAGED_DOCKER=1; export UNMANAGED_DOCKER; module::verify" 2>&1)"
assert_contains "docker verify treats existing unmanaged Docker as user-owned" "$out" "present but not installed by Atlas"

assert_status "docker check fails before install" 1 \
  bash -c "$PRE; module::check"

assert_status "docker verify fails on malformed marker" 1 \
  bash -c "$PRE; mkdir -p \"\$(dirname \"\$(_docker_marker)\")\"; printf \"state=installed\n\" > \"\$(_docker_marker)\"; module::verify"

assert_status "docker verify fails when marker mode is not 600" 1 \
  bash -c "$PRE; test_docker_marker installed; chmod 644 \"\$(_docker_marker)\"; module::verify"

assert_status "docker verify fails when live repo mismatches recorded ownership hash" 1 \
  bash -c "$PRE; mkdir -p \"\$(dirname \"\$(_docker_marker)\")\"; printf \"schema=1\nstate=installed\nmode=rootful-system\npackage_source=docker-ce-stable\nrepo_created=1\nrepo_sha256=0000000000000000000000000000000000000000000000000000000000000000\n\" > \"\$(_docker_marker)\"; chmod 600 \"\$(_docker_marker)\"; cp \"\$(_docker_repo_source)\" \"\$(_docker_repo_file)\"; module::verify"

assert_status "docker verify fails when managed repo is missing" 1 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; rm -f \"\$ATLAS_DOCKER_REPO_FILE\"; module::verify"

assert_status "docker verify fails when a managed package is missing" 1 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; RPM_INSTALLED=\"docker-ce docker-ce-cli containerd.io\"; module::verify"

assert_status "docker verify fails when compose is broken" 1 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; COMPOSE_OK=0; export COMPOSE_OK; module::verify"

assert_status "docker verify fails when service is inactive" 1 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; SERVICE_ACTIVE=0; export SERVICE_ACTIVE; module::verify"

assert_status "docker verify fails on unsupported daemon.json after install" 1 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; mkdir -p \"\$(dirname \"\$ATLAS_DOCKER_DAEMON_JSON\")\"; : > \"\$ATLAS_DOCKER_DAEMON_JSON\"; module::verify"

out="$(bash -c "$PRE; test_docker_marker installed; $MOD_READY; SUDO_READY=0; API_OK=0; export SUDO_READY API_OK; module::verify" 2>&1)"
assert_contains "docker verify warns rather than fails when socket auth is unavailable" "$out" "sudo is not already authorized"

assert_status "docker verify fails when authorized API probe fails" 1 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; SUDO_READY=1; API_OK=0; export SUDO_READY API_OK; module::verify"

assert_status "docker verify passes when managed state is healthy" 0 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; module::verify"

assert_status "docker legacy TCP test flag no longer affects production verify" 0 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; ATLAS_DOCKER_TEST_TCP_LISTENER=1; export ATLAS_DOCKER_TEST_TCP_LISTENER; module::verify"

assert_status "docker detached marker verifies without health assertions" 0 \
  bash -c "$PRE; test_docker_marker detached; SOCKET_OK=0; SERVICE_ACTIVE=0; module::verify"

out="$(bash -c "$PRE; module::install >/dev/null 2>&1; cat \"\$DNF_LOG\"")"
assert_eq "docker install uses exact package set" "$out" "docker-ce docker-ce-cli containerd.io docker-compose-plugin"

out="$(bash -c "$PRE; module::install >/dev/null 2>&1; grep '^--import ' \"\$RPMKEYS_LOG\"")"
assert_eq "docker install imports only the bundled RPM key" "$out" "--import $ATLAS_ROOT/modules/development/docker/config/docker.asc"

assert_status "docker install refuses a bundled RPM key hash mismatch before dnf" 1 \
  bash -c "$PRE; printf \"bad key\n\" > \"\$HOME/bad-key.asc\"; _docker_key_source() { printf \"%s\n\" \"\$HOME/bad-key.asc\"; }; module::install >/dev/null 2>&1 || rc=\$?; [ ! -s \"\$DNF_LOG\" ]; exit \"\${rc:-0}\""

out="$(bash -c "$PRE; module::install >/dev/null 2>&1; cat \"\$SYSTEMCTL_LOG\"")"
assert_contains "docker install enables and starts docker.service" "$out" "enable --now docker.service"

out="$(bash -c "$PRE; export DOCKER_HOST=tcp://evil.example:2375 DOCKER_CONTEXT=evil DOCKER_CONFIG=/tmp/evil DOCKER_TLS=1 DOCKER_TLS_VERIFY=1 DOCKER_CERT_PATH=/tmp/certs; module::install >/dev/null 2>&1; cat \"\$DOCKER_ENV_LOG\"")"
assert_eq "docker probes ignore hostile Docker environment" "$out" ""

argv="$(bash -c "$PRE; module::install >/dev/null 2>&1; cat \"\$DOCKER_ARGV_LOG\"")"
assert_eq "docker install never invokes workload commands" \
  "$(printf '%s\n' "$argv" | grep -Ec '(^| )(run|pull|build|prune|system prune|up)( |$)' || true)" "0"

assert_status "docker install promotes marker only after validation" 1 \
  bash -c "$PRE; COMPOSE_OK=0; export COMPOSE_OK; module::install >/dev/null 2>&1 || rc=\$?; grep -qxF state=installing \"\$(_docker_marker)\"; exit \"\${rc:-0}\""

assert_status "docker install refuses post-install daemon config before promotion" 1 \
  bash -c "$PRE; _docker_probe_privileged() { mkdir -p \"\$(dirname \"\$ATLAS_DOCKER_DAEMON_JSON\")\"; : > \"\$ATLAS_DOCKER_DAEMON_JSON\"; return 0; }; module::install >/dev/null 2>&1 || rc=\$?; grep -qxF state=installing \"\$(_docker_marker)\"; exit \"\${rc:-0}\""

assert_status "docker install refuses unmanaged repo without creating marker" 1 \
  bash -c "$PRE; printf \"user repo\n\" > \"\$ATLAS_DOCKER_REPO_FILE\"; module::install >/dev/null 2>&1 || rc=\$?; [ ! -e \"\$(_docker_marker)\" ]; exit \"\${rc:-0}\""

assert_status "docker install refuses rootless Docker before mutation" 1 \
  bash -c "$PRE; ROOTLESS_ACTIVE=1; export ROOTLESS_ACTIVE; module::install >/dev/null 2>&1 || rc=\$?; [ ! -e \"\$(_docker_marker)\" ]; exit \"\${rc:-0}\""

assert_status "docker install refuses non-Fedora before repair mutation" 1 \
  bash -c "$PRE; test_docker_marker installing; FEDORA_OK=0; export FEDORA_OK; module::install >/dev/null 2>&1 || rc=\$?; [ ! -s \"\$DNF_LOG\" ]; exit \"\${rc:-0}\""

assert_status "docker install refuses container runtime conflicts before mutation" 1 \
  bash -c "$PRE; RPM_INSTALLED=containerd; export RPM_INSTALLED; module::install >/dev/null 2>&1 || rc=\$?; [ ! -e \"\$(_docker_marker)\" ]; exit \"\${rc:-0}\""

assert_status "docker install refuses inactive existing docker.service before mutation" 1 \
  bash -c "$PRE; DOCKER_UNIT_EXISTS=1; export DOCKER_UNIT_EXISTS; module::install >/dev/null 2>&1 || rc=\$?; [ ! -e \"\$(_docker_marker)\" ]; exit \"\${rc:-0}\""

assert_status "docker managed repair refuses daemon.json before mutation from installed marker" 1 \
  bash -c "$PRE; test_docker_marker installed; printf \"sentinel repo\n\" > \"\$ATLAS_DOCKER_REPO_FILE\"; cp \"\$(_docker_marker)\" \"\$HOME/marker.before\"; cp \"\$ATLAS_DOCKER_REPO_FILE\" \"\$HOME/repo.before\"; marker_inode=\$(stat -c %i \"\$(_docker_marker)\"); mkdir -p \"\$(dirname \"\$ATLAS_DOCKER_DAEMON_JSON\")\"; : > \"\$ATLAS_DOCKER_DAEMON_JSON\"; module::install >/dev/null 2>&1 || rc=\$?; [ \"\$(stat -c %i \"\$(_docker_marker)\")\" = \"\$marker_inode\" ]; cmp -s \"\$HOME/marker.before\" \"\$(_docker_marker)\"; cmp -s \"\$HOME/repo.before\" \"\$ATLAS_DOCKER_REPO_FILE\"; [ ! -s \"\$DNF_LOG\" ]; [ ! -s \"\$RPMKEYS_LOG\" ]; ! grep -q \"enable --now docker.service\" \"\$SYSTEMCTL_LOG\"; exit \"\${rc:-0}\""

assert_status "docker managed repair refuses daemon.json before mutation from installing marker" 1 \
  bash -c "$PRE; test_docker_marker installing; printf \"sentinel repo\n\" > \"\$ATLAS_DOCKER_REPO_FILE\"; cp \"\$(_docker_marker)\" \"\$HOME/marker.before\"; cp \"\$ATLAS_DOCKER_REPO_FILE\" \"\$HOME/repo.before\"; marker_inode=\$(stat -c %i \"\$(_docker_marker)\"); mkdir -p \"\$(dirname \"\$ATLAS_DOCKER_DAEMON_JSON\")\"; : > \"\$ATLAS_DOCKER_DAEMON_JSON\"; module::install >/dev/null 2>&1 || rc=\$?; [ \"\$(stat -c %i \"\$(_docker_marker)\")\" = \"\$marker_inode\" ]; cmp -s \"\$HOME/marker.before\" \"\$(_docker_marker)\"; cmp -s \"\$HOME/repo.before\" \"\$ATLAS_DOCKER_REPO_FILE\"; [ ! -s \"\$DNF_LOG\" ]; [ ! -s \"\$RPMKEYS_LOG\" ]; ! grep -q \"enable --now docker.service\" \"\$SYSTEMCTL_LOG\"; exit \"\${rc:-0}\""

assert_status "docker managed repair refuses systemd drop-ins before mutation from installed marker" 1 \
  bash -c "$PRE; test_docker_marker installed; printf \"sentinel repo\n\" > \"\$ATLAS_DOCKER_REPO_FILE\"; cp \"\$(_docker_marker)\" \"\$HOME/marker.before\"; cp \"\$ATLAS_DOCKER_REPO_FILE\" \"\$HOME/repo.before\"; marker_inode=\$(stat -c %i \"\$(_docker_marker)\"); mkdir -p \"\$ATLAS_DOCKER_DROPIN_DIR\"; module::install >/dev/null 2>&1 || rc=\$?; [ \"\$(stat -c %i \"\$(_docker_marker)\")\" = \"\$marker_inode\" ]; cmp -s \"\$HOME/marker.before\" \"\$(_docker_marker)\"; cmp -s \"\$HOME/repo.before\" \"\$ATLAS_DOCKER_REPO_FILE\"; [ ! -s \"\$DNF_LOG\" ]; [ ! -s \"\$RPMKEYS_LOG\" ]; ! grep -q \"enable --now docker.service\" \"\$SYSTEMCTL_LOG\"; exit \"\${rc:-0}\""

assert_status "docker managed repair refuses systemd drop-ins before mutation from installing marker" 1 \
  bash -c "$PRE; test_docker_marker installing; printf \"sentinel repo\n\" > \"\$ATLAS_DOCKER_REPO_FILE\"; cp \"\$(_docker_marker)\" \"\$HOME/marker.before\"; cp \"\$ATLAS_DOCKER_REPO_FILE\" \"\$HOME/repo.before\"; marker_inode=\$(stat -c %i \"\$(_docker_marker)\"); mkdir -p \"\$ATLAS_DOCKER_DROPIN_DIR\"; module::install >/dev/null 2>&1 || rc=\$?; [ \"\$(stat -c %i \"\$(_docker_marker)\")\" = \"\$marker_inode\" ]; cmp -s \"\$HOME/marker.before\" \"\$(_docker_marker)\"; cmp -s \"\$HOME/repo.before\" \"\$ATLAS_DOCKER_REPO_FILE\"; [ ! -s \"\$DNF_LOG\" ]; [ ! -s \"\$RPMKEYS_LOG\" ]; ! grep -q \"enable --now docker.service\" \"\$SYSTEMCTL_LOG\"; exit \"\${rc:-0}\""

assert_status "docker detached reinstall allows Atlas-left Docker CE packages" 0 \
  bash -c "$PRE; module::install >/dev/null 2>&1; module::remove >/dev/null 2>&1; module::install >/dev/null 2>&1; module::verify"

assert_status "docker repeated install is idempotent" 0 \
  bash -c "$PRE; module::install >/dev/null 2>&1; cp \"\$(_docker_marker)\" \"\$HOME/marker1\"; module::install >/dev/null 2>&1; module::verify; grep -qxF state=installed \"\$(_docker_marker)\"; cmp -s \"\$HOME/marker1\" \"\$(_docker_marker)\""

for hook in update backup restore; do
  assert_status "docker $hook is a documented no-op" 0 \
    bash -c "$PRE; module::$hook"
done

assert_status "docker remove is a no-op when never installed" 0 \
  bash -c "$PRE; module::remove"

assert_status "docker remove refuses when containers exist" 1 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; CONTAINERS=abc123; export CONTAINERS; module::remove"

assert_status "docker remove detaches without uninstalling packages" 0 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; module::remove >/dev/null 2>&1; grep -qxF state=detached \"\$(_docker_marker)\"; [ ! -e \"\$ATLAS_DOCKER_REPO_FILE\" ]; [ ! -s \"\$DNF_LOG\" ]"

assert_status "docker remove refuses changed repo before stopping service" 1 \
  bash -c "$PRE; test_docker_marker installed; $MOD_READY; printf \"changed\n\" > \"\$ATLAS_DOCKER_REPO_FILE\"; module::remove >/dev/null 2>&1 || rc=\$?; ! grep -q \"disable --now docker.service\" \"\$SYSTEMCTL_LOG\"; exit \"\${rc:-0}\""

argv="$(bash -c "$PRE; module::install >/dev/null 2>&1; module::remove >/dev/null 2>&1; cat \"\$DOCKER_ARGV_LOG\"")"
assert_eq "docker remove never mutates workloads" \
  "$(printf '%s\n' "$argv" | grep -Ec '(^| )(rm|rmi|volume|network|prune|stop|kill|compose up)( |$)' || true)" "0"

assert_status "docker runner verify succeeds before install" 0 \
  bash -c "$PRE; set +e; set -uo pipefail; source \"\$ATLAS_ROOT/internal/module.sh\"; source \"\$ATLAS_ROOT/internal/runner.sh\"; runner::run verify development/docker"

assert_status "docker runner doctor uses verify contract" 0 \
  bash -c "$PRE; set +e; set -uo pipefail; source \"\$ATLAS_ROOT/internal/module.sh\"; source \"\$ATLAS_ROOT/internal/runner.sh\"; runner::run doctor development/docker"

# Runtime provenance is read from mocked systemd/RPM, without replacing the
# production conflict/provenance predicates. Exercise hooks in conditionals as
# the runner does, so errexit cannot hide a missing explicit failure check.
for marker_state in installed installing; do
  case "$marker_state" in
    installed) repair_label="installed repair" ;;
    installing) repair_label="interrupted install" ;;
  esac
  assert_status "docker $repair_label accepts its active vendor containerd" 0 \
    bash -c "$PRE; $MOD_READY"'
      test_docker_marker "$1" || exit 1
      SERVICE_ACTIVE=0; CONTAINERD_ACTIVE=1
      if [ "$1" = installed ]; then
        RPM_INSTALLED="docker-ce docker-ce-cli containerd.io"
      fi
      if module::check; then exit 1; fi
      if module::install; then :; else exit 1; fi
      grep -qxF state=installed "$(_docker_marker)" || exit 1
      if module::check && module::verify; then :; else exit 1; fi
    ' _ "$marker_state"
done

assert_status "docker detached reenrollment accepts its active vendor containerd" 0 \
  bash -c "$PRE"'
    if module::install; then :; else exit 1; fi
    CONTAINERD_ACTIVE=1
    if module::remove; then :; else exit 1; fi
    grep -qxF state=detached "$(_docker_marker)" || exit 1
    if module::install; then :; else exit 1; fi
    grep -qxF state=installed "$(_docker_marker)" || exit 1
    if module::check && module::verify; then :; else exit 1; fi
  '

assert_status "docker inactive runtime repair sees packages installed after cached absence" 0 \
  bash -c "$PRE; $MOD_READY"'
    test_docker_marker installed || exit 1
    RPM_INSTALLED="docker-ce docker-ce-cli docker-compose-plugin"
    CONTAINERD_ACTIVE=0
    if module::check; then exit 1; fi
    if module::install; then :; else exit 1; fi
    if module::check && module::verify; then :; else exit 1; fi
  '

RUNTIME_REFUSAL='
marker_state="$1"; fault="$2"
RPM_INSTALLED="docker-ce docker-ce-cli containerd.io docker-compose-plugin"
CONTAINERD_ACTIVE=1
if [ "$marker_state" != absent ]; then
  test_docker_marker "$marker_state" || exit 1
  cp "$(_docker_marker)" "$HOME/marker.before" || exit 1
  marker_inode="$(stat -c %i "$(_docker_marker)")" || exit 1
  if [ "$marker_state" != detached ]; then
    cp "$(_docker_repo_source)" "$(_docker_repo_file)" || exit 1
    cp "$(_docker_repo_file)" "$HOME/repo.before" || exit 1
  fi
fi
case "$fault" in
  unmarked) ;;
  package_missing) RPM_INSTALLED="docker-ce docker-ce-cli docker-compose-plugin" ;;
  package_containerd) RPM_INSTALLED+=" containerd" ;;
  package_crio) RPM_INSTALLED+=" cri-o" ;;
  package_kubelet) RPM_INSTALLED+=" kubelet" ;;
  active_crio) CRIO_ACTIVE=1 ;;
  active_kubelet) KUBELET_ACTIVE=1 ;;
  fragment_custom) CONTAINERD_FRAGMENT=/etc/systemd/system/containerd.service ;;
  fragment_runtime) CONTAINERD_FRAGMENT=/run/systemd/system/containerd.service ;;
  fragment_empty) CONTAINERD_FRAGMENT= ;;
  fragment_multiline) CONTAINERD_FRAGMENT="/usr/lib/systemd/system/containerd.service
/etc/systemd/system/containerd.service" ;;
  fragment_error) CONTAINERD_FRAGMENT_RC=1 ;;
  dropins) CONTAINERD_DROPINS=/etc/systemd/system/containerd.service.d/custom.conf ;;
  dropins_error) CONTAINERD_DROPINS_RC=1 ;;
  reload_needed) CONTAINERD_RELOAD=yes ;;
  reload_empty) CONTAINERD_RELOAD= ;;
  reload_multiline) CONTAINERD_RELOAD="no
yes" ;;
  reload_error) CONTAINERD_RELOAD_RC=1 ;;
  owner_empty) CONTAINERD_UNIT_OWNER= ;;
  owner_foreign) CONTAINERD_UNIT_OWNER=containerd-99.0.0-1.fc99.x86_64 ;;
  owner_prefix) CONTAINERD_UNIT_OWNER=containerd.io-foreign-1.0-1.fc99.x86_64 ;;
  owner_numeric_prefix) CONTAINERD_UNIT_OWNER=containerd.io-2custom-1.0-1.fc99.x86_64 ;;
  owner_missing_release) CONTAINERD_UNIT_OWNER=containerd.io-99.0.0 ;;
  owner_empty_version) CONTAINERD_UNIT_OWNER=containerd.io--1.fc99.x86_64 ;;
  owner_empty_release) CONTAINERD_UNIT_OWNER=containerd.io-99.0.0- ;;
  owner_whitespace) CONTAINERD_UNIT_OWNER="containerd.io-99.0.0-1.fc99.x86_64 other" ;;
  owner_multiline) CONTAINERD_UNIT_OWNER="containerd.io-99.0.0-1.fc99.x86_64
containerd.io-98.0.0-1.fc99.x86_64" ;;
  owner_error) CONTAINERD_OWNER_RC=1 ;;
  *) exit 2 ;;
esac
if module::install >/dev/null 2>&1; then exit 1; fi
if [ "$marker_state" = absent ]; then
  [ ! -e "$(_docker_marker)" ] || exit 1
else
  cmp -s "$HOME/marker.before" "$(_docker_marker)" || exit 1
  [ "$(stat -c %i "$(_docker_marker)")" = "$marker_inode" ] || exit 1
fi
if [ -e "$HOME/repo.before" ]; then
  cmp -s "$HOME/repo.before" "$(_docker_repo_file)" || exit 1
else
  [ ! -e "$(_docker_repo_file)" ] || exit 1
fi
[ ! -s "$DNF_LOG" ] && [ ! -s "$RPMKEYS_LOG" ] || exit 1
if grep -Eq "^(enable|disable) --now docker.service$" "$SYSTEMCTL_LOG"; then exit 1; fi
'

assert_status "docker unmarked vendor containerd remains a conflict before mutation" 0 \
  bash -c "$PRE; $RUNTIME_REFUSAL" _ absent unmarked

for marker_state in installing installed detached; do
  for fault in package_missing package_containerd package_crio package_kubelet \
    active_crio active_kubelet fragment_custom fragment_runtime fragment_empty \
    fragment_multiline fragment_error dropins dropins_error reload_needed \
    reload_empty reload_multiline reload_error owner_empty owner_foreign \
    owner_prefix owner_numeric_prefix owner_missing_release owner_empty_version \
    owner_empty_release owner_whitespace owner_multiline owner_error; do
    assert_status "docker $marker_state refuses runtime $fault before mutation" 0 \
      bash -c "$PRE; $RUNTIME_REFUSAL" _ "$marker_state" "$fault"
  done
done

# Repository inputs are independent literal records, including legacy hashes and
# pending witnesses. Every behavior is reached through an existing lifecycle hook.
REPO_PRE=$(cat <<'REPO_FIXTURE'
REPO_SOURCE="$HOME/source/current.repo"
mkdir -p "$HOME/source"
for revision in 0 1 2; do
  command cp "$_DOCKER_MODULE_DIR/config/docker-ce.repo" "$HOME/source/$revision.repo"
  printf "# reviewed fixture revision %s\n" "$revision" >> "$HOME/source/$revision.repo"
done
command cp "$HOME/source/0.repo" "$REPO_SOURCE"
command cp "$REPO_SOURCE" "$(_docker_repo_file)"
_docker_repo_source() { printf "%s\n" "$REPO_SOURCE"; }
repo_hash() { command sha256sum "$1" | awk "{print \$1}"; }
H0="$(repo_hash "$HOME/source/0.repo")"
H1="$(repo_hash "$HOME/source/1.repo")"
H2="$(repo_hash "$HOME/source/2.repo")"
W=.docker-ce.repo.ABCDEF123456
REPO_DIR="$(dirname "$(_docker_repo_file)")"
repo_seed() {
  mkdir -p "$(dirname "$(_docker_marker)")" || return 1
  {
    printf "schema=1\nstate=%s\nmode=rootful-system\npackage_source=docker-ce-stable\nrepo_created=%s\nrepo_sha256=%s\n" "$1" "$2" "$3"
    if [ "$#" -gt 3 ]; then
      printf "repo_pending_sha256=%s\nrepo_pending_file=%s\n" "$4" "$5"
    fi
  } > "$(_docker_marker)" || return 1
  chmod 600 "$(_docker_marker)"
}
repo_signature() {
  local path="$1"
  if [ -L "$path" ]; then
    printf "link:%s:%s\n" "$(stat -c %i "$path")" "$(readlink "$path")"
  elif [ -f "$path" ]; then
    printf "file:%s:%s\n" "$(stat -c %i "$path")" "$(repo_hash "$path")"
  elif [ -e "$path" ]; then
    stat -c "%F:%i" "$path"
  else
    printf "absent\n"
  fi
}
repo_snapshot() {
  REPO_BEFORE="$(repo_signature "$(_docker_repo_file)")" || return 1
  MARKER_BEFORE="$(repo_signature "$(_docker_marker)")" || return 1
  TRACKED_WITNESS="$W"
  local recorded_w=""
  if [ -f "$(_docker_marker)" ] && [ ! -L "$(_docker_marker)" ]; then
    recorded_w="$(sed -n "s/^repo_pending_file=//p" "$(_docker_marker)")"
    if [[ "$recorded_w" =~ ^\.docker-ce\.repo\.[a-zA-Z0-9]{12}$ ]]; then TRACKED_WITNESS="$recorded_w"; fi
  fi
  WITNESS_BEFORE="$(repo_signature "$REPO_DIR/$TRACKED_WITNESS")" || return 1
  ALIAS_BEFORE="$(repo_signature "$REPO_DIR/$TRACKED_WITNESS.publish")" || return 1
  # Known private referents only: never follow an arbitrary link from a marker.
  TARGETS_BEFORE="$(repo_signature "$HOME/user.repo"; repo_signature "$HOME/user.marker"; repo_signature "$HOME/source/0.repo")" || return 1
}
repo_no_mutation() {
  [ "$(repo_signature "$(_docker_repo_file)")" = "$REPO_BEFORE" ] || return 1
  [ "$(repo_signature "$(_docker_marker)")" = "$MARKER_BEFORE" ] || return 1
  [ "$(repo_signature "$REPO_DIR/$TRACKED_WITNESS")" = "$WITNESS_BEFORE" ] || return 1
  [ "$(repo_signature "$REPO_DIR/$TRACKED_WITNESS.publish")" = "$ALIAS_BEFORE" ] || return 1
  [ "$(repo_signature "$HOME/user.repo"; repo_signature "$HOME/user.marker"; repo_signature "$HOME/source/0.repo")" = "$TARGETS_BEFORE" ] || return 1
  [ ! -s "$DNF_LOG" ] && [ ! -s "$RPMKEYS_LOG" ] || return 1
  if grep -Eq "^(enable|disable) --now docker.service$" "$SYSTEMCTL_LOG"; then return 1; fi
}
repo_refuse() {
  local hook="${1:-install}"
  repo_snapshot || return 1
  if "module::$hook" >/dev/null 2>&1; then return 1; fi
  repo_no_mutation
}
repo_success() {
  if module::install >/dev/null 2>&1; then :; else return 1; fi
  grep -qxF state=installed "$(_docker_marker)" || return 1
  grep -qxF repo_created=1 "$(_docker_marker)" || return 1
  grep -qxF "repo_sha256=$(repo_hash "$(_docker_repo_file)")" "$(_docker_marker)" || return 1
  if grep -q "^repo_pending_" "$(_docker_marker)"; then return 1; fi
  if module::check && module::verify; then :; else return 1; fi
}
repo_witness() {
  command cp "$HOME/source/1.repo" "$REPO_DIR/$W" || return 1
  chmod 644 "$REPO_DIR/$W"
}
repo_save_function() {
  # Only names of known sourced fixture/production functions are passed here.
  eval "$(declare -f "$1" | sed "1s/$1/$2/")"
}
repo_force_privileged() {
  # Force only this branch predicate; all other file tests remain real.
  function [ {
    if [[ $# == 3 && $1 == -w && $2 == "$REPO_DIR" ]]; then return 1; fi
    builtin [ "$@"
  }
  chmod 555 "$REPO_DIR" || return 1
  trap "chmod -R u+rwX \"$HOME\"; rm -rf \"$HOME\"" EXIT
  repo_save_function _docker_run_privileged repo_saved_privileged || return 1
  _docker_run_privileged() {
    printf "%s\n" "$*" >> "$HOME/privileged.log"
    # Commands are shell mocks or operate exclusively on the private fixture.
    case "${1:-}" in
      mkdir|mktemp|cp|chmod|mv|ln|rm|sha256sum|stat|test|grep)
        local arg
        for arg in "$@"; do
          case "$arg" in */../*|*/..|../*) return 97 ;; esac
          case "$arg" in /*) case "$arg" in "$HOME"/*) ;; *) return 97 ;; esac ;; esac
        done
        ;;
      systemctl|rpmkeys|env) ;;
      *) return 97 ;;
    esac
    chmod 700 "$REPO_DIR" || return 1
    local rc=0
    repo_saved_privileged "$@" || rc=$?
    chmod 555 "$REPO_DIR" || return 1
    return "$rc"
  }
}
repo_case() {
  local case_name="$1" state="${2:-installed}" kind="${3:-}"
  repo_seed "$state" 1 "$H0" || return 1
  case "$case_name" in
    historical_verify|historical_check|historical_install|historical_remove)
      command cp "$HOME/source/1.repo" "$REPO_SOURCE" || return 1
      case "$case_name" in
        historical_verify) if module::verify; then :; else return 1; fi ;;
        historical_check) if module::check; then return 1; fi ;;
        historical_install) repo_success || return 1; cmp -s "$(_docker_repo_file)" "$HOME/source/1.repo" || return 1 ;;
        historical_remove)
          if module::remove; then :; else return 1; fi
          [ ! -e "$(_docker_repo_file)" ] || return 1
          grep -qxF "repo_sha256=$H0" "$(_docker_marker)" || return 1
          ;;
      esac
      ;;
    source_unavailable_verify|source_unavailable_check|source_unavailable_remove)
      command rm -f "$REPO_SOURCE" || return 1
      case "$case_name" in
        source_unavailable_verify) if module::verify; then :; else return 1; fi ;;
        source_unavailable_check) if module::check; then return 1; fi ;;
        source_unavailable_remove) if module::remove; then :; else return 1; fi ;;
      esac
      ;;
    invalid_live_policy)
      printf "[docker-ce-stable]\nbaseurl=https://foreign.example/repo\ngpgcheck=0\n" > "$(_docker_repo_file)"
      repo_seed installed 1 "$(repo_hash "$(_docker_repo_file)")" || return 1
      repo_refuse verify || return 1
      ;;
    foreign_repo)
      case "$kind" in
        edited) printf "user repository\n" > "$(_docker_repo_file)" ;;
        matching_link|edited_link|dangling_link)
          command rm -f "$(_docker_repo_file)" || return 1
          case "$kind" in
            matching_link) command cp "$HOME/source/0.repo" "$HOME/user.repo" ;;
            edited_link) printf "user repository\n" > "$HOME/user.repo" ;;
          esac
          ln -s "$HOME/user.repo" "$(_docker_repo_file)" || return 1
          ;;
        directory|fifo)
          command rm -f "$(_docker_repo_file)" || return 1
          if [ "$kind" = directory ]; then mkdir "$(_docker_repo_file)"; else mkfifo "$(_docker_repo_file)"; fi
          ;;
        hash_error)
          sha256sum() { [ "$1" != "$(_docker_repo_file)" ] || return 1; command sha256sum "$@"; }
          ;;
      esac
      repo_refuse || return 1
      ;;
    unowned_existing)
      repo_seed "$state" 0 "$H0" || return 1
      repo_refuse || return 1
      ;;
    unowned_health)
      repo_seed installed 0 "$H0" || return 1
      repo_refuse "$kind" || return 1
      ;;
    unowned_remove)
      repo_seed installed 0 "$H0" || return 1
      REPO_BEFORE="$(repo_signature "$(_docker_repo_file)")"
      if module::remove; then :; else return 1; fi
      [ "$(repo_signature "$(_docker_repo_file)")" = "$REPO_BEFORE" ] || return 1
      grep -qxF repo_created=0 "$(_docker_marker)" || return 1
      grep -qxF "repo_sha256=$H0" "$(_docker_marker)" || return 1
      ;;
    marker_path)
      command rm -f "$(_docker_repo_file)" || return 1
      command rm -f "$(_docker_marker)" || return 1
      case "$kind" in
        matching_link)
          repo_seed installed 1 "$H0" || return 1
          command mv "$(_docker_marker)" "$HOME/user.marker" || return 1
          ln -s "$HOME/user.marker" "$(_docker_marker)" || return 1
          ;;
        dangling_link) ln -s "$HOME/absent.marker" "$(_docker_marker)" || return 1 ;;
        directory) mkdir "$(_docker_marker)" || return 1 ;;
      esac
      repo_refuse || return 1
      ;;
    duplicate_marker)
      case "$kind" in
        schema) printf "schema=1\n" ;;
        state) printf "state=installed\n" ;;
        mode) printf "mode=rootful-system\n" ;;
        source) printf "package_source=docker-ce-stable\n" ;;
        created) printf "repo_created=1\n" ;;
        hash) printf "repo_sha256=%s\n" "$H0" ;;
      esac >> "$(_docker_marker)"
      if _docker_marker_load; then return 1; fi
      repo_refuse || return 1
      ;;
    pending_resume)
      repo_witness || return 1
      command cp "$HOME/source/1.repo" "$REPO_SOURCE" || return 1
      case "$kind" in
        old_live) repo_seed installing 1 "$H0" "$H1" "$W" ;;
        create_absent) command rm -f "$(_docker_repo_file)"; repo_seed installing 0 "$H0" "$H1" "$W" ;;
        published_replace|published_create)
          command rm -f "$(_docker_repo_file)" || return 1
          ln -T "$REPO_DIR/$W" "$(_docker_repo_file)" || return 1
          if [ "$kind" = published_create ]; then repo_seed installing 0 "$H0" "$H1" "$W"; else repo_seed installing 1 "$H0" "$H1" "$W"; fi
          ;;
        committed_present|committed_missing)
          command rm -f "$(_docker_repo_file)" || return 1
          ln -T "$REPO_DIR/$W" "$(_docker_repo_file)" || return 1
          repo_seed installing 1 "$H1" "$H1" "$W" || return 1
          if [ "$kind" = committed_missing ]; then command rm -f "$REPO_DIR/$W" || return 1; fi
          ;;
        alias_leftover)
          ln -T "$REPO_DIR/$W" "$REPO_DIR/$W.publish" || return 1
          repo_seed installing 1 "$H0" "$H1" "$W"
          ;;
      esac || return 1
      if [ "$state" = newer ]; then command cp "$HOME/source/2.repo" "$REPO_SOURCE" || return 1; fi
      repo_success || return 1
      [ ! -e "$REPO_DIR/$W" ] && [ ! -e "$REPO_DIR/$W.publish" ] || return 1
      cmp -s "$(_docker_repo_file)" "$REPO_SOURCE" || return 1
      ;;
    pending_refuse)
      repo_witness || return 1
      repo_seed installing 0 "$H0" "$H1" "$W" || return 1
      command cp "$HOME/source/1.repo" "$REPO_SOURCE" || return 1
      case "$kind" in
        foreign_matching)
          command cp "$HOME/source/1.repo" "$(_docker_repo_file)" || return 1
          [ ! "$(_docker_repo_file)" -ef "$REPO_DIR/$W" ] || return 1
          ;;
        missing_witness|changed_witness|linked_witness)
          command rm -f "$(_docker_repo_file)" || return 1
          ln -T "$REPO_DIR/$W" "$(_docker_repo_file)" || return 1
          command rm -f "$REPO_DIR/$W" || return 1
          case "$kind" in
            changed_witness) command cp "$HOME/source/1.repo" "$REPO_DIR/$W" || return 1 ;;
            linked_witness) ln -s "$(_docker_repo_file)" "$REPO_DIR/$W" || return 1 ;;
          esac
          ;;
        hash_mismatch)
          command rm -f "$(_docker_repo_file)" || return 1
          command cp "$HOME/source/0.repo" "$REPO_DIR/$W" || return 1
          ;;
        invalid_policy)
          command rm -f "$(_docker_repo_file)" || return 1
          printf "[foreign]\ngpgcheck=0\n" > "$REPO_DIR/$W"
          repo_seed installing 0 "$H0" "$(repo_hash "$REPO_DIR/$W")" "$W" || return 1
          ;;
        foreign_alias)
          repo_seed installing 1 "$H0" "$H1" "$W" || return 1
          printf "user alias\n" > "$REPO_DIR/$W.publish"
          ;;
        pending_remove) ;;
      esac
      if [ "$kind" = pending_remove ]; then repo_refuse remove; else repo_refuse; fi || return 1
      ;;
    invalid_hash)
      local bad_hash
      case "$kind" in
        short) bad_hash=00 ;;
        long) bad_hash="${H0}0" ;;
        nonhex) bad_hash="${H0%?}g" ;;
        uppercase) bad_hash="${H0^^}" ;;
        empty) bad_hash= ;;
      esac
      repo_seed installed 1 "$bad_hash" || return 1
      if _docker_marker_load; then return 1; fi
      repo_refuse || return 1
      ;;
    malformed_pending)
      case "$kind" in
        half_hash) printf "repo_pending_sha256=%s\n" "$H1" >> "$(_docker_marker)" ;;
        half_file) printf "repo_pending_file=%s\n" "$W" >> "$(_docker_marker)" ;;
        traversal) repo_seed installing 0 "$H0" "$H1" "../user.repo" ;;
        slash) repo_seed installing 0 "$H0" "$H1" "/etc/user.repo" ;;
        bad_pending_hash) repo_seed installing 0 "$H0" 00 "$W" ;;
        bad_suffix) repo_seed installing 0 "$H0" "$H1" ".docker-ce.repo.bad" ;;
        wrong_prefix) repo_seed installing 0 "$H0" "$H1" ".foreign-repo.ABCDEF123456" ;;
        whitespace) repo_seed installing 0 "$H0" "$H1" ".docker-ce.repo.ABCDEF12345 " ;;
        punctuation) repo_seed installing 0 "$H0" "$H1" ".docker-ce.repo.ABCDEF12345!" ;;
        installed|detached) repo_seed "$kind" 1 "$H0" "$H1" "$W" ;;
        duplicate) repo_seed installing 0 "$H0" "$H1" "$W"; printf "repo_pending_sha256=%s\n" "$H1" >> "$(_docker_marker)" ;;
      esac || return 1
      if _docker_marker_load; then return 1; fi
      repo_refuse || return 1
      ;;
    source_swap)
      command rm -f "$(_docker_marker)" "$(_docker_repo_file)" || return 1
      repo_save_function _docker_repo_source_valid repo_saved_source_valid || return 1
      _docker_repo_source_valid() {
        repo_saved_source_valid "$@" || return 1
        printf "[foreign]\ngpgcheck=0\n" > "$REPO_SOURCE"
        printf "swapped\n" >> "$HOME/swap.hit"
      }
      if module::install; then :; else return 1; fi
      [ -s "$HOME/swap.hit" ] || return 1
      cmp -s "$(_docker_repo_file)" "$HOME/source/0.repo" || return 1
      grep -qxF "repo_sha256=$H0" "$(_docker_marker)" || return 1
      if module::verify; then :; else return 1; fi
      ;;
    bad_source)
      command rm -f "$(_docker_marker)" "$(_docker_repo_file)" || return 1
      case "$kind" in
        policy) printf "[foreign]\ngpgcheck=0\n" > "$REPO_SOURCE" ;;
        symlink) command rm -f "$REPO_SOURCE"; ln -s "$HOME/source/0.repo" "$REPO_SOURCE" ;;
        directory) command rm -f "$REPO_SOURCE"; mkdir "$REPO_SOURCE" ;;
        fifo)
          command rm -f "$REPO_SOURCE" || return 1
          mkfifo "$REPO_SOURCE" || return 1
          # Baseline must fail ordinarily rather than reading this FIFO.
          sha256sum() { [ "${!#}" != "$REPO_SOURCE" ] || { printf "reader\n" >> "$HOME/reader.hit"; return 1; }; command sha256sum "$@"; }
          grep() { [ "${!#}" != "$REPO_SOURCE" ] || { printf "reader\n" >> "$HOME/reader.hit"; return 1; }; command grep "$@"; }
          cp() { local arg; for arg in "$@"; do [ "$arg" != "$REPO_SOURCE" ] || { printf "reader\n" >> "$HOME/reader.hit"; return 1; }; done; command cp "$@"; }
          ;;
        stage_failure) mktemp() { printf "stage\n" > "$HOME/stage.hit"; return 1; } ;;
      esac || return 1
      repo_refuse || return 1
      if [ "$kind" = fifo ]; then [ ! -e "$HOME/reader.hit" ] || return 1; fi
      ;;
    privileged)
      if [ "$kind" = replace ]; then
        command cp "$HOME/source/1.repo" "$REPO_SOURCE" || return 1
      else
        command rm -f "$(_docker_repo_file)" || return 1
        repo_seed installing 0 "$H0" || return 1
      fi
      repo_force_privileged || return 1
      repo_success || return 1
      [ -s "$HOME/privileged.log" ] || return 1
      grep -q "sha256sum" "$HOME/privileged.log" || return 1
      ;;
    candidate_failure)
      command rm -f "$(_docker_repo_file)" || return 1
      repo_seed installing 0 "$H0" || return 1
      CANDIDATE_FAULT="$kind"
      cp() {
        local target="${!#}"
        if [ "$CANDIDATE_FAULT" != off ] && [[ "$target" =~ /\.docker-ce\.repo\.[a-zA-Z0-9]{12}$ ]]; then
          command cp "$@" || return 1
          printf "[foreign]\ngpgcheck=0\n" > "$target" || return 1
          printf "%s\n" "$target" > "$HOME/candidate-fault.path"
          if [ "$CANDIDATE_FAULT" = copy_error ]; then return 1; fi
          return 0
        fi
        command cp "$@"
      }
      if module::install >/dev/null 2>&1; then return 1; fi
      [ -s "$HOME/candidate-fault.path" ] || return 1
      [ ! -e "$(_docker_repo_file)" ] || return 1
      if grep -q "^repo_pending_" "$(_docker_marker)"; then return 1; fi
      [ ! -e "$(cat "$HOME/candidate-fault.path")" ] || return 1
      grep -qxF repo_created=0 "$(_docker_marker)" || return 1
      [ ! -s "$DNF_LOG" ] && [ ! -s "$RPMKEYS_LOG" ] || return 1
      CANDIDATE_FAULT=off
      repo_success || return 1
      ;;
    privileged_failure)
      repo_witness || return 1
      repo_seed installing 1 "$H0" "$H1" "$W" || return 1
      command cp "$HOME/source/1.repo" "$REPO_SOURCE" || return 1
      repo_force_privileged || return 1
      repo_save_function _docker_run_privileged repo_guarded_privileged || return 1
      PRIVILEGED_FAULT="$kind"
      _docker_run_privileged() {
        local arg touches_witness=0
        for arg in "$@"; do [ "$arg" != "$REPO_DIR/$W" ] || touches_witness=1; done
        if [ "$touches_witness" = 1 ]; then
          case "$PRIVILEGED_FAULT:${1:-}" in
            hash:sha256sum|query:test)
              printf "privileged failure\n" > "$HOME/privileged-fault.hit"
              return 1
              ;;
          esac
        fi
        repo_guarded_privileged "$@"
      }
      repo_refuse || return 1
      [ -s "$HOME/privileged-fault.hit" ] || return 1
      ;;
    transaction_fault)
      repo_witness || return 1
      command cp "$HOME/source/1.repo" "$REPO_SOURCE" || return 1
      repo_seed installing 1 "$H0" "$H1" "$W" || return 1
      FAULT_ON=1; FAULT_KIND="$kind"
      case "$kind" in
        pending_before|pending_after)
          command rm -f "$(_docker_repo_file)" "$REPO_DIR/$W" || return 1
          repo_seed installing 0 "$H0" || return 1
          ;;
        link_before|link_after)
          command rm -f "$(_docker_repo_file)" || return 1
          repo_seed installing 0 "$H0" "$H1" "$W" || return 1
          ;;
        clear_before|clear_after|unlink)
          command rm -f "$(_docker_repo_file)" || return 1
          ln -T "$REPO_DIR/$W" "$(_docker_repo_file)" || return 1
          repo_seed installing 1 "$H1" "$H1" "$W" || return 1
          ;;
      esac
      repo_save_function _docker_marker_write repo_saved_marker_write || return 1
      _docker_marker_write() {
        local trigger=0
        if [ "$FAULT_ON" = 1 ]; then
          case "$FAULT_KIND" in
            pending_*) [ -n "${4:-}" ] && [ "${2:-}" = 0 ] && trigger=1 ;;
            commit_*) [ "${2:-}" = 1 ] && [ "${3:-}" = "$H1" ] && [ "${4:-}" = "$H1" ] && trigger=1 ;;
            clear_*) [ "${1:-}" = installing ] && [ "${2:-}" = 1 ] && [ "${3:-}" = "$H1" ] && [ -z "${4:-}" ] && trigger=1 ;;
          esac
        fi
        if [ "$trigger" = 1 ]; then
          printf "marker\n" > "$HOME/fault.hit"
          case "$FAULT_KIND" in *_after) repo_saved_marker_write "$@" || return 1 ;; esac
          return 1
        fi
        repo_saved_marker_write "$@"
      }
      ln() {
        if [ "$FAULT_ON" = 1 ] && [ "${!#}" = "$(_docker_repo_file)" ]; then
          case "$FAULT_KIND" in
            link_before|link_after)
              printf "link\n" > "$HOME/fault.hit"
              if [ "$FAULT_KIND" = link_after ]; then command ln "$@" || return 1; fi
              return 1
              ;;
          esac
        fi
        command ln "$@"
      }
      mv() {
        if [ "$FAULT_ON" = 1 ] && [ "${!#}" = "$(_docker_repo_file)" ]; then
          case "$FAULT_KIND" in
            rename_before|rename_after)
              printf "rename\n" > "$HOME/fault.hit"
              if [ "$FAULT_KIND" = rename_after ]; then command mv "$@" || return 1; fi
              return 1
              ;;
          esac
        fi
        command mv "$@"
      }
      rm() {
        if [ "$FAULT_ON" = 1 ] && [ "$FAULT_KIND" = unlink ]; then
          local arg
          for arg in "$@"; do
            if [ "$arg" = "$REPO_DIR/$W" ]; then printf "unlink\n" > "$HOME/fault.hit"; return 1; fi
          done
        fi
        command rm "$@"
      }
      sha256sum() {
        if [ "$FAULT_ON" = 1 ] && [ "$FAULT_KIND" = readback ] &&
          [ "${!#}" = "$(_docker_repo_file)" ] && [ "$(_docker_repo_file)" -ef "$REPO_DIR/$W" ]; then
          printf "readback\n" > "$HOME/fault.hit"
          return 1
        fi
        command sha256sum "$@"
      }
      if module::install >/dev/null 2>&1; then return 1; fi
      [ -s "$HOME/fault.hit" ] || return 1
      [ ! -s "$DNF_LOG" ] && [ ! -s "$RPMKEYS_LOG" ] || return 1
      if grep -q "enable --now docker.service" "$SYSTEMCTL_LOG"; then return 1; fi
      case "$kind" in
        pending_before)
          [ ! -e "$(_docker_repo_file)" ] || return 1
          grep -qxF repo_created=0 "$(_docker_marker)" || return 1
          if grep -q "^repo_pending_" "$(_docker_marker)"; then return 1; fi
          ;;
        pending_after)
          [ ! -e "$(_docker_repo_file)" ] || return 1
          local recorded_w
          recorded_w="$(sed -n "s/^repo_pending_file=//p" "$(_docker_marker)")"
          [ -n "$recorded_w" ] && [ -f "$REPO_DIR/$recorded_w" ] || return 1
          ;;
        commit_before|rename_after|link_after|readback)
          [ "$(_docker_repo_file)" -ef "$REPO_DIR/$W" ] || return 1
          grep -qxF "repo_pending_file=$W" "$(_docker_marker)" || return 1
          ;;
        commit_after|unlink)
          grep -qxF repo_created=1 "$(_docker_marker)" || return 1
          grep -qxF "repo_sha256=$H1" "$(_docker_marker)" || return 1
          grep -qxF "repo_pending_file=$W" "$(_docker_marker)" || return 1
          [ -f "$REPO_DIR/$W" ] || return 1
          ;;
        clear_before)
          grep -qxF "repo_pending_file=$W" "$(_docker_marker)" || return 1
          [ ! -e "$REPO_DIR/$W" ] || return 1
          ;;
        clear_after)
          if grep -q "^repo_pending_" "$(_docker_marker)"; then return 1; fi
          [ ! -e "$REPO_DIR/$W" ] || return 1
          ;;
        link_before|rename_before) [ -f "$REPO_DIR/$W" ] || return 1 ;;
      esac
      FAULT_ON=0
      repo_success || return 1
      ;;
    creation_collision)
      command rm -f "$(_docker_repo_file)" || return 1
      repo_seed installing "$state" "$H0" || return 1
      COLLISION_KIND="$kind"
      ln() {
        if [ "${!#}" = "$(_docker_repo_file)" ] && [ ! -e "$HOME/collision.hit" ]; then
          printf "collision\n" > "$HOME/collision.hit"
          case "$COLLISION_KIND" in
            regular) printf "user repo\n" > "$(_docker_repo_file)" ;;
            matching) command cp "$REPO_SOURCE" "$(_docker_repo_file)" ;;
            link) command ln -s "$HOME/source/0.repo" "$(_docker_repo_file)" ;;
            dangling) command ln -s "$HOME/missing" "$(_docker_repo_file)" ;;
            directory) mkdir "$(_docker_repo_file)" ;;
          esac || return 1
          repo_signature "$(_docker_repo_file)" > "$HOME/collision.before" || return 1
          repo_signature "$HOME/source/0.repo" > "$HOME/collision-target.before" || return 1
        fi
        command ln "$@"
      }
      if module::install >/dev/null 2>&1; then return 1; fi
      [ -e "$HOME/collision.hit" ] || return 1
      grep -qxF repo_created=0 "$(_docker_marker)" || return 1
      [ "$(repo_signature "$(_docker_repo_file)")" = "$(cat "$HOME/collision.before")" ] || return 1
      [ "$(repo_signature "$HOME/source/0.repo")" = "$(cat "$HOME/collision-target.before")" ] || return 1
      local collision_w
      collision_w="$(sed -n "s/^repo_pending_file=//p" "$(_docker_marker)")"
      [[ "$collision_w" =~ ^\.docker-ce\.repo\.[a-zA-Z0-9]{12}$ ]] || return 1
      [ -f "$REPO_DIR/$collision_w" ] && [ ! -L "$REPO_DIR/$collision_w" ] || return 1
      grep -qxF "repo_pending_sha256=$H0" "$(_docker_marker)" || return 1
      # Refuse with a working writer first: a broken writer must not hide adoption.
      repo_refuse || return 1
      repo_save_function _docker_marker_write repo_collision_writer || return 1
      _docker_marker_write() { printf "attempted\n" > "$HOME/collision-writer.hit"; return 1; }
      repo_refuse || return 1
      [ ! -e "$HOME/collision-writer.hit" ] || return 1
      _docker_marker_write() { repo_collision_writer "$@"; }
      if [ "$COLLISION_KIND" = directory ]; then
        command rmdir "$(_docker_repo_file)" || return 1
      else
        command rm -f "$(_docker_repo_file)" || return 1
      fi
      repo_success || return 1
      ;;
    *) return 2 ;;
  esac
  return 0
}
REPO_FIXTURE
)

REPO_CASES=$(cat <<'REPO_CASE_TABLE'
historical_verify installed RED
historical_check installed GREEN
historical_install installed RED
historical_remove installed RED
historical_verify detached RED
source_unavailable_verify installed RED
source_unavailable_check installed GREEN
source_unavailable_remove installed RED
source_unavailable_verify detached RED
invalid_live_policy installed GREEN
unowned_existing installed RED
unowned_existing installing RED
unowned_remove installed RED
REPO_CASE_TABLE
)
while read -r repo_case_name repo_state repo_prediction; do
  assert_status "docker repo $repo_case_name $repo_state" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ "$repo_case_name" "$repo_state"
done <<< "$REPO_CASES"

for repo_state in installed installing; do
  for repo_kind in edited matching_link edited_link dangling_link directory fifo hash_error; do
    assert_status "docker repo $repo_state refuses $repo_kind before mutation" 0 \
      bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ foreign_repo "$repo_state" "$repo_kind"
  done
done
for repo_kind in matching_link dangling_link directory; do
  assert_status "docker repo refuses marker $repo_kind" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ marker_path installed "$repo_kind"
done
for repo_kind in schema state mode source created hash; do
  assert_status "docker repo refuses duplicate $repo_kind marker field" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ duplicate_marker installed "$repo_kind"
done
for repo_state in current newer; do
  for repo_kind in old_live create_absent published_replace published_create committed_present committed_missing alias_leftover; do
    assert_status "docker repo resumes $repo_kind with $repo_state source" 0 \
      bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ pending_resume "$repo_state" "$repo_kind"
  done
done
for repo_kind in foreign_matching missing_witness changed_witness linked_witness hash_mismatch invalid_policy foreign_alias pending_remove; do
  assert_status "docker repo pending refuses $repo_kind" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ pending_refuse installing "$repo_kind"
done
for repo_kind in half_hash half_file traversal slash bad_pending_hash bad_suffix wrong_prefix whitespace punctuation installed detached duplicate; do
  assert_status "docker repo refuses malformed pending $repo_kind" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ malformed_pending installing "$repo_kind"
done

assert_status "docker repo binds policy and pending hash to a private source snapshot" 0 \
  bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case source_swap"
for repo_kind in policy symlink directory fifo stage_failure; do
  assert_status "docker repo refuses source $repo_kind before intent" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ bad_source installed "$repo_kind"
done
for repo_kind in replace create; do
  assert_status "docker repo privileged $repo_kind validates candidate and readback" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ privileged installed "$repo_kind"
done
for repo_kind in pending_before pending_after commit_before commit_after clear_before clear_after \
  link_before link_after rename_before rename_after readback unlink; do
  assert_status "docker repo recovers transaction fault $repo_kind" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ transaction_fault installing "$repo_kind"
done
for repo_state in 0 1; do
  for repo_kind in regular matching link dangling directory; do
    assert_status "docker repo creation from flag $repo_state refuses $repo_kind collision on repeat" 0 \
      bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ creation_collision "$repo_state" "$repo_kind"
  done
done
for repo_kind in short long nonhex uppercase empty; do
  assert_status "docker repo marker parser rejects $repo_kind hash" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ invalid_hash installed "$repo_kind"
done
for repo_kind in hash query; do
  assert_status "docker repo privileged witness $repo_kind failure preserves intent" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ privileged_failure installing "$repo_kind"
done
for repo_kind in check verify; do
  assert_status "docker repo unowned installed state fails $repo_kind" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ unowned_health installed "$repo_kind"
done
for repo_kind in corruption copy_error; do
  assert_status "docker repo candidate $repo_kind cannot record pending authority" 0 \
    bash -c "$PRE; $MOD_READY; $REPO_PRE; repo_case \"\$@\"" _ candidate_failure installing "$repo_kind"
done

assert_status "docker repo source staging cleanup failure stops downstream work and recovers" 0 \
  bash -c "$PRE; $MOD_READY; $REPO_PRE"'
    repo_seed installed 1 "$H0" || exit 1
    command cp "$HOME/source/1.repo" "$REPO_SOURCE" || exit 1
    rm() {
      local arg
      for arg in "$@"; do
        if [ "${arg%/*}" = "$TMPDIR" ] && [ -d "$arg" ] && [ ! -L "$arg" ]; then
          case "${arg##*/}" in
            atlas-docker-source.*)
              printf "%s\n" "$arg" > "$HOME/source-cleanup.hit"
              return 1
              ;;
          esac
        fi
      done
      command rm "$@"
    }
    install_rc=0
    module::install > "$HOME/source-cleanup.output" 2>&1 || install_rc=$?
    [ -s "$HOME/source-cleanup.hit" ] || exit 1
    [ "$install_rc" -ne 0 ] || exit 1
    IFS= read -r failed_stage < "$HOME/source-cleanup.hit" || exit 1
    [ "${failed_stage%/*}" = "$TMPDIR" ] && [ -d "$failed_stage" ] && [ ! -L "$failed_stage" ] || exit 1
    grep -qF "$failed_stage" "$HOME/source-cleanup.output" || exit 1
    grep -qi "temporary Docker repository source" "$HOME/source-cleanup.output" || exit 1
    grep -q "fix:" "$HOME/source-cleanup.output" || exit 1
    grep -q "re-run" "$HOME/source-cleanup.output" || exit 1
    [ ! -s "$DNF_LOG" ] && [ ! -s "$RPMKEYS_LOG" ] || exit 1
    if grep -Eq "^(enable|disable) --now docker.service$" "$SYSTEMCTL_LOG"; then exit 1; fi
    cmp -s "$(_docker_repo_file)" "$HOME/source/1.repo" || exit 1
    grep -qxF state=installing "$(_docker_marker)" || exit 1
    grep -qxF repo_created=1 "$(_docker_marker)" || exit 1
    grep -qxF "repo_sha256=$H1" "$(_docker_marker)" || exit 1
    if grep -q "^repo_pending_" "$(_docker_marker)"; then exit 1; fi
    unset -f rm
    command rm -rf -- "$failed_stage" || exit 1
    repo_success || exit 1
  '
