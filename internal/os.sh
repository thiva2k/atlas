#!/usr/bin/env bash
[ -n "${ATLAS_OS_SH:-}" ] && return 0; ATLAS_OS_SH=1

os::has_cmd() { command -v "$1" >/dev/null 2>&1; }

# --- RPM query cache (RFC-0028) ----------------------------------------------
# Memoises `rpm -q` presence for the life of the module subshell the runner
# spawns. Inherently per-invocation and per-module (a subshell cannot outlive the
# atlas process; a `( … )` inherits only a copy of this map). Populated ONLY
# inside module subshells — never from the atlas parent process, or a stale entry
# would be inherited by every later module subshell.
declare -gA _OS_PKG_INSTALLED=()   # pkg name -> "0" installed / "1" not

# Is an RPM package installed? Same exit-code contract as `rpm -q "$1" >/dev/null`.
os::pkg_installed() {
  local pkg="$1"
  if [ -z "${_OS_PKG_INSTALLED[$pkg]+x}" ]; then
    local rc=0; rpm -q "$pkg" >/dev/null 2>&1 || rc=1
    _OS_PKG_INSTALLED[$pkg]="$rc"
  fi
  return "${_OS_PKG_INSTALLED[$pkg]}"
}

# Which package owns a path? Prints the owning package (empty when unowned) and
# returns 0 iff owned — the contract callers use via `o="$(os::pkg_owner "$p")"`.
# NOT memoised: callers invoke it in command substitution, whose child subshell
# would discard any cache write (RFC-0028 §5.4).
os::pkg_owner() {
  local owner; owner="$(rpm -qf "$1" 2>/dev/null)" || owner=""
  printf '%s\n' "$owner"
  [ -n "$owner" ]
}

# Drop the presence cache. Called after any package-state mutation.
os::pkg_cache_flush() { _OS_PKG_INSTALLED=(); _OS_NATIVE_PKG_INSTALLED=(); }

os::require_cmd() {
  os::has_cmd "$1" && return 0
  die "$ATLAS_EXIT_UNSUPPORTED" \
    "required command not found: $1" \
    "Atlas needs '$1' on PATH to continue" \
    "install '$1' and re-run"
}

os::is_fedora() {
  [ -r /etc/os-release ] || return 1
  grep -qi '^ID=fedora$' /etc/os-release
}

os::is_root() { [ "$(id -u)" -eq 0 ]; }

# Install one or more packages via dnf. Idempotent (dnf is a no-op for
# already-installed packages). Uses sudo only when not already root.
os::dnf_install() {
  [ "$#" -gt 0 ] || return 0
  os::require_cmd dnf
  local sudo=""
  os::is_root || sudo="sudo"
  log::info "installing packages: $*"
  local rc=0
  $sudo dnf install -y "$@" || rc=1
  # Packages may have changed even when dnf exits non-zero (e.g. a post-
  # transaction scriptlet fails after the packages are on disk), so flush the
  # presence cache unconditionally, before evaluating rc (RFC-0028 §5.2).
  os::pkg_cache_flush
  if [ "$rc" -ne 0 ]; then
    log::error "dnf install failed: $*"
    return 1
  fi
}

# flatpak install placeholder (promoted when the first flatpak module lands).
os::flatpak_install() { log::info "would flatpak install: $*"; }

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

# --- Native package boundary (RFC-0039) ------------------------------------
# Like the legacy map, populated only inside module hook subshells. Never cache
# errors, inventories, owner queries or backend-health decisions.
declare -gA _OS_NATIVE_PKG_INSTALLED=()

_os_native_database_file() {
  case "$1" in rpm) printf '/usr/lib/sysimage/rpm/rpmdb.sqlite\n' ;; dpkg) printf '/var/lib/dpkg/status\n' ;; *) return 2 ;; esac
}
_os_native_name_valid() {
  local LC_ALL=C name="$2"
  [ "${#name}" -le 255 ] || return 1
  case "$1" in
    rpm) [[ $name =~ ^[A-Za-z0-9][A-Za-z0-9+._-]*$ ]] ;;
    dpkg)
      [[ $name =~ ^[a-z0-9][a-z0-9+.-]+(:[a-z0-9][a-z0-9-]*)?$ ]] || return 1
      case "$name" in *:any|*:native) return 1 ;; esac ;;
    *) return 1 ;;
  esac
}

