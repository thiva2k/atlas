#!/usr/bin/env bash
# RFC-0038 public-hook integration. No real key, user GPG home, or network.
source "$ATLAS_ROOT/tests/lib/ssh_recovery_fixture.sh"

ssh_recovery_case 'backup-verify: never installed skips without creating state' '
require_verify_hook || exit 99
fixture_digest > "$t/before"
out=$(run_hook backup_verify) || exit 1
[ "$out" = __SKIP__ ] || exit 1
fixture_digest > "$t/after"
cmp "$t/before" "$t/after"'

ssh_recovery_case 'backup-verify: valid empty ownership skips without a secret' '
require_verify_hook || exit 99
mkdir -p "$ATLAS_CONFIG_HOME/ssh"
printf "# atlas-ssh-manifest v1\n" > "$ATLAS_CONFIG_HOME/ssh/manifest"
chmod 600 "$ATLAS_CONFIG_HOME/ssh/manifest"
out=$(run_hook backup_verify) || exit 1
[ "$out" = __SKIP__ ]'

ssh_recovery_case 'backup-verify: structurally malformed live ownership fails' '
mkdir -p "$ATLAS_CONFIG_HOME/ssh"
printf "unknown record\n" > "$ATLAS_CONFIG_HOME/ssh/manifest"
chmod 600 "$ATLAS_CONFIG_HOME/ssh/manifest"
expect_verify_rejection'

ssh_recovery_case 'backup-verify: managed key state with missing artifact fails' '
fixture_source && fixture_live || exit 99
expect_verify_rejection'

ssh_recovery_case 'backup-verify: artifact-only disaster recovery rehearses without live adoption' '
fixture_artifact || exit 99
require_verify_hook || exit 99
fixture_digest > "$t/before"
run_hook backup_verify > "$t/stdout" 2> "$t/log" || exit 1
fixture_digest > "$t/after"
cmp "$t/before" "$t/after" || exit 1
[ ! -s "$t/stdout" ] || exit 1
grep -q "artifact recovery rehearsal passed" "$t/log" || exit 1
grep -qi "coverage" "$t/log" || exit 1
[ -z "$(find "$ATLAS_SSH_STAGING_DIR" -mindepth 1 -print -quit)" ]'

ssh_recovery_case 'backup-verify: structurally valid divergent live state permits independent rehearsal' '
fixture_artifact && fixture_live || exit 99
printf "divergent\n" >> "$HOME/.ssh/key"
fixture_digest > "$t/before"
require_verify_hook || exit 99
run_hook backup_verify > "$t/stdout" 2> "$t/log" || exit 1
fixture_digest > "$t/after"
cmp "$t/before" "$t/after" || exit 1
grep -qi "coverage" "$t/log"'

for verify_mutation in empty corrupt truncated unsafe-mode symlink wrong-passphrase missing-passphrase; do
  ssh_recovery_case "backup-verify: rejects $verify_mutation artifact without live changes" '
fixture_artifact || exit 99
case '"$verify_mutation"' in
  empty) : > "$(_ssh_artifact)" ;;
  corrupt) printf garbage > "$(_ssh_artifact)" ;;
  truncated) truncate -s 30 "$(_ssh_artifact)" ;;
  unsafe-mode) chmod 644 "$(_ssh_artifact)" ;;
  symlink) mv "$(_ssh_artifact)" "$t/ciphertext"; ln -s "$t/ciphertext" "$(_ssh_artifact)" ;;
  wrong-passphrase) printf "ATLAS_BACKUP_PASSPHRASE=wrong-fixture-value\n" > "$ATLAS_CONFIG_HOME/atlas.env" ;;
  missing-passphrase) rm "$ATLAS_CONFIG_HOME/atlas.env" ;;
esac
fixture_digest > "$t/before"
expect_verify_rejection || exit 1
fixture_digest > "$t/after"
cmp "$t/before" "$t/after"'
done

ssh_recovery_case 'backup-verify: reported non-tmpfs staging fails before invoking decrypt' '
fixture_artifact || exit 99
ATLAS_SSH_STAGING_DIR="$t/reported-disk"
mkdir "$ATLAS_SSH_STAGING_DIR" || exit 99
# Model only this path/type query; all ownership, mode and other stat calls stay real.
stat() {
  if [ "$#" -eq 5 ] && [ "$1" = -f ] && [ "$2" = -c ] && [ "$3" = %T ] && [ "$4" = -- ] && [ "$5" = "$ATLAS_SSH_STAGING_DIR" ]; then
    : > "$t/staging-type-queried"
    printf "ext4\n"
  else
    command stat "$@"
  fi
}
gpg() { printf "decrypt-called\n" >> "$t/decrypt-call"; return 99; }
expect_verify_rejection
rc=$?
command rmdir "$ATLAS_SSH_STAGING_DIR" || exit 99
[ "$rc" = 0 ] && [ -e "$t/staging-type-queried" ] && [ ! -e "$t/decrypt-call" ]'

