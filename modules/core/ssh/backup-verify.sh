#!/usr/bin/env bash
# RFC-0038: immutable artifact recovery in private tmpfs. No live writes.

_ssh_verify_error() {
  log::error "SSH backup rehearsal failed: $1; repair the artifact or create a new backup; use manual recovery for unsupported artifacts"
  return 1
}

_ssh_verify_stage() {
  local base="${ATLAS_SSH_STAGING_DIR:-/dev/shm}" fs
  [ -d "$base" ] && [ -w "$base" ] || { _ssh_verify_error 'tmpfs staging is unavailable'; return 1; }
  _ssh_recovery_parents "$base" || { _ssh_verify_error 'unsafe staging parent'; return 1; }
  fs=$(stat -f -c %T -- "$base") || { _ssh_verify_error 'cannot identify staging filesystem'; return 1; }
  [ "$fs" = tmpfs ] || { _ssh_verify_error 'staging must be verified tmpfs; disk fallback is disabled'; return 1; }
  _SSH_V_STAGE=$(umask 077; mktemp -d "$base/atlas-ssh-verify.XXXXXX") || {
    _ssh_verify_error 'cannot allocate tmpfs staging'; return 1;
  }
  chmod 700 -- "$_SSH_V_STAGE" || return 1
  fs=$(stat -f -c %T -- "$_SSH_V_STAGE") || return 1
  [ "$fs" = tmpfs ] && [ "$(stat -c %a -- "$_SSH_V_STAGE")" = 700 ] || return 1
  return 0
}

_ssh_snapshot_copy() { head -c 33554433 <&"$1" > "$2"; }
_ssh_artifact_snapshot() {
  local art="$1" dest="$2" before opened after size fd uid mode owner
  _ssh_recovery_parents "${art%/*}" 1 || return 1
  [ ! -L "$art" ] && [ -f "$art" ] && [ -r "$art" ] && [ -s "$art" ] || return 1
  uid=$(id -u) || return 1
  owner=$(stat -c %u -- "$art") || return 1
  mode=$(stat -c %a -- "$art") || return 1
  size=$(stat -c %s -- "$art") || return 1
  [ "$mode" = 600 ] && [ "$owner" = "$uid" ] && ((size > 0 && size <= 33554432)) || return 1
  before=$(stat -c '%d:%i:%u:%g:%a:%s:%y:%z' -- "$art") || return 1
  exec {fd}< "$art" || return 1
  if [ ! -f "/proc/$BASHPID/fd/$fd" ]; then exec {fd}<&-; return 1; fi
  opened=$(stat -L -c '%d:%i:%u:%g:%a:%s:%y:%z' -- "/proc/$BASHPID/fd/$fd") || {
    exec {fd}<&-; return 1;
  }
  if [ "$opened" != "$before" ] || [ -L "$art" ]; then exec {fd}<&-; return 1; fi
  if ! (umask 077; _ssh_snapshot_copy "$fd" "$dest"); then exec {fd}<&-; return 1; fi
  after=$(stat -L -c '%d:%i:%u:%g:%a:%s:%y:%z' -- "/proc/$BASHPID/fd/$fd") || {
    exec {fd}<&-; return 1;
  }
  exec {fd}<&-
  [ "$after" = "$opened" ] || return 1
  [ "$(stat -c %s -- "$dest")" = "$size" ] || return 1
  return 0
}

