#!/usr/bin/env bash
# Execute the real Git policy checks in disposable repositories. The fixture
# process has no inherited Git configuration, credentials, or desktop session.
ci_git_fixture() (
  local fixture
  fixture=$(mktemp -d) || return 1
  trap 'rm -rf -- "$fixture"' EXIT
  mkdir -p "$fixture"/{home,config,state,data,cache,runtime,tmp} || return 1
  chmod 700 "$fixture/runtime" || return 1
  env -i PATH=/usr/bin:/bin LC_ALL=C \
    HOME="$fixture/home" XDG_CONFIG_HOME="$fixture/config" \
    XDG_STATE_HOME="$fixture/state" XDG_DATA_HOME="$fixture/data" \
    XDG_CACHE_HOME="$fixture/cache" XDG_RUNTIME_DIR="$fixture/runtime" \
    TMPDIR="$fixture/tmp" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
    GIT_AUTHOR_NAME=Fixture GIT_AUTHOR_EMAIL=fixture@example.invalid \
    GIT_COMMITTER_NAME=Fixture GIT_COMMITTER_EMAIL=fixture@example.invalid \
    bash --noprofile --norc "$ATLAS_ROOT/tests/test_ci_git.sh" \
    "$1" "$ATLAS_ROOT" "$fixture"
)

# Known literal step only, matching test_ci.sh's extraction convention. Accept
# the original inline form too, so RED proves its behavior rather than parsing.
ci_whitespace_command() {
  awk '
    $0 == "      - name: Whitespace check" { step=1; next }
    step && /^        run: / && $0 != "        run: |" {
      sub(/^        run: /, ""); print; count++; exit
    }
    step && $0 == "        run: |" { body=1; next }
    step && body && /^          / { sub(/^          /, ""); print; count++; next }
    step && body { exit }
    END { if (!count) exit 1 }
  ' "$1"
}

# Read only one named step's literal settings at the workflow's known indent.
ci_git_settings() {
  awk -v name="$2" -v section="$3" '
    $0 == "      - name: " name { step=1; next }
    step && /^      - / { exit }
    step && $0 == "        " section ":" { body=1; next }
    body && /^          / { print; count++; next }
    body { exit }
    END { if (!count) exit 1 }
  ' "$1"
}

ci_git_case() {
  local scenario="$1" source_root="$2" fixture="$3" command base head status want=0
  mkdir "$fixture/repo"
  cd "$fixture/repo"
  git init -q -b main
  cp "$source_root/.gitignore" .gitignore
  printf 'clean\n' > 'ordinary file.txt'
  git add .
  git commit -qm initial
  base=$(git rev-parse HEAD)

  # Faults affect only the requested command, after fixture construction.
  git() {
    if [ "${CI_GIT_FAULT:-}" = "$1" ]; then return 128; fi
    command git "$@"
  }
  export -f git

  case "$scenario" in
    ignore-*)
      case "$scenario" in
        ignore-clean) printf 'local\n' > 'untracked file.log' ;;
        ignore-tracked)
          printf 'tracked\n' > 'tracked file.log'
          git add -f 'tracked file.log'
          want=1 ;;
        ignore-root)
          printf '/some/nested/dir/atlas.env\n' > .gitignore
          want=1 ;;
        ignore-nested)
          printf '/atlas.env\n' > .gitignore
          want=1 ;;
        ignore-git-error) export CI_GIT_FAULT=ls-files; want=1 ;;
      esac
      awk '
        /^# 6\. atlas.env / { body=1 }
        body && /^# ---/ { exit }
        body { print; count++ }
        END { if (!count) exit 1 }
      ' "$source_root/tests/test_secret_discipline.sh" > "$fixture/rule.sh"
      # The suite counts assertion failures; assert_eq itself returns success.
      if ATLAS_ROOT="$fixture/repo" bash --noprofile --norc -uo pipefail -c '
        source "$1/tests/lib/assert.sh"
        ATLAS_TESTS_PASS=0 ATLAS_TESTS_FAIL=0
        source "$2"
        [ "$ATLAS_TESTS_FAIL" -eq 0 ]
      ' bash "$source_root" "$fixture/rule.sh"; then status=0; else status=1; fi
      [ "$status" -eq "$want" ]
      return ;;
  esac

  export CI_EVENT_NAME=push CI_PUSH_BEFORE="$base" CI_PR_BASE= CI_PR_HEAD=
  case "$scenario" in
    push-clean)
      printf 'historical trailing space \n' > historical.txt
      git add .; git commit -qm historical
      base=$(git rev-parse HEAD)
      export CI_PUSH_BEFORE="$base"
      printf 'new clean line\n' >> 'ordinary file.txt'
      git add .; git commit -qm clean ;;
    push-bad|push-corrected)
      printf 'submitted trailing space \n' > 'new file.txt'
      git add .; git commit -qm bad
      if [ "$scenario" = push-corrected ]; then
        printf 'corrected\n' > 'new file.txt'
      else
        printf 'later clean line\n' >> 'ordinary file.txt'
        want=1
      fi
      git add .; git commit -qm later ;;
    pr-clean|pr-bad|pr-missing-base|pr-missing-head|pr-merge-error|force-push)
      # Target later repairs this old defect; comparing target directly to
      # topic would falsely report its unchanged historical line as newly bad.
      printf 'historical trailing space \n' > historical.txt
      git add .; git commit -qm common-history
      git checkout -qb topic
      if [ "$scenario" = pr-bad ]; then
        printf 'submitted trailing space \n' > topic.txt
        want=1
      else
        printf 'clean topic\n' > topic.txt
      fi
      git add .; git commit -qm topic
      head=$(git rev-parse HEAD)
      git checkout -q main
      if [ "$scenario" != force-push ]; then
        printf 'historical repaired\n' > historical.txt
      fi
      printf 'target-only trailing space \n' > target.txt
      git add .; git commit -qm target
      base=$(git rev-parse HEAD)
      export CI_PR_BASE="$base" CI_PR_HEAD="$head" CI_EVENT_NAME=pull_request
      if [ "$scenario" = force-push ]; then
        export CI_EVENT_NAME=push CI_PUSH_BEFORE="$base"
        git checkout -q topic
      else
        git merge -q --no-ff -m synthetic-merge topic
      fi
      case "$scenario" in
        pr-missing-base) export CI_PR_BASE=1111111111111111111111111111111111111111; want=1 ;;
        pr-missing-head) export CI_PR_HEAD=1111111111111111111111111111111111111111; want=1 ;;
        pr-merge-error) export CI_GIT_FAULT=merge-base; want=1 ;;
      esac ;;
    new-clean|new-bad)
      export CI_PUSH_BEFORE=0000000000000000000000000000000000000000
      if [ "$scenario" = new-bad ]; then
        printf 'new branch trailing space \n' > new.txt
        git add .; git commit -qm new-branch
        want=1
      fi ;;
    missing-base) export CI_PUSH_BEFORE=1111111111111111111111111111111111111111; want=1 ;;
    empty-base) export CI_PUSH_BEFORE=; want=1 ;;
    missing-head) want=1 ;;
    invalid-event) export CI_EVENT_NAME=workflow_dispatch; want=1 ;;
    diff-error) export CI_GIT_FAULT=diff; want=1 ;;
    *) return 1 ;;
  esac
  head=$(git rev-parse HEAD)
  export CI_PUSH_HEAD="$head"
  if [ "$scenario" = missing-head ]; then
    export CI_PUSH_HEAD=1111111111111111111111111111111111111111
  fi
  command=$(ci_whitespace_command "$source_root/.github/workflows/test.yml")
  if bash --noprofile --norc -eo pipefail -c "$command"; then status=0; else status=1; fi
  [ "$status" -eq "$want" ]
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  set -euo pipefail
  ci_git_case "$@"
  exit