ssh_recovery_case 'backup-verify: successful rehearsal under xtrace reveals no secret or private bytes' '
fixture_artifact || exit 99
require_verify_hook || exit 99
if (set -x; run_hook backup_verify) > "$t/trace" 2>&1; then :; else exit 1; fi
if grep -q SYNTHETIC_RECOVERY_SECRET_CANARY "$t/trace"; then exit 1; fi
# Compare a complete private-key body line, never print it into diagnostics.
sed -n "2p" "$t/source/home/.ssh/key" > "$t/private-line"
if grep -q -F -f "$t/private-line" "$t/trace"; then exit 1; fi'

for live_fault in symlink unreadable nonregular; do
  ssh_recovery_case "backup-verify: rejects $live_fault live ownership rather than skipping" '
mkdir -p "$ATLAS_CONFIG_HOME/ssh"
case '"$live_fault"' in
  symlink) ln -s "$t/absent" "$ATLAS_CONFIG_HOME/ssh/manifest" ;;
  unreadable) printf "# atlas-ssh-manifest v1\n" > "$ATLAS_CONFIG_HOME/ssh/manifest"; chmod 000 "$ATLAS_CONFIG_HOME/ssh/manifest" ;;
  nonregular) mkdir "$ATLAS_CONFIG_HOME/ssh/manifest" ;;
esac
expect_verify_rejection'
done

ssh_recovery_case 'backup-verify: independent cold empty-passphrase probe rejects unprotected GPG packets' '
fixture_artifact || exit 99
gpg --no-options --homedir "$t/encrypt-gpg" --batch --yes --quiet --store \
  -o "$(_ssh_artifact)" "$t/archive.tar" || exit 99
expect_verify_rejection'

ssh_recovery_case 'backup-verify: ciphertext size cap is checked before copying or decryption' '
fixture_artifact || exit 99
truncate -s 33554433 "$(_ssh_artifact)" || exit 99
_ssh_snapshot_copy() { printf called > "$t/copied"; return 99; }
expect_verify_rejection || exit 1
[ ! -e "$t/copied" ]'

ssh_recovery_case 'backup-verify: compressed decrypted tar over 32 MiB is bounded and rejected' '
fixture_source && fixture_pack || exit 99
truncate -s 33554944 "$t/archive.tar" || exit 99
fixture_encrypt || exit 99
expect_verify_rejection || exit 1
[ -z "$(find "$ATLAS_SSH_STAGING_DIR" -mindepth 1 -print -quit)" ]'

ssh_recovery_case 'backup-verify: snapshot consumes opened descriptor and refuses observed source changes' '
fixture_artifact || exit 99
cp "$(_ssh_artifact)" "$t/original" || exit 99
printf "distinct replacement generation\n" > "$t/replacement"
_ssh_snapshot_copy() {
  mv -fT "$t/replacement" "$(_ssh_artifact)" || return 99
  head -c 33554433 <&"$1" > "$2" || return 99
  cmp -s "$t/original" "$2" || return 99
  printf old-generation > "$t/fd-proof"
}
# Unlink may change the open inode metadata; fail closed is valid here.
expect_verify_rejection || exit 1
[ "$(cat "$t/fd-proof")" = old-generation ]'

ssh_recovery_case 'backup-verify: post-capture atomic replacement never reopens the published path' '
fixture_artifact || exit 99
cp "$(_ssh_artifact)" "$t/original" || exit 99
printf "replacement generation deliberately invalid\n" > "$t/replacement"
gpg() {
  if [ -f "$t/replacement" ]; then mv -fT "$t/replacement" "$(_ssh_artifact)" || return 99; fi
  command gpg "$@"
}
require_verify_hook || exit 99
run_hook backup_verify || exit 1
grep -q "replacement generation" "$(_ssh_artifact)" || exit 1
[ ! -e "$HOME/.ssh/key" ]'

ssh_recovery_case 'backup-verify: in-place artifact mutation during snapshot fails closed' '
fixture_artifact || exit 99
_ssh_snapshot_copy() {
  head -c 33554433 <&"$1" > "$2" || return 99
  printf X >> "$(_ssh_artifact)" || return 99
}
expect_verify_rejection'