# Both pipelines are bounded before output reaches a file. All children finish
# before PIPESTATUS is examined. Fresh homes, no options, no agent autostart and
# disabled symmetric caches give each decrypt an independent cold lifecycle.
_ssh_verify_decrypt() (
  umask 077
  local snapshot="$1" stage="$2" size
  local -a status=()
  (umask 077; mkdir -- "$stage/decrypt-gpg" "$stage/probe-gpg") || return 1
  if gpg --no-options --homedir "$stage/decrypt-gpg" --no-autostart --no-symkey-cache \
      --no-auto-key-retrieve --batch --quiet --pinentry-mode loopback --passphrase-fd 3 -d "$snapshot" \
      3< <(env::get_secret ATLAS_BACKUP_PASSPHRASE) 2>/dev/null |
      head -c 33554433 > "$stage/archive.tar"; then
    status=("${PIPESTATUS[@]}")
  else status=("${PIPESTATUS[@]}"); fi
  size=$(stat -c %s -- "$stage/archive.tar") || return 1
  ((status[0] == 0 && status[1] == 0 && size > 0 && size <= 33554432)) || return 1
  if (ulimit -f 128 || exit 1
    gpg --no-options --homedir "$stage/probe-gpg" --no-autostart --no-symkey-cache \
      --no-auto-key-retrieve --batch --quiet --pinentry-mode loopback --passphrase-fd 3 --status-fd 4 \
      -d "$snapshot" 3</dev/null 4> "$stage/probe-status" 2>/dev/null
    ) | head -c 33554433 > "$stage/empty-probe"; then
    status=("${PIPESTATUS[@]}")
  else status=("${PIPESTATUS[@]}"); fi
  # Head must complete normally even though the expected GPG verdict is failure.
  ((status[0] == 2 && status[1] == 0)) || return 1
  grep -q '^\[GNUPG:\] NEED_PASSPHRASE_SYM ' "$stage/probe-status" &&
    grep -qx '\[GNUPG:\] MISSING_PASSPHRASE' "$stage/probe-status" &&
    grep -qx '\[GNUPG:\] DECRYPTION_FAILED' "$stage/probe-status" || return 1
  size=$(stat -c %s -- "$stage/empty-probe") || return 1
  ((size == 0)) || return 1
  rm -- "$stage/empty-probe" || return 1
  return 0
)

_ssh_verify_inventory() {
  local root="$1"
  # Hash bytes as well as metadata; inode/mtime/ctime prove the repeat did not
  # replace identical files. NUL separators keep inventory paths unambiguous.
  (set -o pipefail
    { find "$root" -printf '%P\0%y\0%m\0%i\0%s\0%T@\0%C@\0' &&
      find "$root" -type f -exec sha256sum -- {} +; } | sha256sum
  )
}

