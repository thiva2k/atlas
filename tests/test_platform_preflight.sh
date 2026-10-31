#!/usr/bin/env bash
# Synthetic identities exercise dispatch policy without touching the host.
_platform_preflight_fixture() (
  set -uo pipefail
  source "$ATLAS_ROOT/internal/log.sh"
  source "$ATLAS_ROOT/internal/error.sh"
  source "$ATLAS_ROOT/internal/os.sh"
  source "$ATLAS_ROOT/internal/module.sh"
  source "$ATLAS_ROOT/internal/runner.sh"
  local t scenario="$1" verb="${2:-install}" expected=5 fixture_identity=$'debian\t13\tx86_64\tmutable' detect_rc=0
  local output rc=0 detection=1 selected=core/a
  t=$(mktemp -d /tmp/atlas-preflight.XXXXXX) || exit 99
  trap 'rm -rf -- "$t"' EXIT
  export ATLAS_MODULES_DIR="$t/modules"
  mkdir -p "$ATLAS_MODULES_DIR/core/a" "$ATLAS_MODULES_DIR/core/b" || exit 99
  : > "$t/hooks"; : > "$t/detect"
  local name
  for name in a b; do
    cat > "$ATLAS_MODULES_DIR/core/$name/module.sh" <<'MODULE'
MODULE_NAME=fixture
MODULE_DESCRIPTION=fixture
MODULE_DEPENDS=()
module::check() { printf 'check\n' >> "$t/hooks"; return 1; }
module::install() { printf 'install\n' >> "$t/hooks"; }
module::verify() { printf 'verify\n' >> "$t/hooks"; }
module::update() { printf 'update\n' >> "$t/hooks"; }
module::activate() { printf 'activate\n' >> "$t/hooks"; }
module::deactivate() { printf 'deactivate\n' >> "$t/hooks"; }
module::backup() { printf 'backup\n' >> "$t/hooks"; }
module::restore() { printf 'restore\n' >> "$t/hooks"; }
module::backup_verify() { printf 'backup_verify\n' >> "$t/hooks"; }
MODULE
  done
  os::platform_detect() { printf 'detect\n' >> "$t/detect"; printf '%s\n' "$fixture_identity"; return "$detect_rc"; }
  os::is_fedora() { return 0; } # A stale weaker predicate must never authorize.
  case "$scenario" in
    exact) printf "MODULE_PLATFORMS=('debian:13:x86_64:mutable')\n" >> "$ATLAS_MODULES_DIR/core/a/module.sh"; expected=0 ;;
    exported) printf "declare -ax MODULE_PLATFORMS=([7]='debian:13:x86_64:mutable')\n" >> "$ATLAS_MODULES_DIR/core/a/module.sh"; expected=0 ;;
    wrong_id) printf "MODULE_PLATFORMS=('ubuntu:13:x86_64:mutable')\n" >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    wrong_release) printf "MODULE_PLATFORMS=('debian:12:x86_64:mutable')\n" >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    wrong_arch) printf "MODULE_PLATFORMS=('debian:13:aarch64:mutable')\n" >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    wrong_flavor) printf "MODULE_PLATFORMS=('debian:13:x86_64:immutable')\n" >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    legacy_fedora) fixture_identity=$'fedora\t44\tx86_64\tmutable'; expected=0 ;;
    legacy_immutable) fixture_identity=$'fedora\t44\tx86_64\timmutable' ;;
    legacy_debian) ;;
    empty) fixture_identity=$'fedora\t44\tx86_64\tmutable'; printf 'MODULE_PLATFORMS=()\n' >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    scalar) printf 'MODULE_PLATFORMS=debian:13:x86_64:mutable\n' >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    associative) printf "declare -A MODULE_PLATFORMS=([x]='debian:13:x86_64:mutable')\n" >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    malformed) printf "MODULE_PLATFORMS=('debian:13:x86_64:mutable' 'debian:*:x86_64:mutable')\n" >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    failure) fixture_identity=''; detect_rc=1 ;;
    failure_output) detect_rc=1 ;;
    invalid_output) fixture_identity=$'fedora\t44\tx86_64\tmutable\nextra' ;;
    inherited) fixture_identity=$'fedora\t44\tx86_64\tmutable'; MODULE_PLATFORMS=(); MODULE_DEPENDS=(core/missing); expected=0 ;;
    sibling) printf "MODULE_PLATFORMS=('debian:13:x86_64:mutable')\nMODULE_DEPENDS=(core/b)\n" >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    mixed) printf 'MODULE_DEPENDS=(core/b)\nMODULE_PLATFORMS=()\n' >> "$ATLAS_MODULES_DIR/core/a/module.sh" ;;
    default) selected='' ;;
    independent) printf 'MODULE_PLATFORMS=wrong\n' >> "$ATLAS_MODULES_DIR/core/a/module.sh"; expected=0; detection=0 ;;
    source_stdout) fixture_identity=$'fedora\t44\tx86_64\tmutable'; printf 'printf "unrelated stdout\\n"\n' >> "$ATLAS_MODULES_DIR/core/a/module.sh"; expected=0 ;;
    source_failure) printf 'return 1\n' >> "$ATLAS_MODULES_DIR/core/b/module.sh"; printf 'MODULE_DEPENDS=(core/b)\n' >> "$ATLAS_MODULES_DIR/core/a/module.sh"; expected=3; detection=0 ;;
    dependency_failure) module::deps_of() { printf 'core/b\n'; return 1; }; expected=3; detection=0 ;;
    traversal)
      mkdir -p "$t/outside" || exit 99
      printf 'printf sourced >> "$t/hooks"\n' > "$t/outside/module.sh"
      selected=../outside; expected=3; detection=0 ;;
    invalid_id) selected=core/a/../b; expected=3; detection=0 ;;
    cache)
      fixture_identity=$'fedora\t44\tx86_64\tmutable'; selected=''; expected=0
      for name in a b; do
        cat >> "$ATLAS_MODULES_DIR/core/$name/module.sh" <<'MODULE'
