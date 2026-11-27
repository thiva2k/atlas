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
# READ_MODE=fault replaces the primary (absent-default) read before any writer
# call; CONFIRM_MODE faults any other default. After a writer call (WROTE=1),
# POST_WRITE_READ=fail returns status 23 with the stored value or default, and
# malformed adds an extra trailing newline; healthy reads the key file.
READ_MODE=healthy; READ_RESPONSE=; READ_STATUS=0; CONFIRM_MODE=healthy
WROTE=0; WRITER_MODE=healthy; POST_WRITE_READ=healthy
kreadconfig6() {
  local d=""
  while [ $# -gt 0 ]; do case "$1" in --default) d="$2"; shift 2 ;; *) shift ;; esac; done
  printf "read %s\n" "$d" >> "$READ_LOG"
  if [ "$WROTE" = 1 ]; then
    case "$POST_WRITE_READ" in
      fail) if [ -e "$KEY_FILE" ]; then cat "$KEY_FILE"; printf "\n"; else printf "%s\n" "$d"; fi; return 23 ;;
      malformed) if [ -e "$KEY_FILE" ]; then cat "$KEY_FILE"; printf "\n\n"; else printf "%s\n\n" "$d"; fi; return 0 ;;
    esac
  fi
  if [ "$d" = "$_CURSOR_ACT_ABSENT" ]; then
    if [ "$READ_MODE" = fault ] && [ "$WROTE" = 0 ]; then printf "%s" "$READ_RESPONSE"; return "$READ_STATUS"; fi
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
# Every call sets WROTE=1. WRITER_MODE=silent exits 0 without saving (native
# sync-fault F1); wrong exits 0 and stores Oxygen, even for --delete.
kwriteconfig6() {
  local opts=1 del=0 have=0 val=
  { printf "CALL\0"; printf "%s\0" "$@"; } >> "$ARGV_LOG"
  WROTE=1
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
  case "$WRITER_MODE" in
    silent) return 0 ;;
    wrong) printf "wrong\n" >> "$MUTATION_LOG"; printf Oxygen > "$KEY_FILE"; return 0 ;;
  esac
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
  # Re-arm the pre-write fault response so this framing still reaches the hooks.
  WROTE=0; READ_RESPONSE="Adwaita$suffix"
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

# --- cursor save verification: kwriteconfig6 can exit 0 without saving (native sync-fault) ---
CUR_SAVE_PRE="$CUR_READ_PRE"'
# "-" means the cursorTheme key is absent.
_cur_key_is() { if [ "$1" = - ]; then [ ! -e "$KEY_FILE" ]; else printf "%s" "$1" | cmp -s - "$KEY_FILE"; fi; }
# One faulted hook call: the writer runs once, then no terminal record is written.
# $1 hook, $2 record state, $3 prior, $4 WRITER_MODE, $5 POST_WRITE_READ, $6 CONFIRM_MODE.
_cur_save_case() {
  local hook="$1" state="$2" prior="$3" key=Adwaita want
  [ "$hook" = deactivate ] || key="$prior"
  _cur_setup "$state" "$key" "$prior" || return 1
  _cur_snapshot || return 1
  : > "$FIXTURE/hook.err"
  WROTE=0; WRITER_MODE="$4"; POST_WRITE_READ="$5"; CONFIRM_MODE="$6"
  _run_hook "$hook"
  [ "$HOOK_STATUS" -ne 0 ] || return 1
  case "$4" in
    silent) want="$key" ;;
    wrong) want=Oxygen ;;
    *) want=Adwaita; [ "$hook" = activate ] || want="$prior"; [ "$want" != __ATLAS_ABSENT__ ] || want=- ;;
  esac
  _cur_key_is "$want" || return 1
  if [ "$hook" = activate ]; then
    _argv Adwaita | cmp -s - "$ARGV_LOG" || return 1
    printf "write activating\n" | cmp -s - "$WRITE_LOG" || return 1
    _cursor_act_load && [ "$_CURSOR_ACT_STATE" = activating ] && [ "$_CURSOR_ACT_PRIOR" = "$prior" ]
  else
    if [ "$prior" = __ATLAS_ABSENT__ ]; then _argv --delete "" | cmp -s - "$ARGV_LOG" || return 1
    else _argv -- "$prior" | cmp -s - "$ARGV_LOG" || return 1; fi
    [ ! -s "$WRITE_LOG" ] && cmp -s "$(ACT)" "$FIXTURE/marker.before" && [ "$(stat -c "%a %i" "$(ACT)")" = "$MARKER_BEFORE_ID" ]
  fi
}
# A healthy write whose post-write read fails must not claim that nothing changed.
_cur_save_message_case() {
  _cur_save_case activate absent breeze_cursors healthy fail healthy || return 1
  ! grep -qF "no cursor setting or activation record was changed" "$FIXTURE/hook.err" &&
    ! grep -qF "no settings/state changed" "$FIXTURE/hook.err" &&
    grep -qF "may already have been written" "$FIXTURE/hook.err"
}
# Retry after a faulted call; fault switches reset between hook calls.
_cur_save_retry_case() {
  local hook="$1" prior="$2" mode="$3" post="$4" state=active
  [ "$hook" = deactivate ] || state=absent
  _cur_save_case "$hook" "$state" "$prior" "$mode" "$post" healthy || return 1
  cp "$ARGV_LOG" "$FIXTURE/argv.first" || return 1
  : > "$FIXTURE/hook.err"
  WROTE=0; WRITER_MODE=healthy; POST_WRITE_READ=healthy
  _run_hook "$hook"
  case "$hook:$mode:$post" in
    activate:silent:healthy)
      [ "$HOOK_STATUS" = 0 ] && _cur_key_is Adwaita || return 1
      _cursor_act_load && [ "$_CURSOR_ACT_STATE" = active ] && [ "$_CURSOR_ACT_PRIOR" = "$prior" ] || return 1
      { _argv Adwaita; _argv Adwaita; } | cmp -s - "$ARGV_LOG" &&
        printf "write %s\n" activating activating active | cmp -s - "$WRITE_LOG" ;;
    deactivate:silent:healthy)
      [ "$HOOK_STATUS" = 0 ] && grep -qxF state=inactive "$(ACT)" && ! grep -q prior_cursortheme "$(ACT)" || return 1
      printf "write inactive\n" | cmp -s - "$WRITE_LOG" || return 1
      if [ "$prior" = __ATLAS_ABSENT__ ]; then
        _cur_key_is - && { _argv --delete ""; _argv --delete ""; } | cmp -s - "$ARGV_LOG"
      else
        _cur_key_is "$prior" && { _argv -- "$prior"; _argv -- "$prior"; } | cmp -s - "$ARGV_LOG"
      fi ;;
    deactivate:healthy:fail)
      # Already restored: finalize from the read, with no second writer call.
      [ "$HOOK_STATUS" = 0 ] && grep -qxF state=inactive "$(ACT)" && _cur_key_is "$prior" || return 1
      cmp -s "$FIXTURE/argv.first" "$ARGV_LOG" && printf "write inactive\n" | cmp -s - "$WRITE_LOG" ;;
    deactivate:wrong:healthy)
      # Neither Adwaita nor the prior: refuse as drift, with no second writer call.
      [ "$HOOK_STATUS" -ne 0 ] && _cur_key_is Oxygen && [ ! -s "$WRITE_LOG" ] || return 1
      cmp -s "$(ACT)" "$FIXTURE/marker.before" && [ "$(stat -c "%a %i" "$(ACT)")" = "$MARKER_BEFORE_ID" ] || return 1
      cmp -s "$FIXTURE/argv.first" "$ARGV_LOG" && grep -qF "changed since activation" "$FIXTURE/hook.err" ;;
    *) return 1 ;;
  esac
}
'
CUR_SAVE_PRE="${CUR_SAVE_PRE%$'\n'}"

