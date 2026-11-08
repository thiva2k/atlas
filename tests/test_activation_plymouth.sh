#!/usr/bin/env bash
# desktop/plymouth activation - RFC-0032 Rev 2
# (reversible, opt-in, privileged switch of the system default plymouth theme).
#
# Mocks model the REAL tool's write order via two temp files + a rebuild counter:
#   CONF       = what plymouthd.conf would say (written by the tool BEFORE any rebuild)
#   INITRAMFS  = what the initramfs actually boots (only a completed -R updates it)
#   REBUILDS   = number of -R rebuilds (asserts write-after-apply, not just CONF)
# The no-arg read never returns empty (prints CONF, i.e. the resolved default).
# A mutating call with no privilege (ROOT_OK!=1 and sudo denied) exits 1 ("must be root").

PRE='
set -euo pipefail
HOME="$(mktemp -d)"; export HOME
trap "rm -rf \"$HOME\"" EXIT
export XDG_CONFIG_HOME="$HOME/config" XDG_CONFIG_DIRS="$HOME/config-dirs"
export XDG_DATA_HOME="$HOME/data" XDG_DATA_DIRS="$HOME/data-dirs" XDG_CACHE_HOME="$HOME/cache"
export XDG_STATE_HOME="$HOME/state" XDG_RUNTIME_DIR="$HOME/runtime" TMPDIR="$HOME/tmp" GNUPGHOME="$HOME/gnupg"
export ATLAS_CONFIG_HOME="$XDG_CONFIG_HOME/atlas"
unset DBUS_SYSTEM_BUS_ADDRESS DBUS_STARTER_ADDRESS DBUS_STARTER_BUS_TYPE DISPLAY WAYLAND_DISPLAY XAUTHORITY SESSION_MANAGER SSH_AUTH_SOCK
export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/no-session-bus"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CONFIG_DIRS" "$XDG_DATA_HOME" "$XDG_DATA_DIRS" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR" "$GNUPGHOME"
chmod 700 "$XDG_RUNTIME_DIR" "$GNUPGHOME"
ATLAS_STATE_DIR="$HOME/.local/state/atlas"; export ATLAS_STATE_DIR
PLYMOUTH_DIR="$HOME/usr/share/plymouth/themes/atlas"; export PLYMOUTH_DIR
source "$ATLAS_ROOT/internal/error.sh"; source "$ATLAS_ROOT/internal/log.sh"; source "$ATLAS_ROOT/internal/os.sh"; source "$ATLAS_ROOT/modules/desktop/plymouth/module.sh"
os::is_fedora() { [ "${FEDORA_OK:-1}" = 1 ]; }
os::is_root() { [ "${ROOT_OK:-1}" = 1 ]; }
_plymouth_theme_dir() { printf "%s\n" "$PLYMOUTH_DIR"; }
# Install-side mocks (RFC-0024/0024a): no real dnf/rpm on the test host.
DNF_LOG="$HOME/dnf.log"; export DNF_LOG
PLUGIN_STATE="$HOME/plugin_installed"; export PLUGIN_STATE
: > "$PLUGIN_STATE"
os::pkg_installed() { [ "$1" = plymouth-plugin-script ] && { [ -e "$PLUGIN_STATE" ]; return; }; return 0; }
os::dnf_install() { printf "%s\n" "$*" >> "$DNF_LOG"; for _p in "$@"; do [ "$_p" = plymouth-plugin-script ] && : > "$PLUGIN_STATE"; done; }
# --- activation mocks --------------------------------------------------------
CONF="$HOME/plymouth-conf"; export CONF; printf bgrt > "$CONF"
INITRAMFS="$HOME/plymouth-initramfs"; export INITRAMFS; printf bgrt > "$INITRAMFS"
REBUILDS="$HOME/rebuild-count"; export REBUILDS; printf 0 > "$REBUILDS"
READ_LOG="$HOME/read.log"; MUTATION_LOG="$HOME/mutation.log"; WRITE_LOG="$HOME/marker-write.log"
READ_MODE=healthy; READ_RESPONSE=; READ_STATUS=0
# ROOT_OK gates os::is_root; SUDO_OK gates the sudo mock (both default to allow).
SUDO_OK="${SUDO_OK:-1}"; export SUDO_OK
_bump_rebuilds() { printf "%s" "$(( $(cat "$REBUILDS") + 1 ))" > "$REBUILDS"; }
plymouth-set-default-theme() {
  # no args -> print current default (resolved from CONF; NEVER empty)
  if [ "$#" -eq 0 ]; then
    printf "read\n" >> "$READ_LOG"
    if [ "$READ_MODE" = fault ]; then printf "%s" "$READ_RESPONSE"; return "$READ_STATUS"; fi
    cat "$CONF"; return 0
  fi
  printf "mutation\n" >> "$MUTATION_LOG"
  # mutating call: requires privilege. Root or an allowed sudo has already unwrapped
  # us; if not root and sudo denied, the module never reaches here — but guard anyway.
  if [ "${ROOT_OK:-1}" != 1 ] && [ "${SUDO_OK:-1}" != 1 ]; then echo "This program must be run as root" >&2; return 1; fi
  local rebuild=0 name=""
  while [ "$#" -gt 0 ]; do case "$1" in -R|--rebuild-initrd) rebuild=1 ;; -r|--reset) name="" ;; -*) ;; *) name="$1" ;; esac; shift; done
  # config write happens first (like the real tool), whether or not rebuild succeeds.
  [ -n "$name" ] && printf "%s" "$name" > "$CONF"
  if [ "$rebuild" = 1 ]; then
    # A deliberately-missing theme fails the rebuild (real tool: "does not exist").
    if [ -n "${MISSING_THEME:-}" ] && [ "$name" = "$MISSING_THEME" ]; then echo "$name does not exist" >&2; return 1; fi
    if [ "${REBUILD_FAIL:-0}" = 1 ]; then echo "initramfs rebuild failed" >&2; return 1; fi
    printf "%s" "$(cat "$CONF")" > "$INITRAMFS"; _bump_rebuilds
  fi
  return 0
}
# sudo mock: -n is the non-interactive probe; otherwise passthrough when allowed.
sudo() { case "$1" in -n) shift; [ "${SUDO_OK:-1}" = 1 ] && { "$@"; } || return 1 ;; *) [ "${SUDO_OK:-1}" = 1 ] && "$@" || return 1 ;; esac; }
ACT() { _plymouth_act_marker; }
RC() { cat "$REBUILDS"; }
'
PRE="${PRE%$'\n'}"

