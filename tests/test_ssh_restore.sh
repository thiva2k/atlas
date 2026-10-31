#!/usr/bin/env bash
# Public restore regressions. All hooks execute in a conditional, like the runner.
source "$ATLAS_ROOT/tests/lib/ssh_recovery_fixture.sh"

ssh_recovery_case 'restore: unchanged producer layout and repeat preserve identical files' '
fixture_artifact || exit 99
run_hook restore || exit 1
cmp "$t/source/home/.ssh/key" "$HOME/.ssh/key" || exit 1
[ "$(stat -c %a "$HOME/.ssh/key")" = 600 ] || exit 1
fixture_digest > "$t/before"
run_hook restore || exit 1
fixture_digest > "$t/after"
cmp "$t/before" "$t/after"'

for restore_mutation in missing-header unknown-record duplicate-member extra-file extra-directory pax; do
  ssh_recovery_case "restore: rejects $restore_mutation before destination writes" '
fixture_source || exit 99
case '"$restore_mutation"' in
  missing-header) sed -i "1d" "$t/source/config/ssh/manifest" ;;
  unknown-record) printf "unknown record\n" >> "$t/source/config/ssh/manifest" ;;
  extra-file) printf "unowned\n" > "$t/source/home/.ssh/extra" ;;
  extra-directory) mkdir "$t/source/home/unexpected" ;;
esac
fixture_pack || exit 99
case '"$restore_mutation"' in
  duplicate-member) tar -rf "$t/archive.tar" -C "$t/source" ./home/.ssh/key || exit 99 ;;
  pax) tar --format=pax -cf "$t/archive.tar" -C "$t/source" . || exit 99 ;;
esac
fixture_encrypt || exit 99
expect_restore_rejection'
done

ssh_recovery_case 'restore: malformed present live manifest refuses whole operation' '
fixture_artifact || exit 99
mkdir -p "$ATLAS_CONFIG_HOME/ssh"
printf "unknown record\n" > "$ATLAS_CONFIG_HOME/ssh/manifest"
chmod 600 "$ATLAS_CONFIG_HOME/ssh/manifest"
fixture_digest > "$t/before"
if run_hook restore; then exit 1; fi
fixture_digest > "$t/after"
cmp "$t/before" "$t/after"'

ssh_recovery_case 'restore: divergent live record outside artifact refuses whole operation' '
fixture_artifact && fixture_live || exit 99
# Byte-identical artifact key/manifest alone cannot establish live health.
rm "$HOME/.ssh/key.pub" || exit 99
fixture_digest > "$t/before"
if run_hook restore; then exit 1; fi
fixture_digest > "$t/after"
cmp "$t/before" "$t/after"'

ssh_recovery_case 'restore: unsafe writable parent refuses before creating any destination' '
fixture_artifact || exit 99
chmod 777 "$ATLAS_CONFIG_HOME" || exit 99
expect_restore_rejection'

ssh_recovery_case 'restore: symlink destination parent refuses without following it' '
fixture_artifact || exit 99
mkdir "$t/external" || exit 99
ln -s "$t/external" "$HOME/.ssh" || exit 99
expect_restore_rejection || exit 1
[ -z "$(find "$t/external" -mindepth 1 -print -quit)" ]'

ssh_recovery_case 'restore: final manifest conflict leaves every destination absent' '
fixture_artifact || exit 99
mkdir -p "$ATLAS_CONFIG_HOME/ssh"
printf "# atlas-ssh-manifest v1\n# different archived ownership\n" > "$ATLAS_CONFIG_HOME/ssh/manifest"
chmod 600 "$ATLAS_CONFIG_HOME/ssh/manifest"
fixture_digest > "$t/before"
if run_hook restore; then exit 1; fi
fixture_digest > "$t/after"
cmp "$t/before" "$t/after"'

ssh_recovery_case 'restore: cleanup failure is a hook failure even after successful materialization' '
fixture_artifact || exit 99
rm() { case "$*" in *atlas-ssh.*) return 1 ;; *) command rm "$@" ;; esac; }
if run_hook restore; then exit 1; fi
unset -f rm'
