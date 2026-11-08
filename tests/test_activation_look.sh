#!/usr/bin/env bash
# desktop/{icons,cursor,fonts} activation - RFC-0030 (KDE look activation).
#
# Mirrors tests/test_activation.sh: throwaway HOME, mocked KDE tools as shell
# functions backed by a temp file per key, stubbed os::is_fedora. No real Plasma
# and no live config mutation — every kreadconfig6/kwriteconfig6/plasma-changeicons
# is a mock over a temp file. assert_status expects the exit code of the whole
# bash -c body; refusals are structured as `hook 2>/dev/null && exit 1; <assert>`.

# =============================================================================
# desktop/cursor  (kcminputrc [Mouse] cursorTheme -> Adwaita; no apply tool)
# =============================================================================
CUR_PRE='
set -euo pipefail
HOME="$(mktemp -d)"; export HOME
# FIXTURE stays the original private directory even when a case changes HOME;
# cleanup restores owner access first so private mode-000 faults are removable.
FIXTURE="$HOME"
trap "chmod -R u+rwx \"$FIXTURE\" 2>/dev/null || true; rm -rf \"$FIXTURE\"" EXIT
export XDG_CONFIG_HOME="$FIXTURE/config" XDG_CONFIG_DIRS="$FIXTURE/config-dirs"
export XDG_DATA_HOME="$FIXTURE/.local/share" XDG_DATA_DIRS="$FIXTURE/data-dirs" XDG_CACHE_HOME="$FIXTURE/cache"
export XDG_STATE_HOME="$FIXTURE/state" XDG_RUNTIME_DIR="$FIXTURE/runtime" TMPDIR="$FIXTURE/tmp" GNUPGHOME="$FIXTURE/gnupg"
export ATLAS_CONFIG_HOME="$XDG_CONFIG_HOME/atlas"
unset KDE_SKIP_KDERC DBUS_SYSTEM_BUS_ADDRESS DBUS_STARTER_ADDRESS DBUS_STARTER_BUS_TYPE DISPLAY WAYLAND_DISPLAY XAUTHORITY SESSION_MANAGER SSH_AUTH_SOCK
export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/no-session-bus"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CONFIG_DIRS" "$XDG_DATA_HOME" "$XDG_DATA_DIRS" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR" "$GNUPGHOME"
chmod 700 "$XDG_RUNTIME_DIR" "$GNUPGHOME"
ATLAS_STATE_DIR="$FIXTURE/.local/state/atlas"; export ATLAS_STATE_DIR
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/modules/desktop/cursor/module.sh"
os::is_fedora() { [ "${FEDORA_OK:-1}" = 1 ]; }
os::pkg_installed() { return 0; }
os::dnf_install() { return 0; }
# [Mouse] cursorTheme mocked by a file: present => that value; absent => key absent.
KEY_FILE="$FIXTURE/cursortheme"; export KEY_FILE
printf breeze_cursors > "$KEY_FILE"
READ_LOG="$FIXTURE/read.log"; MUTATION_LOG="$FIXTURE/mutation.log"; ARGV_LOG="$FIXTURE/argv.log"
WRITE_LOG="$FIXTURE/marker-write.log"; ETC_LOG="$FIXTURE/etc-check.log"
: > "$READ_LOG"; : > "$MUTATION_LOG"; : > "$ARGV_LOG"; : > "$WRITE_LOG"; : > "$ETC_LOG"
# READ_MODE=fault replaces the primary (absent-default) read; CONFIRM_MODE faults any other default.
READ_MODE=healthy; READ_RESPONSE=; READ_STATUS=0; CONFIRM_MODE=healthy
kreadconfig6() {
  local d=""
  while [ $# -gt 0 ]; do case "$1" in --default) d="$2"; shift 2 ;; *) shift ;; esac; done
  printf "read %s\n" "$d" >> "$READ_LOG"
  if [ "$d" = "$_CURSOR_ACT_ABSENT" ]; then
    if [ "$READ_MODE" = fault ]; then printf "%s" "$READ_RESPONSE"; return "$READ_STATUS"; fi
  else
    case "$CONFIRM_MODE" in
      fail) printf "%s\n" "$d"; return 23 ;;
      malformed) printf "%s\n\n" "$d"; return 0 ;;
      changed) printf "breeze_cursors\n"; return 0 ;;
    esac
  fi
  if [ -e "$KEY_FILE" ]; then cat "$KEY_FILE"; else printf "%s\n" "$d"; fi
}
# Minimal native writer semantics (observed in native-r1): QCoreApplication drops
# -qmljsdebugger=/--qmljsdebugger= anywhere; options stop at a bare --, so a later
# --delete is a literal value; help exits 0 without writing; the value is the
# first positional. Every call argv is logged NUL-delimited for exact comparison.
kwriteconfig6() {
  local opts=1 del=0 have=0 val=
  { printf "CALL\0"; printf "%s\0" "$@"; } >> "$ARGV_LOG"
  while [ $# -gt 0 ]; do
    case "$1" in -qmljsdebugger=*|--qmljsdebugger=*) shift; continue ;; esac
    if [ "$opts" = 1 ]; then
      case "$1" in
        --) opts=0; shift; continue ;;
        --file|--group|--key|--type) shift; [ $# -eq 0 ] || shift; continue ;;
        --delete) del=1; shift; continue ;;
        -h|--help|--help-all) return 0 ;;
        -?*) return 1 ;;
      esac
    fi
    [ "$have" = 1 ] || { val="$1"; have=1; }
    shift
  done
  if [ "$del" = 1 ]; then printf "delete\n" >> "$MUTATION_LOG"; rm -f "$KEY_FILE"; return 0; fi
  [ "$have" = 1 ] || return 1
  printf "write\n" >> "$MUTATION_LOG"; printf "%s" "$val" > "$KEY_FILE"
}
ACT() { _cursor_act_marker; }
'
CUR_PRE="${CUR_PRE%$'\n'}"