# --- 1. requires installed / requires tool -------------------------------------
assert_status "activate fails when plymouth not installed; no marker, no rebuild" 1 bash -c "$PRE; module::activate >/dev/null 2>&1; [ ! -e \"\$(ACT)\" ]; [ \"\$(RC)\" = 0 ]; exit 1"
assert_status "activate fails when plugin absent (not installed)" 0 bash -c "$PRE; module::install >/dev/null 2>&1; rm -f \"\$PLUGIN_STATE\"; module::activate 2>/dev/null && exit 1; [ ! -e \"\$(ACT)\" ]; [ \"\$(RC)\" = 0 ]"
assert_status "activate fails when plymouth-set-default-theme absent; no marker" 0 bash -c "$PRE; module::install >/dev/null 2>&1; command() { if [ \"\$1\" = -v ] && [ \"\$2\" = plymouth-set-default-theme ]; then return 1; fi; builtin command \"\$@\"; }; module::activate 2>/dev/null && exit 1; [ ! -e \"\$(ACT)\" ]; [ \"\$(RC)\" = 0 ]"

# --- 2. records prior + applies, rebuilds exactly once, active written after -----
assert_status "activate records concrete prior, rebuilds INITRAMFS to atlas once, writes active" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_default_theme=bgrt \"\$(ACT)\"; [ \"\$(cat \"\$INITRAMFS\")\" = atlas ]; [ \"\$(cat \"\$CONF\")\" = atlas ]; [ \"\$(RC)\" = 1 ]"

# --- 3. idempotent active re-activate does NOT rebuild --------------------------
assert_status "second activate under active/atlas is a no-op; REBUILDS unchanged" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; cp \"\$(ACT)\" \"\$HOME/m1\"; module::activate >/dev/null 2>&1; cmp -s \"\$HOME/m1\" \"\$(ACT)\"; grep -qxF state=active \"\$(ACT)\"; [ \"\$(RC)\" = 1 ]"

