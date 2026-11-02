#!/usr/bin/env bash
# Synthetic identities only. Root runs this inside the reviewed isolated enclosure.
_ssh_key_case() (
  set -uo pipefail
  umask 077
  local t kind="$1" dir key pin before rc expected_skip=0
  t=$(mktemp -d /tmp/atlas-ssh-key.XXXXXX) || exit 99
  trap 'command rm -rf -- "$t"' EXIT
  export HOME="$t/home" XDG_CONFIG_HOME="$t/config" XDG_DATA_HOME="$t/data"
  export XDG_STATE_HOME="$t/state" XDG_CACHE_HOME="$t/cache"
  export XDG_RUNTIME_DIR="$t/runtime" TMPDIR="$t/tmp"
  export ATLAS_CONFIG_HOME="$XDG_CONFIG_HOME/atlas" ATLAS_STATE_DIR="$XDG_STATE_HOME/atlas"
  export GNUPGHOME="$t/gnupg" GH_CONFIG_DIR="$t/gh" ATLAS_SSH_NO_NETWORK=1
  export ATLAS_MODULES_DIR="$ATLAS_ROOT/modules"
  unset ATLAS_SSH_IMPORT_KEY ATLAS_SSH_KEY_PASSPHRASE ATLAS_BACKUP_PASSPHRASE
  unset ATLAS_SSH_ALLOW_EMPTY_PASSPHRASE ATLAS_RUNNER_SH ATLAS_MODULE_SH ATLAS_ENV_SH
  mkdir -p "$HOME/.ssh" "$ATLAS_CONFIG_HOME/ssh" "$XDG_DATA_HOME" "$ATLAS_STATE_DIR" \
    "$XDG_CACHE_HOME" "$XDG_RUNTIME_DIR" "$TMPDIR" "$GNUPGHOME" "$GH_CONFIG_DIR" "$t/bin" || exit 99
  source "$ATLAS_ROOT/internal/error.sh" || exit 99
  source "$ATLAS_ROOT/internal/env.sh" || exit 99
  source "$ATLAS_ROOT/internal/module.sh" || exit 99
  source "$ATLAS_ROOT/internal/runner.sh" || exit 99
  source "$ATLAS_ROOT/modules/core/ssh/module.sh" || exit 99
  log::info() { printf '%s\n' "$*" >&2; }
  log::warn() { printf '%s\n' "$*" >&2; }
  log::error() { printf '%s\n' "$*" >&2; }
  log::debug() { :; }
  os::has_cmd() { [ "$1" != gh ]; }
  os::dnf_install() { printf 'package\n' >> "$t/forbidden"; return 99; }
  gh() { printf 'github\n' >> "$t/forbidden"; return 99; }
  ssh() { [ "${1:-}" = -V ] && return 0; printf 'network\n' >> "$t/forbidden"; return 99; }
  # Keep fixture teardown separate from each invocation's real module EXIT trap.
  _SSH_TRAP_SET=1
  dir="$HOME/.ssh"; key="$dir/id_ed25519"; pin="$ATLAS_CONFIG_HOME/ssh/known_hosts"
  cp -- "$_SSH_MODULE_DIR/config/known_hosts" "$pin" || exit 99
  export ATLAS_SSH_ALLOW_EMPTY_PASSPHRASE=1
  export ATLAS_KEY_TEST_ROOT="$t" ATLAS_KEY_TEST_KIND="$kind"
  export ATLAS_KEY_TEST_FORBID=0
  mkpair() { /usr/bin/ssh-keygen -t ed25519 -f "$1" -N '' -q -C fixture </dev/null; }
  identities() {
    find "$t/home" "$t/external" -printf '%p %y %m %i %s %l\n' | sort || return 99
    find "$t/home" "$t/external" -type f -exec sha256sum -- {} + | sort || return 99
    if [ -L "$t/alias" ]; then command stat -c '%d:%i:%a:%N' "$t/alias"; fi
    return 0
  }
  no_record() { ! grep -q '^key ' "$ATLAS_CONFIG_HOME/ssh/manifest" 2>/dev/null; }
  no_stage() {
    local remaining
    [ -d "$dir" ] && [ ! -L "$dir" ] || return 1
    remaining=$(find "$dir" -maxdepth 1 -name '.atlas-key.*' ! -name '.atlas-key.keep' -print) || return 1
    [ -z "$remaining" ]
  }
  same_private() { [ "$before" = "$(command stat -c '%d:%i:%a' "$key"; sha256sum "$key")" ]; }
  recovery_guidance() {
    grep -qi 'public' "$1" && grep -qi 'recover\|recreat\|restor\|missing' "$1" &&
      ! grep -q 'fix: import it with' "$1"
  }
  run_install() ( unset _SSH_TRAP_SET; if module::install; then exit 0; else exit 1; fi; )
  run_runner() ( unset _SSH_TRAP_SET; if _runner_run_module "$1" core/ssh; then exit 0; else exit 1; fi; )
  run_generate() ( unset _SSH_TRAP_SET; if _ssh_generate "$ATLAS_KEY_TEST_FINAL" empty; then exit 0; else exit 1; fi; )

  # A PATH shim is necessary: encrypted generation uses env, not a shell function.
  cat > "$t/bin/ssh-keygen" <<'SHIM' || exit 99
#!/usr/bin/env bash
set -uo pipefail
root=$ATLAS_KEY_TEST_ROOT
file=''; generating=0
args=("$@")
while [ "$#" -gt 0 ]; do
  case "$1" in -t) generating=1 ;; -f) shift; file=${1:-} ;; esac
  shift
