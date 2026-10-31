#!/usr/bin/env bash
# Standalone detection must remain identical to the reviewed canonical block.
_bootstrap_detector_dir=$(mktemp -d /tmp/atlas-bootstrap-detector.XXXXXX)
sed -n '/^# BEGIN ATLAS PLATFORM DETECTOR COPY$/,/^# END ATLAS PLATFORM DETECTOR COPY$/p' "$ATLAS_ROOT/internal/os.sh" > "$_bootstrap_detector_dir/canonical"
sed -n '/^# BEGIN ATLAS PLATFORM DETECTOR COPY$/,/^# END ATLAS PLATFORM DETECTOR COPY$/p' "$ATLAS_ROOT/bootstrap.sh" > "$_bootstrap_detector_dir/embedded"
assert_status "bootstrap detector canonical block exists" 0 test -s "$_bootstrap_detector_dir/canonical"
assert_status "bootstrap detector copy has byte parity" 0 cmp -s "$_bootstrap_detector_dir/canonical" "$_bootstrap_detector_dir/embedded"
# Run the complete canonical behavior fixtures against the standalone copy too.
# The test functions source inside subshells; no bootstrap functions leak here.
sed 's@source "$ATLAS_ROOT/internal/os.sh"@source "$ATLAS_ROOT/bootstrap.sh" --help >/dev/null@' "$ATLAS_ROOT/tests/test_os_platform.sh" > "$_bootstrap_detector_dir/cases.sh"
source "$_bootstrap_detector_dir/cases.sh"
rm -rf -- "$_bootstrap_detector_dir"
unset _bootstrap_detector_dir

_bootstrap_sourced_no_run() (
  local d
  d=$(mktemp -d /tmp/atlas-bootstrap-source.XXXXXX) || exit 1
  trap 'rm -rf -- "$d"' EXIT
  env HOME="$d" bash -c 'source "$1"; declare -F main >/dev/null' _ "$ATLAS_ROOT/bootstrap.sh" > "$d/output" 2>&1 || exit 1
  [ ! -s "$d/output" ] && [ "$(find "$d" -mindepth 1 | wc -l)" = 1 ]
)
assert_status "bootstrap sourcing only defines functions" 0 _bootstrap_sourced_no_run
assert_status "bootstrap file invalid argument before gate" 2 bash "$ATLAS_ROOT/bootstrap.sh" --bad
assert_status "bootstrap stdin extra arguments before gate" 2 bash -c 'bash -s -- --help extra < "$1"' _ "$ATLAS_ROOT/bootstrap.sh"
_bootstrap_credentials_no_trace() (
  local d
  d=$(mktemp -d /tmp/atlas-bootstrap-trace.XXXXXX) || exit 1
  trap 'rm -rf -- "$d"' EXIT
  env HOME="$d" ATLAS_REPO=https://user:synthetic-token@example.invalid/atlas.git bash -x "$ATLAS_ROOT/bootstrap.sh" --help > "$d/output" 2>&1 || exit 1
  ! grep -q synthetic-token "$d/output"
)
assert_status "bootstrap inherited xtrace does not expose repository credentials" 0 _bootstrap_credentials_no_trace

_bootstrap_documented_path() (
  local d snippet output
  d=$(mktemp -d /tmp/atlas-bootstrap-doc.XXXXXX) || exit 1
  trap 'rm -rf -- "$d"' EXIT
  case "$1" in
    export) snippet=$(sed -n '/^export ATLAS_HOME="\$HOME\/src\/atlas"$/{p;n;p;}' "$ATLAS_ROOT/docs/installation.md") ;;
    inline) snippet=$(sed -n '/^curl .*| ATLAS_HOME="\$HOME\/src\/atlas" bash$/p' "$ATLAS_ROOT/docs/installation.md") ;;
  esac
  [ -n "$snippet" ] || exit 1
  cat > "$d/run" <<'SCRIPT'
#!/usr/bin/env bash
curl() { printf '%s\n' 'printf "%s\n" "$ATLAS_HOME"'; }
SCRIPT
  printf '%s\n' "$snippet" >> "$d/run"
  output=$(env HOME="$d" bash "$d/run") || exit 1
  [ "$output" = "$d/src/atlas" ]
)
assert_status "documented exported checkout path reaches Bash" 0 _bootstrap_documented_path export
assert_status "documented pipeline checkout path reaches Bash" 0 _bootstrap_documented_path inline

# Test the production declaration directly, without the dispatch fixture override.
_bootstrap_declared_platform() (
  source "$ATLAS_ROOT/bootstrap.sh"
  bootstrap_platform_qualified "$1"
)
assert_status "bootstrap declares Fedora 44 x86_64 mutable" 0 _bootstrap_declared_platform fedora:44:x86_64:mutable
assert_status "bootstrap declares Debian 13 x86_64 mutable" 0 _bootstrap_declared_platform debian:13:x86_64:mutable
assert_status "bootstrap declares Ubuntu 24.04 x86_64 mutable" 0 _bootstrap_declared_platform ubuntu:24.04:x86_64:mutable
assert_status "bootstrap declares Ubuntu 26.04 x86_64 mutable" 0 _bootstrap_declared_platform ubuntu:26.04:x86_64:mutable
assert_status "bootstrap rejects unqualified Fedora release" 1 _bootstrap_declared_platform fedora:45:x86_64:mutable
assert_status "bootstrap rejects unqualified Debian architecture" 1 _bootstrap_declared_platform debian:13:aarch64:mutable
assert_status "bootstrap rejects immutable Ubuntu" 1 _bootstrap_declared_platform ubuntu:24.04:x86_64:immutable