# --- 4. deactivate restores prior WITH a rebuild -------------------------------
assert_status "deactivate reselects bgrt, rebuilds INITRAMFS, writes inactive, drops prior_*" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$INITRAMFS\")\" = bgrt ]; [ \"\$(cat \"\$CONF\")\" = bgrt ]; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_default_theme \"\$(ACT)\"; [ \"\$(RC)\" = 2 ]; [ -d \"\$PLYMOUTH_DIR\" ]"

# --- 5. prior is always a concrete recorded name (fallback 'text'); restore re-runs -R
assert_status "prior recorded concretely (text), restore re-runs -R text" 0 bash -c "$PRE; printf text > \"\$CONF\"; printf text > \"\$INITRAMFS\"; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; grep -qxF prior_default_theme=text \"\$(ACT)\"; [ \"\$(cat \"\$INITRAMFS\")\" = atlas ]; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$INITRAMFS\")\" = text ]; grep -qxF state=inactive \"\$(ACT)\"; [ \"\$(RC)\" = 2 ]"

# --- 6. refuse-to-clobber: current != atlas under state=active -----------------
assert_status "activate refuses to clobber user drift; prior + REBUILDS untouched" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf spinner > \"\$CONF\"; module::activate 2>/dev/null && exit 1; grep -qxF prior_default_theme=bgrt \"\$(ACT)\"; grep -qxF state=active \"\$(ACT)\"; [ \"\$(cat \"\$CONF\")\" = spinner ]; [ \"\$(RC)\" = 1 ]"
assert_status "deactivate refuses to clobber user drift; state + prior untouched" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf spinner > \"\$CONF\"; module::deactivate 2>/dev/null && exit 1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_default_theme=bgrt \"\$(ACT)\"; [ \"\$(cat \"\$CONF\")\" = spinner ]; [ \"\$(RC)\" = 1 ]"

# --- 7. interrupted-activate re-runs -R atlas (write-once + write-after-apply) ---
# Seed: state=activating, prior=bgrt, CONF=atlas but INITRAMFS still bgrt (tool wrote
# config then died before the rebuild). Resume must reuse bgrt, re-run -R atlas, settle.
assert_status "resumed activating reuses prior, re-runs -R atlas (REBUILDS bumps), settles active" 0 bash -c "$PRE; module::install >/dev/null 2>&1; _plymouth_act_write activating bgrt; printf atlas > \"\$CONF\"; module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_default_theme=bgrt \"\$(ACT)\"; [ \"\$(cat \"\$INITRAMFS\")\" = atlas ]; [ \"\$(RC)\" = 1 ]; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$INITRAMFS\")\" = bgrt ]; [ \"\$(RC)\" = 2 ]"

# --- 8. interrupted-deactivate re-runs -R prior to earn inactive (no no-rebuild) --
# Seed: state=active, prior=bgrt, CONF=bgrt but INITRAMFS still atlas (restore's config
# write landed, rebuild/state write lost). Must re-run -R bgrt, then write inactive.
assert_status "interrupted deactivate re-rebuilds to bgrt then writes inactive (current==prior)" 0 bash -c "$PRE; module::install >/dev/null 2>&1; _plymouth_act_write active bgrt; printf bgrt > \"\$CONF\"; printf atlas > \"\$INITRAMFS\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$INITRAMFS\")\" = bgrt ]; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_default_theme \"\$(ACT)\"; [ \"\$(RC)\" = 1 ]"

# --- 9. no-privilege refuse-before-state ---------------------------------------
assert_status "activate refuses BEFORE writing state when root+sudo unavailable" 0 bash -c "$PRE; module::install >/dev/null 2>&1; ROOT_OK=0; SUDO_OK=0; module::activate 2>/dev/null && exit 1; [ ! -e \"\$(ACT)\" ]; [ \"\$(RC)\" = 0 ]"
assert_status "deactivate on active refuses with state unchanged when no privilege" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; ROOT_OK=0; SUDO_OK=0; module::deactivate 2>/dev/null && exit 1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_default_theme=bgrt \"\$(ACT)\"; [ \"\$(RC)\" = 1 ]"

# --- 9b. mid-run rebuild failure never leaves a lying terminal state ------------
assert_status "activate rebuild failure leaves state=activating, prior preserved" 0 bash -c "$PRE; module::install >/dev/null 2>&1; REBUILD_FAIL=1; module::activate 2>/dev/null && exit 1; grep -qxF state=activating \"\$(ACT)\"; grep -qxF prior_default_theme=bgrt \"\$(ACT)\"; [ \"\$(RC)\" = 0 ]"
assert_status "deactivate rebuild failure leaves state=active, prior preserved" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; REBUILD_FAIL=1; module::deactivate 2>/dev/null && exit 1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_default_theme=bgrt \"\$(ACT)\"; [ \"\$(RC)\" = 1 ]"