done
[ "$generating" = 1 ] || exec /usr/bin/ssh-keygen "${args[@]}"
printf '%s\n' "$file" >> "$root/keygen.calls"
[ "$ATLAS_KEY_TEST_FORBID" = 0 ] || exit 97
parent=${file%/*}
printf '%s|%s|%s|%s\n' "$file" "$(stat -c %a "$parent")" \
  "$(stat -c %d "$parent")" "${SSH_ASKPASS:-}" >> "$root/generation.paths"
case "$ATLAS_KEY_TEST_KIND" in
  fail_empty|fail_pass|ignore_pass|missing_public|nonregular_public)
    /usr/bin/ssh-keygen -t ed25519 -f "$file" -N '' -q -C fixture </dev/null || exit 98
    case "$ATLAS_KEY_TEST_KIND" in
      fail_empty) rm -f -- "$file.pub"; exit 73 ;;
      fail_pass) exit 73 ;;
      missing_public) rm -f -- "$file.pub" || exit 98 ;;
      nonregular_public) rm -f -- "$file.pub" && mkdir -- "$file.pub" || exit 98 ;;
    esac ;;
  *) /usr/bin/ssh-keygen "${args[@]}" || exit $? ;;
esac
sha256sum -- "$file" > "$root/generated-private" || exit 98
if [ -f "$file.pub" ]; then sha256sum -- "$file.pub" > "$root/generated-public" || exit 98; fi
exit 0
SHIM
  chmod 700 "$t/bin/ssh-keygen" || exit 99
  export PATH="$t/bin:$PATH"
  mkdir "$t/external" || exit 99
  printf 'external sentinel\n' > "$t/external/sentinel"
  case "$kind" in
    public_only|guard_public) printf 'external public\n' > "$key.pub" ;;
    dangling_private) ln -s "$t/external/absent" "$key" || exit 99 ;;
    dangling_public) ln -s "$t/external/absent" "$key.pub" || exit 99 ;;
    linked_private) ln -s "$t/external/sentinel" "$key" || exit 99; expected_skip=1 ;;
    linked_public) ln -s "$t/external/sentinel" "$key.pub" || exit 99 ;;
    directory_private) mkdir "$key" || exit 99; expected_skip=1 ;;
    directory_public) mkdir "$key.pub" || exit 99 ;;
    complete|private_healthy|private_fresh|private_missing|private_drift|private_direct|private_verify|guard_private)
      mkpair "$key" || exit 99
      [ "$kind" = complete ] || command rm -- "$key.pub" || exit 99
      case "$kind" in
        private_fresh) command rm -- "$pin" || exit 99 ;;
        private_missing)
          command rm -- "$pin" || exit 99
          printf '# atlas-ssh-manifest v1\n' > "$ATLAS_CONFIG_HOME/ssh/manifest" ;;
        private_drift) printf 'drifted pin\n' > "$pin" ;;
        private_verify) unset ATLAS_SSH_ALLOW_EMPTY_PASSPHRASE ;;
      esac ;;
    linked_dir)
      rmdir "$dir" || exit 99
      mkdir "$t/external/ssh" || exit 99
      chmod 755 "$t/external/ssh" || exit 99
      ln -s "$t/external/ssh" "$dir" || exit 99 ;;
    linked_home)
      ln -s "$HOME" "$t/alias" || exit 99
      export HOME="$t/alias"; dir="$HOME/.ssh"; key="$dir/id_ed25519" ;;
    unsafe_dir) chmod 777 "$dir" || exit 99 ;;
    safe755) chmod 755 "$dir" || exit 99 ;;
    success_pass|fail_pass|ignore_pass)
      unset ATLAS_SSH_ALLOW_EMPTY_PASSPHRASE
      export ATLAS_SSH_KEY_PASSPHRASE=fixture-key-writer-canary ;;
  esac
  case "$kind" in
    public_only|dangling_private|dangling_public|linked_private|linked_public|directory_private|directory_public|complete|private_healthy|private_fresh|private_missing|private_drift|private_direct|private_verify|guard_*|linked_dir|linked_home|unsafe_dir)
      export ATLAS_KEY_TEST_FORBID=1 ;;
  esac
  export ATLAS_KEY_TEST_FINAL="$key" ATLAS_KEY_TEST_DIR="$dir"
  local sentinel_before=''
  sentinel_snapshot() {
    command stat -c '%d:%i:%a' "$dir/id_unrelated" "$dir/.atlas-key.keep" "$dir/.atlas-key.keep/payload" || return 99
    sha256sum -- "$dir/id_unrelated" "$dir/.atlas-key.keep/payload"
  }
  case "$kind" in
    fail_empty|fail_pass|ignore_pass|chmod_fail|missing_public|nonregular_public|private_link_fail|concurrent|public_link_fail|appear_public|appear_public_link|replace_private|replace_private_link|unsafe_after_private|cleanup_fail|manifest_fail|rollback_fail)
      mkdir -- "$dir/.atlas-key.keep" || exit 99
      printf 'other invocation stage\n' > "$dir/.atlas-key.keep/payload" || exit 99
      printf 'unrelated identity\n' > "$dir/id_unrelated" || exit 99
      sentinel_before=$(sentinel_snapshot) || exit 99 ;;
  esac
  # Synchronous publication interleavings; ordinary failures only, no signals/waits.
  # Exported fixture bindings avoid Bash dynamic-local shadowing by production.
  ln() {
    local dst="${!#}" link_rc
    case "$dst" in "$ATLAS_KEY_TEST_FINAL"|"$ATLAS_KEY_TEST_FINAL.pub") printf '%s\n' "$dst" >> "$ATLAS_KEY_TEST_ROOT/link.calls" ;; esac
    if [ "$dst" = "$ATLAS_KEY_TEST_FINAL" ]; then
      if [ "$ATLAS_KEY_TEST_KIND" = private_link_fail ]; then : > "$ATLAS_KEY_TEST_ROOT/injected"; return 73; fi
      if [ "$ATLAS_KEY_TEST_KIND" = concurrent ] && [ ! -e "$ATLAS_KEY_TEST_ROOT/winner_started" ]; then
        : > "$ATLAS_KEY_TEST_ROOT/winner_started"
        if run_runner install > "$ATLAS_KEY_TEST_ROOT/winner.out" 2> "$ATLAS_KEY_TEST_ROOT/winner.log"; then : > "$ATLAS_KEY_TEST_ROOT/winner_ok"; else return 98; fi
        { command stat -c '%d:%i:%a' "$ATLAS_KEY_TEST_FINAL" "$ATLAS_KEY_TEST_FINAL.pub"; sha256sum "$ATLAS_KEY_TEST_FINAL" "$ATLAS_KEY_TEST_FINAL.pub"; } > "$ATLAS_KEY_TEST_ROOT/winner.snapshot"
      fi
      command ln "$@"; link_rc=$?
      if [ "$link_rc" = 0 ]; then
        : > "$ATLAS_KEY_TEST_ROOT/private_published"
        if [ "$ATLAS_KEY_TEST_KIND" = unsafe_after_private ]; then command chmod 777 "$ATLAS_KEY_TEST_DIR" || return 98; fi
      fi
      return "$link_rc"
    fi
    if [ "$dst" = "$ATLAS_KEY_TEST_FINAL.pub" ]; then
      case "$ATLAS_KEY_TEST_KIND" in
        public_link_fail|rollback_fail) : > "$ATLAS_KEY_TEST_ROOT/injected"; return 73 ;;
        appear_public)
          printf 'appearing public\n' > "$ATLAS_KEY_TEST_FINAL.pub" || return 98
          { command stat -c '%d:%i:%a' "$ATLAS_KEY_TEST_FINAL.pub"; sha256sum "$ATLAS_KEY_TEST_FINAL.pub"; } > "$ATLAS_KEY_TEST_ROOT/appeared.snapshot"
          : > "$ATLAS_KEY_TEST_ROOT/injected" ;;
        appear_public_link)
          command ln -s "$ATLAS_KEY_TEST_ROOT/external/absent" "$ATLAS_KEY_TEST_FINAL.pub" || return 98
          : > "$ATLAS_KEY_TEST_ROOT/injected" ;;
        replace_private|replace_private_link)
          command rm -- "$ATLAS_KEY_TEST_FINAL" || return 98
          if [ "$ATLAS_KEY_TEST_KIND" = replace_private ]; then
            printf 'replacement private\n' > "$ATLAS_KEY_TEST_FINAL" || return 98
            { command stat -c '%d:%i:%a' "$ATLAS_KEY_TEST_FINAL"; sha256sum "$ATLAS_KEY_TEST_FINAL"; } > "$ATLAS_KEY_TEST_ROOT/replaced.snapshot"
          else command ln -s "$ATLAS_KEY_TEST_ROOT/external/absent" "$ATLAS_KEY_TEST_FINAL" || return 98; fi
          : > "$ATLAS_KEY_TEST_ROOT/injected"; return 73 ;;
      esac
    fi
    command ln "$@"
  }
  chmod() {
    if [ "$ATLAS_KEY_TEST_KIND" = chmod_fail ] && [ -f "$ATLAS_KEY_TEST_ROOT/generated-private" ] && [ -f "${!#}" ]; then
      case "${!#}" in "$ATLAS_KEY_TEST_DIR"/.atlas-key.*) : > "$ATLAS_KEY_TEST_ROOT/injected"; return 73 ;; esac
    fi
    command chmod "$@"
  }
  rm() {
    if [ "$ATLAS_KEY_TEST_KIND" = cleanup_fail ]; then
      case "${!#}" in "$ATLAS_KEY_TEST_DIR"/.atlas-key.*) : > "$ATLAS_KEY_TEST_ROOT/injected"; return 74 ;; esac
    fi
    if [ "$ATLAS_KEY_TEST_KIND" = rollback_fail ] && [ "${!#}" = "$ATLAS_KEY_TEST_FINAL" ] && [ -f "$ATLAS_KEY_TEST_ROOT/private_published" ]; then
      : > "$ATLAS_KEY_TEST_ROOT/rollback_refused"; return 74
    fi
    command rm "$@"
  }
  if [ "$kind" = manifest_fail ]; then
    _ssh_manifest_append() { : > "$ATLAS_KEY_TEST_ROOT/injected"; return 73; }
  fi

  case "$kind" in
    public_only|dangling_private|dangling_public|linked_private|linked_public|directory_private|directory_public)
      before=$(identities) || exit 99
      if run_runner install > "$t/out" 2> "$t/log"; then rc=0; else rc=$?; fi
      if [ "$expected_skip" = 1 ]; then
        [ "$rc" = 0 ] && grep -q '__SKIP__' "$t/out" || exit 1
      else [ "$rc" != 0 ] && grep -qi 'fix:\|recover\|inspect\|move' "$t/log" || exit 1; fi
      if run_install > "$t/out" 2> "$t/log"; then exit 1; fi
      [ "$before" = "$(identities)" ] && no_record && [ ! -e "$t/keygen.calls" ] &&
        grep -qi 'fix:\|recover\|inspect\|move' "$t/log" ;;
    guard_private|guard_public)
      before=$(identities) || exit 99
      if run_generate > "$t/out" 2> "$t/log"; then exit 1; fi
      [ "$before" = "$(identities)" ] && no_record && [ ! -e "$t/keygen.calls" ] ;;
    complete)
      before=$(identities) || exit 99
      if ! run_runner install > "$t/out" 2> "$t/log"; then exit 1; fi
      grep -q '__SKIP__' "$t/out" || exit 1
      if ! run_install >> "$t/out" 2>> "$t/log"; then exit 1; fi
      [ "$before" = "$(identities)" ] && no_record && [ ! -e "$t/keygen.calls" ] ;;
    private_healthy|private_fresh|private_missing|private_drift|private_direct|private_verify)
      before=$(command stat -c '%d:%i:%a' "$key"; sha256sum "$key") || exit 99
      case "$kind" in
        private_direct) if ! run_install > "$t/out" 2> "$t/log"; then exit 1; fi ;;
        private_verify)
          if ! run_runner doctor > "$t/out" 2> "$t/log"; then exit 1; fi
          if ! module::verify >> "$t/out" 2>> "$t/log"; then exit 1; fi ;;
        *) if ! run_runner install > "$t/out" 2> "$t/log"; then exit 1; fi ;;
      esac
      same_private && no_record && [ ! -e "$key.pub" ] && [ ! -e "$t/keygen.calls" ] || exit 1
      case "$kind" in
        private_healthy|private_fresh) grep -q '__SKIP__' "$t/out" ;;
        private_missing|private_drift)
          ! grep -q '__SKIP__' "$t/out" && cmp -s "$pin" "$_SSH_MODULE_DIR/config/known_hosts" && recovery_guidance "$t/log" ;;
        *) recovery_guidance "$t/log" ;;
      esac ;;
    linked_dir|linked_home|unsafe_dir)
      before=$(identities) || exit 99
      if run_install > "$t/out" 2> "$t/log"; then exit 1; fi
      [ "$before" = "$(identities)" ] && no_record && [ ! -e "$t/keygen.calls" ] ;;
    *)
      if run_install > "$t/out" 2> "$t/log"; then rc=0; else rc=$?; fi
      [ ! -e "$t/forbidden" ] || exit 1
      case "$kind" in
        safe755)
          [ "$rc" = 0 ] && [ "$(command stat -c %a "$dir")" = 755 ] && [ -f "$key" ] && [ -f "$key.pub" ] ;;
        success_empty|success_pass)
          [ "$rc" = 0 ] && [ "$(command stat -c %a "$key")" = 600 ] &&
            [ "$(command stat -c %a "$key.pub")" = 644 ] && no_stage || exit 1
          local generated parent_mode device helper
          IFS='|' read -r generated parent_mode device helper < "$t/generation.paths" || exit 1
          case "$generated" in "$dir"/.atlas-key.*/*) ;; *) exit 1 ;; esac
          [ "$parent_mode" = 700 ] && [ "$device" = "$(command stat -c %d "$dir")" ] || exit 1
          [ "$(cut -d' ' -f1 "$t/generated-private")" = "$(_ssh_hash_of "$key")" ] &&
            [ "$(cut -d' ' -f1 "$t/generated-public")" = "$(_ssh_hash_of "$key.pub")" ] || exit 1
          [ "$(grep -c '^key generated ' "$ATLAS_CONFIG_HOME/ssh/manifest")" = 1 ] || exit 1
          if [ "$kind" = success_pass ]; then
            case "$helper" in "${generated%/*}"/*) ;; *) exit 1 ;; esac
            ! ssh-keygen -y -f "$key" -P '' >/dev/null 2>&1
          else ssh-keygen -y -f "$key" -P '' >/dev/null 2>&1; fi ;;
        fail_empty|fail_pass|ignore_pass|missing_public|nonregular_public)
          [ "$rc" != 0 ] && [ ! -e "$key" ] && [ ! -L "$key" ] && [ ! -e "$key.pub" ] &&
            no_record && no_stage && [ ! -e "$t/link.calls" ] || exit 1
          case "$(head -n1 "$t/keygen.calls")" in "$dir"/.atlas-key.*/*) ;; *) exit 1 ;; esac
          [ "$(cat "$t/external/sentinel")" = 'external sentinel' ] ;;
        chmod_fail)
          [ "$rc" != 0 ] && [ -f "$t/injected" ] && [ -f "$t/generated-private" ] &&
            [ ! -e "$key" ] && [ ! -e "$key.pub" ] && no_record && no_stage ;;
        private_link_fail)
          [ "$rc" != 0 ] && [ -f "$t/injected" ] && [ ! -e "$key" ] &&
            [ ! -e "$key.pub" ] && no_record && no_stage ;;
        concurrent)
          [ "$rc" != 0 ] && [ -f "$t/winner_ok" ] && no_stage || exit 1
          [ "$(cat "$t/winner.snapshot")" = "$(command stat -c '%d:%i:%a' "$key" "$key.pub"; sha256sum "$key" "$key.pub")" ] || exit 1
          [ "$(grep -c '^key generated ' "$ATLAS_CONFIG_HOME/ssh/manifest")" = 1 ] &&
            [ "$(sort -u "$t/keygen.calls" | wc -l)" = 2 ] && _ssh_manifest_load && ! _ssh_any_divergent ;;
        public_link_fail|appear_public|appear_public_link)
          [ "$rc" != 0 ] && [ -f "$t/private_published" ] && [ -f "$t/injected" ] &&
            [ ! -e "$key" ] && [ ! -L "$key" ] && no_record && no_stage || exit 1
          case "$kind" in
            public_link_fail) [ ! -e "$key.pub" ] && [ ! -L "$key.pub" ] ;;
            appear_public) [ "$(cat "$t/appeared.snapshot")" = "$(command stat -c '%d:%i:%a' "$key.pub"; sha256sum "$key.pub")" ] ;;
            appear_public_link) [ -L "$key.pub" ] && [ "$(readlink "$key.pub")" = "$t/external/absent" ] && [ ! -e "$t/external/absent" ] ;;
          esac ;;
        replace_private|replace_private_link)
          [ "$rc" != 0 ] && [ -f "$t/private_published" ] && [ -f "$t/injected" ] &&
            [ ! -e "$key.pub" ] && no_record && no_stage || exit 1
          if [ "$kind" = replace_private ]; then
            [ "$(cat "$t/replaced.snapshot")" = "$(command stat -c '%d:%i:%a' "$key"; sha256sum "$key")" ]
          else [ -L "$key" ] && [ "$(readlink "$key")" = "$t/external/absent" ] && [ ! -e "$t/external/absent" ]; fi ;;
        unsafe_after_private)
          [ "$rc" != 0 ] && [ -f "$t/private_published" ] &&
            [ "$(command stat -c %a "$dir")" = 777 ] && [ ! -e "$key" ] &&
            [ ! -e "$key.pub" ] && no_record && no_stage &&
            ! grep -qxF "$key.pub" "$t/link.calls" ;;
        cleanup_fail|manifest_fail)
          [ "$rc" != 0 ] && [ -f "$t/injected" ] && [ -f "$key" ] && [ -f "$key.pub" ] && no_record || exit 1
          [ "$(cut -d' ' -f1 "$t/generated-private")" = "$(_ssh_hash_of "$key")" ] &&
            [ "$(cut -d' ' -f1 "$t/generated-public")" = "$(_ssh_hash_of "$key.pub")" ] || exit 1
          grep -qi 'unclaimed\|not recorded\|not own' "$t/log" || exit 1
          if [ "$kind" = cleanup_fail ]; then
            ! no_stage && grep -qi 'cleanup\|cannot remove' "$t/log"
          else
            no_stage && grep -q 'ATLAS_SSH_IMPORT_KEY' "$t/log" || exit 1
            before=$(identities) || exit 99
            if ! run_runner install > "$t/retry.out" 2> "$t/retry.log"; then exit 1; fi
            grep -q '__SKIP__' "$t/retry.out" && [ "$before" = "$(identities)" ] && no_record
          fi ;;
        rollback_fail)
          [ "$rc" != 0 ] && [ -f "$t/rollback_refused" ] && [ -f "$key" ] &&
            [ ! -e "$key.pub" ] && no_record && no_stage &&
            grep -qi 'rollback\|incomplete' "$t/log" ;;
        *) exit 99 ;;
      esac ;;
  esac
  local case_rc=$?
  if [ -n "$sentinel_before" ]; then
    [ "$sentinel_before" = "$(sentinel_snapshot)" ] || exit 1
  fi
  [ "$case_rc" = 0 ] && [ ! -e "$t/forbidden" ]
)