fi

assert_status 'ignore policy accepts ordinary tracked and ignored untracked files' 0 ci_git_fixture ignore-clean
assert_status 'ignore policy rejects a tracked ignored filename with spaces' 0 ci_git_fixture ignore-tracked
assert_status 'ignore policy still requires root credential exclusion' 0 ci_git_fixture ignore-root
assert_status 'ignore policy still requires nested credential exclusion' 0 ci_git_fixture ignore-nested
assert_status 'ignore policy rejects failed Git enumeration with empty output' 0 ci_git_fixture ignore-git-error
assert_status 'CI push range excludes historical whitespace' 0 ci_git_fixture push-clean
assert_status 'CI push range catches whitespace before the final commit' 0 ci_git_fixture push-bad
assert_status 'CI push range accepts whitespace corrected before submission' 0 ci_git_fixture push-corrected
assert_status 'CI PR range ignores target-only whitespace and synthetic merge' 0 ci_git_fixture pr-clean
assert_status 'CI PR range catches submitted whitespace' 0 ci_git_fixture pr-bad
assert_status 'CI PR rejects a missing base' 0 ci_git_fixture pr-missing-base
assert_status 'CI PR rejects a missing head' 0 ci_git_fixture pr-missing-head
assert_status 'CI PR propagates merge-base failure' 0 ci_git_fixture pr-merge-error
assert_status 'CI push compares valid nonancestor before and after trees' 0 ci_git_fixture force-push
assert_status 'CI new branch accepts a clean complete tree' 0 ci_git_fixture new-clean
assert_status 'CI new branch checks the complete tree for whitespace' 0 ci_git_fixture new-bad
assert_status 'CI rejects a missing nonzero push base' 0 ci_git_fixture missing-base
assert_status 'CI rejects an empty push base' 0 ci_git_fixture empty-base
assert_status 'CI rejects a missing push head' 0 ci_git_fixture missing-head
assert_status 'CI rejects an unsupported event' 0 ci_git_fixture invalid-event
assert_status 'CI propagates Git diff failure' 0 ci_git_fixture diff-error

ci_git_workflow="$ATLAS_ROOT/.github/workflows/test.yml"
ci_git_checkout=$(ci_git_settings "$ci_git_workflow" 'Check out repository' with)
assert_contains 'CI checkout fetches history needed by submitted ranges' "$ci_git_checkout" '          fetch-depth: 0'
ci_git_environment=$(ci_git_settings "$ci_git_workflow" 'Whitespace check' env)
for ci_git_binding in \
  'CI_EVENT_NAME: ${{ github.event_name }}' \
  'CI_PR_BASE: ${{ github.event.pull_request.base.sha }}' \
  'CI_PR_HEAD: ${{ github.event.pull_request.head.sha }}' \
  'CI_PUSH_BEFORE: ${{ github.event.before }}' \
  'CI_PUSH_HEAD: ${{ github.event.after }}'; do
  assert_contains 'CI whitespace step binds event data through its environment' \
    "$ci_git_environment" "          $ci_git_binding"
done
ci_git_command=$(ci_whitespace_command "$ci_git_workflow")
case "$ci_git_command" in
  *'${{'*) _t_fail 'CI whitespace shell contains no GitHub expression interpolation' ;;
  *) _t_ok 'CI whitespace shell contains no GitHub expression interpolation' ;;
esac
