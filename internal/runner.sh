#!/usr/bin/env bash
[ -n "${ATLAS_RUNNER_SH:-}" ] && return 0; ATLAS_RUNNER_SH=1

# Ordered hook sequence for a verb (empty + return 1 => unknown verb).
_runner_hooks_for_verb() {
  case "$1" in
    install) echo "check install verify" ;;
    update)  echo "update"  ;;
    verify)  echo "verify"  ;;
    backup)  echo "backup"  ;;
    backup-verify) echo "backup_verify" ;;
    restore) echo "restore" ;;
    status)  echo "check"   ;;
    doctor)  echo "verify"  ;;
    activate)   echo "activate"   ;;
    deactivate) echo "deactivate" ;;
    *) return 1 ;;
  esac
}

# Run one module's part of a verb in an isolated subshell.
# stdout carries a control token (__SKIP__) only; logs go to stderr.
# Returns 0 on success/skip, non-zero on hook failure.
_runner_run_module() {
  local verb="$1" id="$2" hooks
  hooks="$(_runner_hooks_for_verb "$verb")" || return "$ATLAS_EXIT_USAGE"
  (
    set -euo pipefail
    ATLAS_LOG_SCOPE="$id"
    unset MODULE_NAME MODULE_DESCRIPTION MODULE_DEPENDS MODULE_PLATFORMS || exit 1
    # shellcheck source=/dev/null
    source "$(module::path "$id")" >/dev/null || {
      log::error "module initialization failed; fix '$id' before retrying"
      exit 1
    }
    local hook
    for hook in $hooks; do
      if [ "$verb" = "install" ] && [ "$hook" = "check" ]; then
        if module::has_hook check && module::check; then
          log::info "already satisfied — skipping"
          printf '__SKIP__'
          exit 0
        fi
        continue
      fi
      # status: report installed/not-installed via check; never a failure
      if [ "$verb" = "status" ] && [ "$hook" = "check" ]; then
        if module::has_hook check && module::check; then
          log::info "installed"
        else
          log::info "not installed"
          printf '__SKIP__'
        fi
        exit 0
      fi
      # These verbs count missing optional hooks as a genuine skip.
      if { [ "$verb" = "activate" ] || [ "$verb" = "deactivate" ] || [ "$verb" = "backup-verify" ]; } \
           && ! module::has_hook "$hook"; then
        printf '__SKIP__'
        exit 0
      fi
      module::has_hook "$hook" || { log::debug "no $hook hook"; continue; }
      if ! "module::$hook"; then
        log::error "$hook failed"
        exit 1
      fi
    done
  )
}

# Fail before every hook if any member of the resolved selection is unsupported.
# Detection and metadata inspection never populate the parent package cache.
_runner_platform_preflight() {
  local identity platform='' display='' id failed=0
  if identity=$(os::platform_detect); then
    if [[ $identity =~ ^[a-z0-9][a-z0-9._-]*$'\t'[a-z0-9][a-z0-9._-]*$'\t'[a-z0-9][a-z0-9._-]*$'\t'[a-z0-9][a-z0-9._-]*$ ]]; then
      platform=${identity//$'\t'/:}
      display=${identity//$'\t'/ }
    fi
  fi
  for id in "$@"; do
    if [ -z "$platform" ] || ! module::supports_platform "$id" "$platform"; then
      if [ -z "$platform" ]; then
        log::error "[$id] cannot verify this computer's Linux platform: OS identity or native package tools could not be confirmed; check this module's README for supported platforms before retrying"
      else
        log::error "[$id] is unsupported on '$display'; check this module's README for supported platforms and select supported modules"
      fi
      failed=1
    fi
  done
  [ "$failed" -eq 0 ] || return "$ATLAS_EXIT_UNSUPPORTED"
  return 0
}

# runner::run <verb> [id...]
runner::run() {
  local verb="${1:-}"; shift || true
  _runner_hooks_for_verb "$verb" >/dev/null 2>&1 || \
    die "$ATLAS_EXIT_USAGE" "unknown command: $verb" "" "run 'atlas --help'"

  local -a ids
  local discovered
  if [ "$#" -gt 0 ]; then ids=("$@"); else
    discovered=$(module::discover) || return "$ATLAS_EXIT_DEPENDENCY"
    ids=()
    [ -z "$discovered" ] || mapfile -t ids <<< "$discovered"
  fi
  if [ "${#ids[@]}" -eq 0 ]; then log::warn "no modules found"; return 0; fi
  local _ordered
  _ordered="$(module::resolve_order "${ids[@]}")" || return $?
  mapfile -t ids <<<"$_ordered"
  case "$verb" in
    install|update|activate|deactivate) _runner_platform_preflight "${ids[@]}" || return $? ;;
  esac

  log::step "atlas $verb (${#ids[@]} modules)"
  local id out rc ok=0 skip=0 fail=0
  for id in "${ids[@]}"; do
    out="$(_runner_run_module "$verb" "$id")"; rc=$?
    if [ "$rc" -ne 0 ]; then
      fail=$((fail + 1)); log::error "[$id] failed"
    elif [ "$out" = "__SKIP__" ]; then
      skip=$((skip + 1))
    else
      ok=$((ok + 1))
    fi
  done
  log::step "done: $ok ok, $skip skipped, $fail failed"
  [ "$fail" -eq 0 ] || return "$ATLAS_EXIT_MODULE"
  return 0
}