# --- 10. prior-theme-deleted on deactivate: -R <prior> fails -> state unchanged --
assert_status "deactivate with deleted prior theme reports, leaves state=active" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; MISSING_THEME=bgrt; module::deactivate 2>/dev/null && exit 1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_default_theme=bgrt \"\$(ACT)\"; [ \"\$(RC)\" = 1 ]"

# --- 11. disown: delete marker -> fresh activate records current default --------
assert_status "disown (delete marker) lets activate record a fresh prior" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; rm -f \"\$(ACT)\"; printf spinner > \"\$CONF\"; printf spinner > \"\$INITRAMFS\"; module::activate >/dev/null 2>&1; grep -qxF prior_default_theme=spinner \"\$(ACT)\"; grep -qxF state=active \"\$(ACT)\"; [ \"\$(cat \"\$INITRAMFS\")\" = atlas ]"

# --- 12. strict parser rejects malformed activation markers --------------------
assert_status "load rejects prior_default_theme under inactive state" 1 bash -c "$PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=inactive\nprior_default_theme=bgrt\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _plymouth_act_load 2>/dev/null"
assert_status "load rejects missing prior_default_theme under active state" 1 bash -c "$PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=active\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _plymouth_act_load 2>/dev/null"
assert_status "load rejects empty prior_default_theme under activating state" 1 bash -c "$PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=activating\nprior_default_theme=\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _plymouth_act_load 2>/dev/null"
assert_status "load rejects unknown key" 1 bash -c "$PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=inactive\nbogus=1\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _plymouth_act_load 2>/dev/null"
assert_status "load rejects unknown state" 1 bash -c "$PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=bogus\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _plymouth_act_load 2>/dev/null"

