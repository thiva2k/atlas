#!/usr/bin/env bash
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/os.sh"
export ATLAS_MODULES_DIR="$ATLAS_ROOT/tests/fixtures/modules"
source "$ATLAS_ROOT/internal/module.sh"
source "$ATLAS_ROOT/internal/runner.sh"

# Fixture qualification is synthetic and never depends on the test host.
_runner_fixture_run() (
  os::platform_detect() { printf 'fedora\t44\tx86_64\tmutable\n'; }
  runner::run "$@"
)

# install across the two happy fixtures runs end-to-end (exit 0)
assert_status "runner install succeeds on fixtures" 0 \
  _runner_fixture_run install core/alpha apps/beta

# unknown verb is a usage error (run in a subshell so die's exit doesn't kill the suite)
assert_status "runner rejects unknown verb" 2 \
  bash -c 'source "$ATLAS_ROOT/internal/log.sh"; source "$ATLAS_ROOT/internal/error.sh"; source "$ATLAS_ROOT/internal/runner.sh"; runner::run frobnicate'

# placeholder install path emits the not-implemented notice
out="$(_runner_fixture_run install core/alpha 2>&1 || true)"
assert_contains "install reaches placeholder hook" "$out" "not yet implemented"

# RFC-0029: activate/deactivate over hookless modules are SKIPPED, not counted ok
assert_status "runner activate exits 0 on hookless modules" 0 \
  _runner_fixture_run activate core/alpha apps/beta
out="$(_runner_fixture_run activate core/alpha apps/beta 2>&1 || true)"
assert_contains "activate skips hookless modules, does not count them ok" "$out" "0 ok, 2 skipped"
out="$(_runner_fixture_run deactivate core/alpha 2>&1 || true)"
assert_contains "deactivate skips hookless modules" "$out" "0 ok, 1 skipped"

# a module whose check passes is skipped
out="$(ATLAS_MODULES_DIR="$ATLAS_ROOT/tests/fixtures/modules_satisfied" \
       bash -c 'source "$ATLAS_ROOT/internal/log.sh"; source "$ATLAS_ROOT/internal/error.sh"; source "$ATLAS_ROOT/internal/os.sh"; source "$ATLAS_ROOT/internal/module.sh"; source "$ATLAS_ROOT/internal/runner.sh"; os::platform_detect() { printf "fedora\t44\tx86_64\tmutable\n"; }; runner::run install core/sat' 2>&1 || true)"
assert_contains "satisfied module is skipped" "$out" "already satisfied"

# a module whose install hook fails makes runner::run return ATLAS_EXIT_MODULE (4)
assert_status "failing module install returns exit 4" 4 \
  bash -c 'source "$ATLAS_ROOT/internal/log.sh"; source "$ATLAS_ROOT/internal/error.sh"; source "$ATLAS_ROOT/internal/os.sh"; export ATLAS_MODULES_DIR="$ATLAS_ROOT/tests/fixtures/modules_failing"; source "$ATLAS_ROOT/internal/module.sh"; source "$ATLAS_ROOT/internal/runner.sh"; os::platform_detect() { printf "fedora\t44\tx86_64\tmutable\n"; }; runner::run install core/fail'

# status reports installed/not-installed and NEVER fails on a not-installed module
assert_status "status exits 0 on not-installed modules" 0 \
  _runner_fixture_run status core/alpha apps/beta
out="$(_runner_fixture_run status core/alpha apps/beta 2>&1 || true)"
assert_contains "status reports 'not installed'" "$out" "not installed"

# Real implemented modules: fresh pre-install state is valid, so verify should
# not fail just because install has not created Atlas-managed state yet.
assert_status "runner verify succeeds on real modules before install" 0 \
  bash -c '
    set -uo pipefail
    HOME="$(mktemp -d)"; export HOME
    ATLAS_CONFIG_HOME="$HOME/.config/atlas"; export ATLAS_CONFIG_HOME
    ATLAS_STATE_DIR="$HOME/.local/state/atlas"; export ATLAS_STATE_DIR
    GH_CONFIG_DIR="$HOME/.config/gh"; export GH_CONFIG_DIR
    GIT_CONFIG_GLOBAL="$HOME/.gitconfig"; export GIT_CONFIG_GLOBAL
    GIT_CONFIG_SYSTEM=/dev/null; export GIT_CONFIG_SYSTEM
    ATLAS_MODULES_DIR="$ATLAS_ROOT/modules"; export ATLAS_MODULES_DIR
    source "$ATLAS_ROOT/internal/log.sh"
    source "$ATLAS_ROOT/internal/error.sh"
    source "$ATLAS_ROOT/internal/env.sh"
    source "$ATLAS_ROOT/internal/os.sh"
    source "$ATLAS_ROOT/internal/module.sh"
    source "$ATLAS_ROOT/internal/runner.sh"
    os::has_cmd() {
      case "$1" in
        gh) return 1 ;;
        *) command -v "$1" >/dev/null 2>&1 ;;
      esac
    }
    runner::run verify core/git development/github-cli
  '

# RFC-0038: absent backup verification hooks are skipped.
out="$(_runner_fixture_run backup-verify core/alpha apps/beta 2>&1 || true)"
assert_contains "backup-verify skips missing hooks" "$out" "0 ok, 2 skipped"

# Mixed optional-hook results, including a failing hook that emits a skip token.
_RUNNER_VERIFY_PRE='
set -uo pipefail
t=$(mktemp -d) || exit 99
trap '\''rm -rf -- "$t"'\'' EXIT
export ATLAS_MODULES_DIR="$t/modules"
for name in good empty absent fail; do
  mkdir -p "$t/modules/core/$name" || exit 99
  printf "MODULE_NAME=%s\nMODULE_DESCRIPTION=fixture\nMODULE_DEPENDS=()\nmodule::check() { return 0; }\nmodule::install() { return 0; }\nmodule::verify() { return 0; }\n" "$name" > "$t/modules/core/$name/module.sh"
done
printf "module::backup_verify() { return 0; }\n" >> "$t/modules/core/good/module.sh"
printf "module::backup_verify() { printf __SKIP__; return 0; }\n" >> "$t/modules/core/empty/module.sh"
printf "module::backup_verify() { printf __SKIP__; return 1; }\n" >> "$t/modules/core/fail/module.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/internal/module.sh"
source "$ATLAS_ROOT/internal/runner.sh"'
out=$(bash -c "$_RUNNER_VERIFY_PRE"$'\n''runner::run backup-verify core/good core/empty core/absent core/fail; rc=$?; printf "STATUS=%s\n" "$rc"' 2>&1)
assert_contains 'backup-verify mixed summary distinguishes verified skipped and failed' "$out" '1 ok, 2 skipped, 1 failed'
assert_contains 'backup-verify failed skip token still gives module failure exit 4' "$out" 'STATUS=4'
out=$(bash -c "$_RUNNER_VERIFY_PRE"$'\n''runner::run backup-verify core/good' 2>&1)
assert_contains 'backup-verify selected hook excludes unrelated failures' "$out" '1 ok, 0 skipped, 0 failed'
out=$(bash -c "$_RUNNER_VERIFY_PRE"$'\n''runner::run backup-verify core/empty core/absent' 2>&1)
assert_contains 'backup-verify all skipped reports zero verified' "$out" '0 ok, 2 skipped, 0 failed'
