#!/usr/bin/env bash
# Only synthetic pin files and substituted commands; no key or package work.
_ssh_pin_case() (
  set -uo pipefail
  umask 077
  t=$(mktemp -d /tmp/atlas-ssh-pin.XXXXXX) || exit 99
  trap 'command rm -rf -- "$t"' EXIT
  export HOME="$t/observed/home" XDG_CONFIG_HOME="$t/observed/config"
  export XDG_DATA_HOME="$t/data" XDG_STATE_HOME="$t/state" XDG_CACHE_HOME="$t/cache"
  export XDG_RUNTIME_DIR="$t/runtime" TMPDIR="$t/tmp"
  export ATLAS_CONFIG_HOME="$XDG_CONFIG_HOME/atlas" ATLAS_STATE_DIR="$XDG_STATE_HOME/atlas"
  export ATLAS_SSH_NO_NETWORK=1
  unset ATLAS_SSH_IMPORT_KEY ATLAS_SSH_KEY_PASSPHRASE ATLAS_SSH_ALLOW_EMPTY_PASSPHRASE ATLAS_BACKUP_PASSPHRASE
  mkdir -p "$HOME" "$ATLAS_CONFIG_HOME/ssh" "$XDG_DATA_HOME" "$ATLAS_STATE_DIR" \
    "$XDG_CACHE_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR" || exit 99
  source "$ATLAS_ROOT/internal/env.sh"
  source "$ATLAS_ROOT/modules/core/ssh/module.sh" || exit 99
  log::info() { printf '%s\n' "$*" >&2; }
  log::warn() { printf '%s\n' "$*" >&2; }
  log::error() { printf '%s\n' "$*" >&2; }
  os::has_cmd() { [ "$1" != gh ]; }
  os::dnf_install() { printf 'package\n' >> "$t/forbidden"; return 99; }
  gh() { printf 'network\n' >> "$t/forbidden"; return 99; }
  ssh-keygen() { printf 'keygen\n' >> "$t/forbidden"; return 99; }
  # Keep the fixture's broader cleanup; inspect candidate cleanup before exit.
  _SSH_TRAP_SET=1
  dir="$ATLAS_CONFIG_HOME/ssh"; pin="$dir/known_hosts"
  external="$t/observed/external"
  chmod 755 "$dir" || exit 99
  snapshot() {
    find "$t/observed" -printf '%P %y %m %i %s %T@ %l\n' | sort
    find "$t/observed" -type f -exec sha256sum -- {} + | sort
  }
  file_snapshot() { command stat -c '%d:%i:%a:%s:%Y' -- "$1"; sha256sum -- "$1"; }
  kind="$1"; verb="${2:-update}"
  case "$kind" in
    target_link)
      printf 'external pin\n' > "$external"; chmod 640 "$external"
      ln -s "$external" "$pin" || exit 99 ;;
    dangling_link) ln -s "$external" "$pin" || exit 99 ;;
    linked_directory)
      rmdir "$dir" || exit 99
      mkdir "$external"; chmod 755 "$external"
      ln -s "$external" "$dir" || exit 99 ;;
    linked_ancestor)
      mkdir -p "$external/atlas/ssh"; chmod 755 "$external/atlas/ssh"
      ln -s "$external" "$t/observed/linked" || exit 99
      export ATLAS_CONFIG_HOME="$t/observed/linked/atlas"
      dir="$ATLAS_CONFIG_HOME/ssh"; pin="$dir/known_hosts" ;;
    directory_target) mkdir "$pin" || exit 99 ;;
    unsafe_parent) chmod 777 "$ATLAS_CONFIG_HOME" || exit 99 ;;
    foreign_owner)
      printf 'prior pin\n' > "$pin"
      stat() {
        if [ "${1:-}" = -c ] && [ "${2:-}" = %u ] && [ "${!#}" = "$pin" ]; then
          printf '65534\n'
        else command stat "$@"; fi
      } ;;
    hardlink|private_mode|copy_failure|chmod_failure|publish_failure|cleanup_failure)
      printf 'prior pin\n' > "$pin"; chmod 600 "$pin"
      if [ "$kind" = hardlink ]; then
        ln "$pin" "$external" || exit 99
        alias_before=$(file_snapshot "$external") || exit 99
      fi
      if [[ $kind = *_failure ]]; then
        chmod 700 "$dir" || exit 99
        pin_before=$(file_snapshot "$pin") || exit 99
      fi ;;
    fresh) rmdir "$dir" || exit 99 ;;
    *) exit 99 ;;
  esac
  before=$(snapshot) || exit 99
  case "$kind" in
    copy_failure|cleanup_failure)
      cp() { case "${!#}" in "$dir"/.known_hosts.*) return 73;; esac; command cp "$@"; } ;;
    chmod_failure)
      chmod() { case "${!#}" in "$dir"/.known_hosts.*) return 73;; esac; command chmod "$@"; } ;;
    publish_failure)
      mv() { [ "${!#}" != "$pin" ] || return 73; command mv "$@"; } ;;
  esac
  if [ "$kind" = cleanup_failure ]; then
    rm() { case "${!#}" in "$dir"/.known_hosts.*) return 74;; esac; command rm "$@"; }
  fi
  # Match ordinary caller permissions while keeping every fixture root private.
  umask 022
  if "module::$verb" > "$t/out" 2> "$t/log"; then rc=0; else rc=$?; fi
  [ ! -e "$t/forbidden" ] || exit 1
  case "$kind" in
    target_link|dangling_link|linked_directory|linked_ancestor|directory_target|unsafe_parent|foreign_owner)
      [ "$rc" != 0 ] && [ "$before" = "$(snapshot)" ] ;;
    hardlink)
      [ "$rc" = 0 ] && cmp -s "$pin" "$_SSH_MODULE_DIR/config/known_hosts" &&
        [ "$(command stat -c %a "$pin")" = 600 ] &&
        [ "$alias_before" = "$(file_snapshot "$external")" ] ;;
    fresh|private_mode)
      expected_mode=644; [ "$kind" != private_mode ] || expected_mode=600
      [ "$rc" = 0 ] && cmp -s "$pin" "$_SSH_MODULE_DIR/config/known_hosts" &&
        [ "$(command stat -c %a "$dir")" = 700 ] &&
        [ "$(command stat -c %a "$pin")" = "$expected_mode" ] ;;
    copy_failure|chmod_failure|publish_failure)
      [ "$rc" != 0 ] && [ "$pin_before" = "$(file_snapshot "$pin")" ] &&
        [ "$(command stat -c %a "$dir")" = 700 ] &&
        [ -z "$(find "$dir" -maxdepth 1 -name '.known_hosts.*' -print)" ] ;;
    cleanup_failure)
      [ "$rc" != 0 ] && [ "$pin_before" = "$(file_snapshot "$pin")" ] &&
        [ "$(command stat -c %a "$dir")" = 700 ] &&
        [ -n "$(find "$dir" -maxdepth 1 -name '.known_hosts.*' -print)" ] &&
        grep -qi 'cannot remove\|cleanup' "$t/log" ;;
  esac
)

for verb in install update; do
  assert_status "SSH pin $verb refuses target link before chmod" 0 _ssh_pin_case target_link "$verb"
  assert_status "SSH pin $verb creates private directory and fresh public pin" 0 _ssh_pin_case fresh "$verb"
done
for kind in dangling_link linked_directory linked_ancestor directory_target unsafe_parent foreign_owner; do
  assert_status "SSH pin refuses $kind without modifying observed paths" 0 _ssh_pin_case "$kind"
done
assert_status "SSH pin refresh does not alter external hardlink alias" 0 _ssh_pin_case hardlink
assert_status "SSH pin refresh preserves0600 and enforces safe755 directory700" 0 _ssh_pin_case private_mode
for kind in copy_failure chmod_failure publish_failure cleanup_failure; do
  assert_status "SSH pin $kind preserves prior pin and reports failure" 0 _ssh_pin_case "$kind"
done
