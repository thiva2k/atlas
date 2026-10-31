#!/usr/bin/env bash
[ -n "${ATLAS_MODULE_SH:-}" ] && return 0; ATLAS_MODULE_SH=1

: "${ATLAS_MODULES_DIR:=${ATLAS_ROOT:-.}/modules}"

# Placeholder-hook helper, available to modules once this file is sourced.
not_implemented() { log::warn "not yet implemented: $*"; return 0; }

# Print every module id ("category/name"), one per line, sorted.
module::discover() {
  local f id
  for f in "$ATLAS_MODULES_DIR"/*/*/module.sh; do
    [ -e "$f" ] || continue
    id="${f#"$ATLAS_MODULES_DIR"/}"
    id="${id%/module.sh}"
    printf '%s\n' "$id"
  done | sort
}

module::path() { printf '%s\n' "$ATLAS_MODULES_DIR/$1/module.sh"; }

module::has_hook() { declare -F "module::$1" >/dev/null 2>&1; }

# --- dependency resolution -------------------------------------------------

# Print a module's declared dependencies (one per line), read in isolation.
module::deps_of() {
  local id="$1" p; p="$(module::path "$id")"
  [ -r "$p" ] || return 1
  ( set +u
    unset MODULE_NAME MODULE_DESCRIPTION MODULE_DEPENDS MODULE_PLATFORMS || return 1
    MODULE_DEPENDS=()
    # Metadata initialization is trusted, side-effect-free code. It must
    # explicitly propagate failures; source stdout is not dependency data.
    # shellcheck source=/dev/null
    source "$p" >/dev/null || return 1
    local d declaration
    declaration=$(declare -p MODULE_DEPENDS) || return 1
    [[ $declaration =~ ^declare\ -[^[:space:]]*a[^[:space:]]*\  ]] || return 1
    for d in "${MODULE_DEPENDS[@]}"; do
      [[ $d =~ ^[a-z0-9][a-z0-9_-]*/[a-z0-9][a-z0-9_-]*$ ]] || return 1
      printf '%s\n' "$d"
    done )
}

# Return 0 for compatibility, 1 for unsupported or invalid metadata.
# An absent declaration preserves legacy Fedora behavior, not qualification.
module::supports_platform() (
  set +u
  local id="$1" platform="$2" declaration entry matched=1
  unset MODULE_NAME MODULE_DESCRIPTION MODULE_DEPENDS MODULE_PLATFORMS || return 1
  # shellcheck source=/dev/null
  source "$(module::path "$id")" >/dev/null || return 1
  if ! declaration=$(declare -p MODULE_PLATFORMS 2>/dev/null); then
    [[ $platform =~ ^fedora:[a-z0-9][a-z0-9._-]*:[a-z0-9][a-z0-9._-]*:mutable$ ]]
    return $?
  fi
  [[ $declaration =~ ^declare\ -[^[:space:]]*a[^[:space:]]*\  ]] || {
    log::error "[$id] invalid MODULE_PLATFORMS: module authors must declare an indexed Bash array"
    return 1
  }
  for entry in "${MODULE_PLATFORMS[@]}"; do
    [[ $entry =~ ^[a-z0-9][a-z0-9._-]*:[a-z0-9][a-z0-9._-]*:[a-z0-9][a-z0-9._-]*:[a-z0-9][a-z0-9._-]*$ ]] || {
      log::error "[$id] invalid MODULE_PLATFORMS entry: module authors must use exact id:version:architecture:flavor tokens"
      return 1
    }
    [ "$entry" != "$platform" ] || matched=0
  done
  return "$matched"
)

# Print ids + transitive deps in dependency-first order. Cycle => exit 3.
module::resolve_order() {
  local -a input=("$@")
  local -A _state=()          # unset | temp | done
  local -a _order=()

  _module_visit() {
    local id="$1" d dependencies
    [[ $id =~ ^[a-z0-9][a-z0-9_-]*/[a-z0-9][a-z0-9_-]*$ ]] ||
      die "$ATLAS_EXIT_DEPENDENCY" \
        "invalid module id: $id" \
        "module selections and dependencies must use category/name identifiers" \
        "use a category/name identifier from the module README"
    if [ ! -r "$(module::path "$id")" ]; then
      die "$ATLAS_EXIT_DEPENDENCY" \
        "unknown module: $id" \
        "a requested module or a declared dependency does not exist" \
        "check the id (category/name) and any MODULE_DEPENDS entries"
    fi
    case "${_state[$id]:-}" in
      done) return 0 ;;
      temp) die "$ATLAS_EXIT_DEPENDENCY" \
              "dependency cycle detected at '$id'" \
              "two or more modules depend on each other in a loop" \
              "break the loop by editing a module's MODULE_DEPENDS" ;;
    esac
    _state[$id]=temp
    dependencies=$(module::deps_of "$id") || {
      log::error "cannot read dependencies for '$id': module metadata initialization failed or MODULE_DEPENDS is invalid; fix the module metadata and retry"
      return "$ATLAS_EXIT_DEPENDENCY"
    }
    while IFS= read -r d; do
      [ -n "$d" ] || continue
      _module_visit "$d" || return $?
    done <<< "$dependencies"
    _state[$id]=done
    _order+=("$id")
  }

  local id
  for id in "${input[@]}"; do _module_visit "$id" || return $?; done
  printf '%s\n' "${_order[@]}"
}
