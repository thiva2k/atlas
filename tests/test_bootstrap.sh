#!/usr/bin/env bash
BOOT="$ATLAS_ROOT/bootstrap.sh"
assert_status "bootstrap parses" 0 bash -n "$BOOT"
assert_status "bootstrap file help" 0 bash "$BOOT" --help
assert_status "bootstrap stdin help" 0 bash -c 'bash -s -- --help < "$1"' _ "$BOOT"
out=$(bash "$BOOT" --help 2>&1)
assert_contains "bootstrap help names atlasctl" "$out" './atlasctl --help'
assert_status "bootstrap help has no stale atlas instruction" 1 grep -q './atlas install' <<< "$out"

_bootstrap_test_case() {
  local scenario="$1" expected="$2" dir rc=0 events out marker
  dir=$(mktemp -d /tmp/atlas-bootstrap-test.XXXXXX) || return 1
  env HOME="$dir" ATLAS_ROOT="$ATLAS_ROOT" bash "$ATLAS_ROOT/tests/lib/bootstrap_fixture.sh" "$scenario" > "$dir/output" 2>&1 || rc=$?
  events=$(cat "$dir/events"); out=$(cat "$dir/output"); marker="$dir/state/atlas/installed/atlas-self"
  assert_eq "bootstrap $scenario exit" "$rc" "$expected"
  case "$scenario" in
    unknown|unknown_missing|release|arch|immutable|malformed|detector_fail|help|invalid|extra)
      assert_eq "bootstrap $scenario has no mutation events" "$events" ''
      assert_eq "bootstrap $scenario writes no checkout/launcher/state" "$(find "$dir" -mindepth 1 -maxdepth 1 -type d | wc -l)" 0 ;;
    update_fail|update_partial|update_partial_user|ssh_password|upper_http_credentials|url_control|no_sudo|denied_sudo|no_backend|backend_fail|backend_partial|backend_success_missing|backend_broken|broken_git|clone_fail|token_url)
      assert_eq "bootstrap $scenario has no marker" "$([ -e "$marker" ] && printf yes || printf no)" no
      assert_eq "bootstrap $scenario has no launcher" "$([ -e "$dir/.local/bin/atlasctl" ] && printf yes || printf no)" no
      case "$scenario" in clone_fail|token_url) ;; *) assert_status "bootstrap $scenario never clones" 1 grep -qx clone "$dir/events" ;; esac ;;
  esac
  case "$scenario" in
    present|debian|ubuntu24|ubuntu26|safe_parent|root_install|user_install|apt_install|apt_user|partial_retry|repeat)
      assert_eq "bootstrap $scenario marker 600" "$(stat -c %a "$marker" 2>/dev/null)" 600
      assert_eq "bootstrap $scenario parent 700" "$(stat -c %a "${marker%/*}" 2>/dev/null)" 700
      assert_eq "bootstrap $scenario launcher target" "$(readlink "$dir/.local/bin/atlasctl" 2>/dev/null)" "$dir/checkout with spaces/atlasctl"
      assert_contains "bootstrap $scenario honest success" "$out" 'no workstation modules have been installed'
      assert_status "bootstrap $scenario no automatic all install" 1 grep -q 'atlasctl install' "$dir/output" ;;
    existing) assert_eq "bootstrap existing checkout preserved" "$(cat "$dir/checkout with spaces/user-file")" keep ;;
    existing_file) assert_eq "bootstrap existing destination file preserved" "$(cat "$dir/checkout with spaces")" keep ;;
    marker) assert_eq "bootstrap prior marker preserved" "$(cat "$marker")" keep ;;
    dangling_marker) assert_eq "bootstrap dangling marker preserved" "$(readlink "$marker")" nowhere ;;
    parent_mode) assert_eq "bootstrap existing parent mode preserved" "$(stat -c %a "${marker%/*}")" 755 ;;
    launcher_race) assert_eq "bootstrap racing directory gets no nested link" "$(find "$dir/.local/bin/atlasctl" -mindepth 1 | wc -l)" 0 ;;
    marker_race) assert_eq "bootstrap racing marker preserved" "$(cat "$marker")" concurrent ;;
    ssh_password|upper_http_credentials|url_control)
      assert_eq "bootstrap $scenario has no package or clone events" "$events" ''
      assert_status "bootstrap $scenario logs no URL credential" 1 grep -q synthetic-token "$dir/output" ;;
    token_url) assert_status "bootstrap URL credentials not logged" 1 grep -q synthetic-token "$dir/output" ;;
  esac
  case "$scenario" in
    existing|custom|ssh_user|ssh_port|ssh_ipv6|scp_user|http_path_at|branch|launcher|dangling_launcher|parent_mode|launcher_race)
      assert_eq "bootstrap $scenario unmanaged" "$([ -e "$marker" ] && printf yes || printf no)" no ;;
  esac
  case "$scenario" in marker|dangling_marker|parent_mode)
    assert_eq "bootstrap $scenario no new launcher" "$([ -L "$dir/.local/bin/atlasctl" ] && printf yes || printf no)" no ;;
  esac
  case "$scenario" in
    present|debian|ubuntu24|ubuntu26) assert_eq "bootstrap $scenario skips packages" "$events" clone ;;
    update_fail|update_partial) assert_eq "bootstrap failed refresh stops before install" "$events" 'apt-get --error-on=any update' ;;
    update_partial_user) assert_eq "bootstrap sudo partial refresh stops before install" "$events" $'sudo apt-get --error-on=any update\napt-get --error-on=any update' ;;
    apt_install) assert_eq "bootstrap APT root exact argv" "$events" $'apt-get --error-on=any update\napt-get install -y git\nclone' ;;
    apt_user) assert_eq "bootstrap APT user exact argv" "$events" $'sudo apt-get --error-on=any update\napt-get --error-on=any update\nsudo apt-get install -y git\napt-get install -y git\nclone' ;;
    partial_retry) assert_eq "bootstrap partial failure retry uses now-present Git" "$events" $'dnf install -y git\nclone' ;;
    repeat) assert_eq "bootstrap repeat does not clone again" "$events" clone ;;
    root_install) assert_eq "bootstrap root exact argv" "$events" $'dnf install -y git\nclone' ;;
    user_install) assert_eq "bootstrap user exact argv" "$events" $'sudo dnf install -y git\ndnf install -y git\nclone' ;;
  esac
  assert_eq "bootstrap $scenario never executes checkout" "$([ -e "$dir/executed" ] && printf yes || printf no)" no
  rm -rf -- "$dir"
}
for bootstrap_case in unknown unknown_missing release arch immutable malformed detector_fail; do _bootstrap_test_case "$bootstrap_case" 5; done
for bootstrap_case in invalid extra; do _bootstrap_test_case "$bootstrap_case" 2; done
for bootstrap_case in update_fail update_partial update_partial_user ssh_password upper_http_credentials url_control no_sudo denied_sudo no_backend backend_fail backend_partial backend_success_missing backend_broken broken_git clone_fail existing_file token_url; do _bootstrap_test_case "$bootstrap_case" 1; done
for bootstrap_case in present debian ubuntu24 ubuntu26 root_install user_install apt_install apt_user existing custom ssh_user ssh_port ssh_ipv6 scp_user http_path_at branch launcher dangling_launcher marker dangling_marker parent_mode safe_parent marker_race launcher_race partial_retry repeat help; do _bootstrap_test_case "$bootstrap_case" 0; done