# A1-A3, A4-A6: activate, record stays activating with the original prior.
for cursor_state in absent activating inactive; do
  assert_status "cursor save activate $cursor_state silent write keeps activating record" 0 \
    bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ activate "$cursor_state" breeze_cursors silent healthy healthy
done
assert_status "cursor save activate wrong write keeps activating record" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ activate absent breeze_cursors wrong healthy healthy
for cursor_post in fail malformed; do
  assert_status "cursor save activate $cursor_post post-write read keeps activating record" 0 \
    bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ activate absent breeze_cursors healthy "$cursor_post" healthy
done
# D1-D4: named restore, record unchanged.
assert_status "cursor save named restore silent write keeps active record" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ deactivate active breeze_cursors silent healthy healthy
assert_status "cursor save named restore wrong write keeps active record" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ deactivate active breeze_cursors wrong healthy healthy
assert_status "cursor save named restore fail post-write read keeps active record" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ deactivate active breeze_cursors healthy fail healthy
assert_status "cursor save interrupted named restore silent write keeps activating record" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ deactivate activating breeze_cursors silent healthy healthy
# X1-X4: absent restore by delete, record unchanged.
assert_status "cursor save absent restore silent delete keeps active record" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ deactivate active __ATLAS_ABSENT__ silent healthy healthy
assert_status "cursor save absent restore wrong delete keeps active record" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ deactivate active __ATLAS_ABSENT__ wrong healthy healthy
assert_status "cursor save absent restore fail post-write read keeps active record" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ deactivate active __ATLAS_ABSENT__ healthy fail healthy
assert_status "cursor save absent restore failed post-write confirmation keeps active record" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_case \"\$@\"" _ deactivate active __ATLAS_ABSENT__ healthy healthy fail
# P1: message truth after a write.
assert_status "cursor save post-write read failure does not claim nothing changed" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_message_case"
# R1-R5: retries.
assert_status "cursor save activate retries silent write to active with original prior" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_retry_case \"\$@\"" _ activate breeze_cursors silent healthy
assert_status "cursor save named restore retries silent write to inactive" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_retry_case \"\$@\"" _ deactivate breeze_cursors silent healthy
assert_status "cursor save absent restore retries silent delete to inactive" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_retry_case \"\$@\"" _ deactivate __ATLAS_ABSENT__ silent healthy
assert_status "cursor save unconfirmed named restore finalizes without another write" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_retry_case \"\$@\"" _ deactivate breeze_cursors healthy fail
assert_status "cursor save wrong restore value then refuses as drift without another write" 0 \
  bash -c "$CUR_SAVE_PRE; _cur_save_retry_case \"\$@\"" _ deactivate breeze_cursors wrong healthy

# =============================================================================
# desktop/icons  (kdeglobals [Icons] Theme -> Papirus-Dark; tool via override)
# =============================================================================
ICO_PRE='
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
# KConfig skips /etc/kde5rc while KDE_SKIP_KDERC is set; kde5rc cases unset it locally.
export KDE_SKIP_KDERC=1
unset DBUS_SYSTEM_BUS_ADDRESS DBUS_STARTER_ADDRESS DBUS_STARTER_BUS_TYPE DISPLAY WAYLAND_DISPLAY XAUTHORITY SESSION_MANAGER SSH_AUTH_SOCK
unset QT_QPA_PLATFORM QT_QPA_OFFSCREEN_NO_GLX QT_QPA_PLATFORMTHEME QT_IM_MODULE QT_IM_MODULES
export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/no-session-bus"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CONFIG_DIRS" "$XDG_DATA_HOME" "$XDG_DATA_DIRS" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR" "$GNUPGHOME"
chmod 700 "$XDG_RUNTIME_DIR" "$GNUPGHOME"
ATLAS_STATE_DIR="$FIXTURE/.local/state/atlas"; export ATLAS_STATE_DIR
# [Icons] Theme mocked by a file: present => that value; absent => key absent.
KEY_FILE="$FIXTURE/icontheme"; export KEY_FILE
printf breeze > "$KEY_FILE"
CHANGE_LOG="$FIXTURE/changeicons.log"; TOOL_ARGV_LOG="$FIXTURE/tool-argv.log"; TOOL_ENV_LOG="$FIXTURE/tool-env.log"
READ_LOG="$FIXTURE/read.log"; MUTATION_LOG="$FIXTURE/mutation.log"; ARGV_LOG="$FIXTURE/argv.log"; QPA_LOG="$FIXTURE/qpa.log"
WRITE_LOG="$FIXTURE/marker-write.log"; ETC_LOG="$FIXTURE/etc-check.log"
: > "$CHANGE_LOG"; : > "$TOOL_ARGV_LOG"; : > "$TOOL_ENV_LOG"; : > "$READ_LOG"; : > "$MUTATION_LOG"; : > "$ARGV_LOG"; : > "$QPA_LOG"; : > "$WRITE_LOG"; : > "$ETC_LOG"
printf healthy > "$FIXTURE/tool.mode"
# Child-process stand-in for /usr/libexec/plasma-changeicons. It finds the fixture
# beside itself, logs argv and selected environment, and marks a write attempt
# in $FIXTURE/wrote. tool.mode: healthy writes the name unless the key already
# holds it (the tool effective-value no-op), silent exits 0 without writing,
# wrong stores Oxygen, fail exits 1.
CHANGE="$FIXTURE/plasma-changeicons"; export CHANGE
cat > "$CHANGE" <<\EOF
#!/usr/bin/env bash
f="${0%/*}"
printf "%s\n" "$*" >> "$f/changeicons.log"
{ printf "CALL\0"; printf "%s\0" "$@"; } >> "$f/tool-argv.log"
for v in QT_QPA_PLATFORM QT_QPA_OFFSCREEN_NO_GLX DBUS_SESSION_BUS_ADDRESS DISPLAY QT_QPA_PLATFORMTHEME QT_IM_MODULE; do
  if [ -n "${!v+set}" ]; then printf "%s=%s\n" "$v" "${!v}"; else printf "%s unset\n" "$v"; fi
done >> "$f/tool-env.log"
: > "$f/wrote"
case "$(cat "$f/tool.mode")" in
  silent) exit 0 ;;
  wrong) printf "wrong\n" >> "$f/mutation.log"; printf Oxygen > "$f/icontheme"; exit 0 ;;
  fail) exit 1 ;;
