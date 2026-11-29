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
_hypr_compositor_version() { printf "%s\n" "${HYPR_VERSION:-0.57.2}"; }
# seam: never bake real wallpapers in tests
_hypr_bake_wallpapers() { return 0; }
# seam: never touch real systemd in tests
_hypr_systemctl_user() { printf "systemctl %s\n" "$*" >> "$DNF_LOG"; }
FX="$ATLAS_ROOT/tests/fixtures/hyprland-legacy"
SRC="$ATLAS_ROOT/modules/desktop/hyprland/config"
UNITS="$XDG_CONFIG_HOME/systemd/user"
# a previous-release install: hyprlang hyprland.conf + Atlas kitty tree, marker installed
seed_legacy() {
  mkdir -p "$XDG_CONFIG_HOME"
  cp -a "$FX/hypr" "$XDG_CONFIG_HOME/hypr"; cp -a "$FX/kitty" "$XDG_CONFIG_HOME/kitty"
  for d in waybar wofi mako; do cp -a "$SRC/$d" "$XDG_CONFIG_HOME/$d"; done
  _hypr_marker_write installed
}
seed_watcher() {
  mkdir -p "$HOME/.local/bin" "$UNITS"
  cp "$FX/watcher/atlas-hypr-check.sh" "$HOME/.local/bin/"
  cp "$FX/watcher/atlas-hypr-check.service" "$FX/watcher/atlas-hypr-check.timer" "$UNITS/"
}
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

# --- upgrade from the previous release (hyprlang config, kitty, watcher) ----
assert_status "update keeps the old config when the compositor predates Lua (0.57)" 0 \
  bash -c "$PRE; HYPR_PRESENT=1 HYPR_VERSION=0.49.0; export HYPR_PRESENT HYPR_VERSION; seed_legacy; if module::update >/dev/null 2>&1; then exit 9; fi; [ -f \"\$XDG_CONFIG_HOME/hypr/hyprland.conf\" ] && [ ! -e \"\$XDG_CONFIG_HOME/hypr/hyprland.lua\" ] && grep -qxF state=installed \"\$(_hypr_marker)\""

assert_status "update with an old compositor names the recovery command" 0 \
  bash -c "$PRE; HYPR_PRESENT=1 HYPR_VERSION=0.49.0; export HYPR_PRESENT HYPR_VERSION; seed_legacy; out=\$(module::update 2>&1 || true); printf '%s' \"\$out\" | grep -q 'atlasctl install desktop/hyprland'"

assert_status "install that leaves an old compositor stops before replacing config" 0 \
  bash -c "$PRE; HYPR_PRESENT=1 HYPR_VERSION=0.49.0; export HYPR_PRESENT HYPR_VERSION; seed_legacy; if module::install >/dev/null 2>&1; then exit 9; fi; grep -q '^install ' \"\$DNF_LOG\" && [ -f \"\$XDG_CONFIG_HOME/hypr/hyprland.conf\" ] && [ ! -e \"\$XDG_CONFIG_HOME/hypr/hyprland.lua\" ]"