# Finding 6: run real hooks conditionally, with faults at the raw tool boundary.
READ_PRE="$PRE"'
export LC_ALL=C.UTF-8
_read_setup() {
  local state="$1" current="$2"
  module::install >/dev/null 2>&1 || return 1
  case "$state" in
    absent) ;;
    inactive) _plymouth_act_write inactive || return 1 ;;
    active|activating) _plymouth_act_write "$state" bgrt || return 1 ;;
    *) return 1 ;;
  esac
  printf "%s" "$current" > "$CONF"
  printf bgrt > "$INITRAMFS"
}
_read_snapshot() {
  local definition
  cp "$CONF" "$HOME/conf.before" || return 1
  cp "$INITRAMFS" "$HOME/initramfs.before" || return 1
  cp "$REBUILDS" "$HOME/rebuilds.before" || return 1
  if [ -e "$(ACT)" ]; then cp "$(ACT)" "$HOME/marker.before" || return 1; fi
  : > "$READ_LOG"; : > "$MUTATION_LOG"; : > "$WRITE_LOG"
  # Spy on actual marker writes, including a same-byte rewrite.
  definition="$(declare -f _plymouth_act_write)" || return 1
  eval "${definition/_plymouth_act_write/_plymouth_original_act_write}" || return 1
  _plymouth_act_write() {
    printf "write\n" >> "$WRITE_LOG"
    _plymouth_original_act_write "$@"
  }
}
_read_unchanged() {
  cmp -s "$CONF" "$HOME/conf.before" || return 1
  cmp -s "$INITRAMFS" "$HOME/initramfs.before" || return 1
  cmp -s "$REBUILDS" "$HOME/rebuilds.before" || return 1
  if [ -e "$HOME/marker.before" ]; then
    cmp -s "$(ACT)" "$HOME/marker.before" || return 1
    [ "$(stat -c %a "$(ACT)")" = 600 ] || return 1
  else
    [ ! -e "$(ACT)" ] || return 1
  fi
  [ ! -s "$MUTATION_LOG" ] && [ ! -s "$WRITE_LOG" ]
}
_read_response() {
  READ_MODE=fault; READ_STATUS=0
  case "$1" in
    fail-empty) READ_STATUS=23; READ_RESPONSE= ;;
    fail-name) READ_STATUS=23; READ_RESPONSE="$2" ;;
    empty) READ_RESPONSE= ;;
    newline) printf -v READ_RESPONSE "bgrt\nstate=inactive" ;;
    terminal-newline) printf -v READ_RESPONSE "bgrt\n\n" ;;
    carriage-return) printf -v READ_RESPONSE "bg\rrt" ;;
    space) READ_RESPONSE="custom theme" ;;
    tab) printf -v READ_RESPONSE "custom\ttheme" ;;
    option) READ_RESPONSE=--reset ;;
    reserved) READ_RESPONSE=default ;;
    dot) READ_RESPONSE=. ;;
    dotdot) READ_RESPONSE=.. ;;
    path) READ_RESPONSE=../bgrt ;;
    ampersand) READ_RESPONSE="custom&theme" ;;
    backslash) READ_RESPONSE="custom\\theme" ;;
    glob) READ_RESPONSE="custom*theme" ;;
    nonascii) READ_RESPONSE="Thème" ;;
    *) return 1 ;;
  esac
}
_read_refusal_case() {
  local hook="$1" state="$2" current="$3" response="$4" status
  _read_setup "$state" "$current" || return 1
  _read_snapshot || return 1
  _read_response "$response" "$current" || return 1
  if "module::$hook" > "$HOME/hook.out" 2> "$HOME/hook.err"; then status=0; else status=$?; fi
  _read_unchanged || return 1
  [ -s "$READ_LOG" ] || return 1
  [ "$status" -ne 0 ]
}
_read_invalid_prior_case() {
  local hook="$1" response="$2" state status
  if [ "$hook" = activate ]; then state=active; else state=activating; fi
  _read_setup "$state" atlas || return 1
  _read_response "$response" atlas || return 1
  printf "schema=1\nstate=%s\nprior_default_theme=%s\n" "$state" "$READ_RESPONSE" > "$(ACT)"
  READ_MODE=healthy
  _read_snapshot || return 1
  if "module::$hook" > "$HOME/hook.out" 2> "$HOME/hook.err"; then status=0; else status=$?; fi
  _read_unchanged || return 1
  [ ! -s "$READ_LOG" ] || return 1
  [ "$status" -ne 0 ]
}
_read_valid_prior_case() {
  local prior="$1" ending="$2"
  _read_setup absent "$prior" || return 1
  READ_MODE=fault; READ_STATUS=0; READ_RESPONSE="$prior"
  if [ "$ending" = newline ]; then printf -v READ_RESPONSE "%s\n" "$prior"; fi
  if ! module::activate >/dev/null 2>&1; then return 1; fi
  _plymouth_act_load || return 1
  [ "$_PLYMOUTH_ACT_PRIOR" = "$prior" ] || return 1
  [ "$(cat "$CONF")" = atlas ] && [ "$(cat "$INITRAMFS")" = atlas ] || return 1
  cp "$(ACT)" "$HOME/active.before" || return 1
  READ_RESPONSE=atlas
  if ! module::activate >/dev/null 2>&1; then return 1; fi
  cmp -s "$(ACT)" "$HOME/active.before" || return 1
  [ "$(RC)" = 1 ] || return 1
  if ! module::deactivate >/dev/null 2>&1; then return 1; fi
  [ "$(cat "$CONF")" = "$prior" ] && [ "$(cat "$INITRAMFS")" = "$prior" ] || return 1
  grep -qxF state=inactive "$(ACT)" || return 1
  ! grep -q prior_default_theme "$(ACT)" || return 1
  : > "$READ_LOG"; READ_STATUS=23
  if ! module::deactivate >/dev/null 2>&1; then return 1; fi
  [ ! -s "$READ_LOG" ] && [ "$(RC)" = 2 ]
}
_read_retry_case() {
  local hook="$1" state="$2" current="$3"
  _read_refusal_case "$hook" "$state" "$current" fail-name || return 1
  READ_MODE=healthy
  if ! "module::$hook" >/dev/null 2>&1; then return 1; fi
  [ "$(RC)" = 1 ] || return 1
  if [ "$hook" = activate ]; then
    grep -qxF state=active "$(ACT)" && grep -qxF prior_default_theme=bgrt "$(ACT)" &&
      [ "$(cat "$CONF")" = atlas ] && [ "$(cat "$INITRAMFS")" = atlas ]
  else
    grep -qxF state=inactive "$(ACT)" && ! grep -q prior_default_theme "$(ACT)" &&
      [ "$(cat "$CONF")" = bgrt ] && [ "$(cat "$INITRAMFS")" = bgrt ]
  fi
}
_read_install_independent() {
  _read_setup absent bgrt || return 1
  _read_response fail-name atlas || return 1
  : > "$READ_LOG"; : > "$MUTATION_LOG"
  if ! module::install >/dev/null 2>&1; then return 1; fi
  if ! module::update >/dev/null 2>&1; then return 1; fi
  module::verify || return 1
  [ ! -e "$(ACT)" ] && [ ! -s "$READ_LOG" ] && [ ! -s "$MUTATION_LOG" ] && [ "$(RC)" = 0 ]
}
_read_inactive_noop() {
  _read_setup "$1" bgrt || return 1
  _read_snapshot || return 1
  _read_response fail-name atlas || return 1
  if ! module::deactivate >/dev/null 2>&1; then return 1; fi
  _read_unchanged && [ ! -s "$READ_LOG" ]
}
'
READ_PRE="${READ_PRE%$'\n'}"