# Caller supplies local _native_out, _native_err and _native_rc variables.
# Preserve trailing newlines and reject NUL before Bash can discard it. All
# temporary files are removed explicitly; module EXIT traps are untouched.
_os_native_capture() {
  local capture_dir capture_rc=0 capture_out capture_err stream bytes nul_free_bytes
  local capture_limit="$1"; shift
  case "$capture_limit" in 8388608|67108864) ;; *) return 2 ;; esac
  capture_dir=$(mktemp -d "${TMPDIR:-/tmp}/atlas-native.XXXXXX") || return 2
  (
    set +o posix
    ulimit -c 0 || exit 125
    # Keep the limit, but report EFBIG as a query error rather than crash a
    # child into the workstation crash collector. The caller's trap is unchanged.
    trap '' XFSZ || exit 125
    ulimit -f "$((capture_limit / 1024))" || exit 125 # 1024-byte blocks, including POSIX callers.
    LC_ALL=C timeout --kill-after=2s 15s "$@"
  ) > "$capture_dir/out" 2> "$capture_dir/err" || capture_rc=$?
  local valid=0
  for stream in out err; do
    bytes=$(stat -c %s -- "$capture_dir/$stream") || { valid=2; break; }
    # At the ceiling, a query may have swallowed the error after truncation.
    [[ $bytes =~ ^[0-9]+$ ]] && [ "$bytes" -lt "$capture_limit" ] || { valid=2; break; }
    nul_free_bytes=$(set -o pipefail; tr -d '\000' < "$capture_dir/$stream" | wc -c) || { valid=2; break; }
    [[ $nul_free_bytes =~ ^[0-9]+$ ]] && [ "$nul_free_bytes" -eq "$bytes" ] || { valid=2; break; }
  done
  if [ "$valid" -eq 0 ]; then
    capture_out=$(cat -- "$capture_dir/out" || exit 1; printf '.') || valid=2
    capture_err=$(cat -- "$capture_dir/err" || exit 1; printf '.') || valid=2
  fi
  rm -rf -- "$capture_dir" || return 2
  [ "$valid" -eq 0 ] || return 2
  _native_out=${capture_out%.}; _native_err=${capture_err%.}; _native_rc=$capture_rc
  return 0
}

# Caller supplies local platform/backend fields; no package cache is populated.
_os_native_select() {
  local identity
  identity=$(os::platform_detect) || return 2
  [[ $identity =~ ^(fedora|debian|ubuntu)$'\t'[a-z0-9][a-z0-9._-]*$'\t'[a-z0-9][a-z0-9._-]*$'\t'mutable$ ]] || return 2
  _native_platform=${identity//$'\t'/:}
  case "$identity" in fedora$'\t'*) _native_backend=rpm ;; *) _native_backend=dpkg ;; esac
}
_os_native_prereqs() {
  local database query=rpm
  [ "$_native_backend" = rpm ] || query=dpkg-query
  os::has_cmd "$query" && os::has_cmd timeout || return 2
  database=$(_os_native_database_file "$_native_backend") || return 2
  [ -f "$database" ] && [ -r "$database" ] && [ -s "$database" ] || return 2
  if [ "$_native_backend" = dpkg ]; then
    [ -z "${DPKG_ROOT:-}" ] && [ -z "${DPKG_ADMINDIR:-}" ] && [ -z "${APT_CONFIG:-}" ] || return 2
    os::has_cmd dpkg || return 2
  fi
}