module::check() {
  [ "${#_OS_PKG_INSTALLED[@]}" -eq 0 ] || return 0
  printf 'clean\n' >> "$t/hooks"
  _OS_PKG_INSTALLED[fixture]=0
  return 1
}
MODULE
      done ;;
    *) exit 99 ;;
  esac
  # Conditional context reproduces Bash's suspended errexit behavior.
  if runner::run "$verb" ${selected:+"$selected"} > "$t/out" 2>&1; then rc=0; else rc=$?; fi
  output=$(cat "$t/out")
  [ "$rc" -eq "$expected" ] || { printf '%s: rc %s != %s\n%s\n' "$scenario" "$rc" "$expected" "$output"; exit 1; }
  [ "$(wc -l < "$t/detect")" -eq "$detection" ] || exit 1
  if [ "$expected" -ne 0 ]; then [ ! -s "$t/hooks" ] || exit 1; else [ -s "$t/hooks" ] || exit 1; fi
  case "$scenario" in
    mixed|default) [[ $output = *core/a* && $output = *core/b* ]] || exit 1 ;;
    sibling) [[ $output = *core/b* ]] || exit 1 ;;
    cache) [ "${#_OS_PKG_INSTALLED[@]}" -eq 0 ] && [ "$(grep -c '^clean$' "$t/hooks")" -eq 2 ] || exit 1 ;;
  esac
)
for preflight_case in exact exported wrong_id wrong_release wrong_arch wrong_flavor legacy_fedora legacy_immutable legacy_debian empty scalar associative malformed failure failure_output invalid_output inherited sibling mixed default source_stdout source_failure dependency_failure traversal invalid_id cache; do
  assert_status "platform preflight $preflight_case" 0 _platform_preflight_fixture "$preflight_case"
done
for preflight_verb in install update activate deactivate; do
  assert_status "platform preflight blocks $preflight_verb before hooks" 0 _platform_preflight_fixture mixed "$preflight_verb"
done
for preflight_verb in verify doctor status backup restore backup-verify; do
  assert_status "platform preflight leaves $preflight_verb independent" 0 _platform_preflight_fixture independent "$preflight_verb"
done