for fault in snapshot decrypt tmpfs-stat tmpfs-create copy chmod cleanup; do
  ssh_recovery_case "backup-verify: $fault failure propagates under runner conditional semantics" '
fixture_artifact || exit 99
case '"$fault"' in
  snapshot) _ssh_snapshot_copy() { return 1; } ;;
  decrypt) gpg() { return 1; } ;;
  tmpfs-stat) stat() { case "$*" in *"-f -c %T"*) return 1 ;; *) command stat "$@" ;; esac; } ;;
  tmpfs-create) mktemp() { return 1; } ;;
  copy) _ssh_writer_copy() { return 1; } ;;
  chmod) _ssh_writer_chmod() { return 1; } ;;
  cleanup) rm() { case "$*" in *atlas-ssh-verify.*) return 1 ;; *) command rm "$@" ;; esac; } ;;
esac
fixture_digest > "$t/before"
expect_verify_rejection || exit 1
fixture_digest > "$t/after"
cmp "$t/before" "$t/after" || exit 1
if [ '"$fault"' != cleanup ]; then
  [ -z "$(find "$ATLAS_SSH_STAGING_DIR" -mindepth 1 -print -quit)" ] || exit 1
fi'
done

ssh_recovery_case 'backup-verify: interrupted hook reports failure and cleans its private staging' '
fixture_artifact || exit 99
eval "$(declare -f _ssh_backup_verify_impl | sed "1s/_ssh_backup_verify_impl/_ssh_fixture_verify_impl/")"
_ssh_backup_verify_impl() { printf "%s\n" "$BASHPID" > "$t/hook-pid"; _ssh_fixture_verify_impl; }
_ssh_snapshot_copy() { kill -TERM "$(cat "$t/hook-pid")"; return 1; }
expect_verify_rejection || exit 1
[ -z "$(find "$ATLAS_SSH_STAGING_DIR" -mindepth 1 -print -quit)" ]'

ssh_recovery_case 'backup-verify: shared materializer runs twice with stable restored bytes and identities' '
fixture_artifact || exit 99
eval "$(declare -f _ssh_restore_materialize | sed "1s/_ssh_restore_materialize/_ssh_fixture_materialize/")"
_ssh_restore_materialize() {
  _ssh_fixture_materialize "$@" || return 1
  _ssh_verify_inventory "${2%/home}" >> "$t/restored-inventories" || return 1
}
require_verify_hook || exit 99
run_hook backup_verify || exit 1
[ "$(wc -l < "$t/restored-inventories")" = 2 ] || exit 1
[ "$(sort -u "$t/restored-inventories" | wc -l)" = 1 ]'

ssh_recovery_case 'backup-verify: each decrypt has a private cold GPG home and no secret argv' '
fixture_artifact || exit 99
find "$GNUPGHOME" -printf "%P %y %m %i %s\n" > "$t/gpg-before"
gpg() {
  printf "%s\n" "$@" >> "$t/gpg-argv"
  local args=" $* "
  for flag in --no-options --homedir --no-autostart --no-symkey-cache; do
    case "$args" in *" $flag "*) ;; *) return 99 ;; esac
  done
  case "$args" in *"$GNUPGHOME"*) return 99 ;; esac
  command gpg "$@"
}
require_verify_hook || exit 99
run_hook backup_verify || exit 1
find "$GNUPGHOME" -printf "%P %y %m %i %s\n" > "$t/gpg-after"
cmp "$t/gpg-before" "$t/gpg-after" || exit 1
if grep -q SYNTHETIC_RECOVERY_SECRET_CANARY "$t/gpg-argv"; then exit 1; fi
[ "$(grep -c -- --homedir "$t/gpg-argv")" = 2 ]'

ssh_recovery_case 'backup-verify: actual backup producer artifact passes the public CLI twice on Fedora' '
fixture_source && fixture_live || exit 99
printf "ATLAS_BACKUP_PASSPHRASE=SYNTHETIC_RECOVERY_SECRET_CANARY\n" > "$ATLAS_CONFIG_HOME/atlas.env"
chmod 600 "$ATLAS_CONFIG_HOME/atlas.env"
run_hook backup || exit 99
mkdir -p "$ATLAS_STATE_DIR/logs" || exit 99
fixture_digest | sed "\\|/logs|d" > "$t/before"
export ATLAS_MODULES_DIR="$ATLAS_ROOT/modules"
bash "$ATLAS_ROOT/atlasctl" backup-verify core/ssh > "$t/cli-out" 2> "$t/cli-log" || exit 1
bash "$ATLAS_ROOT/atlasctl" backup-verify core/ssh >> "$t/cli-out" 2>> "$t/cli-log" || exit 1
fixture_digest | sed "\\|/logs|d" > "$t/after"
cmp "$t/before" "$t/after" || exit 1
grep -q "1 ok, 0 skipped, 0 failed" "$t/cli-log" || exit 1
[ -z "$(find "$ATLAS_SSH_STAGING_DIR" -mindepth 1 -print -quit)" ]'

