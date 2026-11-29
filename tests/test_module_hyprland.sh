#!/usr/bin/env bash
# desktop/hyprland — hermetic. No test touches the host, /etc, dnf, or a session.
PRE='
set -euo pipefail
HOME="$(mktemp -d)"; export HOME
trap "rm -rf \"$HOME\"" EXIT
XDG_CONFIG_HOME="$HOME/.config"; export XDG_CONFIG_HOME
ATLAS_STATE_DIR="$HOME/.local/state/atlas"; export ATLAS_STATE_DIR
DNF_LOG="$HOME/dnf.log"; export DNF_LOG; : > "$DNF_LOG"

source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/modules/desktop/hyprland/module.sh"

os::is_fedora() { [ "${FEDORA_OK:-1}" = 1 ]; }
os::dnf_install() { printf "%s\n" "$*" >> "$DNF_LOG"; [ "${DNF_FAIL:-0}" = 1 ] && return 1; return 0; }
_hypr_run_privileged() { "$@"; }
# seams: never touch real dnf/COPR in tests
_hypr_enable_copr() { printf "copr-enable %s\n" "$_HYPR_COPR" >> "$DNF_LOG"; [ "${COPR_FAIL:-0}" = 1 ] && return 1; return 0; }
_hypr_dnf_install() { printf "install %s\n" "$_HYPR_PACKAGES" >> "$DNF_LOG"; [ "${DNF_FAIL:-0}" = 1 ] && return 1; return 0; }
_hypr_hyprland_present() { [ "${HYPR_PRESENT:-0}" = 1 ]; }
# seam: never bake real wallpapers in tests
_hypr_bake_wallpapers() { return 0; }
# seam: never touch real systemd in tests
_hypr_undeploy_legacy_watcher() { printf "legacy-watcher-cleanup\n" >> "$DNF_LOG"; return 0; }
_hypr_rehearse_additive() { [ "${ADDITIVE_OK:-1}" = 1 ]; }
_hypr_record_txn() { printf "42\n" > "$(_hypr_txn_file)"; }
_hypr_is_fedora44() { [ "${FEDORA_OK:-1}" = 1 ]; }
'
PRE="${PRE%$'\n'}"

assert_status "hyprland check fails before install" 1 \
  bash -c "$PRE; module::check"

assert_status "hyprland verify passes before install (absent)" 0 \
  bash -c "$PRE; module::verify"

assert_status "hyprland install fails on non-Fedora before mutation" 0 \
  bash -c "$PRE; FEDORA_OK=0; export FEDORA_OK; if module::install >/dev/null 2>&1; then exit 9; fi; [ ! -e \"\$(_hypr_marker)\" ]"

assert_status "hyprland install writes installed marker" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; grep -qxF state=installed \"\$(_hypr_marker)\""