_ssh_verify_rehearse() {
  local src="$1" root="$2" before after p mode i
  (umask 077; mkdir -p -- "$root/home" "$root/config") || return 1
  _ssh_restore_materialize "$src" "$root/home" "$root/config" || return 1
  _ssh_manifest_parse "$root/config/ssh/manifest" "$root/home" || return 1
  _ssh_restore_preflight "$src" "$root/home" "$root/config" || return 1
  local -a dirs=("$root" "$root/home" "$root/config" "$root/config/ssh")
  ((${#_SSH_R_PATH[@]} == 0)) || dirs+=("$root/home/.ssh")
  for p in "${dirs[@]}"; do
    mode=$(stat -c %a -- "$p") || return 1
    [ "$mode" = 700 ] || return 1
  done
  for ((i=0; i<${#_SSH_W_DST[@]}; i++)); do
    p=${_SSH_W_DST[i]}
    mode=$(stat -c %a -- "$p") || return 1
    [ "$mode" = "${_SSH_W_MODE[i]}" ] || return 1
  done
  before=$(_ssh_verify_inventory "$root") || return 1
  _ssh_restore_materialize "$src" "$root/home" "$root/config" || return 1
  _ssh_manifest_parse "$root/config/ssh/manifest" "$root/home" || return 1
  _ssh_restore_preflight "$src" "$root/home" "$root/config" || return 1
  after=$(_ssh_verify_inventory "$root") || return 1
  [ "$before" = "$after" ] || return 1
  return 0
}

_ssh_backup_verify_impl() {
  local m="$ATLAS_CONFIG_HOME/ssh/manifest" art mode count=0
  art=$(_ssh_artifact)
  # Readability is necessary to distinguish absent state from hidden state.
  # Write policy belongs to restore; unrelated writable/symlink directories do
  # not grant ownership and do not prevent an isolated artifact rehearsal.
  _ssh_verify_manifest_access "${m%/*}" || {
    _ssh_verify_error 'cannot inspect live ownership manifest parent'; return 1;
  }
  if [ -e "$m" ] || [ -L "$m" ]; then
    [ ! -L "$m" ] && [ -f "$m" ] && [ -r "$m" ] || {
      _ssh_verify_error 'live ownership manifest is unreadable or unsafe; repair it first'; return 1;
    }
    mode=$(stat -c %a -- "$m") || return 1
    [ "$mode" = 600 ] && _ssh_manifest_parse "$m" '' || {
      _ssh_verify_error 'live ownership manifest is structurally invalid; repair it first'; return 1;
    }
    count=${#_SSH_R_PATH[@]}
  fi
  _ssh_verify_manifest_access "${art%/*}" || {
    _ssh_verify_error 'cannot inspect artifact parent; unreadable state is not absent state'; return 1;
  }
  if [ ! -e "$art" ] && [ ! -L "$art" ]; then
    if ((count == 0)); then
      log::info 'no restorable managed SSH state or artifact; skipping rehearsal'
      printf '__SKIP__'; return 0
    fi
    _ssh_verify_error "managed SSH keys have no artifact at $art; run atlasctl backup core/ssh"; return 1
  fi
  os::has_cmd gpg || { _ssh_verify_error 'gpg is unavailable'; return 1; }
  env::get_secret ATLAS_BACKUP_PASSPHRASE >/dev/null || {
    _ssh_verify_error 'no usable ATLAS_BACKUP_PASSPHRASE'; return 1;
  }
  _ssh_verify_stage || return 1
  _ssh_artifact_snapshot "$art" "$_SSH_V_STAGE/snapshot.gpg" || {
    _ssh_verify_error 'artifact is unsafe, oversized or changed while capturing snapshot'; return 1;
  }
  _ssh_verify_decrypt "$_SSH_V_STAGE/snapshot.gpg" "$_SSH_V_STAGE" || {
    _ssh_verify_error 'cannot securely decrypt bounded artifact (passphrase, corruption or size limit)'; return 1;
  }
  _ssh_archive_validate "$_SSH_V_STAGE/archive.tar" "$_SSH_V_STAGE/source" || return 1
  _ssh_verify_rehearse "$_SSH_V_STAGE/source" "$_SSH_V_STAGE/rehearsal" || {
    _ssh_verify_error 'restored bytes, ownership, modes or repeat idempotency failed'; return 1;
  }
  _SSH_V_VERIFIED=1
  return 0
}

_ssh_verify_manifest_access() {
  local path="$1"
  case "$path" in /*) ;; *) return 1 ;; esac
  while [ "$path" != / ]; do
    if [ -e "$path" ] || [ -L "$path" ]; then
      [ -d "$path" ] && [ -r "$path" ] && [ -x "$path" ] || return 1
    fi
    path=${path%/*}; [ -n "$path" ] || path=/
  done
  return 0
}

_ssh_verify_exit() {
  local rc="$1"
  trap - EXIT
  if [ -n "${_SSH_V_STAGE:-}" ]; then _ssh_remove_stage "$_SSH_V_STAGE" || rc=1; fi
  if [ "$rc" = 0 ] && [ "${_SSH_V_VERIFIED:-0}" = 1 ]; then
    log::info 'artifact recovery rehearsal passed'
    log::warn 'coverage limitation: this proves the captured artifact only; current live state, private-key passphrase usability and off-box storage are not verified'
  fi
  exit "$rc"
}

module::backup_verify() (
  umask 077
  _SSH_V_STAGE=''
  _SSH_V_VERIFIED=0
  trap '_ssh_verify_exit "$?"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM HUP
  _ssh_backup_verify_impl
)