ssh_recovery_case 'backup-verify: header-only artifact rehearses without inventing key state' '
fixture_source || exit 99
rm "$t/source/home/.ssh/key" "$t/source/home/.ssh/key.pub" || exit 99
printf "# atlas-ssh-manifest v1\n" > "$t/source/config/ssh/manifest"
fixture_pack && fixture_encrypt || exit 99
require_verify_hook || exit 99
run_hook backup_verify'

ssh_recovery_case 'backup-verify: empty probe execution failure cannot prove passphrase protection' '
fixture_artifact || exit 99
gpg() {
  case " $* " in *"/probe-gpg "*) return 127 ;; esac
  command gpg "$@"
}
expect_verify_rejection'

ssh_recovery_case 'backup-verify: cleanup failure never emits a recovery success claim' '
fixture_artifact || exit 99
rm() { case "$*" in *atlas-ssh-verify.*) return 1 ;; *) command rm "$@" ;; esac; }
expect_verify_rejection || exit 1
if grep -q "artifact recovery rehearsal passed" "$t/log"; then exit 1; fi'

ssh_recovery_case 'backup-verify: unrelated writable live config without owned state remains a valid skip' '
require_verify_hook || exit 99
mkdir -p "$ATLAS_CONFIG_HOME/ssh"
chmod 777 "$ATLAS_CONFIG_HOME/ssh"
out=$(run_hook backup_verify) || exit 1
[ "$out" = __SKIP__ ]'

ssh_recovery_case 'backup-verify: artifact-only recovery ignores unrelated live parent symlink' '
fixture_artifact || exit 99
mkdir "$t/unmanaged-config" || exit 99
ln -s "$t/unmanaged-config" "$ATLAS_CONFIG_HOME/ssh" || exit 99
require_verify_hook || exit 99
run_hook backup_verify || exit 1
[ -z "$(find "$t/unmanaged-config" -mindepth 1 -print -quit)" ]'

ssh_recovery_case 'backup-verify: inaccessible artifact parent cannot masquerade as absent state' '
require_verify_hook || exit 99
mkdir -p "$ATLAS_STATE_DIR/backup"
printf hidden > "$(_ssh_artifact)"
chmod 000 "$ATLAS_STATE_DIR/backup"
expect_verify_rejection
rc=$?
chmod 700 "$ATLAS_STATE_DIR/backup"
exit "$rc"'

ssh_recovery_case 'backup-verify: file resource exhaustion fails and removes partial plaintext staging' '
fixture_artifact || exit 99
require_verify_hook || exit 99
# Ignore only in this fault-injection child: writes fail with EFBIG instead of
# killing head and notifying the desktop crash collector. The hook must still fail.
status=0
(trap "" XFSZ || exit 99; ulimit -c 0 || exit 99; ulimit -f 1 || exit 99; run_hook backup_verify) > "$t/resource-output" 2>&1 || status=$?
[ "$status" = 1 ] || exit 1
[ -z "$(find "$ATLAS_SSH_STAGING_DIR" -mindepth 1 -print -quit)" ]'

ssh_recovery_case 'backup-verify: stage plaintext files use mode 600 even with caller umask 000' '
fixture_artifact || exit 99
eval "$(declare -f _ssh_verify_rehearse | sed "1s/_ssh_verify_rehearse/_ssh_fixture_rehearse/")"
_ssh_verify_rehearse() {
  [ "$(stat -c %a "${1%/source}/archive.tar")" = 600 ] || return 99
  [ "$(stat -c %a "${1%/source}/snapshot.gpg")" = 600 ] || return 99
  _ssh_fixture_rehearse "$@"
}
require_verify_hook || exit 99
umask 000
run_hook backup_verify'

ssh_recovery_case 'backup-verify: empty probe releasing partial plaintext fails even with passphrase error status' '
fixture_artifact || exit 99
gpg() {
  case " $* " in
    *"/probe-gpg "*)
      printf "[GNUPG:] NEED_PASSPHRASE_SYM 9 3 10\n[GNUPG:] MISSING_PASSPHRASE\n[GNUPG:] DECRYPTION_FAILED\n" >&4
      printf x
      return 2 ;;
  esac
  command gpg "$@"
}
expect_verify_rejection'
