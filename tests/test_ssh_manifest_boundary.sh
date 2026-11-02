#!/usr/bin/env bash
# Live ownership and metadata failures must stop before any lifecycle work.
# Root-operated isolated runs provide the outer boundary; each case is private.
_ssh_boundary_case() (
  set -uo pipefail
  umask 077
  t=$(mktemp -d /tmp/atlas-ssh-boundary.XXXXXX) || exit 99
  trap 'command rm -rf -- "$t"' EXIT
  export HOME="$t/home/deep" ATLAS_CONFIG_HOME="$t/config/atlas" ATLAS_STATE_DIR="$t/state/atlas"
  export XDG_CONFIG_HOME="$t/config" XDG_DATA_HOME="$t/data" XDG_STATE_HOME="$t/state"
  export XDG_CACHE_HOME="$t/cache" XDG_RUNTIME_DIR="$t/runtime" TMPDIR="$t/tmp"
  export ATLAS_SSH_STAGING_DIR="$t/staging" ATLAS_SSH_NO_NETWORK=1
  mkdir -p "$HOME" "$ATLAS_CONFIG_HOME/ssh" "$ATLAS_STATE_DIR" "$XDG_DATA_HOME" \
    "$XDG_CACHE_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR" "$ATLAS_SSH_STAGING_DIR" || exit 99
  source "$ATLAS_ROOT/internal/log.sh"
  source "$ATLAS_ROOT/internal/error.sh"
  source "$ATLAS_ROOT/internal/env.sh"
  source "$ATLAS_ROOT/internal/module.sh"
  source "$ATLAS_ROOT/internal/runner.sh"
  os::platform_detect() { printf 'fedora\t44\tx86_64\tmutable\n'; }
  os::has_cmd() { return 0; }
  os::dnf_install() { printf 'package\n' >> "$t/work"; return 99; }
  gh() { printf 'network\n' >> "$t/work"; return 99; }
  ssh() { printf 'ssh\n' >> "$t/work"; return 99; }
  : > "$t/work"

  if [ "$1" = metadata ]; then
    export ATLAS_MODULES_DIR="$t/modules"
    copy="$ATLAS_MODULES_DIR/core/ssh"
    mkdir -p "$copy" || exit 99
    cp "$ATLAS_ROOT/modules/core/ssh/"{module.sh,recovery.sh,backup-verify.sh} "$copy/" || exit 99
    # Only source loading is under test here; no real lifecycle hook may execute.
    cat >> "$copy/module.sh" <<'HOOKS'
module::check() { printf 'check\n' >> "$t/work"; return 0; }
module::install() { printf 'install\n' >> "$t/work"; return 99; }
module::verify() { printf 'verify\n' >> "$t/work"; return 99; }
HOOKS
    case "$2" in
      missing_recovery) rm "$copy/recovery.sh" || exit 99 ;;
      missing_verify) rm "$copy/backup-verify.sh" || exit 99 ;;
      failing_recovery) printf 'return 73\n' > "$copy/recovery.sh" ;;
      failing_verify) printf 'return 73\n' > "$copy/backup-verify.sh" ;;
      directory_failure) cd() { return 73; } ;;
      valid) ;;
      *) exit 99 ;;
    esac
    if [ "$2" = valid ]; then
      module::deps_of core/ssh || exit 1
      module::supports_platform core/ssh fedora:44:x86_64:mutable || exit 1
      runner::run install core/ssh > "$t/out" 2> "$t/err" || exit 1
      [ "$(cat "$t/work")" = check ]
    else
      if module::deps_of core/ssh; then exit 1; fi
      if module::supports_platform core/ssh fedora:44:x86_64:mutable; then exit 1; fi
      if runner::run install core/ssh > "$t/out" 2> "$t/err"; then rc=0; else rc=$?; fi
      [ "$rc" = 3 ] && [ ! -s "$t/work" ]
    fi
    exit $?
  fi

  source "$ATLAS_ROOT/modules/core/ssh/module.sh" || exit 99
  manifest="$ATLAS_CONFIG_HOME/ssh/manifest"
  # Parser-only fixtures need no real key; callers perform file-integrity checks.
  fp=SHA256:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
  hash=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
  case "$1" in
    path)
      mkdir -p "$t/cwd/.ssh" || exit 99
      : > "$t/cwd/.ssh/id_decoy"
      cd "$t/cwd" || exit 99
      printf '# atlas-ssh-manifest v1\nkey imported %s %s %s 600\n' "$2" "$fp" "$hash" > "$manifest"
      if _ssh_manifest_load; then exit 1; fi
      [ ! -s "$t/work" ] ;;
    valid)
      printf '# atlas-ssh-manifest v1\r\nkey generated .ssh/id_ed25519 %s %s 600\r\nkey imported .ssh/work-key %s %s 600\r\n' \
        "$fp" "$hash" "$fp" "$hash" > "$manifest"
      _ssh_manifest_load || exit 1
      [ "${_SSH_K_PATH[*]}" = '.ssh/id_ed25519 .ssh/work-key' ] &&
        [ "${_SSH_K_ORIGIN[*]}" = 'generated imported' ] ;;
    absent)
      _ssh_manifest_load && [ "${#_SSH_K_PATH[@]}" = 0 ] ;;
    backup)
      mkdir -p "$HOME/.ssh" || exit 99
      ssh-keygen -q -t ed25519 -N '' -f "$HOME/.ssh/key" || exit 99
      cp "$HOME/.ssh/key" "$t/spill" || exit 99
      cp "$HOME/.ssh/key.pub" "$t/spill.pub" || exit 99
      fp=$(_ssh_fp_of_pub "$HOME/.ssh/key.pub") || exit 99
      hash=$(_ssh_hash_of "$HOME/.ssh/key") || exit 99
      printf '# atlas-ssh-manifest v1\nkey generated .ssh/key %s %s 600\nkey imported ../../spill %s %s 600\n' \
        "$fp" "$hash" "$fp" "$hash" > "$manifest"
      before=$(sha256sum "$HOME/.ssh/key" "$HOME/.ssh/key.pub" "$t/spill" "$t/spill.pub" "$manifest") || exit 99
      env::get_secret() { printf 'SYNTHETIC_BOUNDARY_SECRET\n'; }
      _ssh_mktemp_dir() { printf 'staging\n' >> "$t/work"; return 99; }
      gpg() { printf 'encryption\n' >> "$t/work"; return 99; }
      if module::backup; then exit 1; fi
      [ ! -s "$t/work" ] &&
        [ "$before" = "$(sha256sum "$HOME/.ssh/key" "$HOME/.ssh/key.pub" "$t/spill" "$t/spill.pub" "$manifest")" ] ;;
    *) exit 99 ;;
  esac
)

for path in ../../spill outside_key .ssh/sub/key /absolute/key '.ssh/id_*'; do
  assert_status "SSH live manifest refuses path $path" 0 _ssh_boundary_case path "$path"
done
assert_status "SSH live manifest preserves valid CRLF direct-key records" 0 _ssh_boundary_case valid
assert_status "SSH absent live manifest remains valid" 0 _ssh_boundary_case absent
assert_status "SSH mixed malformed manifest stops backup before staging" 0 _ssh_boundary_case backup
for loading in missing_recovery missing_verify failing_recovery failing_verify directory_failure valid; do
  assert_status "SSH metadata loading $loading propagates before hooks" 0 _ssh_boundary_case metadata "$loading"
done