for kind in public_only dangling_private dangling_public linked_private linked_public directory_private directory_public; do
  assert_status "SSH key $kind preserves external objects through runner and direct install" 0 _ssh_key_case "$kind"
done
for kind in guard_private guard_public; do
  assert_status "SSH generation $kind refuses occupied half before keygen" 0 _ssh_key_case "$kind"
done
assert_status "SSH complete external pair converges without generation or adoption" 0 _ssh_key_case complete
for kind in private_healthy private_fresh private_missing private_drift private_direct private_verify; do
  assert_status "SSH external identity $kind stays valid and unclaimed" 0 _ssh_key_case "$kind"
done
for kind in linked_dir linked_home unsafe_dir safe755; do
  assert_status "SSH key parent $kind preserves preexisting directory state" 0 _ssh_key_case "$kind"
done
for kind in success_empty success_pass fail_empty fail_pass ignore_pass chmod_fail missing_public nonregular_public; do
  assert_status "SSH staged generation $kind has safe publication and cleanup" 0 _ssh_key_case "$kind"
done
for kind in private_link_fail concurrent public_link_fail appear_public appear_public_link replace_private replace_private_link unsafe_after_private cleanup_fail manifest_fail rollback_fail; do
  assert_status "SSH key publication $kind preserves ownership boundaries" 0 _ssh_key_case "$kind"
done