# Caller supplies local associative _native_records and _native_arch fields.
# RPM records map NAME.ARCH to 0; dpkg records map binary identity to status.
_os_native_inventory() {
  local line pkg arch state flag value rows=0 existing
  if [ "$_native_backend" = rpm ]; then
    _os_native_capture 8388608 rpm -qa --qf '%{NAME}\t%{ARCH}\n' || return 2
  else
    _os_native_capture 8388608 dpkg --print-architecture || return 2
    [ "$_native_rc" -eq 0 ] && [ -z "$_native_err" ] || return 2
    [[ $_native_out =~ ^[a-z0-9][a-z0-9-]*$'\n'$ ]] || return 2
    _native_arch=${_native_out%$'\n'}
    _os_native_capture 8388608 dpkg-query -W '-f=${binary:Package}\t${Architecture}\t${db:Status-Status}\t${db:Status-Eflag}\n' || return 2
  fi
  [ "$_native_rc" -eq 0 ] && [ -z "$_native_err" ] && [ -n "$_native_out" ] && [[ $_native_out = *$'\n' ]] || return 2
  while IFS= read -r line; do
    rows=$((rows + 1))
    [ "$rows" -le 100000 ] && [ "${#line}" -le 4096 ] || return 2
    if [ "$_native_backend" = rpm ]; then
      [[ $line =~ ^([^$'\t']+)$'\t'([^$'\t']+)$ ]] || return 2
      pkg=${BASH_REMATCH[1]}; arch=${BASH_REMATCH[2]}
      _os_native_name_valid rpm "$pkg" || return 2
      # RPM signing-key pseudo-packages legitimately have no architecture.
      [[ $arch =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]] || [ "$pkg:$arch" = 'gpg-pubkey:(none)' ] || return 2
      _native_records["$pkg.$arch"]=0 # Multiple versions/architectures establish presence.
    else
      [[ $line =~ ^([^$'\t']+)$'\t'([^$'\t']+)$'\t'([^$'\t']+)$'\t'([^$'\t']+)$ ]] || return 2
      pkg=${BASH_REMATCH[1]}; arch=${BASH_REMATCH[2]}; state=${BASH_REMATCH[3]}; flag=${BASH_REMATCH[4]}
      _os_native_name_valid dpkg "$pkg" && [[ $arch =~ ^[a-z0-9][a-z0-9-]*$ ]] || return 2
      case "$pkg" in *:*) [ "${pkg##*:}" = "$arch" ] || return 2 ;; esac
      case "$state" in
        installed) value=0 ;;
        not-installed|config-files) value=1 ;;
        unpacked|half-installed|half-configured|triggers-awaited|triggers-pending) value=2 ;;
        *) return 2 ;;
      esac
      case "$flag" in ok) ;; reinstreq) value=2 ;; *) return 2 ;; esac
      existing=${_native_records[$pkg]-}
      [ -z "$existing" ] || [ "$existing" = "$value:$arch" ] || return 2
      _native_records["$pkg"]="$value:$arch"
    fi
  done <<< "${_native_out%$'\n'}"
}

