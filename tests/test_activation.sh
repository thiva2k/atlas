#!/usr/bin/env bash
# desktop/theme activation - RFC-0029 (reversible, opt-in KDE ColorScheme switch)

PRE='
set -euo pipefail
HOME="$(mktemp -d)"; export HOME
trap "chmod -R u+rwx \"$HOME\" 2>/dev/null || true; rm -rf \"$HOME\"" EXIT
export XDG_CONFIG_HOME="$HOME/config" XDG_CONFIG_DIRS="$HOME/config-dirs" KDE_SKIP_KDERC=1
export XDG_DATA_HOME="$HOME/.local/share" XDG_DATA_DIRS="$HOME/data-dirs" XDG_CACHE_HOME="$HOME/cache"
export XDG_STATE_HOME="$HOME/state" XDG_RUNTIME_DIR="$HOME/runtime" TMPDIR="$HOME/tmp" GNUPGHOME="$HOME/gnupg"
export ATLAS_CONFIG_HOME="$XDG_CONFIG_HOME/atlas"
unset DBUS_SYSTEM_BUS_ADDRESS DBUS_STARTER_ADDRESS DBUS_STARTER_BUS_TYPE DISPLAY WAYLAND_DISPLAY XAUTHORITY SESSION_MANAGER SSH_AUTH_SOCK
export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/no-session-bus"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CONFIG_DIRS" "$XDG_DATA_HOME" "$XDG_DATA_DIRS" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR" "$GNUPGHOME"
chmod 700 "$XDG_RUNTIME_DIR" "$GNUPGHOME"
ATLAS_STATE_DIR="$HOME/.local/state/atlas"; export ATLAS_STATE_DIR
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/modules/desktop/theme/module.sh"
os::is_fedora() { [ "${FEDORA_OK:-1}" = 1 ]; }
# KConfig ColorScheme mocked by a file: present => that scheme; absent => key absent.
SCHEME_FILE="$HOME/colorscheme"; export SCHEME_FILE
printf BreezeDark > "$SCHEME_FILE"
READ_LOG="$HOME/read.log"; MUTATION_LOG="$HOME/mutation.log"; WRITE_LOG="$HOME/marker-write.log"; ETC_LOG="$HOME/etc-check.log"
: > "$READ_LOG"; : > "$MUTATION_LOG"; : > "$WRITE_LOG"; : > "$ETC_LOG"
# READ_MODE=fault replaces the primary (absent-default) read; CONFIRM_MODE faults any other default.
READ_MODE=healthy; READ_RESPONSE=; READ_STATUS=0; CONFIRM_MODE=healthy
kreadconfig6() {
  local d=""
  while [ $# -gt 0 ]; do case "$1" in --default) d="$2"; shift 2 ;; *) shift ;; esac; done
  printf "read %s\n" "$d" >> "$READ_LOG"
  if [ "$d" = "$_THEME_ACT_ABSENT" ]; then
    if [ "$READ_MODE" = fault ]; then printf "%s" "$READ_RESPONSE"; return "$READ_STATUS"; fi
  else
    case "$CONFIRM_MODE" in
      fail) printf "%s\n" "$d"; return 23 ;;
      malformed) printf "%s\n\n" "$d"; return 0 ;;
      changed) printf "BreezeDark\n"; return 0 ;;
    esac
  fi
  if [ -e "$SCHEME_FILE" ]; then cat "$SCHEME_FILE"; else printf "%s\n" "$d"; fi
}
kwriteconfig6() { local del=0 a; for a in "$@"; do [ "$a" = "--delete" ] && del=1; done; if [ "$del" = 1 ]; then printf "delete\n" >> "$MUTATION_LOG"; rm -f "$SCHEME_FILE"; else printf "write %s\n" "$*" >> "$MUTATION_LOG"; fi; return 0; }
plasma-apply-colorscheme() { printf "apply %s\n" "$1" >> "$MUTATION_LOG"; printf "%s" "$1" > "$SCHEME_FILE"; }
ACT() { _theme_act_marker; }
'
PRE="${PRE%$'\n'}"

