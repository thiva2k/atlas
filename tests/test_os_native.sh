#!/usr/bin/env bash
# External command fixtures exercise real capture/timeout, never host packages.
_os_native_fixture() (
  set -uo pipefail
  source "$ATLAS_ROOT/internal/log.sh"
  source "$ATLAS_ROOT/internal/os.sh"
  local native_version=44 native_missing='' native_t scenario="$1" backend="${2:-rpm}" expected=2 output='' status=0 name=bash path='/usr/bin/bash'
  native_t=$(mktemp -d /tmp/atlas-native-test.XXXXXX) || exit 99
  trap 'command rm -rf -- "$native_t"' EXIT
  mkdir -p "$native_t/bin" "$native_t/info" || exit 99
  export NATIVE_FIXTURE="$native_t" NATIVE_BACKEND="$backend"
  export PATH="$native_t/bin:$PATH"
  unset DPKG_ROOT DPKG_ADMINDIR APT_CONFIG
  printf database > "$native_t/db"
  printf 'bash\tx86_64\n' > "$native_t/inventory"
  printf 'bash\tx86_64\n' > "$native_t/owner"
  printf '/usr/bin/bash\n' > "$native_t/info/bash.list"
  : > "$native_t/stderr"; : > "$native_t/owner_stderr"; : > "$native_t/calls"; : > "$native_t/actions"
  printf 0 > "$native_t/rc"; printf 0 > "$native_t/owner_rc"; printf 0 > "$native_t/install_rc"
  cat > "$native_t/bin/query" <<'COMMAND'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$NATIVE_FIXTURE/calls"
case "$1" in
  --print-architecture) printf 'amd64\n'; exit 0 ;;
  -qa|-W)
    if [ "${3:-}" = '[%{INSTFILENAMES}\n]' ]; then
      if [ -e "$NATIVE_FIXTURE/header_files" ]; then cat "$NATIVE_FIXTURE/header_files"; else printf '/usr/bin/other\n'; fi
      exit 0
    fi
    cat "$NATIVE_FIXTURE/inventory" ;;
  -qf|-S)
    if [ "$1" = -S ] && { [ ! -d "$NATIVE_FIXTURE/info" ] || [ ! -f "$NATIVE_FIXTURE/info/bash.list" ]; } && ! grep -q '^libc6:' "$NATIVE_FIXTURE/owner"; then
      printf "dpkg-query: warning: files list file missing\n" >&2
      printf 'dpkg-query: no path found matching pattern %s\n' "$2" >&2
      exit 1
    fi
    cat "$NATIVE_FIXTURE/owner"; cat "$NATIVE_FIXTURE/owner_stderr" >&2; exit "$(cat "$NATIVE_FIXTURE/owner_rc")" ;;
  -q) grep -q '^bash' "$NATIVE_FIXTURE/inventory"; exit $? ;;
  *) exit 99 ;;
esac
cat "$NATIVE_FIXTURE/stderr" >&2
exit "$(cat "$NATIVE_FIXTURE/rc")"
COMMAND
  cat > "$native_t/bin/install" <<'COMMAND'
#!/usr/bin/env bash
printf '%s\n' "$0" "$@" >> "$NATIVE_FIXTURE/actions"
printf chatter
if [ "$NATIVE_BACKEND" = rpm ]; then printf 'bash\tx86_64\n'; else printf 'bash\tamd64\tinstalled\tok\n'; fi > "$NATIVE_FIXTURE/inventory"
exit "$(cat "$NATIVE_FIXTURE/install_rc")"
COMMAND
  cat > "$native_t/bin/sudo" <<'COMMAND'
