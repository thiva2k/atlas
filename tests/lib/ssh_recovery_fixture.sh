#!/usr/bin/env bash
# Sourced test support. All keys/ciphertext are disposable and remain on tmpfs.
_SSH_RECOVERY_TEST_PRE=$(cat <<'BASH'
set -uo pipefail
umask 077
t=$(mktemp -d /dev/shm/atlas-recovery-integration.XXXXXX) || exit 99
export HOME="$t/live" ATLAS_CONFIG_HOME="$t/config" ATLAS_STATE_DIR="$t/state"
export GNUPGHOME="$t/user-gpg" ATLAS_SSH_STAGING_DIR="$t/staging"
export ATLAS_SSH_NO_NETWORK=1
unset ATLAS_BACKUP_PASSPHRASE ATLAS_SSH_KEY_PASSPHRASE ATLAS_SSH_IMPORT_KEY
mkdir -p "$HOME" "$ATLAS_CONFIG_HOME" "$GNUPGHOME" "$ATLAS_SSH_STAGING_DIR" "$t/encrypt-gpg" || exit 99
source "$ATLAS_ROOT/internal/env.sh"
source "$ATLAS_ROOT/modules/core/ssh/module.sh"
log::info() { printf '%s\n' "$*" >&2; }
log::warn() { printf '%s\n' "$*" >&2; }
log::error() { printf '%s\n' "$*" >&2; }
os::has_cmd() { command -v "$1" >/dev/null 2>&1; }
os::dnf_install() { printf 'unexpected package installation\n' >&2; return 99; }
gh() { printf 'unexpected network operation\n' >&2; return 99; }
ssh() { printf 'unexpected SSH operation\n' >&2; return 99; }
# Module temp tracking must retain the fixture's broader cleanup trap.
_SSH_TRAP_SET=1
fixture_cleanup() {
  _ssh_cleanup
  gpgconf --homedir "$t/encrypt-gpg" --kill all >/dev/null 2>&1 || true
  gpgconf --homedir "$GNUPGHOME" --kill all >/dev/null 2>&1 || true
  command rm -rf -- "$t"
}
trap fixture_cleanup EXIT
run_hook() { if ! "module::$1"; then return 1; fi; return 0; }
fixture_source() {
  mkdir -p "$t/source/home/.ssh" "$t/source/config/ssh" || return 99
  ssh-keygen -q -t ed25519 -N '' -C synthetic-recovery -f "$t/source/home/.ssh/key" || return 99
  local fp hash
  fp=$(_ssh_fp_of_pub "$t/source/home/.ssh/key.pub") || return 99
  hash=$(_ssh_hash_of "$t/source/home/.ssh/key") || return 99
  printf '# atlas-ssh-manifest v1\nkey generated .ssh/key %s %s 600\n' "$fp" "$hash" > "$t/source/config/ssh/manifest"
  chmod 600 "$t/source/config/ssh/manifest" || return 99
  chmod 644 "$t/source/home/.ssh/key.pub" || return 99
}
fixture_pack() {
  tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --dereference -cf "$t/archive.tar" -C "$t/source" . || return 99
}
fixture_encrypt() {
  mkdir -p "$ATLAS_STATE_DIR/backup" || return 99
  # A public fixture value, fed through the normal resolver just like production.
  printf 'ATLAS_BACKUP_PASSPHRASE=SYNTHETIC_RECOVERY_SECRET_CANARY\n' > "$ATLAS_CONFIG_HOME/atlas.env"
  chmod 600 "$ATLAS_CONFIG_HOME/atlas.env" || return 99
  gpg --homedir "$t/encrypt-gpg" --batch --yes --quiet --pinentry-mode loopback --passphrase-fd 3 \
    --s2k-count 65536 --symmetric --cipher-algo AES256 -o "$(_ssh_artifact)" "$t/archive.tar" \
    3< <(env::get_secret ATLAS_BACKUP_PASSPHRASE) 2>/dev/null
  # Restricted hosts may disallow the optional agent even with complete output.
  [ -s "$(_ssh_artifact)" ] || return 99
  chmod 600 "$(_ssh_artifact)" || return 99
}
fixture_artifact() { fixture_source && fixture_pack && fixture_encrypt; }
fixture_live() {
  mkdir -p "$HOME/.ssh" "$ATLAS_CONFIG_HOME/ssh" || return 99
  cp "$t/source/home/.ssh/key" "$t/source/home/.ssh/key.pub" "$HOME/.ssh/" || return 99
  cp "$t/source/config/ssh/manifest" "$ATLAS_CONFIG_HOME/ssh/manifest" || return 99
}
fixture_digest() {
  # Observe bytes, modes, inode identities and mtimes; atime is deliberately omitted.
  find "$HOME" "$ATLAS_CONFIG_HOME" "$ATLAS_STATE_DIR" -printf '%p %y %m %i %s %T@\n' | sort
  find "$HOME" "$ATLAS_CONFIG_HOME" "$ATLAS_STATE_DIR" -type f -exec sha256sum -- {} + | sort
}
expect_restore_rejection() {
  if run_hook restore > "$t/stdout" 2> "$t/log"; then return 1; fi
  [ ! -e "$HOME/.ssh/key" ] && [ ! -e "$ATLAS_CONFIG_HOME/ssh/manifest" ]
}
require_verify_hook() { declare -F module::backup_verify >/dev/null || return 99; }
expect_verify_rejection() {
  require_verify_hook || return 99
  if run_hook backup_verify > "$t/stdout" 2> "$t/log"; then return 1; fi
  return 0
}
BASH
)

ssh_recovery_case() {
  local name="$1" body="$2"
  assert_status "$name" 0 bash -c "$_SSH_RECOVERY_TEST_PRE"$'\n'"$body"
}