assert_status "install migrates an old install to the Lua config once the compositor is 0.57" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; seed_legacy; module::install >/dev/null 2>&1 && [ -f \"\$XDG_CONFIG_HOME/hypr/hyprland.lua\" ] && [ ! -e \"\$XDG_CONFIG_HOME/hypr/hyprland.conf\" ] && module::verify"

assert_status "migration restores the user's original kitty config from the Atlas backup" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; seed_legacy; mkdir -p \"\$XDG_CONFIG_HOME/kitty.atlas-bak\"; printf 'mine\n' > \"\$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf\"; module::install >/dev/null 2>&1; grep -qxF mine \"\$XDG_CONFIG_HOME/kitty/kitty.conf\" && [ ! -e \"\$XDG_CONFIG_HOME/kitty.atlas-bak\" ]"

assert_status "migration retires an unedited old Atlas kitty tree with no backup" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; seed_legacy; module::install >/dev/null 2>&1; [ ! -e \"\$XDG_CONFIG_HOME/kitty\" ]"

assert_status "migration leaves an edited old kitty tree and its backup alone, and says where" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; seed_legacy; echo '# my edit' >> \"\$XDG_CONFIG_HOME/kitty/kitty.conf\"; mkdir -p \"\$XDG_CONFIG_HOME/kitty.atlas-bak\"; printf 'mine\n' > \"\$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf\"; out=\$(module::install 2>&1); grep -q 'my edit' \"\$XDG_CONFIG_HOME/kitty/kitty.conf\" && grep -qxF mine \"\$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf\" && printf '%s' \"\$out\" | grep -q 'kitty.atlas-bak'"

assert_status "detach after upgrade also restores a stranded kitty backup" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; seed_legacy; mkdir -p \"\$XDG_CONFIG_HOME/kitty.atlas-bak\"; printf 'mine\n' > \"\$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf\"; module::remove >/dev/null 2>&1; grep -qxF mine \"\$XDG_CONFIG_HOME/kitty/kitty.conf\""

assert_status "migration retires the old watcher when its files match what Atlas shipped" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; seed_legacy; seed_watcher; module::install >/dev/null 2>&1; [ ! -e \"\$HOME/.local/bin/atlas-hypr-check.sh\" ] && [ ! -e \"\$UNITS/atlas-hypr-check.timer\" ] && [ ! -e \"\$UNITS/atlas-hypr-check.service\" ] && grep -q '^systemctl disable --now atlas-hypr-check.timer' \"\$DNF_LOG\""

assert_status "migration leaves an edited watcher untouched" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; seed_legacy; seed_watcher; echo '# mine' >> \"\$UNITS/atlas-hypr-check.timer\"; module::install >/dev/null 2>&1; [ -e \"\$UNITS/atlas-hypr-check.timer\" ] && [ -e \"\$UNITS/atlas-hypr-check.service\" ] && [ -e \"\$HOME/.local/bin/atlas-hypr-check.sh\" ] && ! grep -q '^systemctl' \"\$DNF_LOG\""

assert_status "fresh install and detach never touch systemd or watcher paths" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; mkdir -p \"\$UNITS\"; printf 'unrelated\n' > \"\$UNITS/atlas-hypr-check.timer\"; module::install >/dev/null 2>&1; module::remove >/dev/null 2>&1; ! grep -q '^systemctl' \"\$DNF_LOG\" && grep -qxF unrelated \"\$UNITS/atlas-hypr-check.timer\""

# --- wallpapers resolve for whoever installs ------------------------------
assert_status "deployed wallpaper paths point inside the installing user's HOME" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; for f in hyprpaper.conf hyprlock.conf; do p=\$(sed -n 's/^[[:space:]]*path[[:space:]]*=[[:space:]]*//p' \"\$XDG_CONFIG_HOME/hypr/\$f\" | head -n1); case \"\$p\" in '~/'*) p=\"\$HOME/\${p#'~/'}\" ;; esac; _hypr_wallpaper_files | grep -qxF \"\$p\" || exit 1; done"

assert_status "hyprland remove detaches configs but leaves packages" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1 && module::remove >/dev/null 2>&1 && grep -qxF state=detached \"\$(_hypr_marker)\" && [ ! -e \"\$XDG_CONFIG_HOME/hypr\" ] && ! grep -q 'dnf history undo' \"\$DNF_LOG\" && ! grep -qi 'remove' \"\$DNF_LOG\""

assert_status "hyprland remove is idempotent" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; module::remove >/dev/null 2>&1; module::remove"

assert_status "hyprland backup is a documented no-op" 0 bash -c "$PRE; module::backup"
assert_status "hyprland restore is a documented no-op" 0 bash -c "$PRE; module::restore"