assert_status "cursor: activate fails when not installed" 0 bash -c "$CUR_PRE; if module::activate >/dev/null 2>&1; then exit 1; fi; [ ! -e \"\$(ACT)\" ]; [ ! -s \"\$MUTATION_LOG\" ]; [ ! -s \"\$READ_LOG\" ]"
assert_status "cursor: activate fails when kwriteconfig6 absent" 1 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; command() { if [ \"\$1\" = -v ] && { [ \"\$2\" = kwriteconfig6 ] || [ \"\$2\" = kreadconfig6 ]; }; then return 1; fi; builtin command \"\$@\"; }; module::activate 2>/dev/null"
assert_status "cursor: deactivate is a no-op before activation" 0 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; module::deactivate"
# records prior + applies Adwaita, and succeeds with NO plasma-apply-cursortheme / qdbus6 present
assert_status "cursor: activate records prior and applies Adwaita (no live-apply tool)" 0 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = Adwaita ]; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_cursortheme=breeze_cursors \"\$(ACT)\""
# reports 'applies at next login'
assert_status "cursor: activate reports applies at next login" 0 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; out=\"\$(module::activate 2>&1)\"; case \"\$out\" in *'next login'*) exit 0 ;; *) exit 1 ;; esac"
assert_status "cursor: second activate is a byte-identical no-op" 0 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; cp \"\$(ACT)\" \"\$HOME/m1\"; module::activate >/dev/null 2>&1; cmp -s \"\$HOME/m1\" \"\$(ACT)\"; grep -qxF state=active \"\$(ACT)\""
assert_status "cursor: deactivate restores prior exactly and drops prior_*" 0 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = breeze_cursors ]; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_cursortheme \"\$(ACT)\""
assert_status "cursor: absent sentinel recorded when key did not exist" 0 bash -c "$CUR_PRE; rm -f \"\$KEY_FILE\"; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; grep -qxF prior_cursortheme=__ATLAS_ABSENT__ \"\$(ACT)\"; [ \"\$(cat \"\$KEY_FILE\")\" = Adwaita ]"
assert_status "cursor: deactivate deletes the key when prior was absent" 0 bash -c "$CUR_PRE; rm -f \"\$KEY_FILE\"; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ ! -e \"\$KEY_FILE\" ]; grep -qxF state=inactive \"\$(ACT)\""
assert_status "cursor: activate refuses to clobber user drift and preserves prior" 0 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf Oxygen > \"\$KEY_FILE\"; module::activate 2>/dev/null && exit 1; grep -qxF prior_cursortheme=breeze_cursors \"\$(ACT)\""
assert_status "cursor: deactivate refuses to clobber user drift" 0 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf Oxygen > \"\$KEY_FILE\"; module::deactivate 2>/dev/null && exit 1; [ \"\$(cat \"\$KEY_FILE\")\" = Oxygen ]"
assert_status "cursor: interrupted activate reuses recorded prior, never launders it" 0 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; _cursor_act_write activating breeze_cursors; printf Adwaita > \"\$KEY_FILE\"; module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_cursortheme=breeze_cursors \"\$(ACT)\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = breeze_cursors ]"
assert_status "cursor: interrupted deactivate finalizes without misreporting drift" 0 bash -c "$CUR_PRE; module::install >/dev/null 2>&1; _cursor_act_write active breeze_cursors; printf breeze_cursors > \"\$KEY_FILE\"; module::deactivate >/dev/null 2>&1; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_cursortheme \"\$(ACT)\"; [ \"\$(cat \"\$KEY_FILE\")\" = breeze_cursors ]"