#!/usr/bin/env bash
printf 'sudo\n' >> "$NATIVE_FIXTURE/actions"
[ ! -e "$NATIVE_FIXTURE/deny" ] || exit 1
exec "$@"
COMMAND
  chmod +x "$native_t/bin/"* || exit 99
  ln -s query "$native_t/bin/rpm"; ln -s query "$native_t/bin/dpkg-query"; ln -s query "$native_t/bin/dpkg"
  ln -s install "$native_t/bin/dnf"; ln -s install "$native_t/bin/apt-get"
  _os_native_database_file() { printf '%s/db\n' "$native_t"; }
  _os_native_info_dir() { printf '%s/info\n' "$native_t"; }
  os::platform_detect() {
    [ ! -e "$native_t/unknown" ] || return 1
    if [ "$backend" = rpm ]; then printf 'fedora\t%s\tx86_64\tmutable\n' "$native_version"; else printf 'debian\t13\tx86_64\tmutable\n'; fi
  }
  os::has_cmd() { [ "$1" != "$native_missing" ] && command -v "$1" >/dev/null 2>&1; }
  os::is_root() { [ ! -e "$native_t/nonroot" ]; }
  if [ "$backend" = dpkg ]; then
    printf 'bash\tamd64\tinstalled\tok\n' > "$native_t/inventory"
    printf '%s\n' 'bash: /usr/bin/bash' > "$native_t/owner"
  fi
  case "$scenario" in
    cache_*|arity_*) expected=0 ;;
    present|memo_present) expected=0 ;;
    absent|memo_absent) name=absent; expected=1 ;;
    prefix) name=bas; expected=1 ;;
    duplicate) cat "$native_t/inventory" >> "$native_t/dup"; cat "$native_t/dup" >> "$native_t/inventory"; expected=0 ;;
    wrong_arch) printf 'libc6:arm64\tarm64\tinstalled\tok\n' > "$native_t/inventory"; name=libc6; expected=1 ;;
    qualified_native) name=bash:amd64; expected=0 ;;
    qualified) printf 'libc6:arm64\tarm64\tinstalled\tok\n' > "$native_t/inventory"; name=libc6:arm64; expected=0 ;;
    all_arch) printf 'base-files\tall\tinstalled\tok\n' > "$native_t/inventory"; name=base-files; expected=0 ;;
    dpkg_state_*) printf 'bash\tamd64\t%s\tok\n' "${scenario#dpkg_state_}" > "$native_t/inventory"; case "$scenario" in *not-installed|*config-files) expected=1 ;; esac ;;
    reinstreq) printf 'bash\tamd64\tinstalled\treinstreq\n' > "$native_t/inventory" ;;
    unrelated_state) printf 'bash\tamd64\tinstalled\tok\nother\tamd64\tunpacked\tok\n' > "$native_t/inventory"; expected=0 ;;
    native_foreign) printf 'libc6:arm64\tarm64\tinstalled\tok\nlibc6:amd64\tamd64\tinstalled\tok\n' > "$native_t/inventory"; name=libc6; expected=0 ;;
    qualified_wrong) name=bash:arm64; expected=1 ;;
    rpm_key_present|rpm_key_absent|rpm_key_probe|rpm_key_duplicate)
      printf 'bash\tx86_64\ngpg-pubkey\t(none)\n' > "$native_t/inventory"
      expected=0
      case "$scenario" in
        rpm_key_absent) name=absent; expected=1 ;;
        rpm_key_probe) name=gpg-pubkey ;;
        rpm_key_duplicate) printf 'gpg-pubkey\t(none)\n' >> "$native_t/inventory"; name=gpg-pubkey ;;
      esac ;;
    rpm_other_none) printf 'bash\tx86_64\nother\t(none)\n' > "$native_t/inventory" ;;
    rpm_key_bad_arch) printf 'bash\tx86_64\ngpg-pubkey\t(none)extra\n' > "$native_t/inventory" ;;
    rpm_literal_dot) printf 'bash.x86_64\tnoarch\n' > "$native_t/inventory"; name=bash.x86_64; expected=0 ;;
    rpm_multiple_arch) printf 'bash\tx86_64\nbash\ti686\n' > "$native_t/inventory"; expected=0 ;;
    package_row_limit) for ((n=0; n<100001; n++)); do printf 'bash\tx86_64\n'; done > "$native_t/inventory" ;;
    conflicting) printf 'bash\tamd64\tinstalled\tok\nbash\tamd64\tconfig-files\tok\n' > "$native_t/inventory" ;;
    malformed) printf 'bad record\n' > "$native_t/inventory" ;;
    extra_fields) printf 'bash\tx86_64\textra\n' > "$native_t/inventory" ;;
    truncated) printf 'bash\tx86_64' > "$native_t/inventory" ;;
    nul) printf 'bash\tx86_64\000\n' > "$native_t/inventory" ;;
    empty) : > "$native_t/inventory" ;;
    stderr) printf warning > "$native_t/stderr" ;;
    rc1|rc2|rc126|rc127|signal|timeout) case "$scenario" in signal) printf 143 > "$native_t/rc" ;; timeout) printf 124 > "$native_t/rc" ;; *) printf '%s' "${scenario#rc}" > "$native_t/rc" ;; esac ;;
    missing_db) rm "$native_t/db" ;;
    empty_db) : > "$native_t/db" ;;
    unknown) : > "$native_t/unknown" ;;
    bad_name) name='--all' ;;
    glob_name) name='bash*' ;;
    space_name) name='bad name' ;;
    version_name) name='bash=5' ;;
    path_name) name='/bin/bash' ;;
    selector_name) name='bash:any' ;;
    newline_name) name=$'bash\nother' ;;
    long_name) printf -v name '%0256d' 0 ;;
    owner_*)
      case "$scenario" in
        owner_unique) expected=0 ;;
        owner_key_inventory)
          printf 'bash\tx86_64\ngpg-pubkey\t(none)\n' > "$native_t/inventory"; expected=0 ;;
        owner_key_pseudo)
          printf 'bash\tx86_64\ngpg-pubkey\t(none)\n' > "$native_t/inventory"
          printf 'gpg-pubkey\t(none)\n' > "$native_t/owner" ;;
        owner_owned_alias) path='/bin/bash'; expected=0 ;;
        owner_different_diagnostic) path='/usr/bin/../bin/bash'; printf 1 > "$native_t/owner_rc"; printf 'file /usr/bin/bash is not owned by any package\n' > "$native_t/owner" ;;
        owner_unowned_symlink)
          path="$native_t/link-to-bash"; ln -s /usr/bin/bash "$path"
          printf 1 > "$native_t/owner_rc"; printf 'file %s is not owned by any package\n' "$path" > "$native_t/owner"; expected=1 ;;
        owner_space_colon) path='/usr/a b:c'; if [ "$backend" = dpkg ]; then printf 'bash: %s\n' "$path" > "$native_t/owner"; fi; expected=0 ;;
        owner_qualified) printf 'libc6:amd64\tamd64\tinstalled\tok\n' > "$native_t/inventory"; printf 'libc6:amd64: /usr/bin/bash\n' > "$native_t/owner"; printf '/usr/bin/bash\n' > "$native_t/info/libc6:amd64.list"; expected=0 ;;
        owner_absent|owner_index_missing|owner_many_files) printf 1 > "$native_t/owner_rc"; if [ "$backend" = rpm ]; then printf 'file %s is not owned by any package\n' "$path" > "$native_t/owner"; else : > "$native_t/owner"; printf 'dpkg-query: no path found matching pattern %s\n' "$path" > "$native_t/owner_stderr"; fi; expected=1
          case "$scenario" in
            owner_index_missing) printf '/usr/bin/bash\n' > "$native_t/header_files"; expected=2 ;;
            owner_many_files) for ((n=0; n<100001; n++)); do printf '/file/%s\n' "$n"; done > "$native_t/header_files" ;;
          esac ;;
        owner_unhealthy) printf 'bash\tamd64\tunpacked\tok\n' > "$native_t/inventory" ;;
        owner_diversion) printf 'local diversion from: /usr/bin/bash\nlocal diversion to: /other\n' > "$native_t/owner" ;;
        owner_nul) printf 'bash\000: /usr/bin/bash\n' > "$native_t/owner" ;;
        owner_error) printf 1 > "$native_t/owner_rc"; printf 'database error\n' > "$native_t/owner_stderr" ;;
        owner_multi) cat "$native_t/owner" > "$native_t/dup"; cat "$native_t/dup" >> "$native_t/owner" ;;
        owner_comma) printf 'bash, base-files: /usr/bin/bash\n' > "$native_t/owner" ;;
        owner_wrongpath) printf 'bash: /other\n' > "$native_t/owner" ;;
        owner_glob) path='/usr/*' ;;
        owner_relative) path=usr/bin/bash ;;
        owner_missing_info) rm -rf "$native_t/info" ;;
        owner_missing_list) rm "$native_t/info/bash.list" ;;
        owner_long) printf -v path '/%04096d' 0 ;;
        *) exit 99 ;;
      esac ;;
    install_*)
      expected=0
      case "$scenario" in
        install_root|install_quoted) ;;
        install_missing_db) rm "$native_t/db"; expected=2 ;;
        install_nonroot) : > "$native_t/nonroot" ;;
        install_missing_manager) if [ "$backend" = rpm ]; then native_missing=dnf; else native_missing=apt-get; fi; expected=2 ;;
        install_missing_sudo) : > "$native_t/nonroot"; native_missing=sudo; expected=2 ;;
        install_invalid_second) expected=2 ;;
        install_denied) : > "$native_t/nonroot"; : > "$native_t/deny"; expected=2 ;;
        install_failure) printf 1 > "$native_t/install_rc"; expected=2 ;;
        install_bad) name='bash*'; expected=2 ;;
        install_unknown) : > "$native_t/unknown"; expected=2 ;;
        *) exit 99 ;;
      esac ;;
    missing_query) if [ "$backend" = rpm ]; then native_missing=rpm; else native_missing=dpkg-query; fi ;;
    override_root) export DPKG_ROOT=/alternate ;;
    read_failure) cat() { return 1; } ;;
    stat_failure) stat() { return 1; } ;;
    tr_failure) tr() { return 1; } ;;
    missing_cmp) cmp() { return 127; }; expected=0 ;;
    wc_error) wc() { command wc "$@"; return 1; } ;;
    wc_invalid) wc() { printf 'invalid\n'; } ;;
    alloc_failure) mktemp() { return 1; } ;;
    cleanup_failure) rm() { return 1; } ;;
    huge)
      # Prove safe signal disposition before intentionally exceeding the limit.
      local _native_out _native_err _native_rc
      _os_native_capture 8388608 bash -c 'trap -p XFSZ' || exit 1
      [[ $_native_out == "trap -- '' SIGXFSZ"$'\n' ]] || exit 1
      head -c 8388609 /dev/zero | tr '\000' x > "$native_t/inventory" ;;
    longline) head -c 4097 /dev/zero | tr '\000' x > "$native_t/inventory"; printf '\n' >> "$native_t/inventory" ;;
    *) exit 99 ;;
  esac
  case "$scenario" in
    arity_*)
      case "$scenario" in
        arity_probe_none) os::native_pkg_probe >/dev/null; status=$? ;;
        arity_probe_extra) os::native_pkg_probe bash extra >/dev/null; status=$? ;;
        arity_owner_none) os::native_pkg_owner >/dev/null; status=$? ;;
        arity_owner_extra) os::native_pkg_owner /usr/bin/bash /other >/dev/null; status=$? ;;
        arity_install_none) os::native_pkg_install >/dev/null; status=$? ;;
        *) exit 99 ;;
      esac
      [ "$status" = 2 ] && [ ! -s "$native_t/calls" ] && [ ! -s "$native_t/actions" ]; exit $? ;;
    cache_*)
      case "$scenario" in
        cache_error)
          printf 2 > "$native_t/rc"
          os::native_pkg_probe bash >/dev/null; [ "$?" = 2 ] && [ "${#_OS_NATIVE_PKG_INSTALLED[@]}" = 0 ] || exit 1
          printf 0 > "$native_t/rc"
          os::native_pkg_probe bash >/dev/null || exit 1
          [ "$(grep -Ec '^(-qa|-W)' "$native_t/calls")" = 2 ] || exit 1 ;;
        cache_recheck)
          os::native_pkg_probe bash >/dev/null || exit 1
          rm "$native_t/db"
          os::native_pkg_probe bash >/dev/null; [ "$?" = 2 ] || exit 1 ;;
        cache_siblings)
          (os::native_pkg_probe bash && os::native_pkg_probe bash) || exit 1
          (os::native_pkg_probe bash && os::native_pkg_probe bash) || exit 1
          [ "$(grep -Ec '^(-qa|-W)' "$native_t/calls")" = 2 ] && [ "${#_OS_NATIVE_PKG_INSTALLED[@]}" = 0 ] || exit 1 ;;
        cache_legacy_seed)
          _OS_PKG_INSTALLED[bash]=1
          os::native_pkg_probe bash >/dev/null || exit 1 ;;
        cache_owner)
          output=$(os::native_pkg_owner /usr/bin/bash) || exit 1
          output=$(os::native_pkg_owner /usr/bin/bash) || exit 1
          [ "${#_OS_NATIVE_PKG_INSTALLED[@]}" = 0 ] && [ "$(grep -Ec '^(-qa|-W)' "$native_t/calls")" = 2 ] || exit 1 ;;
        cache_platform)
          os::native_pkg_probe bash >/dev/null || exit 1
          native_version=45
          os::native_pkg_probe bash >/dev/null || exit 1
          if [ "$backend" = rpm ]; then [ "$(grep -c '^-qa ' "$native_t/calls")" = 2 ] || exit 1; fi ;;
        cache_success|cache_failure|cache_legacy_install)
          if [ "$backend" = rpm ]; then printf 'other\tx86_64\n'; else printf 'other\tamd64\tinstalled\tok\n'; fi > "$native_t/inventory"
          os::native_pkg_probe bash >/dev/null; [ "$?" = 1 ] || exit 1
          os::pkg_installed bash; [ "$?" = 1 ] || exit 1
          if [ "$scenario" = cache_failure ]; then printf 1 > "$native_t/install_rc"; fi
          if [ "$scenario" = cache_legacy_install ]; then os::dnf_install bash >/dev/null 2>&1; status=$?; else os::native_pkg_install bash >/dev/null 2>&1; status=$?; fi
          if [ "$scenario" = cache_failure ]; then [ "$status" = 2 ] || exit 1; else [ "$status" = 0 ] || exit 1; fi
          [ "${#_OS_PKG_INSTALLED[@]}" = 0 ] && [ "${#_OS_NATIVE_PKG_INSTALLED[@]}" = 0 ] || exit 1
          os::native_pkg_probe bash >/dev/null && os::pkg_installed bash || exit 1 ;;
        *) exit 99 ;;
      esac
      exit 0 ;;
  esac
  case "$scenario" in
    owner_*) if output=$(os::native_pkg_owner "$path"); then status=0; else status=$?; fi ;;
    install_*)
      _OS_PKG_INSTALLED[stale]=0
      if [ "$scenario" = install_invalid_second ]; then
        if os::native_pkg_install "$name" 'bad*' > "$native_t/stdout"; then status=0; else status=$?; fi
      else
        if os::native_pkg_install "$name" > "$native_t/stdout"; then status=0; else status=$?; fi
      fi
      output=$(cat "$native_t/stdout")
      if [[ $scenario != install_bad && $scenario != install_invalid_second ]]; then [ "${#_OS_PKG_INSTALLED[@]}" -eq 0 ] || exit 1; fi
      if [ "$expected" = 0 ]; then [ -s "$native_t/actions" ] || exit 1; fi ;;
    *) if os::native_pkg_probe "$name" > "$native_t/stdout"; then status=0; else status=$?; fi; output=$(cat "$native_t/stdout") ;;
  esac
  if [ "$scenario" = huge ]; then [ "${#_OS_NATIVE_PKG_INSTALLED[@]}" = 0 ] || exit 1; fi
  [ "$status" = "$expected" ] || { printf '%s/%s status=%s expected=%s\n' "$backend" "$scenario" "$status" "$expected"; exit 1; }
  case "$scenario:$status" in
    owner_*:0) if [ "$backend" = rpm ]; then [ "$output" = bash.x86_64 ] || exit 1; elif [ "$scenario" = owner_qualified ]; then [ "$output" = libc6:amd64 ] || exit 1; else [ "$output" = bash ] || exit 1; fi ;;
    *) [ -z "$output" ] || exit 1 ;;
  esac
  case "$scenario" in
    memo_*) os::native_pkg_probe "$name" >/dev/null; status=$?; [ "$status" = "$expected" ] && [ "$(grep -Ec '^(-qa|-W)' "$native_t/calls")" -eq 1 ] || exit 1 ;;
    install_bad|install_unknown|install_invalid_second|install_missing_manager|install_missing_sudo|install_missing_db) [ ! -s "$native_t/actions" ] || exit 1 ;;
    install_nonroot) grep -q '^sudo$' "$native_t/actions" || exit 1 ;;
    install_root) ! grep -q '^sudo$' "$native_t/actions" || exit 1 ;;
  esac
)
for native_backend in rpm dpkg; do
  for native_case in present absent prefix duplicate memo_present memo_absent malformed extra_fields truncated nul empty stderr rc1 rc2 rc126 rc127 signal timeout missing_db empty_db unknown bad_name glob_name space_name version_name path_name selector_name newline_name long_name owner_unique owner_space_colon owner_absent owner_error owner_multi owner_glob owner_relative owner_long install_root install_nonroot install_denied install_missing_manager install_missing_sudo install_missing_db install_invalid_second install_failure install_bad install_unknown alloc_failure cleanup_failure read_failure stat_failure tr_failure missing_cmp wc_error wc_invalid missing_query huge longline; do
    assert_status "native $native_backend $native_case" 0 _os_native_fixture "$native_case" "$native_backend"
  done
