#!/usr/bin/env bash
# Synthetic fixture; hooks are called in conditionals as in the runner.
_ssh_writer_fixture() (
  source "$ATLAS_ROOT/modules/core/ssh/module.sh"
  source "$ATLAS_ROOT/modules/core/ssh/recovery.sh"
  log::error() { :; }
  declare -F _ssh_restore_preflight _ssh_restore_materialize _ssh_recovery_live_guard >/dev/null || exit 1
  local t fp hash
  t=$(mktemp -d /dev/shm/atlas-writer-test.XXXXXX) || exit 1
  trap 'command rm -rf -- "$t"' EXIT
  mkdir -p "$t/src/home/.ssh" "$t/src/config/ssh" "$t/home" "$t/config" || exit 1
  ssh-keygen -q -t ed25519 -N '' -f "$t/src/home/.ssh/key" || exit 1
  fp=$(_ssh_fp_of_pub "$t/src/home/.ssh/key") || exit 1
  hash=$(_ssh_hash_of "$t/src/home/.ssh/key") || exit 1
  printf '# atlas-ssh-manifest v1\nkey generated .ssh/key %s %s 600\n' "$fp" "$hash" > "$t/src/config/ssh/manifest"
  chmod 600 "$t/src/config/ssh/manifest"
  : > "$t/src/config/ssh/known_hosts"
  _ssh_manifest_parse "$t/src/config/ssh/manifest" '' || exit 1
  case "$1" in
    conflict)
      mkdir -p "$t/home/.ssh"; printf mine > "$t/home/.ssh/key.pub"
      if _ssh_restore_preflight "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ ! -e "$t/home/.ssh/key" ] && [ ! -e "$t/config/ssh" ] ;;
    write)
      if ! _ssh_restore_preflight "$t/src" "$t/home" "$t/config"; then exit 1; fi
      if ! _ssh_restore_materialize "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ "$(stat -c %a "$t/home/.ssh/key")" = 600 ] && [ "$(stat -c %a "$t/home/.ssh/key.pub")" = 644 ] && [ -f "$t/config/ssh/known_hosts" ] || exit 1
      before=$(stat -c '%i:%a:%Y' "$t/home/.ssh/key")
      if ! _ssh_restore_materialize "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ "$before" = "$(stat -c '%i:%a:%Y' "$t/home/.ssh/key")" ] ;;
    guard)
      _ssh_recovery_live_guard "$t/home" "$t/config" || exit 1
      mkdir -p "$t/config/ssh"; cp "$t/src/config/ssh/manifest" "$t/config/ssh/manifest"; chmod 600 "$t/config/ssh/manifest"
      if _ssh_recovery_live_guard "$t/home" "$t/config"; then exit 1; fi ;;
    symlink)
      ln -s "$t/home" "$t/config/ssh"
      if _ssh_restore_preflight "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ ! -e "$t/home/.ssh" ] ;;
    copyfail)
      _ssh_writer_copy() { return 1; }
      if _ssh_restore_materialize "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ ! -e "$t/config/ssh" ] && [ ! -e "$t/home/.ssh" ] ;;
    chmodfail)
      _ssh_writer_chmod() { return 1; }
      if _ssh_restore_materialize "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ ! -e "$t/config/ssh" ] && [ ! -e "$t/home/.ssh" ] ;;
    mkdirfail)
      mkdir() { return 1; }
      if _ssh_restore_materialize "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ ! -e "$t/config/ssh" ] && [ ! -e "$t/home/.ssh" ] ;;
    replacement)
      _ssh_writer_copy() { rm -- "$t/config/ssh/known_hosts"; printf foreign > "$t/config/ssh/known_hosts"; return 1; }
      if _ssh_restore_materialize "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ "$(cat "$t/config/ssh/known_hosts")" = foreign ] ;;
    cleanupfail)
      _ssh_writer_copy() { return 1; }
      rm() { return 1; }
      if _ssh_restore_materialize "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ -f "$t/config/ssh/known_hosts" ] ;;
    unsafemode)
      _ssh_restore_materialize "$t/src" "$t/home" "$t/config" || exit 1
      chmod 644 "$t/home/.ssh/key"
      if _ssh_restore_preflight "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ "$(stat -c %a "$t/home/.ssh/key")" = 644 ] ;;
    safemode)
      _ssh_restore_materialize "$t/src" "$t/home" "$t/config" || exit 1
      chmod 600 "$t/home/.ssh/key.pub" "$t/config/ssh/known_hosts"
      _ssh_restore_preflight "$t/src" "$t/home" "$t/config" || exit 1
      _ssh_recovery_live_guard "$t/home" "$t/config" || exit 1
      _ssh_restore_materialize "$t/src" "$t/home" "$t/config" || exit 1
      [ "$(stat -c %a "$t/home/.ssh/key.pub")" = 600 ] ;;
    unsafedir)
      mkdir "$t/home/.ssh"; chmod 777 "$t/home/.ssh"
      if _ssh_restore_preflight "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ ! -e "$t/config/ssh" ] ;;
    sticky_module)
      mkdir "$t/config/ssh"; chmod 1777 "$t/config/ssh"
      if _ssh_restore_preflight "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ ! -e "$t/home/.ssh" ] ;;
    unsafeancestor)
      chmod 777 "$t/home"
      if _ssh_restore_preflight "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ ! -e "$t/config/ssh" ] ;;
    latefail)
      mkdir "$t/config/ssh"; cp "$t/src/config/ssh/known_hosts" "$t/config/ssh/known_hosts"; chmod 644 "$t/config/ssh/known_hosts"
      _ssh_writer_copy() { case "$1" in */manifest) return 1 ;; *) cat -- "$1" >&"$2" ;; esac; }
      if _ssh_restore_materialize "$t/src" "$t/home" "$t/config"; then exit 1; fi
      [ -f "$t/config/ssh/known_hosts" ] && [ ! -e "$t/config/ssh/manifest" ] && [ ! -e "$t/home/.ssh" ] ;;
    *) exit 1 ;;
  esac
)
for writer_case in conflict write guard symlink copyfail chmodfail mkdirfail replacement cleanupfail unsafemode safemode unsafedir sticky_module unsafeancestor latefail; do
  assert_status "recovery writer $writer_case" 0 _ssh_writer_fixture "$writer_case"
done