# --- cursor read safety: real hooks run conditionally, faults at the raw tool boundary ---
# The /etc spy wraps the pinned candidate checker only when production defines it;
# against the baseline it is never reached, so those cases fail on the unguarded read.
CUR_READ_PRE="$CUR_PRE"'
export LC_ALL=C.UTF-8
CFG="$XDG_CONFIG_HOME"; SYS="$XDG_CONFIG_DIRS"; ACCESS_TARGET=; HOOK_STATUS=
# Spy on actual marker writes, including a same-byte rewrite.
_definition="$(declare -f _cursor_act_write)"
eval "${_definition/_cursor_act_write/_cursor_original_act_write}"
_cursor_act_write() { printf "write %s\n" "$1" >> "$WRITE_LOG"; _cursor_original_act_write "$@"; }
# Keep host /etc out of candidate checks: log, and fail only the ETC_FAULT path.
if declare -F _cursor_config_candidate_ok >/dev/null; then
  _definition="$(declare -f _cursor_config_candidate_ok)"
  eval "${_definition/_cursor_config_candidate_ok/_cursor_original_candidate_ok}"
  _cursor_config_candidate_ok() {
    case "$1" in
      /etc/*) printf "%s\n" "$1" >> "$ETC_LOG"; if [ "$1" = "${ETC_FAULT:-}" ]; then return 1; fi; return 0 ;;
    esac
    _cursor_original_candidate_ok "$@"
  }
fi
_run_hook() { if "module::$1" >> "$FIXTURE/hook.out" 2>> "$FIXTURE/hook.err"; then HOOK_STATUS=0; else HOOK_STATUS=$?; fi; }
# Expected writer argv records, byte-exact against ARGV_LOG.
_argv() { printf "CALL\0"; printf "%s\0" --file kcminputrc --group Mouse --key cursorTheme "$@"; }
# current "-" means the cursorTheme key is absent.
_cur_setup() {
  local state="$1" current="$2" prior="${3:-breeze_cursors}"
  module::install >/dev/null 2>&1 || return 1
  case "$state" in
    absent) ;;
    inactive) _cursor_act_write inactive || return 1 ;;
    active|activating) _cursor_act_write "$state" "$prior" || return 1 ;;
    *) return 1 ;;
  esac
  if [ "$current" = - ]; then rm -f "$KEY_FILE"; else printf "%s" "$current" > "$KEY_FILE"; fi
}
_cur_snapshot() {
  rm -f "$FIXTURE/key.before" "$FIXTURE/marker.before"; MARKER_BEFORE_ID=
  if [ -e "$KEY_FILE" ]; then cp "$KEY_FILE" "$FIXTURE/key.before" || return 1; fi
  if [ -e "$(ACT)" ]; then
    cp "$(ACT)" "$FIXTURE/marker.before" || return 1
    MARKER_BEFORE_ID="$(stat -c "%a %i" "$(ACT)")" || return 1
  fi
  : > "$READ_LOG"; : > "$MUTATION_LOG"; : > "$ARGV_LOG"; : > "$WRITE_LOG"; : > "$ETC_LOG"
}
_cur_unchanged() {
  if [ -e "$FIXTURE/key.before" ]; then cmp -s "$KEY_FILE" "$FIXTURE/key.before" || return 1
  else [ ! -e "$KEY_FILE" ] || return 1; fi
  if [ -e "$FIXTURE/marker.before" ]; then
    cmp -s "$(ACT)" "$FIXTURE/marker.before" || return 1
    [ "$(stat -c "%a %i" "$(ACT)")" = "$MARKER_BEFORE_ID" ] || return 1
  else
    [ ! -e "$(ACT)" ] || return 1
  fi
  [ ! -s "$MUTATION_LOG" ] && [ ! -s "$ARGV_LOG" ] && [ ! -s "$WRITE_LOG" ]
}
_cur_response() {
  READ_MODE=fault; READ_STATUS=0
  case "$1" in
    fail-empty) READ_STATUS=23; READ_RESPONSE= ;;
    fail-name) READ_STATUS=23; printf -v READ_RESPONSE "%s\n" "$2" ;;
    empty) READ_RESPONSE= ;;
    empty-line) printf -v READ_RESPONSE "\n" ;;
    embedded-newline) printf -v READ_RESPONSE "%s\nstate=inactive\n" "$2" ;;
    extra-newline) printf -v READ_RESPONSE "%s\n\n" "$2" ;;
    carriage-return) printf -v READ_RESPONSE "%s\r\n" "$2" ;;
    debugger-single) printf -v READ_RESPONSE "%s\n" -qmljsdebugger=x ;;
    debugger-double) printf -v READ_RESPONSE "%s\n" --qmljsdebugger=x ;;
    *) return 1 ;;
  esac
}
_cur_refusal_case() {
  local hook="$1" state="$2" current="$3" response="$4"
  _cur_setup "$state" "$current" || return 1
  _cur_snapshot || return 1
  _cur_response "$response" "$current" || return 1
  _run_hook "$hook"
  _cur_unchanged || return 1
  [ -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
_cur_confirm_case() {
  local hook="$1" state="$2" current="$3" prior="$4" confirm="$5"
  _cur_setup "$state" "$current" "$prior" || return 1
  _cur_snapshot || return 1
  CONFIRM_MODE="$confirm"
  _run_hook "$hook"
  _cur_unchanged || return 1
  [ -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
_cur_absent_lifecycle() {
  _cur_setup absent - || return 1
  _cur_snapshot || return 1
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF prior_cursortheme=__ATLAS_ABSENT__ "$(ACT)" || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  [ ! -e "$KEY_FILE" ] && grep -qxF state=inactive "$(ACT)" || return 1
  printf "write\ndelete\n" | cmp -s - "$MUTATION_LOG" || return 1
  { _argv Adwaita; _argv --delete ""; } | cmp -s - "$ARGV_LOG" || return 1
  printf "write %s\n" activating active inactive | cmp -s - "$WRITE_LOG"
}
_cur_access_fault() {
  ACCESS_TARGET=
  case "$1" in
    local-unreadable) ACCESS_TARGET="$CFG/kcminputrc"; printf "[Mouse]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET" ;;
    local-ancestor) mkdir -p "$FIXTURE/locked/config"; printf "[Mouse]\n" > "$FIXTURE/locked/config/kcminputrc"; XDG_CONFIG_HOME="$FIXTURE/locked/config"; ACCESS_TARGET="$FIXTURE/locked"; chmod 000 "$ACCESS_TARGET" ;;
    local-directory) ACCESS_TARGET="$CFG/kcminputrc"; mkdir "$ACCESS_TARGET" ;;
    local-dangling) ACCESS_TARGET="$CFG/kcminputrc"; ln -s "$FIXTURE/nowhere" "$ACCESS_TARGET" ;;
    local-dangling-root) ACCESS_TARGET="$FIXTURE/gone"; ln -s "$FIXTURE/nowhere-dir" "$ACCESS_TARGET"; XDG_CONFIG_HOME="$ACCESS_TARGET" ;;
    local-nondirectory-root) ACCESS_TARGET="$FIXTURE/config-file"; printf "x\n" > "$ACCESS_TARGET"; XDG_CONFIG_HOME="$ACCESS_TARGET" ;;
    local-unresolved-dotdot) ACCESS_TARGET="$CFG/kcminputrc"; printf "[Mouse]\ncursorTheme=Lexical\n" > "$ACCESS_TARGET"; XDG_CONFIG_HOME="$FIXTURE/missing/../config" ;;
    newline-root) printf -v XDG_CONFIG_HOME "%s/con\nfig" "$FIXTURE"; mkdir -p "$XDG_CONFIG_HOME" ;;
    relative-home-fallback) mkdir -p "$FIXTURE/.config"; ACCESS_TARGET="$FIXTURE/.config/kcminputrc"; printf "[Mouse]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET"; XDG_CONFIG_HOME=relative/config ;;
    empty-home-fallback) mkdir -p "$FIXTURE/.config"; ACCESS_TARGET="$FIXTURE/.config/kcminputrc"; printf "[Mouse]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET"; XDG_CONFIG_HOME= ;;
    # Unusable XDG_CONFIG_HOME with a non-absolute HOME: a readable relative decoy
    # under FIXTURE (the cwd) must not be accepted as the fallback root.
    relative-fallback-home) cd "$FIXTURE" || return 1; mkdir -p relative-home/.config; printf "[Mouse]\n" > relative-home/.config/kcminputrc; XDG_CONFIG_HOME=relative/config; HOME=relative-home ;;
    empty-fallback-home) cd "$FIXTURE" || return 1; XDG_CONFIG_HOME=; HOME= ;;
    system-unreadable) ACCESS_TARGET="$SYS/kcminputrc"; printf "[Mouse]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET" ;;
    system-ancestor) mkdir -p "$FIXTURE/locked-sys/xdg"; XDG_CONFIG_DIRS="$FIXTURE/locked-sys/xdg"; ACCESS_TARGET="$FIXTURE/locked-sys"; chmod 000 "$ACCESS_TARGET" ;;
    system-directory) ACCESS_TARGET="$SYS/kcminputrc"; mkdir "$ACCESS_TARGET" ;;
    system-dangling) ACCESS_TARGET="$SYS/kcminputrc"; ln -s "$FIXTURE/nowhere" "$ACCESS_TARGET" ;;
    dirs-relative-skipped) ACCESS_TARGET="$SYS/kcminputrc"; printf "[Mouse]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET"; XDG_CONFIG_DIRS="relative::$SYS" ;;
    dirs-fallback-etc) XDG_CONFIG_DIRS="relative:"; ETC_FAULT=/etc/xdg/kcminputrc ;;
    *) return 1 ;;
  esac
}
_cur_access_stat() {
  [ -n "$ACCESS_TARGET" ] || return 0
  stat -c "%a %F %s %Y" -- "$ACCESS_TARGET" || return 1
  if [ -f "$ACCESS_TARGET" ] && [ -r "$ACCESS_TARGET" ]; then cksum < "$ACCESS_TARGET"; fi
}
# The healthy reader returns current; "-" models a successful default after the fault.
_cur_access_case() {
  local hook="$1" kind="$2" current="$3" state=absent before
  [ "$hook" = activate ] || state=active
  _cur_setup "$state" "$current" || return 1
  _cur_access_fault "$kind" || return 1
  before="$(_cur_access_stat)" || return 1
  _cur_snapshot || return 1
  _run_hook "$hook"
  _cur_unchanged || return 1
  [ "$(_cur_access_stat)" = "$before" ] || return 1
  [ ! -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
# Native-r1 N3/N6: only kcminputrc is consulted; HOME root raw, DIRS entries lexical.
_cur_lookup_case() {
  _cur_setup absent breeze_cursors || return 1
  case "$1" in
    fresh-missing) XDG_CONFIG_HOME="$FIXTURE/fresh/config"; XDG_CONFIG_DIRS="$FIXTURE/fresh/xdg" ;;
    readable-symlink) printf "[Mouse]\n" > "$FIXTURE/real-kcminputrc"; ln -s "$FIXTURE/real-kcminputrc" "$CFG/kcminputrc"; ln -s "$FIXTURE/real-kcminputrc" "$SYS/kcminputrc" ;;
    spaces)
      mkdir -p "$FIXTURE/my config" "$FIXTURE/sys one" "$FIXTURE/sys two"
      printf "[Mouse]\n" > "$FIXTURE/my config/kcminputrc"; printf "[Mouse]\n" > "$FIXTURE/sys two/kcminputrc"
      XDG_CONFIG_HOME="$FIXTURE/my config"; XDG_CONFIG_DIRS="$FIXTURE/sys one:$FIXTURE/sys two" ;;
    home-symlink-dotdot)
      # Physical target is readable; the lexical $CFG destination is not.
      mkdir -p "$FIXTURE/physical/sub" "$FIXTURE/physical/config"; printf "[Mouse]\n" > "$FIXTURE/physical/config/kcminputrc"
      ln -s "$FIXTURE/physical/sub" "$FIXTURE/link"; printf "[Mouse]\n" > "$CFG/kcminputrc"; chmod 000 "$CFG/kcminputrc"
      XDG_CONFIG_HOME="$FIXTURE/link/../config" ;;
    dirs-symlink-dotdot)
      # Lexical target is readable; the physical destination is not.
      mkdir -p "$FIXTURE/physical/sub" "$FIXTURE/physical/dirsb" "$FIXTURE/dirsb"; printf "[Mouse]\n" > "$FIXTURE/dirsb/kcminputrc"
      printf "[Mouse]\n" > "$FIXTURE/physical/dirsb/kcminputrc"; chmod 000 "$FIXTURE/physical/dirsb/kcminputrc"
      ln -s "$FIXTURE/physical/sub" "$FIXTURE/link"; XDG_CONFIG_DIRS="$FIXTURE/link/../dirsb" ;;
    relative-entries)
      # A relative entry used against the working directory would hit the unreadable file.
      cd "$FIXTURE" || return 1
      mkdir -p "$FIXTURE/.config" "$FIXTURE/relative/config"; printf "[Mouse]\n" > "$FIXTURE/.config/kcminputrc"
      printf "[Mouse]\n" > "$FIXTURE/relative/config/kcminputrc"; chmod 000 "$FIXTURE/relative/config/kcminputrc"
      printf "[Mouse]\n" > "$SYS/kcminputrc"; XDG_CONFIG_HOME=relative/config; XDG_CONFIG_DIRS="relative/config::$SYS" ;;
    dirs-dot) mkdir -p "$FIXTURE/sys/xdg"; printf "[Mouse]\n" > "$FIXTURE/sys/xdg/kcminputrc"; XDG_CONFIG_DIRS="$FIXTURE/missing-dir/../sys/./xdg" ;;
    globals-ignored)
      printf "[Mouse]\ncursorTheme=FromGlobals\n" > "$CFG/kdeglobals"; printf "[Mouse]\ncursorTheme=FromGlobals\n" > "$SYS/system.kdeglobals"
      chmod 000 "$CFG/kdeglobals" "$SYS/system.kdeglobals"; unset KDE_SKIP_KDERC; ETC_FAULT=/etc/kde5rc ;;
    *) return 1 ;;
  esac
  _cur_snapshot || return 1
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF prior_cursortheme=breeze_cursors "$(ACT)" && grep -qxF state=active "$(ACT)" || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF state=inactive "$(ACT)" && [ "$(cat "$KEY_FILE")" = breeze_cursors ] || return 1
  printf "write\nwrite\n" | cmp -s - "$MUTATION_LOG" || return 1
  printf "write %s\n" activating active inactive | cmp -s - "$WRITE_LOG" || return 1
  [ ! -e "$FIXTURE/fresh" ] && [ ! -s "$ETC_LOG" ]
}
_cur_invalid_prior_case() {
  local hook="$1" state="$2" kind="$3" value
  _cur_setup "$state" Adwaita || return 1
  case "$kind" in
    carriage-return) printf -v value "breeze\rcursors" ;;
    debugger-single) value=-qmljsdebugger=x ;;
    debugger-double) value=--qmljsdebugger=x ;;
    *) return 1 ;;
  esac
  printf "schema=1\nstate=%s\nprior_cursortheme=%s\n" "$state" "$value" > "$(ACT)" || return 1
  _cur_snapshot || return 1
  _run_hook "$hook"
  _cur_unchanged || return 1
  [ ! -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
# Saved priors the shared predicate must keep: CRLF records, the legacy absence
# sentinel and option-like or slash names, restored after a bare --.
_cur_accepted_prior_case() {
  local kind="$1" value
  _cur_setup active Adwaita || return 1
  case "$kind" in
    crlf-record) value=breeze_cursors; printf "schema=1\r\nstate=active\r\nprior_cursortheme=%s\r\n" "$value" > "$(ACT)" || return 1 ;;
    legacy-absent) value=__ATLAS_ABSENT__ ;;
    slash) value=a/b ;;
    option) value=--delete ;;
    *) return 1 ;;
  esac
  [ "$kind" = crlf-record ] || printf "schema=1\nstate=active\nprior_cursortheme=%s\n" "$value" > "$(ACT)" || return 1
  _cur_snapshot || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF state=inactive "$(ACT)" || return 1
  if [ "$kind" = legacy-absent ]; then
    [ ! -e "$KEY_FILE" ] && _argv --delete "" | cmp -s - "$ARGV_LOG"
  else
    printf "%s" "$value" | cmp -s - "$KEY_FILE" && _argv -- "$value" | cmp -s - "$ARGV_LOG"
  fi
}
_cur_valid_prior_case() {
  local prior="$1" ending="$2" suffix=
  [ "$ending" != newline ] || printf -v suffix "\n"
  _cur_setup absent "$prior" || return 1
  _cur_snapshot || return 1
  READ_MODE=fault; READ_STATUS=0; READ_RESPONSE="$prior$suffix"
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  _cursor_act_load || return 1
  [ "$_CURSOR_ACT_STATE" = active ] && [ "$_CURSOR_ACT_PRIOR" = "$prior" ] || return 1
  cp "$(ACT)" "$FIXTURE/active.before" || return 1
  READ_RESPONSE="Adwaita$suffix"
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  cmp -s "$(ACT)" "$FIXTURE/active.before" || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF state=inactive "$(ACT)" && ! grep -q prior_cursortheme "$(ACT)" || return 1
  printf "%s" "$prior" | cmp -s - "$KEY_FILE" || return 1
  { _argv Adwaita; _argv -- "$prior"; } | cmp -s - "$ARGV_LOG" || return 1
  printf "write\nwrite\n" | cmp -s - "$MUTATION_LOG" || return 1
  printf "write %s\n" activating active inactive | cmp -s - "$WRITE_LOG" || return 1
  : > "$READ_LOG"; READ_STATUS=23
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] && [ ! -s "$READ_LOG" ]
}
_cur_retry_case() {
  local hook="$1" state="$2" current="$3"
  _cur_refusal_case "$hook" "$state" "$current" fail-name || return 1
  READ_MODE=healthy
  _run_hook "$hook"; [ "$HOOK_STATUS" = 0 ] || return 1
  if [ "$hook" = activate ]; then
    printf "write\n" | cmp -s - "$MUTATION_LOG" && printf "write %s\n" activating active | cmp -s - "$WRITE_LOG" &&
      grep -qxF state=active "$(ACT)" && grep -qxF prior_cursortheme=breeze_cursors "$(ACT)" && [ "$(cat "$KEY_FILE")" = Adwaita ]
  else
    printf "write\n" | cmp -s - "$MUTATION_LOG" && printf "write inactive\n" | cmp -s - "$WRITE_LOG" &&
      grep -qxF state=inactive "$(ACT)" && [ "$(cat "$KEY_FILE")" = breeze_cursors ]
  fi
}
_cur_install_independent() {
  printf "[Mouse]\n" > "$CFG/kcminputrc"; chmod 000 "$CFG/kcminputrc"
  READ_MODE=fault; READ_STATUS=23; READ_RESPONSE=; CONFIRM_MODE=fail
  if ! module::install >/dev/null 2>&1; then return 1; fi
  if ! module::update >/dev/null 2>&1; then return 1; fi
  if ! module::verify >/dev/null 2>&1; then return 1; fi
  [ ! -e "$(ACT)" ] && [ ! -s "$READ_LOG" ] && [ ! -s "$MUTATION_LOG" ] && [ ! -s "$ARGV_LOG" ] && [ ! -s "$WRITE_LOG" ] && [ "$(cat "$KEY_FILE")" = breeze_cursors ]
}
_cur_inactive_noop() {
  _cur_setup "$1" breeze_cursors || return 1
  printf "[Mouse]\n" > "$CFG/kcminputrc"; chmod 000 "$CFG/kcminputrc"
  _cur_snapshot || return 1
  _cur_response fail-name Adwaita || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  _cur_unchanged && [ ! -s "$READ_LOG" ]
}
'
CUR_READ_PRE="${CUR_READ_PRE%$'\n'}"

for cursor_state in absent inactive activating active; do
  cursor_current=breeze_cursors; [ "$cursor_state" != active ] || cursor_current=Adwaita
  for cursor_response in fail-empty fail-name; do
    assert_status "cursor activate $cursor_state refuses $cursor_response read without mutation" 0 \
      bash -c "$CUR_READ_PRE; _cur_refusal_case \"\$@\"" _ activate "$cursor_state" "$cursor_current" "$cursor_response"
  done
done
for cursor_state_current in active:Adwaita active:breeze_cursors activating:Adwaita; do
  for cursor_response in fail-empty fail-name; do
    assert_status "cursor deactivate $cursor_state_current refuses $cursor_response read without mutation" 0 \
      bash -c "$CUR_READ_PRE; _cur_refusal_case \"\$@\"" _ deactivate "${cursor_state_current%%:*}" "${cursor_state_current#*:}" "$cursor_response"
  done
done
for cursor_response in empty empty-line embedded-newline extra-newline carriage-return debugger-single debugger-double; do
  assert_status "cursor activate rejects $cursor_response fresh read before writing state" 0 \
    bash -c "$CUR_READ_PRE; _cur_refusal_case \"\$@\"" _ activate absent breeze_cursors "$cursor_response"
  assert_status "cursor interrupted deactivate rejects $cursor_response read without mutation" 0 \
    bash -c "$CUR_READ_PRE; _cur_refusal_case \"\$@\"" _ deactivate activating Adwaita "$cursor_response"
done
assert_status "cursor activate refuses literal absence sentinel" 0 \
  bash -c "$CUR_READ_PRE; _cur_confirm_case activate absent __ATLAS_ABSENT__ breeze_cursors healthy"
assert_status "cursor interrupted deactivate refuses literal absence sentinel" 0 \
  bash -c "$CUR_READ_PRE; _cur_confirm_case deactivate activating __ATLAS_ABSENT__ breeze_cursors healthy"
assert_status "cursor deactivate does not finalize absent prior from literal sentinel" 0 \
  bash -c "$CUR_READ_PRE; _cur_confirm_case deactivate active __ATLAS_ABSENT__ __ATLAS_ABSENT__ healthy"
for cursor_confirm in fail malformed changed; do
  assert_status "cursor activate refuses absent key on $cursor_confirm confirmation" 0 \
    bash -c "$CUR_READ_PRE; _cur_confirm_case activate absent - breeze_cursors $cursor_confirm"
done
assert_status "cursor deactivate does not finalize absent prior on failed confirmation" 0 \
  bash -c "$CUR_READ_PRE; _cur_confirm_case deactivate active - __ATLAS_ABSENT__ fail"
assert_status "cursor true missing key activates and restores by delete" 0 \
  bash -c "$CUR_READ_PRE; _cur_absent_lifecycle"
for cursor_kind in local-unreadable local-ancestor local-directory local-dangling local-dangling-root \
  local-nondirectory-root local-unresolved-dotdot newline-root relative-home-fallback empty-home-fallback \
  relative-fallback-home empty-fallback-home system-unreadable system-ancestor system-directory system-dangling \
  dirs-relative-skipped dirs-fallback-etc; do
  assert_status "cursor activate access guard refuses $cursor_kind before read" 0 \
    bash -c "$CUR_READ_PRE; _cur_access_case \"\$@\"" _ activate "$cursor_kind" breeze_cursors
done
for cursor_kind in local-unreadable system-unreadable; do
  assert_status "cursor activate access guard refuses $cursor_kind despite successful default" 0 \
    bash -c "$CUR_READ_PRE; _cur_access_case \"\$@\"" _ activate "$cursor_kind" -
done
for cursor_kind in local-unreadable system-dangling local-unresolved-dotdot dirs-fallback-etc; do
  assert_status "cursor deactivate access guard refuses $cursor_kind before restore" 0 \
    bash -c "$CUR_READ_PRE; _cur_access_case \"\$@\"" _ deactivate "$cursor_kind" Adwaita
done
for cursor_kind in fresh-missing readable-symlink spaces home-symlink-dotdot dirs-symlink-dotdot relative-entries dirs-dot globals-ignored; do
  assert_status "cursor lookup accepts $cursor_kind and completes lifecycle" 0 \
    bash -c "$CUR_READ_PRE; _cur_lookup_case \"\$@\"" _ "$cursor_kind"
done
for cursor_hook_state in activate:active activate:activating deactivate:active deactivate:activating; do
  for cursor_kind in carriage-return debugger-single debugger-double; do
    assert_status "cursor ${cursor_hook_state%%:*} ${cursor_hook_state#*:} preserves and refuses $cursor_kind prior record" 0 \
      bash -c "$CUR_READ_PRE; _cur_invalid_prior_case \"\$@\"" _ "${cursor_hook_state%%:*}" "${cursor_hook_state#*:}" "$cursor_kind"
  done
done
for cursor_kind in crlf-record legacy-absent slash option; do
  assert_status "cursor deactivate accepts $cursor_kind prior record and restores exactly" 0 \
    bash -c "$CUR_READ_PRE; _cur_accepted_prior_case \"\$@\"" _ "$cursor_kind"
done
for cursor_prior in "Breeze Snow" "Thème 夜" a/b x=y -dash --delete -h --help --help-all -qmljsdebugger __ATLAS_CURSOR_CONFIRM_ABSENT__; do
  assert_status "cursor preserves exact $cursor_prior prior with newline output and restores after --" 0 \
    bash -c "$CUR_READ_PRE; _cur_valid_prior_case \"\$@\"" _ "$cursor_prior" newline
done
for cursor_prior in "Breeze Snow" --delete; do
  assert_status "cursor preserves exact $cursor_prior prior with none output and restores after --" 0 \
    bash -c "$CUR_READ_PRE; _cur_valid_prior_case \"\$@\"" _ "$cursor_prior" none
done
for cursor_hook_state in activate:absent:breeze_cursors activate:activating:breeze_cursors deactivate:active:Adwaita deactivate:activating:Adwaita; do
  cursor_rest="${cursor_hook_state#*:}"
  assert_status "cursor ${cursor_hook_state%:*} retries after failed read with original prior" 0 \
    bash -c "$CUR_READ_PRE; _cur_retry_case \"\$@\"" _ "${cursor_hook_state%%:*}" "${cursor_rest%%:*}" "${cursor_rest#*:}"
done
assert_status "cursor install update and verify ignore reader and access faults" 0 \
  bash -c "$CUR_READ_PRE; _cur_install_independent"
for cursor_state in absent inactive; do
  assert_status "cursor deactivate $cursor_state does not consult the failing reader" 0 \
    bash -c "$CUR_READ_PRE; _cur_inactive_noop \"\$@\"" _ "$cursor_state"
done

# =============================================================================
# desktop/icons  (kdeglobals [Icons] Theme -> Papirus-Dark; tool via override)
# =============================================================================
ICO_PRE='
set -euo pipefail
HOME="$(mktemp -d)"; export HOME
trap "rm -rf \"$HOME\"" EXIT
XDG_DATA_HOME="$HOME/.local/share"; export XDG_DATA_HOME
ATLAS_STATE_DIR="$HOME/.local/state/atlas"; export ATLAS_STATE_DIR
KEY_FILE="$HOME/icontheme"; export KEY_FILE
printf breeze > "$KEY_FILE"
CHANGE_LOG="$HOME/changeicons.log"; export CHANGE_LOG
# temp executable standing in for /usr/libexec/plasma-changeicons: records argv,
# writes the given name verbatim into the backing key (never validates).
CHANGE="$HOME/plasma-changeicons"; export CHANGE
printf "%s\n" "#!/usr/bin/env bash" "printf %s \"\$1\" > \"$KEY_FILE\"" "printf %s\\\\n \"\$*\" >> \"$CHANGE_LOG\"" > "$CHANGE"
chmod +x "$CHANGE"
ATLAS_ICONS_CHANGEICONS="$CHANGE"; export ATLAS_ICONS_CHANGEICONS
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/modules/desktop/icons/module.sh"
os::is_fedora() { [ "${FEDORA_OK:-1}" = 1 ]; }
os::pkg_installed() { return 0; }
os::dnf_install() { return 0; }
kreadconfig6() { local d=""; while [ $# -gt 0 ]; do case "$1" in --default) d="$2"; shift 2 ;; *) shift ;; esac; done; if [ -e "$KEY_FILE" ]; then cat "$KEY_FILE"; else printf "%s\n" "$d"; fi; }
kwriteconfig6() { local del=0 a val=""; for a in "$@"; do [ "$a" = "--delete" ] && del=1; done; val="${@: -1}"; if [ "$del" = 1 ]; then rm -f "$KEY_FILE"; else printf "%s" "$val" > "$KEY_FILE"; fi; return 0; }
ACT() { _icons_act_marker; }
'
ICO_PRE="${ICO_PRE%$'\n'}"

assert_status "icons: activate fails when not installed" 1 bash -c "$ICO_PRE; module::activate >/dev/null 2>&1; [ ! -e \"\$(ACT)\" ]; exit 1"
assert_status "icons: activate fails when ATLAS_ICONS_CHANGEICONS is non-executable" 1 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; ATLAS_ICONS_CHANGEICONS=\"\$HOME/nope\"; _ICONS_CHANGEICONS=\"\$HOME/nope\"; module::activate 2>/dev/null"
assert_status "icons: activate records prior, applies Papirus-Dark, invokes tool mock" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = Papirus-Dark ]; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_icontheme=breeze \"\$(ACT)\"; grep -q Papirus-Dark \"\$CHANGE_LOG\""
assert_status "icons: activate never runs real /usr/libexec (only the override mock's log has entries)" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; [ -s \"\$CHANGE_LOG\" ]; [ \"\$_ICONS_CHANGEICONS\" = \"\$CHANGE\" ]"
assert_status "icons: activate reports applies live or on next login" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; out=\"\$(module::activate 2>&1)\"; case \"\$out\" in *'next login'*) exit 0 ;; *) exit 1 ;; esac"
assert_status "icons: second activate is a byte-identical no-op" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; cp \"\$(ACT)\" \"\$HOME/m1\"; module::activate >/dev/null 2>&1; cmp -s \"\$HOME/m1\" \"\$(ACT)\"; grep -qxF state=active \"\$(ACT)\""
assert_status "icons: deactivate restores prior via the tool and drops prior_*" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = breeze ]; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_icontheme \"\$(ACT)\""
assert_status "icons: absent sentinel recorded when key did not exist" 0 bash -c "$ICO_PRE; rm -f \"\$KEY_FILE\"; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; grep -qxF prior_icontheme=__ATLAS_ABSENT__ \"\$(ACT)\"; [ \"\$(cat \"\$KEY_FILE\")\" = Papirus-Dark ]"
assert_status "icons: deactivate deletes the key (kwriteconfig6 --delete) when prior was absent" 0 bash -c "$ICO_PRE; rm -f \"\$KEY_FILE\"; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ ! -e \"\$KEY_FILE\" ]; grep -qxF state=inactive \"\$(ACT)\""
assert_status "icons: activate refuses to clobber user drift and preserves prior" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf Oxygen > \"\$KEY_FILE\"; module::activate 2>/dev/null && exit 1; grep -qxF prior_icontheme=breeze \"\$(ACT)\""
assert_status "icons: deactivate refuses to clobber user drift" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf Oxygen > \"\$KEY_FILE\"; module::deactivate 2>/dev/null && exit 1; [ \"\$(cat \"\$KEY_FILE\")\" = Oxygen ]"
assert_status "icons: interrupted activate reuses recorded prior, never launders it" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; _icons_act_write activating breeze; printf Papirus-Dark > \"\$KEY_FILE\"; module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_icontheme=breeze \"\$(ACT)\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = breeze ]"
assert_status "icons: interrupted deactivate finalizes without misreporting drift" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; _icons_act_write active breeze; printf breeze > \"\$KEY_FILE\"; module::deactivate >/dev/null 2>&1; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_icontheme \"\$(ACT)\"; [ \"\$(cat \"\$KEY_FILE\")\" = breeze ]"
# Honest restore of a removed prior: the tool writes whatever name it is given;
# restore SUCCEEDS at writing the recorded selection — there is no tool-error path.
assert_status "icons: honest restore of a removed-package prior always succeeds" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; _icons_act_write active Some-Removed-Theme; printf Papirus-Dark > \"\$KEY_FILE\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = Some-Removed-Theme ]; grep -qxF state=inactive \"\$(ACT)\""

# =============================================================================
# desktop/fonts  (kdeglobals [General] font + fixed; two-key per-key resumable)
# =============================================================================
FON_PRE='
set -euo pipefail
HOME="$(mktemp -d)"; export HOME
trap "rm -rf \"$HOME\"" EXIT
XDG_DATA_HOME="$HOME/.local/share"; export XDG_DATA_HOME
ATLAS_STATE_DIR="$HOME/.local/state/atlas"; export ATLAS_STATE_DIR
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/modules/desktop/fonts/module.sh"
os::is_fedora() { [ "${FEDORA_OK:-1}" = 1 ]; }
# Two backing files, keyed by --key font vs --key fixed.
FONT_GENERAL_FILE="$HOME/font_general"; export FONT_GENERAL_FILE
FONT_FIXED_FILE="$HOME/font_fixed"; export FONT_FIXED_FILE
printf "Noto Sans,10,-1,5,50,0,0,0,0,0" > "$FONT_GENERAL_FILE"
printf "Hack,10,-1,5,50,0,0,0,0,0" > "$FONT_FIXED_FILE"
_fon_file() { local k="$1"; case "$k" in font) printf "%s" "$FONT_GENERAL_FILE" ;; fixed) printf "%s" "$FONT_FIXED_FILE" ;; esac; }
kreadconfig6() { local d="" key=""; while [ $# -gt 0 ]; do case "$1" in --default) d="$2"; shift 2 ;; --key) key="$2"; shift 2 ;; *) shift ;; esac; done; local f; f="$(_fon_file "$key")"; if [ -e "$f" ]; then cat "$f"; else printf "%s\n" "$d"; fi; }
kwriteconfig6() { local del=0 key="" a val=""; local -a args=("$@"); for a in "$@"; do [ "$a" = "--delete" ] && del=1; done; while [ $# -gt 0 ]; do case "$1" in --key) key="$2"; shift 2 ;; *) shift ;; esac; done; val="${args[@]: -1}"; local f; f="$(_fon_file "$key")"; if [ "$del" = 1 ]; then rm -f "$f"; else printf "%s" "$val" > "$f"; fi; return 0; }
# seed a valid install marker WITHOUT network download.
_fon_install() { _fonts_marker_write installed; }
ACT() { _fonts_act_marker; }
GEN="Inter,10,-1,5,50,0,0,0,0,0"
FIX="JetBrainsMono Nerd Font,10,-1,5,50,0,0,0,0,0"
'
FON_PRE="${FON_PRE%$'\n'}"

assert_status "fonts: activate fails when not installed" 1 bash -c "$FON_PRE; module::activate >/dev/null 2>&1; [ ! -e \"\$(ACT)\" ]; exit 1"
assert_status "fonts: activate fails when kwriteconfig6 absent" 1 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; command() { if [ \"\$1\" = -v ] && { [ \"\$2\" = kwriteconfig6 ] || [ \"\$2\" = kreadconfig6 ]; }; then return 1; fi; builtin command \"\$@\"; }; module::activate 2>/dev/null"
assert_status "fonts: deactivate is a no-op before activation" 0 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; module::deactivate"
# records BOTH priors, both keys hold their Atlas descriptors, applies at next login
assert_status "fonts: activate records both priors and applies both Atlas descriptors" 0 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; module::activate >/dev/null 2>&1; [ \"\$(cat \"\$FONT_GENERAL_FILE\")\" = \"\$GEN\" ]; [ \"\$(cat \"\$FONT_FIXED_FILE\")\" = \"\$FIX\" ]; grep -qxF state=active \"\$(ACT)\"; grep -qxF 'prior_font_general=Noto Sans,10,-1,5,50,0,0,0,0,0' \"\$(ACT)\"; grep -qxF 'prior_font_fixed=Hack,10,-1,5,50,0,0,0,0,0' \"\$(ACT)\""
assert_status "fonts: activate reports applies at next login" 0 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; out=\"\$(module::activate 2>&1)\"; case \"\$out\" in *'next login'*) exit 0 ;; *) exit 1 ;; esac"
assert_status "fonts: second activate is a byte-identical no-op" 0 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; module::activate >/dev/null 2>&1; cp \"\$(ACT)\" \"\$HOME/m1\"; module::activate >/dev/null 2>&1; cmp -s \"\$HOME/m1\" \"\$(ACT)\"; grep -qxF state=active \"\$(ACT)\""
assert_status "fonts: deactivate restores both priors exactly and drops prior_*" 0 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$FONT_GENERAL_FILE\")\" = 'Noto Sans,10,-1,5,50,0,0,0,0,0' ]; [ \"\$(cat \"\$FONT_FIXED_FILE\")\" = 'Hack,10,-1,5,50,0,0,0,0,0' ]; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_font \"\$(ACT)\""
# independent sentinels: font set, fixed absent -> restore general, delete fixed
assert_status "fonts: independent absent sentinels round-trip per key" 0 bash -c "$FON_PRE; rm -f \"\$FONT_FIXED_FILE\"; _fon_install >/dev/null 2>&1; module::activate >/dev/null 2>&1; grep -qxF 'prior_font_general=Noto Sans,10,-1,5,50,0,0,0,0,0' \"\$(ACT)\"; grep -qxF prior_font_fixed=__ATLAS_ABSENT__ \"\$(ACT)\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$FONT_GENERAL_FILE\")\" = 'Noto Sans,10,-1,5,50,0,0,0,0,0' ]; [ ! -e \"\$FONT_FIXED_FILE\" ]; grep -qxF state=inactive \"\$(ACT)\""
# interrupted-activate write-once: both keys at Atlas, state=activating -> reuse priors
assert_status "fonts: interrupted activate reuses recorded priors, never launders them" 0 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; _fonts_act_write activating 'Noto Sans,10,-1,5,50,0,0,0,0,0' 'Hack,10,-1,5,50,0,0,0,0,0'; printf %s \"\$GEN\" > \"\$FONT_GENERAL_FILE\"; printf %s \"\$FIX\" > \"\$FONT_FIXED_FILE\"; module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(ACT)\"; grep -qxF 'prior_font_general=Noto Sans,10,-1,5,50,0,0,0,0,0' \"\$(ACT)\"; grep -qxF 'prior_font_fixed=Hack,10,-1,5,50,0,0,0,0,0' \"\$(ACT)\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$FONT_GENERAL_FILE\")\" = 'Noto Sans,10,-1,5,50,0,0,0,0,0' ]; [ \"\$(cat \"\$FONT_FIXED_FILE\")\" = 'Hack,10,-1,5,50,0,0,0,0,0' ]"
# THE Rev-1 data-loss hole: state=active, font at prior (restored), fixed at Atlas (not).
# deactivate must FINISH: skip font (case 2), restore fixed (case 1), end inactive, lose neither prior.
assert_status "fonts: one-key-restored interrupted deactivate finishes both, no prior lost" 0 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; _fonts_act_write active 'Noto Sans,10,-1,5,50,0,0,0,0,0' 'Hack,10,-1,5,50,0,0,0,0,0'; printf %s 'Noto Sans,10,-1,5,50,0,0,0,0,0' > \"\$FONT_GENERAL_FILE\"; printf %s \"\$FIX\" > \"\$FONT_FIXED_FILE\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$FONT_GENERAL_FILE\")\" = 'Noto Sans,10,-1,5,50,0,0,0,0,0' ]; [ \"\$(cat \"\$FONT_FIXED_FILE\")\" = 'Hack,10,-1,5,50,0,0,0,0,0' ]; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_font \"\$(ACT)\""
# mixed drift refuse (case 3): one key at Atlas, other at a genuine third value.
# deactivate refuses BEFORE touching either key; activate refuses to re-record.
assert_status "fonts: mixed drift -> deactivate refuses before touching either key" 0 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf %s 'Comic Sans,10,-1,5,50,0,0,0,0,0' > \"\$FONT_FIXED_FILE\"; module::deactivate 2>/dev/null && exit 1; [ \"\$(cat \"\$FONT_GENERAL_FILE\")\" = \"\$GEN\" ]; [ \"\$(cat \"\$FONT_FIXED_FILE\")\" = 'Comic Sans,10,-1,5,50,0,0,0,0,0' ]; grep -qxF 'prior_font_general=Noto Sans,10,-1,5,50,0,0,0,0,0' \"\$(ACT)\""
assert_status "fonts: mixed drift -> activate refuses to re-record over existing prior" 0 bash -c "$FON_PRE; _fon_install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf %s 'Comic Sans,10,-1,5,50,0,0,0,0,0' > \"\$FONT_FIXED_FILE\"; module::activate 2>/dev/null && exit 1; [ \"\$(cat \"\$FONT_FIXED_FILE\")\" = 'Comic Sans,10,-1,5,50,0,0,0,0,0' ]; grep -qxF 'prior_font_fixed=Hack,10,-1,5,50,0,0,0,0,0' \"\$(ACT)\""
# strict parser: a marker with only ONE prior_* under active must be rejected.
assert_status "fonts: parser rejects a marker with only one prior_* under active" 1 bash -c "$FON_PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; chmod 700 \"\$d\"; printf 'schema=1\nstate=active\nprior_font_general=X\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _fonts_act_load 2>/dev/null"
assert_status "fonts: parser rejects prior_* under inactive" 1 bash -c "$FON_PRE; d=\"\$(dirname \"\$(ACT)\")\"; mkdir -p \"\$d\"; chmod 700 \"\$d\"; printf 'schema=1\nstate=inactive\nprior_font_general=X\n' > \"\$(ACT)\"; chmod 600 \"\$(ACT)\"; _fonts_act_load 2>/dev/null"
