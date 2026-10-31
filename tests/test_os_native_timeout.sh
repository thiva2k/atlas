#!/usr/bin/env bash
# Exercise actual process termination, not a mock returning timeout's status.
_os_native_timeout_fixture() (
  set -uo pipefail
  source "$ATLAS_ROOT/internal/os.sh"
  local timeout_t worker='' child='' group='' tick expired=0 status
  timeout_t=$(mktemp -d /tmp/atlas-native-timeout.XXXXXX) || exit 99
  _native_timeout_cleanup() {
    if [ -r "$timeout_t/pids" ]; then
      read -r child group < "$timeout_t/pids" || true
      if [[ $group =~ ^[0-9]+$ ]] && [ "$group" -gt 1 ] && [ "$group" != "$$" ] && [ "$group" != "$BASHPID" ]; then
        kill -KILL -- "-$group" 2>/dev/null || true
      fi
    fi
    if [ -n "$worker" ]; then kill -KILL "$worker" 2>/dev/null || true; wait "$worker" 2>/dev/null || true; fi
    command rm -rf -- "$timeout_t"
  }
  trap _native_timeout_cleanup EXIT
  mkdir -p "$timeout_t/bin" "$timeout_t/capture" || exit 99
  export TMPDIR="$timeout_t/capture" NATIVE_QUERY_PIDFILE="$timeout_t/pids"
  export PATH="$timeout_t/bin:$PATH"
  printf database > "$timeout_t/db"
  cat > "$timeout_t/bin/rpm" <<'COMMAND'
#!/usr/bin/env bash
trap '' TERM
printf '%s %s\n' "$$" "$PPID" > "$NATIVE_QUERY_PIDFILE"
printf 'partial query output\n'
while :; do sleep 1; done
COMMAND
  chmod +x "$timeout_t/bin/rpm" || exit 99
  os::platform_detect() { printf 'fedora\t44\tx86_64\tmutable\n'; }
  _os_native_database_file() { printf '%s/db\n' "$timeout_t"; }
  (
    trap 'printf fired > "$timeout_t/module-trap"' EXIT
    before=$(trap -p EXIT)
    if os::native_pkg_probe bash > "$timeout_t/stdout"; then status=0; else status=$?; fi
    [ "$(trap -p EXIT)" = "$before" ] || exit 98
    printf '%s\n' "$status" > "$timeout_t/result"
  ) &
  worker=$!
  # The fixture watchdog also bounds RED against the old TERM-only timeout.
  for ((tick=0; tick<20; tick++)); do
    [ ! -e "$timeout_t/result" ] || break
    sleep 1
  done
  if [ ! -e "$timeout_t/result" ]; then expired=1; _native_timeout_cleanup; trap - EXIT; exit 1; fi
  wait "$worker" || exit 1
  worker=''
  [ "$(cat "$timeout_t/result")" = 2 ] && [ ! -s "$timeout_t/stdout" ] && [ -s "$timeout_t/module-trap" ] || exit 1
  ! compgen -G "$timeout_t/capture/atlas-native.*" >/dev/null || exit 1
  read -r child group < "$timeout_t/pids" || exit 1
  # No query may still be executing. A killed orphan can briefly await the
  # container's init reaper; zombie state is terminated, not a live query.
  status=$(ps -o stat= -p "$child" 2>/dev/null) || status=''
  case "$status" in ''|Z*) ;; *) exit 1 ;; esac
)
assert_status 'native timeout terminates a TERM-ignoring query and cleans capture' 0 _os_native_timeout_fixture