done
for native_case in wrong_arch qualified qualified_native qualified_wrong native_foreign unrelated_state all_arch override_root owner_unhealthy owner_diversion owner_nul dpkg_state_not-installed dpkg_state_config-files dpkg_state_unpacked dpkg_state_half-installed dpkg_state_half-configured dpkg_state_triggers-awaited dpkg_state_triggers-pending dpkg_state_unknown reinstreq conflicting owner_qualified owner_comma owner_wrongpath owner_missing_info owner_missing_list; do
  assert_status "native dpkg $native_case" 0 _os_native_fixture "$native_case" dpkg
done

for native_case in rpm_key_present rpm_key_absent rpm_key_probe rpm_key_duplicate rpm_other_none rpm_key_bad_arch owner_key_inventory owner_key_pseudo owner_index_missing owner_many_files owner_owned_alias owner_different_diagnostic owner_unowned_symlink rpm_literal_dot rpm_multiple_arch package_row_limit; do
  assert_status "native rpm $native_case" 0 _os_native_fixture "$native_case" rpm
done

for native_backend in rpm dpkg; do
  for native_case in cache_error cache_recheck cache_siblings cache_legacy_seed cache_owner cache_platform cache_success cache_failure cache_legacy_install arity_probe_none arity_probe_extra arity_owner_none arity_owner_extra arity_install_none; do
    assert_status "native $native_backend $native_case" 0 _os_native_fixture "$native_case" "$native_backend"
  done