esac
if [ -e "$f/icontheme" ] && [ "$(cat "$f/icontheme")" = "$1" ]; then exit 0; fi
printf "apply %s\n" "$1" >> "$f/mutation.log"; printf "%s" "$1" > "$f/icontheme"
EOF
chmod +x "$CHANGE"
ATLAS_ICONS_CHANGEICONS="$CHANGE"; export ATLAS_ICONS_CHANGEICONS
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/modules/desktop/icons/module.sh"
os::is_fedora() { [ "${FEDORA_OK:-1}" = 1 ]; }
os::pkg_installed() { return 0; }
os::dnf_install() { return 0; }
# Keep host /etc out of candidate checks: log, and fail only the ETC_FAULT path.
if declare -F _icons_config_candidate_ok >/dev/null; then
  _definition="$(declare -f _icons_config_candidate_ok)"
  eval "${_definition/_icons_config_candidate_ok/_icons_original_candidate_ok}"
  _icons_config_candidate_ok() {
    case "$1" in
      /etc/*) printf "%s\n" "$1" >> "$ETC_LOG"; if [ "$1" = "${ETC_FAULT:-}" ]; then return 1; fi; return 0 ;;
    esac
    _icons_original_candidate_ok "$@"
  }
fi
# READ_MODE=fault replaces the primary (absent-default) read until a tool or
# writer call creates $FIXTURE/wrote; CONFIRM_MODE faults any other default.
# After a write attempt, POST_WRITE_READ=fail returns status 23 with the stored
# value or default, and malformed adds an extra trailing newline. LOWER_VALUE
# models a system layer seen only when the key is absent. Reader and writer log
# the caller QPA pair they see.
READ_MODE=healthy; READ_RESPONSE=; READ_STATUS=0; CONFIRM_MODE=healthy
WRITER_MODE=healthy; POST_WRITE_READ=healthy; LOWER_VALUE=
_ico_qpa() { printf "%s %s|%s\n" "$1" "${QT_QPA_PLATFORM-<unset>}" "${QT_QPA_OFFSCREEN_NO_GLX-<unset>}" >> "$QPA_LOG"; }
_ico_stored() { if [ -e "$KEY_FILE" ]; then cat "$KEY_FILE"; elif [ -n "$LOWER_VALUE" ]; then printf "%s" "$LOWER_VALUE"; else printf "%s" "$1"; fi; }
kreadconfig6() {
  local d=""
  while [ $# -gt 0 ]; do case "$1" in --default) d="$2"; shift 2 ;; *) shift ;; esac; done
  printf "read %s\n" "$d" >> "$READ_LOG"; _ico_qpa read
  if [ -e "$FIXTURE/wrote" ]; then
    case "$POST_WRITE_READ" in
      fail) _ico_stored "$d"; printf "\n"; return 23 ;;
      malformed) _ico_stored "$d"; printf "\n\n"; return 0 ;;
    esac
  fi
  if [ "$d" = "$_ICONS_ACT_ABSENT" ]; then
    if [ "$READ_MODE" = fault ] && [ ! -e "$FIXTURE/wrote" ]; then printf "%s" "$READ_RESPONSE"; return "$READ_STATUS"; fi
  else
    case "$CONFIRM_MODE" in
      fail) printf "%s\n" "$d"; return 23 ;;
      malformed) printf "%s\n\n" "$d"; return 0 ;;
      changed) printf "breeze\n"; return 0 ;;
    esac
  fi
  if [ -e "$KEY_FILE" ]; then cat "$KEY_FILE"; elif [ -n "$LOWER_VALUE" ]; then printf "%s\n" "$LOWER_VALUE"; else printf "%s\n" "$d"; fi
}
# Minimal native writer semantics, as in the cursor block: QCoreApplication drops
# -qmljsdebugger=/--qmljsdebugger= anywhere; options stop at a bare --; the value
# is the first positional. Every call logs argv NUL-delimited and creates
# $FIXTURE/wrote. WRITER_MODE=silent exits 0 without saving, wrong stores Oxygen
# (even for --delete), fail exits 1.
kwriteconfig6() {
  local opts=1 del=0 have=0 val=
  { printf "CALL\0"; printf "%s\0" "$@"; } >> "$ARGV_LOG"
  : > "$FIXTURE/wrote"; _ico_qpa write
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
  case "$WRITER_MODE" in
    silent) return 0 ;;
    wrong) printf "wrong\n" >> "$MUTATION_LOG"; printf Oxygen > "$KEY_FILE"; return 0 ;;
    fail) return 1 ;;
  esac
  if [ "$del" = 1 ]; then printf "delete\n" >> "$MUTATION_LOG"; rm -f "$KEY_FILE"; return 0; fi
  [ "$have" = 1 ] || return 1
  printf "write\n" >> "$MUTATION_LOG"; printf "%s" "$val" > "$KEY_FILE"
}
ACT() { _icons_act_marker; }
'
ICO_PRE="${ICO_PRE%$'\n'}"

assert_status "icons: activate fails when not installed" 0 bash -c "$ICO_PRE; if module::activate >/dev/null 2>&1; then exit 1; fi; [ ! -e \"\$(ACT)\" ]; [ ! -e \"\$(_icons_marker)\" ]; [ ! -s \"\$READ_LOG\" ]; [ ! -s \"\$CHANGE_LOG\" ]; [ ! -s \"\$ARGV_LOG\" ]; [ ! -e \"\$FIXTURE/wrote\" ]; [ \"\$(cat \"\$KEY_FILE\")\" = breeze ]"
assert_status "icons: activate fails when ATLAS_ICONS_CHANGEICONS is non-executable" 1 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; ATLAS_ICONS_CHANGEICONS=\"\$HOME/nope\"; _ICONS_CHANGEICONS=\"\$HOME/nope\"; module::activate 2>/dev/null"
assert_status "icons: activate records prior, applies Papirus-Dark, invokes tool mock" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = Papirus-Dark ]; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_icontheme=breeze \"\$(ACT)\"; grep -q Papirus-Dark \"\$CHANGE_LOG\""
assert_status "icons: activate never runs real /usr/libexec (only the override mock's log has entries)" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; [ -s \"\$CHANGE_LOG\" ]; [ \"\$_ICONS_CHANGEICONS\" = \"\$CHANGE\" ]"
assert_status "icons: activate reports applies live or on next login" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; out=\"\$(module::activate 2>&1)\"; case \"\$out\" in *'next login'*) exit 0 ;; *) exit 1 ;; esac"
assert_status "icons: second activate is a byte-identical no-op" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; cp \"\$(ACT)\" \"\$HOME/m1\"; module::activate >/dev/null 2>&1; cmp -s \"\$HOME/m1\" \"\$(ACT)\"; grep -qxF state=active \"\$(ACT)\""
assert_status "icons: deactivate restores prior via kwriteconfig6 and drops prior_*" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = breeze ]; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_icontheme \"\$(ACT)\""
assert_status "icons: absent sentinel recorded when key did not exist" 0 bash -c "$ICO_PRE; rm -f \"\$KEY_FILE\"; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; grep -qxF prior_icontheme=__ATLAS_ABSENT__ \"\$(ACT)\"; [ \"\$(cat \"\$KEY_FILE\")\" = Papirus-Dark ]"
assert_status "icons: deactivate deletes the key (kwriteconfig6 --delete) when prior was absent" 0 bash -c "$ICO_PRE; rm -f \"\$KEY_FILE\"; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; module::deactivate >/dev/null 2>&1; [ ! -e \"\$KEY_FILE\" ]; grep -qxF state=inactive \"\$(ACT)\""
assert_status "icons: activate refuses to clobber user drift and preserves prior" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf Oxygen > \"\$KEY_FILE\"; module::activate 2>/dev/null && exit 1; grep -qxF prior_icontheme=breeze \"\$(ACT)\""
assert_status "icons: deactivate refuses to clobber user drift" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; module::activate >/dev/null 2>&1; printf Oxygen > \"\$KEY_FILE\"; module::deactivate 2>/dev/null && exit 1; [ \"\$(cat \"\$KEY_FILE\")\" = Oxygen ]"
assert_status "icons: interrupted activate reuses recorded prior, never launders it" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; _icons_act_write activating breeze; printf Papirus-Dark > \"\$KEY_FILE\"; module::activate >/dev/null 2>&1; grep -qxF state=active \"\$(ACT)\"; grep -qxF prior_icontheme=breeze \"\$(ACT)\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = breeze ]"
assert_status "icons: interrupted deactivate finalizes without misreporting drift" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; _icons_act_write active breeze; printf breeze > \"\$KEY_FILE\"; module::deactivate >/dev/null 2>&1; grep -qxF state=inactive \"\$(ACT)\"; ! grep -q prior_icontheme \"\$(ACT)\"; [ \"\$(cat \"\$KEY_FILE\")\" = breeze ]"
# Restore of a removed-package prior: the recorded name is written back verbatim;
# Atlas never checks that the theme still exists.
assert_status "icons: restore of a removed-package prior writes the recorded name" 0 bash -c "$ICO_PRE; module::install >/dev/null 2>&1; _icons_act_write active Some-Removed-Theme; printf Papirus-Dark > \"\$KEY_FILE\"; module::deactivate >/dev/null 2>&1; [ \"\$(cat \"\$KEY_FILE\")\" = Some-Removed-Theme ]; grep -qxF state=inactive \"\$(ACT)\""

# --- icons read safety: real hooks run conditionally, faults at the raw tool boundary ---
# Every case removes $FIXTURE/wrote before each hook call (in _ico_snapshot or
# explicitly), so a write from an earlier hook cannot bypass READ_MODE/CONFIRM_MODE.
ICO_READ_PRE="$ICO_PRE"'
export LC_ALL=C.UTF-8
CFG="$XDG_CONFIG_HOME"; SYS="$XDG_CONFIG_DIRS"; ACCESS_TARGET=; HOOK_STATUS=
# Spy on actual marker writes, including a same-byte rewrite.
_definition="$(declare -f _icons_act_write)"
eval "${_definition/_icons_act_write/_icons_original_act_write}"
_icons_act_write() { printf "write %s\n" "$1" >> "$WRITE_LOG"; _icons_original_act_write "$@"; }
_run_hook() { if "module::$1" >> "$FIXTURE/hook.out" 2>> "$FIXTURE/hook.err"; then HOOK_STATUS=0; else HOOK_STATUS=$?; fi; }
# Expected writer and tool argv records, byte-exact against ARGV_LOG and TOOL_ARGV_LOG.
_argv() { printf "CALL\0"; printf "%s\0" --file kdeglobals --group Icons --key Theme "$@"; }
_targv() { printf "CALL\0"; printf "%s\0" "$@"; }
# current "-" means the Theme key is absent.
_ico_setup() {
  local state="$1" current="$2" prior="${3:-breeze}"
  module::install >/dev/null 2>&1 || return 1
  case "$state" in
    absent) ;;
    inactive) _icons_act_write inactive || return 1 ;;
    active|activating) _icons_act_write "$state" "$prior" || return 1 ;;
    *) return 1 ;;
  esac
  if [ "$current" = - ]; then rm -f "$KEY_FILE"; else printf "%s" "$current" > "$KEY_FILE"; fi
}
_ico_snapshot() {
  rm -f "$FIXTURE/key.before" "$FIXTURE/marker.before" "$FIXTURE/wrote"; MARKER_BEFORE_ID=
  if [ -e "$KEY_FILE" ]; then cp "$KEY_FILE" "$FIXTURE/key.before" || return 1; fi
  if [ -e "$(ACT)" ]; then
    cp "$(ACT)" "$FIXTURE/marker.before" || return 1
    MARKER_BEFORE_ID="$(stat -c "%a %i" "$(ACT)")" || return 1
  fi
  : > "$READ_LOG"; : > "$MUTATION_LOG"; : > "$ARGV_LOG"; : > "$WRITE_LOG"; : > "$ETC_LOG"
  : > "$CHANGE_LOG"; : > "$TOOL_ARGV_LOG"; : > "$TOOL_ENV_LOG"; : > "$QPA_LOG"
}
_ico_unchanged() {
  if [ -e "$FIXTURE/key.before" ]; then cmp -s "$KEY_FILE" "$FIXTURE/key.before" || return 1
  else [ ! -e "$KEY_FILE" ] || return 1; fi
  if [ -e "$FIXTURE/marker.before" ]; then
    cmp -s "$(ACT)" "$FIXTURE/marker.before" || return 1
    [ "$(stat -c "%a %i" "$(ACT)")" = "$MARKER_BEFORE_ID" ] || return 1
  else
    [ ! -e "$(ACT)" ] || return 1
  fi
  [ ! -s "$MUTATION_LOG" ] && [ ! -s "$ARGV_LOG" ] && [ ! -s "$TOOL_ARGV_LOG" ] && [ ! -s "$WRITE_LOG" ] && [ ! -e "$FIXTURE/wrote" ]
}
_ico_response() {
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
_ico_refusal_case() {
  local hook="$1" state="$2" current="$3" response="$4"
  _ico_setup "$state" "$current" || return 1
  _ico_snapshot || return 1
  _ico_response "$response" "$current" || return 1
  _run_hook "$hook"
  _ico_unchanged || return 1
  [ -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
_ico_confirm_case() {
  local hook="$1" state="$2" current="$3" prior="$4" confirm="$5"
  _ico_setup "$state" "$current" "$prior" || return 1
  _ico_snapshot || return 1
  CONFIRM_MODE="$confirm"
  _run_hook "$hook"
  _ico_unchanged || return 1
  [ -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
_ico_absent_lifecycle() {
  _ico_setup absent - || return 1
  _ico_snapshot || return 1
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF prior_icontheme=__ATLAS_ABSENT__ "$(ACT)" || return 1
  rm -f "$FIXTURE/wrote"
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  [ ! -e "$KEY_FILE" ] && grep -qxF state=inactive "$(ACT)" || return 1
  printf "apply Papirus-Dark\ndelete\n" | cmp -s - "$MUTATION_LOG" || return 1
  _targv Papirus-Dark | cmp -s - "$TOOL_ARGV_LOG" || return 1
  _argv --delete "" | cmp -s - "$ARGV_LOG" || return 1
  printf "write %s\n" activating active inactive | cmp -s - "$WRITE_LOG"
}
_ico_access_fault() {
  ACCESS_TARGET=
  case "$1" in
    local-unreadable) ACCESS_TARGET="$CFG/kdeglobals"; printf "[Icons]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET" ;;
    local-system-unreadable) ACCESS_TARGET="$CFG/system.kdeglobals"; printf "[Icons]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET" ;;
    local-ancestor) mkdir -p "$FIXTURE/locked/config"; printf "[Icons]\n" > "$FIXTURE/locked/config/kdeglobals"; XDG_CONFIG_HOME="$FIXTURE/locked/config"; ACCESS_TARGET="$FIXTURE/locked"; chmod 000 "$ACCESS_TARGET" ;;
    local-directory) ACCESS_TARGET="$CFG/kdeglobals"; mkdir "$ACCESS_TARGET" ;;
    local-dangling) ACCESS_TARGET="$CFG/kdeglobals"; ln -s "$FIXTURE/nowhere" "$ACCESS_TARGET" ;;
    local-dangling-root) ACCESS_TARGET="$FIXTURE/gone"; ln -s "$FIXTURE/nowhere-dir" "$ACCESS_TARGET"; XDG_CONFIG_HOME="$ACCESS_TARGET" ;;
    local-nondirectory-root) ACCESS_TARGET="$FIXTURE/config-file"; printf "x\n" > "$ACCESS_TARGET"; XDG_CONFIG_HOME="$ACCESS_TARGET" ;;
    local-unresolved-dotdot) ACCESS_TARGET="$CFG/kdeglobals"; printf "[Icons]\nTheme=Lexical\n" > "$ACCESS_TARGET"; XDG_CONFIG_HOME="$FIXTURE/missing/../config" ;;
    newline-root) printf -v XDG_CONFIG_HOME "%s/con\nfig" "$FIXTURE"; mkdir -p "$XDG_CONFIG_HOME" ;;
    relative-home-fallback) mkdir -p "$FIXTURE/.config"; ACCESS_TARGET="$FIXTURE/.config/kdeglobals"; printf "[Icons]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET"; XDG_CONFIG_HOME=relative/config ;;
    empty-home-fallback) mkdir -p "$FIXTURE/.config"; ACCESS_TARGET="$FIXTURE/.config/kdeglobals"; printf "[Icons]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET"; XDG_CONFIG_HOME= ;;
    # Unusable XDG_CONFIG_HOME with a non-absolute HOME: a readable relative decoy
    # under FIXTURE (the cwd) must not be accepted as the fallback root.
    relative-fallback-home) cd "$FIXTURE" || return 1; mkdir -p relative-home/.config; printf "[Icons]\n" > relative-home/.config/kdeglobals; XDG_CONFIG_HOME=relative/config; HOME=relative-home ;;
    empty-fallback-home) cd "$FIXTURE" || return 1; XDG_CONFIG_HOME=; HOME= ;;
    system-unreadable) ACCESS_TARGET="$SYS/kdeglobals"; printf "[Icons]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET" ;;
    system-ancestor) mkdir -p "$FIXTURE/locked-sys/xdg"; XDG_CONFIG_DIRS="$FIXTURE/locked-sys/xdg"; ACCESS_TARGET="$FIXTURE/locked-sys"; chmod 000 "$ACCESS_TARGET" ;;
    system-directory) ACCESS_TARGET="$SYS/system.kdeglobals"; mkdir "$ACCESS_TARGET" ;;
    system-dangling) ACCESS_TARGET="$SYS/kdeglobals"; ln -s "$FIXTURE/nowhere" "$ACCESS_TARGET" ;;
    dirs-relative-skipped) ACCESS_TARGET="$SYS/kdeglobals"; printf "[Icons]\n" > "$ACCESS_TARGET"; chmod 000 "$ACCESS_TARGET"; XDG_CONFIG_DIRS="relative::$SYS" ;;
    dirs-fallback-etc) XDG_CONFIG_DIRS="relative:"; ETC_FAULT=/etc/xdg/kdeglobals ;;
    kde5rc) unset KDE_SKIP_KDERC; ETC_FAULT=/etc/kde5rc ;;
    *) return 1 ;;
  esac
}
_ico_access_stat() {
  [ -n "$ACCESS_TARGET" ] || return 0
  stat -c "%a %F %s %Y" -- "$ACCESS_TARGET" || return 1
  if [ -f "$ACCESS_TARGET" ] && [ -r "$ACCESS_TARGET" ]; then cksum < "$ACCESS_TARGET"; fi
}
# The healthy reader returns current; "-" models a successful default after the fault.
_ico_access_case() {
  local hook="$1" kind="$2" current="$3" state=absent before
  [ "$hook" = activate ] || state=active
  _ico_setup "$state" "$current" || return 1
  _ico_access_fault "$kind" || return 1
  before="$(_ico_access_stat)" || return 1
  _ico_snapshot || return 1
  _run_hook "$hook"
  _ico_unchanged || return 1
  [ "$(_ico_access_stat)" = "$before" ] || return 1
  [ ! -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
# Accepted lookups complete the lifecycle; writer identity is left to R10/R12.
_ico_lookup_case() {
  _ico_setup absent breeze || return 1
  case "$1" in
    fresh-missing) XDG_CONFIG_HOME="$FIXTURE/fresh/config"; XDG_CONFIG_DIRS="$FIXTURE/fresh/xdg" ;;
    readable-symlink) printf "[Icons]\n" > "$FIXTURE/real-kdeglobals"; ln -s "$FIXTURE/real-kdeglobals" "$CFG/kdeglobals"; ln -s "$FIXTURE/real-kdeglobals" "$SYS/system.kdeglobals" ;;
    spaces)
      mkdir -p "$FIXTURE/my config" "$FIXTURE/sys one" "$FIXTURE/sys two"
      printf "[Icons]\n" > "$FIXTURE/my config/kdeglobals"; printf "[Icons]\n" > "$FIXTURE/sys two/kdeglobals"
      XDG_CONFIG_HOME="$FIXTURE/my config"; XDG_CONFIG_DIRS="$FIXTURE/sys one:$FIXTURE/sys two" ;;
    home-symlink-dotdot)
      # Physical target is readable; the lexical $CFG destination is not.
      mkdir -p "$FIXTURE/physical/sub" "$FIXTURE/physical/config"; printf "[Icons]\n" > "$FIXTURE/physical/config/kdeglobals"
      ln -s "$FIXTURE/physical/sub" "$FIXTURE/link"; printf "[Icons]\n" > "$CFG/kdeglobals"; chmod 000 "$CFG/kdeglobals"
      XDG_CONFIG_HOME="$FIXTURE/link/../config" ;;
    dirs-symlink-dotdot)
      # Lexical target is readable; the physical destination is not.
      mkdir -p "$FIXTURE/physical/sub" "$FIXTURE/physical/dirsb" "$FIXTURE/dirsb"; printf "[Icons]\n" > "$FIXTURE/dirsb/kdeglobals"
      printf "[Icons]\n" > "$FIXTURE/physical/dirsb/kdeglobals"; chmod 000 "$FIXTURE/physical/dirsb/kdeglobals"
      ln -s "$FIXTURE/physical/sub" "$FIXTURE/link"; XDG_CONFIG_DIRS="$FIXTURE/link/../dirsb" ;;
    relative-entries)
      # A relative entry used against the working directory would hit the unreadable file.
      cd "$FIXTURE" || return 1
      mkdir -p "$FIXTURE/.config" "$FIXTURE/relative/config"; printf "[Icons]\n" > "$FIXTURE/.config/kdeglobals"
      printf "[Icons]\n" > "$FIXTURE/relative/config/kdeglobals"; chmod 000 "$FIXTURE/relative/config/kdeglobals"
      printf "[Icons]\n" > "$SYS/kdeglobals"; XDG_CONFIG_HOME=relative/config; XDG_CONFIG_DIRS="relative/config::$SYS" ;;
    dirs-dot) mkdir -p "$FIXTURE/sys/xdg"; printf "[Icons]\n" > "$FIXTURE/sys/xdg/kdeglobals"; XDG_CONFIG_DIRS="$FIXTURE/missing-dir/../sys/./xdg" ;;
    # KConfig skips /etc/kde5rc when KDE_SKIP_KDERC is set, even to an empty value.
    kde5rc-skipped-empty) KDE_SKIP_KDERC=; ETC_FAULT=/etc/kde5rc ;;
    *) return 1 ;;
  esac
  _ico_snapshot || return 1
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF prior_icontheme=breeze "$(ACT)" && grep -qxF state=active "$(ACT)" || return 1
  rm -f "$FIXTURE/wrote"
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF state=inactive "$(ACT)" && [ "$(cat "$KEY_FILE")" = breeze ] || return 1
  printf "write %s\n" activating active inactive | cmp -s - "$WRITE_LOG" || return 1
  [ ! -e "$FIXTURE/fresh" ] && ! grep -qxF /etc/kde5rc "$ETC_LOG"
}
_ico_invalid_prior_case() {
  local hook="$1" state="$2" kind="$3" value
  _ico_setup "$state" Papirus-Dark || return 1
  case "$kind" in
    carriage-return) printf -v value "breeze\rdark" ;;
    debugger-single) value=-qmljsdebugger=x ;;
    debugger-double) value=--qmljsdebugger=x ;;
    *) return 1 ;;
  esac
  printf "schema=1\nstate=%s\nprior_icontheme=%s\n" "$state" "$value" > "$(ACT)" || return 1
  _ico_snapshot || return 1
  _run_hook "$hook"
  _ico_unchanged || return 1
  [ ! -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
# Saved priors the predicate must keep: CRLF records and the legacy absence
# sentinel. Only the legacy delete argv is asserted here; named writer argv is R10/R12.
_ico_accepted_prior_case() {
  local kind="$1"
  _ico_setup active Papirus-Dark || return 1
  case "$kind" in
    crlf-record) printf "schema=1\r\nstate=active\r\nprior_icontheme=breeze\r\n" > "$(ACT)" || return 1 ;;
    legacy-absent) printf "schema=1\nstate=active\nprior_icontheme=__ATLAS_ABSENT__\n" > "$(ACT)" || return 1 ;;
    *) return 1 ;;
  esac
  _ico_snapshot || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF state=inactive "$(ACT)" && ! grep -q prior_icontheme "$(ACT)" || return 1
  if [ "$kind" = legacy-absent ]; then
    [ ! -e "$KEY_FILE" ] && _argv --delete "" | cmp -s - "$ARGV_LOG"
  else
    printf breeze | cmp -s - "$KEY_FILE"
  fi
}
_ico_valid_prior_case() {
  local prior="$1" ending="$2" suffix=
  [ "$ending" != newline ] || printf -v suffix "\n"
  _ico_setup absent "$prior" || return 1
  _ico_snapshot || return 1
  READ_MODE=fault; READ_STATUS=0; READ_RESPONSE="$prior$suffix"
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  _icons_act_load || return 1
  [ "$_ICONS_ACT_STATE" = active ] && [ "$_ICONS_ACT_PRIOR" = "$prior" ] || return 1
  cp "$(ACT)" "$FIXTURE/active.before" || return 1
  # Re-arm the pre-write fault response so this framing still reaches the hooks.
  rm -f "$FIXTURE/wrote"; READ_RESPONSE="Papirus-Dark$suffix"
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  cmp -s "$(ACT)" "$FIXTURE/active.before" || return 1
  rm -f "$FIXTURE/wrote"
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF state=inactive "$(ACT)" && ! grep -q prior_icontheme "$(ACT)" || return 1
  printf "%s" "$prior" | cmp -s - "$KEY_FILE" || return 1
  _argv -- "$prior" | cmp -s - "$ARGV_LOG" || return 1
  _targv Papirus-Dark | cmp -s - "$TOOL_ARGV_LOG" || return 1
  printf "apply Papirus-Dark\nwrite\n" | cmp -s - "$MUTATION_LOG" || return 1
  printf "write %s\n" activating active inactive | cmp -s - "$WRITE_LOG" || return 1
  : > "$READ_LOG"; READ_STATUS=23
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] && [ ! -s "$READ_LOG" ]
}
_ico_install_independent() {
  printf "[Icons]\n" > "$CFG/kdeglobals"; chmod 000 "$CFG/kdeglobals"
  READ_MODE=fault; READ_STATUS=23; READ_RESPONSE=; CONFIRM_MODE=fail
  if ! module::install >/dev/null 2>&1; then return 1; fi
  if ! module::update >/dev/null 2>&1; then return 1; fi
  if ! module::verify >/dev/null 2>&1; then return 1; fi
  [ ! -e "$(ACT)" ] && [ ! -s "$READ_LOG" ] && [ ! -s "$MUTATION_LOG" ] && [ ! -s "$ARGV_LOG" ] && [ ! -s "$TOOL_ARGV_LOG" ] && [ ! -s "$WRITE_LOG" ] && [ "$(cat "$KEY_FILE")" = breeze ]
}
_ico_inactive_noop() {
  _ico_setup "$1" breeze || return 1
  printf "[Icons]\n" > "$CFG/kdeglobals"; chmod 000 "$CFG/kdeglobals"
  _ico_snapshot || return 1
  _ico_response fail-name Papirus-Dark || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  _ico_unchanged && [ ! -s "$READ_LOG" ]
}
'
ICO_READ_PRE="${ICO_READ_PRE%$'\n'}"

# R1-R2: read status faults.
for icons_state in absent inactive activating active; do
  icons_current=breeze; [ "$icons_state" != active ] || icons_current=Papirus-Dark
  for icons_response in fail-empty fail-name; do
    assert_status "icons activate $icons_state refuses $icons_response read without mutation" 0 \
      bash -c "$ICO_READ_PRE; _ico_refusal_case \"\$@\"" _ activate "$icons_state" "$icons_current" "$icons_response"
  done
done
for icons_state_current in active:Papirus-Dark active:breeze activating:Papirus-Dark; do
  for icons_response in fail-empty fail-name; do
    assert_status "icons deactivate $icons_state_current refuses $icons_response read without mutation" 0 \
      bash -c "$ICO_READ_PRE; _ico_refusal_case \"\$@\"" _ deactivate "${icons_state_current%%:*}" "${icons_state_current#*:}" "$icons_response"
  done
done
# R3: malformed current values.
for icons_response in empty empty-line embedded-newline extra-newline carriage-return debugger-single debugger-double; do
  assert_status "icons activate rejects $icons_response fresh read before writing state" 0 \
    bash -c "$ICO_READ_PRE; _ico_refusal_case \"\$@\"" _ activate absent breeze "$icons_response"
  assert_status "icons interrupted deactivate rejects $icons_response read without mutation" 0 \
    bash -c "$ICO_READ_PRE; _ico_refusal_case \"\$@\"" _ deactivate activating Papirus-Dark "$icons_response"
done
# R4: literal sentinel and absence confirmation.
assert_status "icons activate refuses literal absence sentinel" 0 \
  bash -c "$ICO_READ_PRE; _ico_confirm_case activate absent __ATLAS_ABSENT__ breeze healthy"
assert_status "icons interrupted deactivate refuses literal absence sentinel" 0 \
  bash -c "$ICO_READ_PRE; _ico_confirm_case deactivate activating __ATLAS_ABSENT__ breeze healthy"
assert_status "icons deactivate does not finalize absent prior from literal sentinel" 0 \
  bash -c "$ICO_READ_PRE; _ico_confirm_case deactivate active __ATLAS_ABSENT__ __ATLAS_ABSENT__ healthy"
for icons_confirm in fail malformed changed; do
  assert_status "icons activate refuses absent key on $icons_confirm confirmation" 0 \
    bash -c "$ICO_READ_PRE; _ico_confirm_case activate absent - breeze $icons_confirm"
done
assert_status "icons deactivate does not finalize absent prior on failed confirmation" 0 \
  bash -c "$ICO_READ_PRE; _ico_confirm_case deactivate active - __ATLAS_ABSENT__ fail"
assert_status "icons true missing key activates and restores by delete" 0 \
  bash -c "$ICO_READ_PRE; _ico_absent_lifecycle"
# R5-R6: access preflight over kdeglobals, system.kdeglobals and kde5rc.
for icons_kind in local-unreadable local-system-unreadable local-ancestor local-directory local-dangling \
  local-dangling-root local-nondirectory-root local-unresolved-dotdot newline-root relative-home-fallback \
  empty-home-fallback relative-fallback-home empty-fallback-home system-unreadable system-ancestor system-directory system-dangling \
  dirs-relative-skipped dirs-fallback-etc kde5rc; do
  assert_status "icons activate access guard refuses $icons_kind before read" 0 \
    bash -c "$ICO_READ_PRE; _ico_access_case \"\$@\"" _ activate "$icons_kind" breeze
done
for icons_kind in local-unreadable system-unreadable; do
  assert_status "icons activate access guard refuses $icons_kind despite successful default" 0 \
    bash -c "$ICO_READ_PRE; _ico_access_case \"\$@\"" _ activate "$icons_kind" -
done
for icons_kind in local-unreadable system-dangling local-unresolved-dotdot kde5rc; do
  assert_status "icons deactivate access guard refuses $icons_kind before restore" 0 \
    bash -c "$ICO_READ_PRE; _ico_access_case \"\$@\"" _ deactivate "$icons_kind" Papirus-Dark
done
# R7: accepted lookups.
for icons_kind in fresh-missing readable-symlink spaces home-symlink-dotdot dirs-symlink-dotdot relative-entries dirs-dot kde5rc-skipped-empty; do
  assert_status "icons lookup accepts $icons_kind and completes lifecycle" 0 \
    bash -c "$ICO_READ_PRE; _ico_lookup_case \"\$@\"" _ "$icons_kind"
done
# R8-R9: saved prior records.
for icons_hook_state in activate:active activate:activating deactivate:active deactivate:activating; do
  for icons_kind in carriage-return debugger-single debugger-double; do
    assert_status "icons ${icons_hook_state%%:*} ${icons_hook_state#*:} preserves and refuses $icons_kind prior record" 0 \
      bash -c "$ICO_READ_PRE; _ico_invalid_prior_case \"\$@\"" _ "${icons_hook_state%%:*}" "${icons_hook_state#*:}" "$icons_kind"
  done
done
for icons_kind in crlf-record legacy-absent; do
  assert_status "icons deactivate accepts $icons_kind prior record and restores it" 0 \
    bash -c "$ICO_READ_PRE; _ico_accepted_prior_case \"\$@\"" _ "$icons_kind"
done
# R10: exact round trip through the writer after a bare --.
for icons_prior in "Papirus Light" "Thème 夜" x=y __ATLAS_ICONS_CONFIRM_ABSENT__ a/b -dash --help; do
  assert_status "icons preserves exact $icons_prior prior with newline output and restores after --" 0 \
    bash -c "$ICO_READ_PRE; _ico_valid_prior_case \"\$@\"" _ "$icons_prior" newline
done
assert_status "icons preserves exact x=y prior with none output and restores after --" 0 \
  bash -c "$ICO_READ_PRE; _ico_valid_prior_case x=y none"
# R13: install, update and verify ignore faults; inactive deactivate stays read-free.
assert_status "icons install update and verify ignore reader and access faults" 0 \
  bash -c "$ICO_READ_PRE; _ico_install_independent"
for icons_state in absent inactive; do
  assert_status "icons deactivate $icons_state does not consult the failing reader" 0 \
    bash -c "$ICO_READ_PRE; _ico_inactive_noop \"\$@\"" _ "$icons_state"
done

# --- icons save verification: the tool and kwriteconfig6 can exit 0 without saving ---
ICO_SAVE_PRE="$ICO_READ_PRE"'
# "-" means the Theme key is absent.
_ico_key_is() { if [ "$1" = - ]; then [ ! -e "$KEY_FILE" ]; else printf "%s" "$1" | cmp -s - "$KEY_FILE"; fi; }
# One faulted hook call: the tool (activate) or writer (deactivate) runs once,
# then no terminal record is written.
# $1 hook, $2 record state, $3 prior, $4 tool or writer mode, $5 POST_WRITE_READ, $6 CONFIRM_MODE.
_ico_save_case() {
  local hook="$1" state="$2" prior="$3" key=Papirus-Dark want
  [ "$hook" = deactivate ] || key="$prior"
  _ico_setup "$state" "$key" "$prior" || return 1
  _ico_snapshot || return 1
  : > "$FIXTURE/hook.err"
  if [ "$hook" = activate ]; then printf "%s" "$4" > "$FIXTURE/tool.mode"; else WRITER_MODE="$4"; fi
  POST_WRITE_READ="$5"; CONFIRM_MODE="$6"
  _run_hook "$hook"
  [ "$HOOK_STATUS" -ne 0 ] || return 1
  case "$4" in
    silent|fail) want="$key" ;;
    wrong) want=Oxygen ;;
    *) want=Papirus-Dark; [ "$hook" = activate ] || want="$prior"; [ "$want" != __ATLAS_ABSENT__ ] || want=- ;;
  esac
  _ico_key_is "$want" || return 1
  if [ "$hook" = activate ]; then
    _targv Papirus-Dark | cmp -s - "$TOOL_ARGV_LOG" && [ ! -s "$ARGV_LOG" ] || return 1
    printf "write activating\n" | cmp -s - "$WRITE_LOG" || return 1
    _icons_act_load && [ "$_ICONS_ACT_STATE" = activating ] && [ "$_ICONS_ACT_PRIOR" = "$prior" ]
  else
    [ ! -s "$TOOL_ARGV_LOG" ] || return 1
    if [ "$prior" = __ATLAS_ABSENT__ ]; then _argv --delete "" | cmp -s - "$ARGV_LOG" || return 1
    else _argv -- "$prior" | cmp -s - "$ARGV_LOG" || return 1; fi
    [ ! -s "$WRITE_LOG" ] && cmp -s "$(ACT)" "$FIXTURE/marker.before" && [ "$(stat -c "%a %i" "$(ACT)")" = "$MARKER_BEFORE_ID" ]
  fi
}
# A healthy write whose post-write read fails must not claim that nothing changed.
_ico_save_message_case() {
  _ico_save_case activate absent breeze healthy fail healthy || return 1
  ! grep -qF "no icon setting or activation record was changed" "$FIXTURE/hook.err" &&
    grep -qF "may already have been written" "$FIXTURE/hook.err"
}
# Retry after a faulted call; the write flag and fault switches reset between hook calls.
_ico_save_retry_case() {
  local hook="$1" prior="$2" mode="$3" post="$4" state=active
  [ "$hook" = deactivate ] || state=absent
  _ico_save_case "$hook" "$state" "$prior" "$mode" "$post" healthy || return 1
  cp "$ARGV_LOG" "$FIXTURE/argv.first" || return 1
  : > "$FIXTURE/hook.err"
  rm -f "$FIXTURE/wrote"; printf healthy > "$FIXTURE/tool.mode"; WRITER_MODE=healthy; POST_WRITE_READ=healthy
  _run_hook "$hook"
  case "$hook:$mode:$post" in
    activate:silent:healthy)
      [ "$HOOK_STATUS" = 0 ] && _ico_key_is Papirus-Dark || return 1
      _icons_act_load && [ "$_ICONS_ACT_STATE" = active ] && [ "$_ICONS_ACT_PRIOR" = "$prior" ] || return 1
      { _targv Papirus-Dark; _targv Papirus-Dark; } | cmp -s - "$TOOL_ARGV_LOG" &&
        printf "write %s\n" activating activating active | cmp -s - "$WRITE_LOG" ;;
    deactivate:silent:healthy)
      [ "$HOOK_STATUS" = 0 ] && grep -qxF state=inactive "$(ACT)" && ! grep -q prior_icontheme "$(ACT)" || return 1
      printf "write inactive\n" | cmp -s - "$WRITE_LOG" || return 1
      if [ "$prior" = __ATLAS_ABSENT__ ]; then
        _ico_key_is - && { _argv --delete ""; _argv --delete ""; } | cmp -s - "$ARGV_LOG"
      else
        _ico_key_is "$prior" && { _argv -- "$prior"; _argv -- "$prior"; } | cmp -s - "$ARGV_LOG"
      fi ;;
    deactivate:healthy:fail)
      # Already restored: finalize from the read, with no second writer call.
      [ "$HOOK_STATUS" = 0 ] && grep -qxF state=inactive "$(ACT)" && _ico_key_is "$prior" || return 1
      cmp -s "$FIXTURE/argv.first" "$ARGV_LOG" && printf "write inactive\n" | cmp -s - "$WRITE_LOG" ;;
    deactivate:wrong:healthy)
      # Neither Papirus-Dark nor the prior: refuse as drift, with no second writer call.
      [ "$HOOK_STATUS" -ne 0 ] && _ico_key_is Oxygen && [ ! -s "$WRITE_LOG" ] || return 1
      cmp -s "$(ACT)" "$FIXTURE/marker.before" && [ "$(stat -c "%a %i" "$(ACT)")" = "$MARKER_BEFORE_ID" ] || return 1
      cmp -s "$FIXTURE/argv.first" "$ARGV_LOG" && grep -qF "changed since activation" "$FIXTURE/hook.err" ;;
    *) return 1 ;;
  esac
}
# Fixture guard: once $FIXTURE/wrote is reset, a pre-write read fault still
# applies after an earlier successful hook in the same case.
_ico_reset_guard_case() {
  _ico_setup absent breeze || return 1
  _ico_snapshot || return 1
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] && [ -e "$FIXTURE/wrote" ] || return 1
  _ico_snapshot || return 1
  _ico_response fail-name Papirus-Dark || return 1
  _run_hook deactivate
  _ico_unchanged || return 1
  [ -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
# RFC-0042 named restore: kwriteconfig6 -- <prior>, never the tool.
_ico_restore_case() {
  _ico_setup active Papirus-Dark breeze || return 1
  case "$1" in
    breeze|message) ;;
    missing-tool) _ICONS_CHANGEICONS="$FIXTURE/missing-tool" ;;
    *) return 1 ;;
  esac
  _ico_snapshot || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
  grep -qxF state=inactive "$(ACT)" && ! grep -q prior_icontheme "$(ACT)" || return 1
  if [ "$1" = message ]; then
    cat "$FIXTURE/hook.out" "$FIXTURE/hook.err" | grep -qF "applies at next login"
  else
    _ico_key_is breeze && _argv -- breeze | cmp -s - "$ARGV_LOG" && [ ! -s "$TOOL_ARGV_LOG" ]
  fi
}
# An absent prior shadowed by a system value: the delete lands, the readback is
# not absence, so Atlas refuses and keeps the record.
_ico_shadowed_absent_case() {
  _ico_setup active Papirus-Dark __ATLAS_ABSENT__ || return 1
  LOWER_VALUE=hicolor
  _ico_snapshot || return 1
  _run_hook deactivate; [ "$HOOK_STATUS" -ne 0 ] || return 1
  _ico_key_is - && _argv --delete "" | cmp -s - "$ARGV_LOG" && [ ! -s "$TOOL_ARGV_LOG" ] || return 1
  [ ! -s "$WRITE_LOG" ] && cmp -s "$(ACT)" "$FIXTURE/marker.before" && [ "$(stat -c "%a %i" "$(ACT)")" = "$MARKER_BEFORE_ID" ] || return 1
  grep -qF "may already have been written" "$FIXTURE/hook.err"
}
_ico_no_writer_case() {
  _ico_setup active Papirus-Dark breeze || return 1
  _ico_snapshot || return 1
  command() { if [ "$1" = -v ] && [ "$2" = kwriteconfig6 ]; then return 1; fi; builtin command "$@"; }
  _run_hook deactivate
  unset -f command
  _ico_unchanged || return 1
  [ ! -s "$READ_LOG" ] && [ "$HOOK_STATUS" -ne 0 ]
}
# Command-scoped offscreen apply. Fake caller values only; the tool mock connects to nothing.
_ico_qpa_case() {
  # no-leak starts from an absent key so deactivate reaches the writer (delete).
  if [ "$1" = no-leak ]; then _ico_setup absent - || return 1; else _ico_setup absent breeze || return 1; fi
  case "$1" in
    unset) ;;
    caller-set|no-leak) export QT_QPA_PLATFORM=wayland QT_QPA_OFFSCREEN_NO_GLX= ;;
    preserve) export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/atlas-fake-bus" DISPLAY=:atlas-fake QT_QPA_PLATFORMTHEME=atlas-fake-theme QT_IM_MODULE=atlas-fake-im ;;
    *) return 1 ;;
  esac
  _ico_snapshot || return 1
  _run_hook activate; [ "$HOOK_STATUS" = 0 ] || return 1
  _targv Papirus-Dark | cmp -s - "$TOOL_ARGV_LOG" || return 1
  case "$1" in
    unset|caller-set)
      grep -qxF QT_QPA_PLATFORM=offscreen "$TOOL_ENV_LOG" && grep -qxF QT_QPA_OFFSCREEN_NO_GLX=1 "$TOOL_ENV_LOG" ;;
    no-leak)
      [ "${QT_QPA_PLATFORM-<unset>}" = wayland ] && [ -n "${QT_QPA_OFFSCREEN_NO_GLX+set}" ] && [ -z "$QT_QPA_OFFSCREEN_NO_GLX" ] || return 1
      rm -f "$FIXTURE/wrote"
      _run_hook deactivate; [ "$HOOK_STATUS" = 0 ] || return 1
      [ "${QT_QPA_PLATFORM-<unset>}" = wayland ] && [ -n "${QT_QPA_OFFSCREEN_NO_GLX+set}" ] && [ -z "$QT_QPA_OFFSCREEN_NO_GLX" ] || return 1
      grep -qxF "read wayland|" "$QPA_LOG" && grep -qxF "write wayland|" "$QPA_LOG" || return 1
      ! grep -qvxF -e "read wayland|" -e "write wayland|" "$QPA_LOG" ;;
    preserve)
      grep -qxF "DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/atlas-fake-bus" "$TOOL_ENV_LOG" &&
        grep -qxF DISPLAY=:atlas-fake "$TOOL_ENV_LOG" && grep -qxF QT_QPA_PLATFORMTHEME=atlas-fake-theme "$TOOL_ENV_LOG" &&
        grep -qxF QT_IM_MODULE=atlas-fake-im "$TOOL_ENV_LOG" ;;
  esac
}
'
ICO_SAVE_PRE="${ICO_SAVE_PRE%$'\n'}"

# R11: save verification. A: activate, record stays activating with the original prior.
assert_status "icons save activate silent tool keeps activating record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ activate absent breeze silent healthy healthy
assert_status "icons save activate wrong tool write keeps activating record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ activate absent breeze wrong healthy healthy
assert_status "icons save activate fail post-write read keeps activating record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ activate absent breeze healthy fail healthy
assert_status "icons save activate tool exit 1 keeps activating record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ activate absent breeze fail healthy healthy
# D: named restore, record unchanged.
assert_status "icons save named restore silent write keeps active record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ deactivate active breeze silent healthy healthy
assert_status "icons save named restore wrong write keeps active record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ deactivate active breeze wrong healthy healthy
assert_status "icons save named restore fail post-write read keeps active record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ deactivate active breeze healthy fail healthy
assert_status "icons save named restore writer exit 1 keeps active record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ deactivate active breeze fail healthy healthy
assert_status "icons save interrupted named restore silent write keeps activating record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ deactivate activating breeze silent healthy healthy
# X: absent restore by delete, record unchanged.
assert_status "icons save absent restore silent delete keeps active record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ deactivate active __ATLAS_ABSENT__ silent healthy healthy
assert_status "icons save absent restore wrong delete keeps active record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ deactivate active __ATLAS_ABSENT__ wrong healthy healthy
assert_status "icons save absent restore fail post-write read keeps active record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ deactivate active __ATLAS_ABSENT__ healthy fail healthy
assert_status "icons save absent restore failed post-write confirmation keeps active record" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_case \"\$@\"" _ deactivate active __ATLAS_ABSENT__ healthy healthy fail
# P: message truth after a write.
assert_status "icons save post-write read failure does not claim nothing changed" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_message_case"
# Retries.
assert_status "icons save activate retries silent tool to active with original prior" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_retry_case \"\$@\"" _ activate breeze silent healthy
assert_status "icons save named restore retries silent write to inactive" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_retry_case \"\$@\"" _ deactivate breeze silent healthy
assert_status "icons save absent restore retries silent delete to inactive" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_retry_case \"\$@\"" _ deactivate __ATLAS_ABSENT__ silent healthy
assert_status "icons save unconfirmed named restore finalizes without another write" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_retry_case \"\$@\"" _ deactivate breeze healthy fail
assert_status "icons save wrong restore value then refuses as drift without another write" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_save_retry_case \"\$@\"" _ deactivate breeze wrong healthy
assert_status "icons save pre-write read fault still applies after an earlier write" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_reset_guard_case"
# R12: RFC-0042 restore through kwriteconfig6.
assert_status "icons restore writes breeze through kwriteconfig6 without the tool" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_restore_case breeze"
assert_status "icons restore succeeds when the tool path no longer exists" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_restore_case missing-tool"
assert_status "icons restore reports applies at next login" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_restore_case message"
assert_status "icons absent restore refuses when a system value shadows absence" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_shadowed_absent_case"
assert_status "icons deactivate without kwriteconfig6 refuses before any read" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_no_writer_case"
# R14: command-scoped QT_QPA_PLATFORM=offscreen QT_QPA_OFFSCREEN_NO_GLX=1 on the tool only.
assert_status "icons apply runs the tool offscreen without GLX when the caller sets neither" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_qpa_case unset"
assert_status "icons apply overrides caller QPA values for the tool only" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_qpa_case caller-set"
assert_status "icons apply leaves caller QPA values and reader and writer environment unchanged" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_qpa_case no-leak"
assert_status "icons apply preserves caller bus, display, theme and input-method values" 0 \
  bash -c "$ICO_SAVE_PRE; _ico_qpa_case preserve"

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
