#!/usr/bin/env bash
# Check the actual entrypoint paths declared by the CI syntax step.
ci_entrypoints_syntax() {
  local workflow="$1" line path count=0
  while IFS= read -r line; do
    path="${line#          bash -n }"
    [ "$path" != "$line" ] || continue
    count=$((count + 1))
    bash -n "$ATLAS_ROOT/$path" || return 1
  done < "$workflow"
  [ "$count" -gt 0 ]
}

assert_status "CI entrypoint syntax targets exist and parse" 0 \
  ci_entrypoints_syntax "$ATLAS_ROOT/.github/workflows/test.yml"

ci_fixture="$(mktemp)"
printf '          bash -n atlas\n' > "$ci_fixture"
assert_status "CI rejects a missing syntax target" 1 \
  ci_entrypoints_syntax "$ci_fixture"
rm -f "$ci_fixture"

# Extract this known workflow step's literal run block, then execute it exactly
# as CI does. This is intentionally not a general YAML parser or a second copy
# of the syntax-check implementation.
ci_recursive_syntax() (
  local workflow="$1" root="$2" command
  command=$(awk '
    $0 == "      - name: Syntax check shell files" { step=1; next }
    step && $0 == "        run: |" { body=1; next }
    step && body && /^          / { sub(/^          /, ""); print; count++; next }
    step && body { exit }
    END { if (!count) exit 1 }
  ' "$workflow") || return 1
  cd "$root" || return 1
  bash --noprofile --norc -eo pipefail -c "$command"
)

assert_status 'CI recursive syntax command accepts repository shell files' 0 \
  ci_recursive_syntax "$ATLAS_ROOT/.github/workflows/test.yml" "$ATLAS_ROOT"

ci_fixture=$(mktemp -d) || return 1
mkdir -p "$ci_fixture/internal/nested" "$ci_fixture/modules" "$ci_fixture/tests"
printf '#!/usr/bin/env bash\ntrue\n' > "$ci_fixture/modules/valid.sh"
printf '#!/usr/bin/env bash\nif then\n' > "$ci_fixture/internal/nested/broken.sh"
assert_status 'CI recursive syntax command fails for an invalid nested shell file' 1 \
  ci_recursive_syntax "$ATLAS_ROOT/.github/workflows/test.yml" "$ci_fixture"
rm "$ci_fixture/internal/nested/broken.sh"
printf '#!/usr/bin/env bash\ntrue\n' > "$ci_fixture/tests/file with spaces.sh"
assert_status 'CI recursive syntax command accepts a valid filename with spaces' 0 \
  ci_recursive_syntax "$ATLAS_ROOT/.github/workflows/test.yml" "$ci_fixture"
printf '#!/usr/bin/env bash\nif then\n' > "$ci_fixture/tests/file with spaces.sh"
assert_status 'CI recursive syntax command checks an invalid filename with spaces' 1 \
  ci_recursive_syntax "$ATLAS_ROOT/.github/workflows/test.yml" "$ci_fixture"
rm -rf -- "$ci_fixture"