os::native_pkg_probe() {
  [ "$#" -eq 1 ] || return 2
  local LC_ALL=C
  local _native_platform _native_backend _native_out _native_err _native_rc _native_arch
  local name="$1" key record pkg arch value result=1 found=0
  local -A _native_records=()
  _os_native_select && _os_native_name_valid "$_native_backend" "$name" && _os_native_prereqs || return 2
  key="$_native_platform:$name"
  if [ -n "${_OS_NATIVE_PKG_INSTALLED[$key]+x}" ]; then return "${_OS_NATIVE_PKG_INSTALLED[$key]}"; fi
  _os_native_inventory || return 2
  for record in "${!_native_records[@]}"; do
    if [ "$_native_backend" = rpm ]; then
      [ "${record%.*}" != "$name" ] || result=0
    else
      pkg=${record%%:*}; arch=${_native_records[$record]#*:}; value=${_native_records[$record]%%:*}
      if [[ $name = *:* ]]; then
        [ "$pkg" = "${name%:*}" ] && [ "$arch" = "${name##*:}" ] || continue
      else
        [ "$pkg" = "$name" ] && { [ "$arch" = "$_native_arch" ] || [ "$arch" = all ]; } || continue
      fi
      if [ "$found" -eq 1 ] && [ "$result" != "$value" ]; then return 2; fi
      found=1; result=$value
    fi
  done
  [ "$result" -ne 2 ] || return 2
  _OS_NATIVE_PKG_INSTALLED["$key"]=$result
  return "$result"
}

os::native_pkg_owner() {
  [ "$#" -eq 1 ] || return 2
  local LC_ALL=C path="$1" _native_platform _native_backend _native_out _native_err _native_rc _native_arch
  local line pkg arch rows=0
  local -A _native_records=()
  [[ $path = /* && ${#path} -le 4096 && $path != *[[:cntrl:]]* ]] || return 2
  case "$path" in *\**|*\?*|*\[*|*\]*|*\\*) return 2 ;; esac
  _os_native_select && _os_native_prereqs && _os_native_inventory || return 2
  if [ "$_native_backend" = rpm ]; then
    _os_native_capture 8388608 rpm -qf "$path" --qf '%{NAME}\t%{ARCH}\n' || return 2
    if [ "$_native_rc" -eq 1 ] && [ -z "$_native_err" ] && [ "$_native_out" = "file $path is not owned by any package"$'\n' ]; then
      # A damaged filename index can report clean absence while header file
      # lists still contain the path. Inspect those only for this negative case.
      _os_native_capture 67108864 rpm -qa --qf '[%{INSTFILENAMES}\n]' || return 2
      [ "$_native_rc" -eq 0 ] && [ -z "$_native_err" ] && [ -n "$_native_out" ] && [[ $_native_out = *$'\n' ]] || return 2
      while IFS= read -r line; do
        rows=$((rows + 1))
        [[ $rows -le 1000000 && ${#line} -le 4096 && $line = /* && $line != *[[:cntrl:]]* ]] || return 2
        [ "$line" != "$path" ] || return 2
      done <<< "${_native_out%$'\n'}"
      return 1
    fi
    [ "$_native_rc" -eq 0 ] && [ -z "$_native_err" ] || return 2
    [[ $_native_out =~ ^([^$'\t\n']+)$'\t'([^$'\t\n']+)$'\n'$ ]] || return 2
    pkg=${BASH_REMATCH[1]}; arch=${BASH_REMATCH[2]}
    _os_native_name_valid rpm "$pkg" && [[ $arch =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]] || return 2
    [ "${_native_records[$pkg.$arch]-}" = 0 ] || return 2
    printf '%s.%s\n' "$pkg" "$arch"
  else
    _os_native_capture 8388608 dpkg-query -S "$path" || return 2
    if [ "$_native_rc" -eq 1 ] && [ -z "$_native_out" ] && [ "$_native_err" = "dpkg-query: no path found matching pattern $path"$'\n' ]; then return 1; fi
    [ "$_native_rc" -eq 0 ] && [ -z "$_native_err" ] && [[ $_native_out = *$'\n' ]] || return 2
    line=${_native_out%$'\n'}
    [[ $line != *$'\n'* && $line = *': '* ]] || return 2
    pkg=${line%%: *}
    [ "${line#*: }" = "$path" ] && _os_native_name_valid dpkg "$pkg" || return 2
    [[ ${_native_records[$pkg]-} = 0:* ]] || return 2
    printf '%s\n' "$pkg"
  fi
}

os::native_pkg_install() {
  [ "$#" -gt 0 ] || return 2
  local LC_ALL=C
  local _native_platform _native_backend name rc=0 manager
  local -a argv=()
  # Reject invalid input before touching either backend or cached state.
  for name in "$@"; do
    _os_native_name_valid rpm "$name" || _os_native_name_valid dpkg "$name" || return 2
  done
  if ! _os_native_select; then
    os::pkg_cache_flush
    log::error "cannot install packages: this computer's Linux platform could not be verified; check the supported platforms and native package tools before retrying"
    return 2
  fi
  for name in "$@"; do _os_native_name_valid "$_native_backend" "$name" || return 2; done
  os::pkg_cache_flush
  if ! _os_native_prereqs; then
    log::error "cannot install packages on '$_native_platform': native package tools or database are unavailable; restore the system package manager and retry"
    return 2
  fi
  case "$_native_backend" in rpm) manager=dnf ;; *) manager=apt-get ;; esac
  os::has_cmd "$manager" || { log::error "required package manager '$manager' is unavailable; restore it before retrying"; return 2; }
  if ! os::is_root; then
    os::has_cmd sudo || { log::error "sudo is unavailable; install it or run with the required administrator privileges"; return 2; }
    argv=(sudo)
  fi
  argv+=("$manager" install -y "$@")
  log::info "installing packages on '$_native_platform': $*"
  "${argv[@]}" >&2 || rc=$?
  os::pkg_cache_flush
  if [ "$rc" -ne 0 ]; then
    log::error "package installation failed on '$_native_platform': $*; inspect the package-manager diagnostics, resolve the reported problem and retry"
    return 2
  fi
  return 0
}