assert_status "hyprland install deploys all four config trees" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; for d in hypr waybar wofi mako; do [ -e \"\$XDG_CONFIG_HOME/\$d\" ] || exit 1; done"

assert_status "hyprland install enables the sdegler/hyprland COPR before installing packages" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; [ \"\$(grep -n -m1 '^copr-enable sdegler/hyprland\$' \"\$DNF_LOG\" | cut -d: -f1)\" -lt \"\$(grep -n -m1 '^install ' \"\$DNF_LOG\" | cut -d: -f1)\" ]"

assert_status "hyprland installs hyprpolkitagent and no kitty" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; grep -q '^install .*hyprpolkitagent' \"\$DNF_LOG\"; ! grep -qw kitty \"\$DNF_LOG\""

# regression: a module dependency would run development/ghostty install first and
# could block on (or rewrite) a user-drifted Ghostty config; Hyprland only launches it.
assert_status "hyprland does not pull development/ghostty in as a dependency" 0 \
  bash -c "$PRE; [ \"\${#MODULE_DEPENDS[@]}\" -eq 0 ]"

assert_status "hyprland install backs up a pre-existing user config instead of deleting it" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; mkdir -p \"\$XDG_CONFIG_HOME/mako\"; printf 'user-owned\n' > \"\$XDG_CONFIG_HOME/mako/mine.conf\"; module::install >/dev/null 2>&1; grep -qxF user-owned \"\$XDG_CONFIG_HOME/mako.atlas-bak/mine.conf\""

assert_status "hyprland remove leaves a drifted managed tree in place" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; echo drift >> \"\$XDG_CONFIG_HOME/waybar/config.jsonc\"; module::remove >/dev/null 2>&1; [ -e \"\$XDG_CONFIG_HOME/waybar\" ]"

assert_status "hyprland install stops before packages when the COPR cannot be enabled" 0 \
  bash -c "$PRE; HYPR_PRESENT=1 COPR_FAIL=1; export HYPR_PRESENT COPR_FAIL; if module::install >/dev/null 2>&1; then exit 9; fi; grep -qxF state=installing \"\$(_hypr_marker)\"; ! grep -q '^install ' \"\$DNF_LOG\""

assert_status "hyprland install aborts a non-additive transaction before mutating" 0 \
  bash -c "$PRE; HYPR_PRESENT=1 ADDITIVE_OK=0; export HYPR_PRESENT ADDITIVE_OK; if module::install >/dev/null 2>&1; then exit 9; fi; ! grep -q '^install ' \"\$DNF_LOG\""

assert_status "hyprland install records a rollback transaction id" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; [ -s \"\$(_hypr_txn_file)\" ]"

# regression: back up only on first adoption -> a later update (Atlas owns the tree) must
# refresh our own files without a spurious backup or the '.atlas-bak exists' hard-refuse.
assert_status "hyprland update over an adopted tree does not refuse on an existing backup" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; mkdir -p \"\$XDG_CONFIG_HOME/mako\"; printf 'old\n' > \"\$XDG_CONFIG_HOME/mako/old.conf\"; module::install >/dev/null 2>&1; echo drift >> \"\$XDG_CONFIG_HOME/mako/config\"; module::update >/dev/null 2>&1 && module::verify"

# regression (Critical, Fable): a first install that FAILS early (COPR enable) over a pre-existing
# user config leaves state=installing; the retry must STILL back up that config (installing
# counts as first-adoption) rather than silently rm -rf it.
assert_status "hyprland install retried after a failed first attempt still protects user config" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; mkdir -p \"\$XDG_CONFIG_HOME/mako\"; printf 'user-owned\n' > \"\$XDG_CONFIG_HOME/mako/mine.conf\"; COPR_FAIL=1; export COPR_FAIL; module::install >/dev/null 2>&1 || true; COPR_FAIL=0; export COPR_FAIL; module::install >/dev/null 2>&1 || true; grep -qxF user-owned \"\$XDG_CONFIG_HOME/mako.atlas-bak/mine.conf\""

assert_status "hyprland check passes after install" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; module::check"

assert_status "hyprland install is idempotent" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; cp \"\$(_hypr_marker)\" \"\$HOME/m1\"; module::install >/dev/null 2>&1; cmp -s \"\$HOME/m1\" \"\$(_hypr_marker)\""

assert_status "hyprland repeated install runs no second dnf transaction" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; n1=\$(wc -l < \"\$DNF_LOG\"); module::install >/dev/null 2>&1; n2=\$(wc -l < \"\$DNF_LOG\"); [ \"\$n1\" = \"\$n2\" ]"

assert_status "hyprland verify fails when a managed config drifts" 1 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; echo drift >> \"\$XDG_CONFIG_HOME/waybar/config.jsonc\"; module::verify"

assert_status "hyprland update restores drift" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; echo drift >> \"\$XDG_CONFIG_HOME/waybar/config.jsonc\"; module::update >/dev/null 2>&1; module::verify"

assert_status "hyprland install fails leave installing marker" 0 \
  bash -c "$PRE; HYPR_PRESENT=1 DNF_FAIL=1; export HYPR_PRESENT DNF_FAIL; if module::install >/dev/null 2>&1; then exit 9; fi; grep -qxF state=installing \"\$(_hypr_marker)\""

assert_status "hyprland update refuses to promote a failed install" 0 \
  bash -c "$PRE; HYPR_PRESENT=1 DNF_FAIL=1; export HYPR_PRESENT DNF_FAIL; module::install >/dev/null 2>&1 || true; if module::update >/dev/null 2>&1; then exit 9; fi; grep -qxF state=installing \"\$(_hypr_marker)\""

assert_status "hyprland remove clears any legacy supersession watcher" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; module::remove >/dev/null 2>&1; grep -q 'legacy-watcher-cleanup' \"\$DNF_LOG\""

assert_status "hyprland remove detaches configs but leaves packages" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1 && module::remove >/dev/null 2>&1 && grep -qxF state=detached \"\$(_hypr_marker)\" && [ ! -e \"\$XDG_CONFIG_HOME/hypr\" ] && ! grep -q 'dnf history undo' \"\$DNF_LOG\" && ! grep -qi 'remove' \"\$DNF_LOG\""

assert_status "hyprland remove is idempotent" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; module::remove >/dev/null 2>&1; module::remove"

assert_status "hyprland backup is a documented no-op" 0 bash -c "$PRE; module::backup"
assert_status "hyprland restore is a documented no-op" 0 bash -c "$PRE; module::restore"