for plymouth_state in absent inactive activating active; do
  plymouth_current=bgrt; [ "$plymouth_state" != active ] || plymouth_current=atlas
  for plymouth_response in fail-empty fail-name empty; do
    assert_status "plymouth activate $plymouth_state refuses $plymouth_response read without mutation" 0 \
      bash -c "$READ_PRE; _read_refusal_case \"\$@\"" _ activate "$plymouth_state" "$plymouth_current" "$plymouth_response"
  done
done
for plymouth_state_current in active:atlas active:bgrt activating:atlas; do
  for plymouth_response in fail-empty fail-name empty; do
    assert_status "plymouth deactivate $plymouth_state_current refuses $plymouth_response read without mutation" 0 \
      bash -c "$READ_PRE; _read_refusal_case \"\$@\"" _ deactivate "${plymouth_state_current%%:*}" "${plymouth_state_current#*:}" "$plymouth_response"
  done
done
for plymouth_response in newline terminal-newline carriage-return space tab option reserved dot dotdot path ampersand backslash glob nonascii; do
  assert_status "plymouth activation rejects $plymouth_response default before writing state" 0 \
    bash -c "$READ_PRE; _read_refusal_case \"\$@\"" _ activate absent bgrt "$plymouth_response"
done
for plymouth_response in newline reserved; do
  assert_status "plymouth interrupted deactivate rejects $plymouth_response current without mutation" 0 \
    bash -c "$READ_PRE; _read_refusal_case \"\$@\"" _ deactivate activating atlas "$plymouth_response"
done
for plymouth_hook in activate deactivate; do
  for plymouth_response in option reserved path ampersand carriage-return nonascii space; do
    assert_status "plymouth $plymouth_hook preserves and refuses $plymouth_response prior record" 0 \
      bash -c "$READ_PRE; _read_invalid_prior_case \"\$@\"" _ "$plymouth_hook" "$plymouth_response"
  done
done
for plymouth_prior in Custom_theme-1.2 007 .custom _custom; do
  for plymouth_ending in newline none; do
    assert_status "plymouth preserves exact $plymouth_prior prior with $plymouth_ending output and repeated lifecycle" 0 \
      bash -c "$READ_PRE; _read_valid_prior_case \"\$@\"" _ "$plymouth_prior" "$plymouth_ending"
  done
done
for plymouth_hook_state in activate:absent activate:activating deactivate:active deactivate:activating; do
  plymouth_current=atlas; [ "$plymouth_hook_state" != activate:absent ] || plymouth_current=bgrt
  assert_status "plymouth $plymouth_hook_state retries after failed read with original prior" 0 \
    bash -c "$READ_PRE; _read_retry_case \"\$@\"" _ "${plymouth_hook_state%%:*}" "${plymouth_hook_state#*:}" "$plymouth_current"
done
assert_status "plymouth install and update do not read or change the active theme" 0 \
  bash -c "$READ_PRE; _read_install_independent"
for plymouth_state in absent inactive; do
  assert_status "plymouth deactivate $plymouth_state does not consult the failing reader" 0 \
    bash -c "$READ_PRE; _read_inactive_noop \"\$@\"" _ "$plymouth_state"
done