done

_os_native_posix_capture_fixture() (
  set -uo pipefail
  source "$ATLAS_ROOT/internal/os.sh"
  local _native_out _native_err _native_rc
  set -o posix
  # Five MiB exceeds a mistaken 8192 * 512-byte limit and fits 8192 * 1024.
  _os_native_capture 8388608 bash -c 'head -c 5242880 /dev/zero | tr "\000" x' || exit 1
  [ "$_native_rc" = 0 ] && [ -z "$_native_err" ] && [ "${#_native_out}" = 5242880 ]
)
assert_status 'native capture uses 1024-byte blocks under POSIX caller' 0 _os_native_posix_capture_fixture

# This regression is safe against the old implementation: it checks signal
# inheritance before any fault injection. No command exceeds a file limit here.
_os_native_xfsz_disposition_fixture() (
  set -uo pipefail
  source "$ATLAS_ROOT/internal/os.sh"
  local _native_out _native_err _native_rc before
  trap ':' XFSZ
  before=$(trap -p XFSZ)
  _os_native_capture 8388608 bash -c 'trap -p XFSZ' || exit 1
  [ "$_native_rc" = 0 ] && [ -z "$_native_err" ] || exit 1
  [[ $_native_out == "trap -- '' SIGXFSZ"$'\n' ]] || exit 1
  [ "$(trap -p XFSZ)" = "$before" ]
)
assert_status 'native capture converts file-size signals to write errors only in its child' 0 _os_native_xfsz_disposition_fixture

_os_native_ceiling_fixture() (
  set -uo pipefail
  source "$ATLAS_ROOT/internal/os.sh"
  local _native_out _native_err _native_rc status=0 stream="$1"
  # Exactly the ceiling does not exceed RLIMIT_FSIZE, even on the old code.
  # It must be rejected: a query can suppress an error after a truncated write.
  if [ "$stream" = out ]; then
    _os_native_capture 8388608 bash -c 'printf "%8388608s" ""' || status=$?
  else
    _os_native_capture 8388608 bash -c 'printf "%8388608s" "" >&2' || status=$?
  fi
  [ "$status" = 2 ]
)
assert_status 'native capture refuses stdout exactly at its truncation ceiling' 0 _os_native_ceiling_fixture out
assert_status 'native capture refuses stderr exactly at its truncation ceiling' 0 _os_native_ceiling_fixture err