# --- preconditions -------------------------------------------------------------
assert_status "activate fails when theme not installed" 0 bash -c "$PRE; if module::activate >/dev/null 2>&1; then exit 1; fi; [ ! -e \"\$(ACT)\" ]; [ ! -s \"\$MUTATION_LOG\" ]; [ ! -s \"\$READ_LOG\" ]"
# shadow `command -v` for the tool only (the real binary exists on a live KDE host)
assert_status "activate fails when plasma-apply-colorscheme absent" 1 bash -c "$PRE; module::install >/dev/null 2>&1; command() { if [ \"\$1\" = -v ] && [ \"\$2\" = plasma-apply-colorscheme ]; then return 1; fi; builtin command \"\$@\"; }; module::activate 2>/dev/null"
assert_status "deactivate is a no-op before activation" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::deactivate"

# --- records prior / applies ---------------------------------------------------
assert_status "activate records prior and applies Atlas" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; [ \"\$(cat \"\$SCHEME_FILE\")\" = Atlas ]; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_colorscheme=BreezeDark \"\$(ACT)\""

# --- idempotent ----------------------------------------------------------------
assert_status "second activate is a no-op" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; cp \"\$(ACT)\" \"\$HOME/m1\"; module::activate >/dev/null 2>&1; cmp -s \"\$HOME/m1\" \"\$(ACT)\"; grep -qxF state=active \"\$(ACT)\""

# --- restores exactly ----------------------------------------------------------
assert_status "deactivate restores the recorded prior and drops prior_*" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$SCHEME_FILE\")\" = BreezeDark ]; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_colorscheme \"\$(ACT)\""

# --- refuse-to-clobber ---------------------------------------------------------
assert_status "activate refuses to clobber user drift and preserves prior" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf Oxygen > \"\$SCHEME_FILE\"; module::activate 2>/dev/null && exit 1; grep -qxF prior_colorscheme=BreezeDark \"\$(ACT)\""
assert_status "deactivate refuses to clobber user drift" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf Oxygen > \"\$SCHEME_FILE\"; module::deactivate 2>/dev/null && exit 1; [ \"\$(cat \"\$SCHEME_FILE\")\" = Oxygen ]"

# --- absent-key sentinel -------------------------------------------------------
assert_status "activate records absent sentinel when key did not exist" 0 bash -c "$PRE; rm -f \"\$SCHEME_FILE\"; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; grep -qxF prior_colorscheme=__ATLAS_ABSENT__ \"\$(ACT)\"; [ \"\$(cat \"\$SCHEME_FILE\")\" = Atlas ]"
assert_status "deactivate deletes the key when prior was absent" 0 bash -c "$PRE; rm -f \"\$SCHEME_FILE\"; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ ! -e \"\$SCHEME_FILE\" ]; grep -qxF state=inactive \"\$(ACT)\""

# --- interrupted activation is write-once (the Rev-1 data-loss scenario) --------
assert_status "interrupted activate reuses recorded prior, never launders it" 0 bash -c "$PRE; module::install >/dev/null 2>&1; _theme_act_write activating BreezeDark; printf Atlas > \"\$SCHEME_FILE\"; module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_colorscheme=BreezeDark \"\$(ACT)\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$SCHEME_FILE\")\" = BreezeDark ]"

# --- prior scheme deleted on deactivate ----------------------------------------
assert_status "deactivate reports and keeps state when prior apply fails" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; plasma-apply-colorscheme() { return 1; }; module::deactivate 2>/dev/null && exit 1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_colorscheme=BreezeDark \"\$(ACT)\""

# --- disown then fresh prior ---------------------------------------------------
assert_status "disown (delete marker) lets activate record a fresh prior" 0 bash -c "$PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; rm -f \"\$(ACT)\"; printf Oxygen > \"\$SCHEME_FILE\"; module::activate >/dev/null 2>&1; grep -qxF prior_colorscheme=Oxygen \"\$(ACT)\"; grep -qxF state=active \"\$(ACT)\""

# --- interrupted deactivate finalizes (already restored, not drift) -------------
assert_status "interrupted deactivate finalizes to inactive without misreporting drift" 0 bash -c "$PRE; module::install >/dev/null 2>&1; _theme_act_write active BreezeDark; printf BreezeDark > \"\$SCHEME_FILE\"; module::deactivate >/dev/null 2>&1; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_colorscheme \"\$(ACT)\"; [ \"\$(cat \"\$SCHEME_FILE\")\" = BreezeDark ]"

# --- strict parser rejects malformed activation markers ------------------------
assert_status "load rejects prior_* under inactive state" 1 bash -c "$PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=inactive\nprior_colorscheme=BreezeDark\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _theme_act_load 2>/dev/null"
assert_status "load rejects missing prior_* under active state" 1 bash -c "$PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=active\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _theme_act_load 2>/dev/null"
assert_status "load rejects unknown key" 1 bash -c "$PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; printf 'schema=1\nstate=inactive\nbogus=1\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _theme_act_load 2>/dev/null"

# --- read safety: real hooks run conditionally, faults at the raw tool boundary ---
# The /etc spy wraps the pinned candidate checker only when production defines it;
# against the baseline it is never reached, so those cases fail on mutation.
READ_PRE="$PRE"'
export LC_ALL=C.UTF-8
# FIXTURE stays the original private directory even when a case changes HOME.
FIXTURE="$HOME"; CFG="$XDG_CONFIG_HOME"; SYS="$XDG_CONFIG_DIRS"; ACCESS_TARGET=; HOOK_STATUS=
# Spy on actual marker writes, including a same-byte rewrite.
_definition="$(declare -f _theme_act_write)"
eval "${_definition/_theme_act_write/_theme_original_act_write}"
_theme_act_write() { printf "write %s\n" "$1" >> "$WRITE_LOG"; _theme_original_act_write "$@"; }
# Keep host /etc out of candidate checks: log, and fail only the ETC_FAULT path.
if declare -F _theme_config_candidate_ok >/dev/null; then
  _definition="$(declare -f _theme_config_candidate_ok)"
  eval "${_definition/_theme_config_candidate_ok/_theme_original_candidate_ok}"
  _theme_config_candidate_ok() {
    case "$1" in
      /etc/*) printf "%s\n" "$1" >> "$ETC_LOG"; if [ "$1" = "${ETC_FAULT:-}" ]; then return 1; fi; return 0 ;;
    esac
    _theme_original_candidate_ok "$@"
  }
fi
_run_hook() { if "module::$1" >> "$FIXTURE/hook.out" 2>> "$FIXTURE/hook.err"; then HOOK_STATUS=0; else HOOK_STATUS=$?; fi; }
# current "-" means the ColorScheme key is absent.
_read_setup() {
  local state="$1" current="$2" prior="${3:-BreezeDark}"
  module::install >/dev/null 2>&1 || return 1
  case "$state" in
    absent) ;;
    inactive) _theme_act_write inactive || return 1 ;;
    active|activating) _theme_act_write "$state" "$prior" || return 1 ;;
    *) return 1 ;;
  esac
  if [ "$current" = - ]; then rm -f "$SCHEME_FILE"; else printf "%s" "$current" > "$SCHEME_FILE"; fi
}
_read_snapshot() {
  rm -f "$FIXTURE/scheme.before" "$FIXTURE/marker.before"; MARKER_BEFORE_ID=
  if [ -e "$SCHEME_FILE" ]; then cp "$SCHEME_FILE" "$FIXTURE/scheme.before" || return 1; fi
  if [ -e "$(ACT)" ]; then
    cp "$(ACT)" "$FIXTURE/marker.before" || return 1
    MARKER_BEFORE_ID="$(stat -c "%a %i" "$(ACT)")" || return 1
  fi
  : > "$READ_LOG"; : > "$MUTATION_LOG"; : > "$WRITE_LOG"; : > "$ETC_LOG"
}
_read_unchanged() {
  if [ -e "$FIXTURE/scheme.before" ]; then cmp -s "$SCHEME_FILE" "$FIXTURE/scheme.before" || return 1
  else [ ! -e "$SCHEME_FILE" ] || return 1; fi
  if [ -e "$FIXTURE/marker.before" ]; then
    cmp -s "$(ACT)" "$FIXTURE/marker.before" || return 1
    [ "$(stat -c "%a %i" "$(ACT)")" = "$MARKER_BEFORE_ID" ] || return 1
  else
    [ ! -e "$(ACT)" ] || return 1
  fi
  [ ! -s "$MUTATION_LOG" ] && [ ! -s "$WRITE_LOG" ]
}
_read_response() {
  READ_MODE=fault; READ_STATUS=0
  case "$1" in
    fail-empty) READ_STATUS=23; READ_RESPONSE= ;;
    fail-name) READ_STATUS=23; printf -v READ_RESPONSE "%s\n" "$2" ;;
    empty) READ_RESPONSE= ;;
    empty-line) printf -v READ_RESPONSE "\n" ;;
    embedded-newline) printf -v READ_RESPONSE "%s\nstate=inactive\n" "$2" ;;
    extra-newline) printf -v READ_RESPONSE "%s\n\n" "$2" ;;
    carriage-return) printf -v READ_RESPONSE "%s\r\n" "$2" ;;
    slash) printf -v READ_RESPONSE "../%s\n" "$2" ;;
    option) printf -v READ_RESPONSE "%s\n" --list-schemes ;;
    *) return 1 ;;
  esac
}
_read_refusal_case() {
  local hook="$1" state="$2" current="$3" response="$4"
  _read_setup "$state" "$current" || return 1
  _read_snapshot || return 1
  _read_response "$response" "$current" || return 1
  _run_hook "$hook"
  _read_unchanged || return 1
  [ -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
_confirm_case() {
  local hook="$1" state="$2" current="$3" prior="$4" confirm="$5"
  _read_setup "$state" "$current" "$prior" || return 1
  _read_snapshot || return 1
  CONFIRM_MODE="$confirm"
  _run_hook "$hook"
  _read_unchanged || return 1
  [ -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
_absent_lifecycle() {
  _read_setup absent - || return 1
  _read_snapshot || return 1
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF prior_colorscheme=__ATLAS_ABSENT__ "$(ACT)" || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  [ ! -e "$SCHEME_FILE" ] && grep -qxF state=inactive "$(ACT)" || return 1
  printf "apply Atlas\ndelete\n" | cmp -s - "$MUTATION_LOG" || return 1
  printf "write %s\n" activating active inactive | cmp -s - "$WRITE_LOG"
}
_access_fault() {
  ACCESS_TARGET=
  case "$1" in
    local-unreadable) ACCESS_TARGET="$CFG/kdeglobals"; printf "[General]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET" ;;
    local-system-unreadable) ACCESS_TARGET="$CFG/system.kdeglobals"; printf "[General]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET" ;;
    local-ancestor) mkdir -p "$HOME/locked/config"; printf "[General]\n" > "$HOME/locked/config/kdeglobals"; XDG_CONFIG_HOME="$HOME/locked/config"; ACCESS_TARGET="$HOME/locked"; chmod 000 "$ACCESS_TARGET" ;;
    local-directory) ACCESS_TARGET="$CFG/kdeglobals"; mkdir "$ACCESS_TARGET" ;;
    local-dangling) ACCESS_TARGET="$CFG/kdeglobals"; ln -s "$HOME/nowhere" "$ACCESS_TARGET" ;;
    local-dangling-root) ACCESS_TARGET="$HOME/gone"; ln -s "$HOME/nowhere-dir" "$ACCESS_TARGET"; XDG_CONFIG_HOME="$ACCESS_TARGET" ;;
    local-nondirectory-root) ACCESS_TARGET="$HOME/config-file"; printf "x\n" > "$ACCESS_TARGET"; XDG_CONFIG_HOME="$ACCESS_TARGET" ;;
    local-unresolved-dotdot) ACCESS_TARGET="$CFG/kdeglobals"; printf "[General]\nColorScheme=Lexical\n" > "$ACCESS_TARGET"; XDG_CONFIG_HOME="$HOME/missing/../config" ;;
    newline-root) printf -v XDG_CONFIG_HOME "%s/con\nfig" "$HOME"; mkdir -p "$XDG_CONFIG_HOME" ;;
    relative-home-fallback) mkdir -p "$HOME/.config"; ACCESS_TARGET="$HOME/.config/kdeglobals"; printf "[General]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET"; XDG_CONFIG_HOME=relative/config ;;
    empty-home-fallback) mkdir -p "$HOME/.config"; ACCESS_TARGET="$HOME/.config/kdeglobals"; printf "[General]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET"; XDG_CONFIG_HOME= ;;
    # Unusable XDG_CONFIG_HOME with a non-absolute HOME: a readable relative decoy
    # under FIXTURE (the cwd) must not be accepted as the fallback root.
    relative-fallback-home) cd "$FIXTURE" || return 1; mkdir -p relative-home/.config; printf "[General]\n" > relative-home/.config/kdeglobals; XDG_CONFIG_HOME=relative/config; HOME=relative-home ;;
    empty-fallback-home) cd "$FIXTURE" || return 1; XDG_CONFIG_HOME=; HOME= ;;
    system-unreadable) ACCESS_TARGET="$SYS/kdeglobals"; printf "[General]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET" ;;
    system-ancestor) mkdir -p "$HOME/locked-sys/xdg"; XDG_CONFIG_DIRS="$HOME/locked-sys/xdg"; ACCESS_TARGET="$HOME/locked-sys"; chmod 000 "$ACCESS_TARGET" ;;
    system-directory) ACCESS_TARGET="$SYS/system.kdeglobals"; mkdir "$ACCESS_TARGET" ;;
    system-dangling) ACCESS_TARGET="$SYS/kdeglobals"; ln -s "$HOME/nowhere" "$ACCESS_TARGET" ;;
    dirs-relative-skipped) ACCESS_TARGET="$SYS/kdeglobals"; printf "[General]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET"; XDG_CONFIG_DIRS="relative::$SYS" ;;
    dirs-fallback-etc) XDG_CONFIG_DIRS="relative:"; ETC_FAULT=/etc/xdg/kdeglobals ;;
    kde5rc) unset KDE_SKIP_KDERC; ETC_FAULT=/etc/kde5rc ;;
    *) return 1 ;;
  esac
}
_access_stat() {
  [ -n "$ACCESS_TARGET" ] || return 0
  stat -c "%a %F %s %Y" -- "$ACCESS_TARGET" || return 1
  if [ -f "$ACCESS_TARGET" ] && [ -r "$ACCESS_TARGET" ]; then cksum < "$ACCESS_TARGET"; fi
}
# The healthy reader returns current; "-" models a successful default after the fault.
_access_case() {
  local hook="$1" kind="$2" current="$3" state=absent before
  [ "$hook" = activate ] || state=active
  _read_setup "$state" "$current" || return 1
  _access_fault "$kind" || return 1
  before="$(_access_stat)" || return 1
  _read_snapshot || return 1
  _run_hook "$hook"
  _read_unchanged || return 1
  [ "$(_access_stat)" = "$before" ] || return 1
  [ ! -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
_lookup_case() {
  _read_setup absent BreezeDark || return 1
  case "$1" in
    fresh-missing) XDG_CONFIG_HOME="$HOME/fresh/config"; XDG_CONFIG_DIRS="$HOME/fresh/xdg" ;;
    readable-symlink) printf "[General]\n" > "$HOME/real-kdeglobals"; ln -s "$HOME/real-kdeglobals" "$CFG/kdeglobals"; ln -s "$HOME/real-kdeglobals" "$SYS/system.kdeglobals" ;;
    spaces)
      mkdir -p "$HOME/my config" "$HOME/sys one" "$HOME/sys two"
      printf "[General]\n" > "$HOME/my config/kdeglobals"; printf "[General]\n" > "$HOME/sys two/kdeglobals"
      XDG_CONFIG_HOME="$HOME/my config"; XDG_CONFIG_DIRS="$HOME/sys one:$HOME/sys two" ;;
    home-symlink-dotdot)
      # Physical target is readable; the lexical $HOME/config destination is not.
      mkdir -p "$HOME/physical/sub" "$HOME/physical/config"; printf "[General]\n" > "$HOME/physical/config/kdeglobals"
      ln -s "$HOME/physical/sub" "$HOME/link"; printf "[General]\n" > "$CFG/kdeglobals"; chmod 000 "$CFG/kdeglobals"
      XDG_CONFIG_HOME="$HOME/link/../config" ;;
    relative-entries)
      # A relative entry used against the working directory would hit the unreadable file.
      cd "$HOME" || return 1
      mkdir -p "$HOME/.config" "$HOME/relative/config"; printf "[General]\n" > "$HOME/.config/kdeglobals"
      printf "[General]\n" > "$HOME/relative/config/kdeglobals"; chmod 000 "$HOME/relative/config/kdeglobals"
      printf "[General]\n" > "$SYS/kdeglobals"; XDG_CONFIG_HOME=relative/config; XDG_CONFIG_DIRS="relative/config::$SYS" ;;
    dirs-dot) mkdir -p "$HOME/sys/xdg"; printf "[General]\n" > "$HOME/sys/xdg/kdeglobals"; XDG_CONFIG_DIRS="$HOME/missing-dir/../sys/./xdg" ;;
    kde5rc-skipped) ETC_FAULT=/etc/kde5rc ;;
    # KConfig skips /etc/kde5rc when KDE_SKIP_KDERC is set, even to an empty value.
    kde5rc-skipped-empty) KDE_SKIP_KDERC=; ETC_FAULT=/etc/kde5rc ;;
    *) return 1 ;;
  esac
  _read_snapshot || return 1
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF prior_colorscheme=BreezeDark "$(ACT)" && grep -qxF state=active "$(ACT)" || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF state=inactive "$(ACT)" && [ "$(cat "$SCHEME_FILE")" = BreezeDark ] || return 1
  printf "apply %s\n" Atlas BreezeDark | cmp -s - "$MUTATION_LOG" || return 1
  printf "write %s\n" activating active inactive | cmp -s - "$WRITE_LOG" || return 1
  [ ! -e "$HOME/fresh" ] && ! grep -qxF /etc/kde5rc "$ETC_LOG"
}
_invalid_prior_case() {
  local hook="$1" kind="$2" state=activating value
  [ "$hook" = deactivate ] || state=active
  _read_setup "$state" Atlas || return 1
  case "$kind" in
    option) value=--list-schemes ;;
    slash) value=../BreezeDark ;;
    carriage-return) printf -v value "Breeze\rDark" ;;
    *) return 1 ;;
  esac
  printf "schema=1\nstate=%s\nprior_colorscheme=%s\n" "$state" "$value" > "$(ACT)" || return 1
  _read_snapshot || return 1
  _run_hook "$hook"
  _read_unchanged || return 1
  [ ! -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
_valid_prior_case() {
  local prior="$1" ending="$2" suffix=
  [ "$ending" != newline ] || printf -v suffix "\n"
  _read_setup absent "$prior" || return 1
  _read_snapshot || return 1
  READ_MODE=fault; READ_STATUS=0; READ_RESPONSE="$prior$suffix"
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  _theme_act_load || return 1
  [ "$_THEME_ACT_STATE" = active ] && [ "$_THEME_ACT_PRIOR" = "$prior" ] || return 1
  cp "$(ACT)" "$HOME/active.before" || return 1
  READ_RESPONSE="Atlas$suffix"
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  cmp -s "$(ACT)" "$HOME/active.before" || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF state=inactive "$(ACT)" && ! grep -q prior_colorscheme "$(ACT)" || return 1
  [ "$(cat "$SCHEME_FILE")" = "$prior" ] || return 1
  printf "apply %s\n" Atlas "$prior" | cmp -s - "$MUTATION_LOG" || return 1
  printf "write %s\n" activating active inactive | cmp -s - "$WRITE_LOG" || return 1
  : > "$READ_LOG"; READ_STATUS=23
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] && [ ! -s "$READ_LOG" ]
}
_read_retry_case() {
  local hook="$1" state="$2" current="$3"
  _read_refusal_case "$hook" "$state" "$current" fail-name || return 1
  READ_MODE=healthy
  _run_hook "$hook"; [ "$HOOK_STATUS" = 0 ] || return 1
  if [ "$hook" = activate ]; then
    printf "apply Atlas\n" | cmp -s - "$MUTATION_LOG" && printf "write %s\n" activating active | cmp -s - "$WRITE_LOG" &&
      grep -qxF state=active "$(ACT)" && grep -qxF prior_colorscheme=BreezeDark "$(ACT)" && [ "$(cat "$SCHEME_FILE")" = Atlas ]
  else
    printf "apply BreezeDark\n" | cmp -s - "$MUTATION_LOG" && printf "write inactive\n" | cmp -s - "$WRITE_LOG" &&
      grep -qxF state=inactive "$(ACT)" && [ "$(cat "$SCHEME_FILE")" = BreezeDark ]
  fi
}
_install_independent() {
  printf "[General]\n" > "$CFG/kdeglobals"; chmod 000 "$CFG/kdeglobals"
  READ_MODE=fault; READ_STATUS=23; READ_RESPONSE=; CONFIRM_MODE=fail
  if ! module::install >/dev/null 2>&1; then return 1; fi
  if ! module::update >/dev/null 2>&1; then return 1; fi
  if ! module::verify >/dev/null 2>&1; then return 1; fi
  [ ! -e "$(ACT)" ] && [ ! -s "$READ_LOG" ] && [ ! -s "$MUTATION_LOG" ] && [ ! -s "$WRITE_LOG" ] && [ "$(cat "$SCHEME_FILE")" = BreezeDark ]
}
_inactive_noop() {
  _read_setup "$1" BreezeDark || return 1
  printf "[General]\n" > "$CFG/kdeglobals"; chmod 000 "$CFG/kdeglobals"
  _read_snapshot || return 1
  _read_response fail-name Atlas || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  _read_unchanged && [ ! -s "$READ_LOG" ]
}
'
READ_PRE="${READ_PRE%$'\n'}"

for theme_state in absent inactive activating active; do
  theme_current=BreezeDark; [ "$theme_state" != active ] || theme_current=Atlas
  for theme_response in fail-empty fail-name; do
    assert_status "theme activate $theme_state refuses $theme_response read without mutation" 0 \
      bash -c "$READ_PRE; _read_refusal_case \"\$@\"" _ activate "$theme_state" "$theme_current" "$theme_response"
  done
done
for theme_state_current in active:Atlas active:BreezeDark activating:Atlas; do
  for theme_response in fail-empty fail-name; do
    assert_status "theme deactivate $theme_state_current refuses $theme_response read without mutation" 0 \
      bash -c "$READ_PRE; _read_refusal_case \"\$@\"" _ deactivate "${theme_state_current%%:*}" "${theme_state_current#*:}" "$theme_response"
  done
done
for theme_response in empty empty-line embedded-newline extra-newline carriage-return slash option; do
  assert_status "theme activate rejects $theme_response fresh read before writing state" 0 \
    bash -c "$READ_PRE; _read_refusal_case \"\$@\"" _ activate absent BreezeDark "$theme_response"
  assert_status "theme interrupted deactivate rejects $theme_response read without mutation" 0 \
    bash -c "$READ_PRE; _read_refusal_case \"\$@\"" _ deactivate activating Atlas "$theme_response"
done
assert_status "theme activate refuses literal absence sentinel" 0 \
  bash -c "$READ_PRE; _confirm_case activate absent __ATLAS_ABSENT__ BreezeDark healthy"
assert_status "theme interrupted deactivate refuses literal absence sentinel" 0 \
  bash -c "$READ_PRE; _confirm_case deactivate activating __ATLAS_ABSENT__ BreezeDark healthy"
assert_status "theme deactivate does not finalize absent prior from literal sentinel" 0 \
  bash -c "$READ_PRE; _confirm_case deactivate active __ATLAS_ABSENT__ __ATLAS_ABSENT__ healthy"
for theme_confirm in fail malformed changed; do
  assert_status "theme activate refuses absent key on $theme_confirm confirmation" 0 \
    bash -c "$READ_PRE; _confirm_case activate absent - BreezeDark $theme_confirm"
done
assert_status "theme deactivate does not finalize absent prior on failed confirmation" 0 \
  bash -c "$READ_PRE; _confirm_case deactivate active - __ATLAS_ABSENT__ fail"
assert_status "theme true missing key activates and restores by delete" 0 \
  bash -c "$READ_PRE; _absent_lifecycle"
for theme_kind in local-unreadable local-system-unreadable local-ancestor local-directory local-dangling \
  local-dangling-root local-nondirectory-root local-unresolved-dotdot newline-root relative-home-fallback \
  empty-home-fallback relative-fallback-home empty-fallback-home system-unreadable system-ancestor system-directory system-dangling \
  dirs-relative-skipped dirs-fallback-etc kde5rc; do
  assert_status "theme activate access guard refuses $theme_kind before read" 0 \
    bash -c "$READ_PRE; _access_case \"\$@\"" _ activate "$theme_kind" Breeze
done
for theme_kind in local-unreadable system-unreadable; do
  assert_status "theme activate access guard refuses $theme_kind despite successful default" 0 \
    bash -c "$READ_PRE; _access_case \"\$@\"" _ activate "$theme_kind" -
done
for theme_kind in local-unreadable system-dangling local-unresolved-dotdot kde5rc; do
  assert_status "theme deactivate access guard refuses $theme_kind before restore" 0 \
    bash -c "$READ_PRE; _access_case \"\$@\"" _ deactivate "$theme_kind" Atlas
done
for theme_kind in fresh-missing readable-symlink spaces home-symlink-dotdot relative-entries dirs-dot kde5rc-skipped kde5rc-skipped-empty; do
  assert_status "theme lookup accepts $theme_kind and completes lifecycle" 0 \
    bash -c "$READ_PRE; _lookup_case \"\$@\"" _ "$theme_kind"
done
for theme_hook in activate deactivate; do
  for theme_kind in option slash carriage-return; do
    assert_status "theme $theme_hook preserves and refuses $theme_kind prior record" 0 \
      bash -c "$READ_PRE; _invalid_prior_case \"\$@\"" _ "$theme_hook" "$theme_kind"
  done
done
for theme_prior in "Breeze Classic" "Thème Nuit 夜" "Night-Owl_2.0 (Custom)!" __ATLAS_THEME_CONFIRM_ABSENT__; do
  for theme_ending in newline none; do
    assert_status "theme preserves exact $theme_prior prior with $theme_ending output and repeated lifecycle" 0 \
      bash -c "$READ_PRE; _valid_prior_case \"\$@\"" _ "$theme_prior" "$theme_ending"
  done
done
for theme_hook_state in activate:absent:BreezeDark activate:activating:BreezeDark deactivate:active:Atlas deactivate:activating:Atlas; do
  theme_rest="${theme_hook_state#*:}"
  assert_status "theme ${theme_hook_state%:*} retries after failed read with original prior" 0 \
    bash -c "$READ_PRE; _read_retry_case \"\$@\"" _ "${theme_hook_state%%:*}" "${theme_rest%%:*}" "${theme_rest#*:}"
done
assert_status "theme install update and verify ignore reader and access faults" 0 \
  bash -c "$READ_PRE; _install_independent"
for theme_state in absent inactive; do
  assert_status "theme deactivate $theme_state does not consult the failing reader" 0 \
    bash -c "$READ_PRE; _inactive_noop \"\$@\"" _ "$theme_state"
done
