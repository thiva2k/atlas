#!/usr/bin/env bash
# desktop/hyprland — hermetic. No test touches the host, /etc, dnf, or a session.
INIT_HOME='
set -euo pipefail
HOME="$(mktemp -d)"; export HOME
trap "rm -rf \"$HOME\"" EXIT
XDG_CONFIG_HOME="$HOME/.config"; export XDG_CONFIG_HOME
ATLAS_STATE_DIR="$HOME/.local/state/atlas"; export ATLAS_STATE_DIR
DNF_LOG="$HOME/dnf.log"; export DNF_LOG; : > "$DNF_LOG"
'
INIT_HOME="${INIT_HOME%$'\n'}"

MOCKS='
set -euo pipefail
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
_hypr_legacy_package_present() { [ "${LEGACY_PKG:-0}" = 1 ]; }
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
  export LEGACY_PKG=1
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
MOCKS="${MOCKS%$'\n'}"
PRE="$INIT_HOME"$'\n'"$MOCKS"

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

# --- regression (1): legacy provenance vs unmanaged / current user files ----
assert_status "first install preserves byte-identical legacy kitty, watcher, and kitty.atlas-bak" 0 \
  bash -c "$PRE"$'\n''
    HYPR_PRESENT=1; export HYPR_PRESENT
    mkdir -p "$XDG_CONFIG_HOME" "$XDG_CONFIG_HOME/kitty.atlas-bak"
    cp -a "$FX/hypr" "$XDG_CONFIG_HOME/hypr"
    cp -a "$FX/kitty" "$XDG_CONFIG_HOME/kitty"
    printf "standalone-bak\n" > "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    seed_watcher
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    grep -qxF standalone-bak "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    cmp -s "$FX/watcher/atlas-hypr-check.sh" "$HOME/.local/bin/atlas-hypr-check.sh"
    cmp -s "$FX/watcher/atlas-hypr-check.service" "$UNITS/atlas-hypr-check.service"
    cmp -s "$FX/watcher/atlas-hypr-check.timer" "$UNITS/atlas-hypr-check.timer"
    ! grep -q "^systemctl" "$DNF_LOG"
    [ -f "$XDG_CONFIG_HOME/hypr.atlas-bak/hyprland.conf" ]
  '

assert_status "first install preserves a standalone kitty.atlas-bak when kitty is absent" 0 \
  bash -c "$PRE"$'\n''
    HYPR_PRESENT=1; export HYPR_PRESENT
    mkdir -p "$XDG_CONFIG_HOME/kitty.atlas-bak"
    printf "standalone-only\n" > "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    [ ! -e "$XDG_CONFIG_HOME/kitty" ] && [ ! -L "$XDG_CONFIG_HOME/kitty" ]
    grep -qxF standalone-only "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
  '

assert_status "repeating current install, update, and detach never misidentifies user data as legacy" 0 \
  bash -c "$PRE"$'\n''
    HYPR_PRESENT=1; export HYPR_PRESENT
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    cp -a "$FX/kitty" "$XDG_CONFIG_HOME/kitty"
    mkdir -p "$XDG_CONFIG_HOME/kitty.atlas-bak"
    printf "user-bak\n" > "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    seed_watcher
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    echo drift >> "$XDG_CONFIG_HOME/waybar/config.jsonc"
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    if ! module::update >/dev/null 2>&1; then exit 1; fi
    if ! module::remove >/dev/null 2>&1; then exit 1; fi
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    grep -qxF user-bak "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    cmp -s "$FX/watcher/atlas-hypr-check.sh" "$HOME/.local/bin/atlas-hypr-check.sh"
    cmp -s "$FX/watcher/atlas-hypr-check.service" "$UNITS/atlas-hypr-check.service"
    cmp -s "$FX/watcher/atlas-hypr-check.timer" "$UNITS/atlas-hypr-check.timer"
    ! grep -q "^systemctl" "$DNF_LOG"
    rm -rf "$XDG_CONFIG_HOME/kitty"
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    if ! module::update >/dev/null 2>&1; then exit 1; fi
    if ! module::remove >/dev/null 2>&1; then exit 1; fi
    [ ! -e "$XDG_CONFIG_HOME/kitty" ] && [ ! -L "$XDG_CONFIG_HOME/kitty" ]
    grep -qxF user-bak "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
  '

# --- regression (2): legacy failure at 0.49 + fresh-process retry at 0.57.2 --
assert_status "legacy install with hypr.atlas-bak survives 0.49 failure then fresh-process 0.57.2 retry" 0 \
  bash -c 'MOCKS="$1"; shift'$'\n'"$PRE"$'\n''
    seed_legacy
    seed_watcher
    mkdir -p "$XDG_CONFIG_HOME/hypr.atlas-bak" "$XDG_CONFIG_HOME/kitty.atlas-bak"
    printf "orig-user-hypr\n" > "$XDG_CONFIG_HOME/hypr.atlas-bak/mine.conf"
    printf "orig-user-kitty\n" > "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"

    if HYPR_PRESENT=1 HYPR_VERSION=0.49 bash -c "$MOCKS; if ! module::install; then exit 1; fi" >/dev/null 2>&1; then
      exit 9
    fi
    grep -qxF state=installed "$(_hypr_marker)"
    grep -qxF config=legacy "$(_hypr_marker)"
    [ -f "$XDG_CONFIG_HOME/hypr/hyprland.conf" ] && [ ! -e "$XDG_CONFIG_HOME/hypr/hyprland.lua" ]
    grep -qxF orig-user-hypr "$XDG_CONFIG_HOME/hypr.atlas-bak/mine.conf"
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    grep -qxF orig-user-kitty "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"

    if ! HYPR_PRESENT=1 HYPR_VERSION=0.57.2 bash -c "$MOCKS; if ! module::install; then exit 1; fi; if ! module::verify; then exit 1; fi" >/dev/null 2>&1; then
      exit 1
    fi
    grep -qxF state=installed "$(_hypr_marker)"
    grep -qxF config=lua "$(_hypr_marker)"
    [ -f "$XDG_CONFIG_HOME/hypr/hyprland.lua" ] && [ ! -e "$XDG_CONFIG_HOME/hypr/hyprland.conf" ]
    grep -qxF orig-user-hypr "$XDG_CONFIG_HOME/hypr.atlas-bak/mine.conf"
    grep -qxF orig-user-kitty "$XDG_CONFIG_HOME/kitty/kitty.conf"
    [ ! -e "$XDG_CONFIG_HOME/kitty.atlas-bak" ]
    [ ! -e "$HOME/.local/bin/atlas-hypr-check.sh" ]

    # Kitty is restored at most once: subsequent user kitty/backup are untouched
    rm -rf "$XDG_CONFIG_HOME/kitty"
    cp -a "$FX/kitty" "$XDG_CONFIG_HOME/kitty"
    mkdir -p "$XDG_CONFIG_HOME/kitty.atlas-bak"
    printf "later-kitty-bak\n" > "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    echo drift >> "$XDG_CONFIG_HOME/waybar/config.jsonc"
    if ! HYPR_PRESENT=1 HYPR_VERSION=0.57.2 bash -c "$MOCKS; if ! module::install; then exit 1; fi; if ! module::update; then exit 1; fi" >/dev/null 2>&1; then
      exit 1
    fi
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    grep -qxF later-kitty-bak "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    grep -qxF orig-user-hypr "$XDG_CONFIG_HOME/hypr.atlas-bak/mine.conf"
  ' _ "$MOCKS"

assert_status "failed fresh first install at 0.49 never converts into a settled install" 0 \
  bash -c 'MOCKS="$1"; shift'$'\n'"$PRE"$'\n''
    mkdir -p "$XDG_CONFIG_HOME/hypr"
    printf "my-hypr\n" > "$XDG_CONFIG_HOME/hypr/hyprland.conf"
    cp -a "$FX/kitty" "$XDG_CONFIG_HOME/kitty"
    if HYPR_PRESENT=1 HYPR_VERSION=0.49 bash -c "$MOCKS; if ! module::install; then exit 1; fi" >/dev/null 2>&1; then
      exit 9
    fi
    grep -qxF state=installing "$(_hypr_marker)"
    ! grep -q "^state=installed$" "$(_hypr_marker)"
    ! grep -q "^config=" "$(_hypr_marker)"
    if HYPR_PRESENT=1 HYPR_VERSION=0.57.2 bash -c "$MOCKS; if ! module::verify; then exit 1; fi" >/dev/null 2>&1; then
      exit 9
    fi
    if HYPR_PRESENT=1 HYPR_VERSION=0.57.2 bash -c "$MOCKS; if ! module::update; then exit 1; fi" >/dev/null 2>&1; then
      exit 9
    fi
    grep -qxF state=installing "$(_hypr_marker)"
    if ! HYPR_PRESENT=1 HYPR_VERSION=0.57.2 bash -c "$MOCKS; if ! module::install; then exit 1; fi; if ! module::verify; then exit 1; fi" >/dev/null 2>&1; then
      exit 1
    fi
    grep -qxF my-hypr "$XDG_CONFIG_HOME/hypr.atlas-bak/hyprland.conf"
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    grep -qxF state=installed "$(_hypr_marker)"
  ' _ "$MOCKS"

# --- regression (3): downgrade after successful install ---------------------
assert_status "downgrade after install makes check and verify fail with version guidance" 0 \
  bash -c "$PRE"$'\n''
    HYPR_PRESENT=1 HYPR_VERSION=0.57.2; export HYPR_PRESENT HYPR_VERSION
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    _hypr_configs_match
    HYPR_VERSION=0.49.0; export HYPR_VERSION
    _hypr_configs_match
    if out_chk="$(module::check 2>&1)"; then exit 9; fi
    grep -q "0.49.0" <<<"$out_chk"
    grep -q "0.57.0" <<<"$out_chk"
    grep -q "dnf upgrade" <<<"$out_chk"
    grep -q "atlasctl install desktop/hyprland" <<<"$out_chk"
    if out_vfy="$(module::verify 2>&1)"; then exit 9; fi
    grep -q "0.49.0" <<<"$out_vfy"
    grep -q "0.57.0" <<<"$out_vfy"
    grep -q "dnf upgrade" <<<"$out_vfy"
    grep -q "atlasctl install desktop/hyprland" <<<"$out_vfy"
  '

assert_status "install after downgrade avoids early-success path and refuses when still too old" 0 \
  bash -c "$PRE"$'\n''
    HYPR_PRESENT=1 HYPR_VERSION=0.57.2; export HYPR_PRESENT HYPR_VERSION
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    n1="$(grep -c "^install " "$DNF_LOG" || true)"
    HYPR_VERSION=0.49.0; export HYPR_VERSION
    _hypr_configs_match
    if out_inst="$(module::install 2>&1)"; then exit 9; fi
    if grep -q "already installed and healthy" <<<"$out_inst"; then exit 9; fi
    n2="$(grep -c "^install " "$DNF_LOG" || true)"
    [ "$n2" -gt "$n1" ]
    grep -q "0.49.0" <<<"$out_inst"
    grep -q "0.57.0" <<<"$out_inst"
    grep -q "atlasctl install desktop/hyprland" <<<"$out_inst"
    _hypr_configs_match
    grep -qxF state=installed "$(_hypr_marker)"
    HYPR_VERSION=0.57.2; export HYPR_VERSION
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    if ! module::check >/dev/null 2>&1; then exit 1; fi
    if ! module::verify >/dev/null 2>&1; then exit 1; fi
  '

assert_status "missing compositor after install makes check and verify fail with guidance" 0 \
  bash -c "$PRE"$'\n''
    HYPR_PRESENT=1 HYPR_VERSION=0.57.2; export HYPR_PRESENT HYPR_VERSION
    if ! module::install >/dev/null 2>&1; then exit 1; fi
    HYPR_PRESENT=0; export HYPR_PRESENT
    if out_chk="$(module::check 2>&1)"; then exit 9; fi
    grep -q "not installed" <<<"$out_chk"
    grep -q "0.57.0" <<<"$out_chk"
    if out_vfy="$(module::verify 2>&1)"; then exit 9; fi
    grep -q "not installed" <<<"$out_vfy"
    grep -q "0.57.0" <<<"$out_vfy"
  '

# --- wallpapers resolve for whoever installs ------------------------------
assert_status "deployed wallpaper paths point inside the installing user's HOME" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; for f in hyprpaper.conf hyprlock.conf; do p=\$(sed -n 's/^[[:space:]]*path[[:space:]]*=[[:space:]]*//p' \"\$XDG_CONFIG_HOME/hypr/\$f\" | head -n1); case \"\$p\" in '~/'*) p=\"\$HOME/\${p#'~/'}\" ;; esac; _hypr_wallpaper_files | grep -qxF \"\$p\" || exit 1; done"

assert_status "hyprland remove detaches configs but leaves packages" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1 && module::remove >/dev/null 2>&1 && grep -qxF state=detached \"\$(_hypr_marker)\" && [ ! -e \"\$XDG_CONFIG_HOME/hypr\" ] && ! grep -q 'dnf history undo' \"\$DNF_LOG\" && ! grep -qi 'remove' \"\$DNF_LOG\""

assert_status "hyprland remove is idempotent" 0 \
  bash -c "$PRE; HYPR_PRESENT=1; export HYPR_PRESENT; module::install >/dev/null 2>&1; module::remove >/dev/null 2>&1; module::remove"

assert_status "hyprland backup is a documented no-op" 0 bash -c "$PRE; module::backup"
assert_status "hyprland restore is a documented no-op" 0 bash -c "$PRE; module::restore"

# --- regression (4): untagged f8ac543 Lua install with user hyprland.conf -----
assert_status "untagged installed marker with non-shipped user hyprland.conf preserves kitty, watcher, and backup" 0 \
  env PRE="$PRE" bash -c "$PRE"$'\n''
    HYPR_PRESENT=1; export HYPR_PRESENT
    seed_legacy
    seed_watcher
    printf "user-custom-hyprland-conf\n" > "$XDG_CONFIG_HOME/hypr/hyprland.conf"
    mkdir -p "$XDG_CONFIG_HOME/kitty.atlas-bak"
    printf "user-kitty-bak\n" > "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"

    (
      if ! module::install >/dev/null 2>&1; then exit 1; fi
      if ! module::verify >/dev/null 2>&1; then exit 1; fi
    )
    _hypr_marker_load
    [ "$_HYPR_STATE" = installed ] && [ "$_HYPR_CONFIG" = lua ]
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    grep -qxF user-kitty-bak "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    cmp -s "$FX/watcher/atlas-hypr-check.sh" "$HOME/.local/bin/atlas-hypr-check.sh"
    cmp -s "$FX/watcher/atlas-hypr-check.service" "$UNITS/atlas-hypr-check.service"
    cmp -s "$FX/watcher/atlas-hypr-check.timer" "$UNITS/atlas-hypr-check.timer"
    ! grep -q "^systemctl" "$DNF_LOG"

    # Also verify update and detach routes on an untagged non-shipped conf
    rm -rf "$XDG_CONFIG_HOME/hypr"
    mkdir -p "$XDG_CONFIG_HOME/hypr"
    printf "another-user-conf\n" > "$XDG_CONFIG_HOME/hypr/hyprland.conf"
    _hypr_marker_write installed
    (
      if ! module::update >/dev/null 2>&1; then exit 1; fi
    )
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    grep -qxF user-kitty-bak "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    cmp -s "$FX/watcher/atlas-hypr-check.sh" "$HOME/.local/bin/atlas-hypr-check.sh"

    rm -rf "$XDG_CONFIG_HOME/hypr"
    mkdir -p "$XDG_CONFIG_HOME/hypr"
    printf "detach-user-conf\n" > "$XDG_CONFIG_HOME/hypr/hyprland.conf"
    _hypr_marker_write installed
    (
      if ! module::remove >/dev/null 2>&1; then exit 1; fi
    )
    grep -qxF detach-user-conf "$XDG_CONFIG_HOME/hypr/hyprland.conf"
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    grep -qxF user-kitty-bak "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    cmp -s "$FX/watcher/atlas-hypr-check.sh" "$HOME/.local/bin/atlas-hypr-check.sh"
    ! grep -q "^systemctl" "$DNF_LOG"
  '

assert_status "untagged installed marker rejects symlinked or lua-coexisting hyprland.conf as legacy" 0 \
  env PRE="$PRE" bash -c "$PRE"$'\n''
    HYPR_PRESENT=1; export HYPR_PRESENT
    seed_legacy
    seed_watcher
    rm -f "$XDG_CONFIG_HOME/hypr/hyprland.conf"
    ln -s "$FX/hypr/hyprland.conf" "$XDG_CONFIG_HOME/hypr/hyprland.conf"
    mkdir -p "$XDG_CONFIG_HOME/kitty.atlas-bak"
    printf "symlink-bak\n" > "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    (
      if ! module::install >/dev/null 2>&1; then exit 1; fi
    )
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    grep -qxF symlink-bak "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    cmp -s "$FX/watcher/atlas-hypr-check.sh" "$HOME/.local/bin/atlas-hypr-check.sh"
  '

# --- regression (5): durable Kitty ownership release across interrupted migration / detach ---
assert_status "install survives final marker failure after restoring identical user kitty and succeeds on fresh retry" 0 \
  env PRE="$PRE" bash -c "$PRE"$'\n''
    HYPR_PRESENT=1; export HYPR_PRESENT
    seed_legacy
    seed_watcher
    mkdir -p "$XDG_CONFIG_HOME/kitty.atlas-bak"
    cp -a "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"

    if (
      orig_mw="$(declare -f _hypr_marker_write)"
      eval "_hypr_orig_marker_write${orig_mw#_hypr_marker_write}"
      _hypr_marker_write() {
        if [ "$1" = installed ] && [ "${2:-}" = lua ]; then return 1; fi
        _hypr_orig_marker_write "$@"
      }
      module::install >/dev/null 2>&1
    ); then
      exit 9
    fi

    # Kitty backup was restored (exact byte match to shipped file) and marker recorded release
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    [ ! -e "$XDG_CONFIG_HOME/kitty.atlas-bak" ]
    _hypr_marker_load
    [ "$_HYPR_STATE" = installed ] && [ "$_HYPR_CONFIG" = legacy-restoring ]
    if ( module::check >/dev/null 2>&1 ); then exit 9; fi
    if ( module::verify >/dev/null 2>&1 ); then exit 9; fi

    # Fresh-process retry in subshell must rerun in restore-only mode and NEVER delete restored kitty
    (
      _hypr_marker_load
      if ! module::install >/dev/null 2>&1; then exit 1; fi
      if ! module::check >/dev/null 2>&1; then exit 1; fi
      if ! module::verify >/dev/null 2>&1; then exit 1; fi
    )
    _hypr_marker_load
    [ "$_HYPR_STATE" = installed ] && [ "$_HYPR_CONFIG" = lua ]
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    [ ! -e "$XDG_CONFIG_HOME/kitty.atlas-bak" ]
    [ ! -e "$HOME/.local/bin/atlas-hypr-check.sh" ]
  '

assert_status "update and detach survive final marker or cleanup failures without losing identical kitty backup" 0 \
  env PRE="$PRE" bash -c "$PRE"$'\n''
    HYPR_PRESENT=1; export HYPR_PRESENT
    seed_legacy
    seed_watcher
    mkdir -p "$XDG_CONFIG_HOME/kitty.atlas-bak"
    cp -a "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"

    # 1) Watcher removal failure happens before releasing kitty ownership; backup stays intact
    if (
      _hypr_retire_legacy_watcher() { return 1; }
      module::update >/dev/null 2>&1
    ); then
      exit 9
    fi
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"
    _hypr_marker_load
    [ "$_HYPR_STATE" = installed ] && [ "$_HYPR_CONFIG" = legacy ]

    # 2) Marker-write failure when recording legacy-restoring aborts before moving kitty.atlas-bak
    if (
      orig_mw="$(declare -f _hypr_marker_write)"
      eval "_hypr_orig_marker_write${orig_mw#_hypr_marker_write}"
      _hypr_marker_write() {
        if [ "${2:-}" = legacy-restoring ]; then return 1; fi
        _hypr_orig_marker_write "$@"
      }
      module::update >/dev/null 2>&1
    ); then
      exit 9
    fi
    [ ! -e "$XDG_CONFIG_HOME/kitty" ]
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"

    # 3) Update succeeds until final lua marker write fails after restore; fresh update retry preserves kitty
    if (
      orig_mw="$(declare -f _hypr_marker_write)"
      eval "_hypr_orig_marker_write${orig_mw#_hypr_marker_write}"
      _hypr_marker_write() {
        if [ "$1" = installed ] && [ "${2:-}" = lua ]; then return 1; fi
        _hypr_orig_marker_write "$@"
      }
      module::update >/dev/null 2>&1
    ); then
      exit 9
    fi
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    [ ! -e "$XDG_CONFIG_HOME/kitty.atlas-bak" ]
    (
      if ! module::update >/dev/null 2>&1; then exit 1; fi
      if ! module::verify >/dev/null 2>&1; then exit 1; fi
    )
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
  '

assert_status "detach propagates legacy cleanup failure and preserves identical restored kitty across detached write failure" 0 \
  env PRE="$PRE" bash -c "$PRE"$'\n''
    HYPR_PRESENT=1; export HYPR_PRESENT
    seed_legacy
    seed_watcher
    mkdir -p "$XDG_CONFIG_HOME/kitty.atlas-bak"
    cp -a "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"

    # Cleanup failure on detach must propagate (non-zero) and leave state retryable
    if (
      _hypr_retire_legacy_watcher() { return 1; }
      module::remove >/dev/null 2>&1
    ); then
      exit 9
    fi
    _hypr_marker_load
    [ "$_HYPR_STATE" = detaching ] && [ "$_HYPR_CONFIG" = legacy ]
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty.atlas-bak/kitty.conf"

    # Failure to write detached marker after restoring identical kitty preserves restored kitty on retry
    if (
      orig_mw="$(declare -f _hypr_marker_write)"
      eval "_hypr_orig_marker_write${orig_mw#_hypr_marker_write}"
      _hypr_marker_write() {
        if [ "$1" = detached ]; then return 1; fi
        _hypr_orig_marker_write "$@"
      }
      module::remove >/dev/null 2>&1
    ); then
      exit 9
    fi
    _hypr_marker_load
    [ "$_HYPR_STATE" = restoring ] && [ "$_HYPR_CONFIG" = legacy ]
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    [ ! -e "$XDG_CONFIG_HOME/kitty.atlas-bak" ]

    (
      if ! module::remove >/dev/null 2>&1; then exit 1; fi
    )
    _hypr_marker_load
    [ "$_HYPR_STATE" = detached ] && [ "$_HYPR_CONFIG" = lua ]
    cmp -s "$FX/kitty/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    [ ! -e "$HOME/.local/bin/atlas-hypr-check.sh" ]
  '

assert_status "extra empty dir and symlink in otherwise matching tree backed up on fresh install" 0 bash -c "$PRE"$'\n''
set -e
src="$(_hypr_cfg_src waybar)"
mkdir -p "$XDG_CONFIG_HOME"
cp -a "$src" "$XDG_CONFIG_HOME/waybar"
mkdir "$XDG_CONFIG_HOME/waybar/user-empty-dir"
ln -s nowhere "$XDG_CONFIG_HOME/waybar/user-link"
! _hypr_tree_matches_src waybar
HYPR_PRESENT=1
export HYPR_PRESENT
module::install
bak="$XDG_CONFIG_HOME/waybar.atlas-bak"
[ -d "$bak/user-empty-dir" ]
[ -L "$bak/user-link" ]
[ "$(readlink "$bak/user-link")" = "nowhere" ]
[ ! -e "$XDG_CONFIG_HOME/waybar/user-empty-dir" ]
[ ! -L "$XDG_CONFIG_HOME/waybar/user-link" ]
_hypr_tree_matches_src waybar
diff -qr --no-dereference -- "$src" "$XDG_CONFIG_HOME/waybar"
'

assert_status "top-level symlink to matching tree is rejected by matcher and backed up as symlink" 0 bash -c "$PRE"$'\n''
set -e
src="$(_hypr_cfg_src mako)"
mkdir -p "$XDG_CONFIG_HOME" "$HOME/custom-mako"
cp -a "$src/." "$HOME/custom-mako/"
ln -s "$HOME/custom-mako" "$XDG_CONFIG_HOME/mako"
! _hypr_tree_matches_src mako
HYPR_PRESENT=1
export HYPR_PRESENT
module::install
bak="$XDG_CONFIG_HOME/mako.atlas-bak"
[ -L "$bak" ]
[ "$(readlink "$bak")" = "$HOME/custom-mako" ]
diff -qr --no-dereference -- "$src" "$HOME/custom-mako"
[ ! -L "$XDG_CONFIG_HOME/mako" ]
[ -d "$XDG_CONFIG_HOME/mako" ]
_hypr_tree_matches_src mako
diff -qr --no-dereference -- "$src" "$XDG_CONFIG_HOME/mako"
'

assert_status "untagged Lua release with copied old shipped configs and ordinary Fedora Aquamarine preserves matching user Kitty and watcher files" 0 \
  bash -c "$PRE; seed_legacy; seed_watcher; export LEGACY_PKG=0 HYPR_PRESENT=1; module::install; [ -d \"\$XDG_CONFIG_HOME/kitty\" ] && [ -f \"\$HOME/.local/bin/atlas-hypr-check.sh\" ] && [ -f \"\$UNITS/atlas-hypr-check.service\" ] && [ -f \"\$UNITS/atlas-hypr-check.timer\" ]"

assert_status "legacy remove resumes waybar backup restoration across marker write failure" 0 bash -c "$PRE
seed_legacy
cp -a \"\$XDG_CONFIG_HOME/waybar\" \"\$XDG_CONFIG_HOME/waybar.atlas-bak\"
bak_inode=\$(stat -c %i \"\$XDG_CONFIG_HOME/waybar.atlas-bak\")
if (
  eval \"\$(declare -f _hypr_marker_write | sed '1s/_hypr_marker_write/_orig_hypr_marker_write/')\"
  _hypr_marker_write() {
    [[ \"\$1\" == \"detached\" ]] && return 1
    _orig_hypr_marker_write \"\$@\"
  }
  module::remove
); then exit 1; fi
[[ \"\$(stat -c %i \"\$XDG_CONFIG_HOME/waybar\")\" == \"\$bak_inode\" ]] || exit 1
if module::install; then exit 1; fi
if module::update; then exit 1; fi
if module::verify; then exit 1; fi
if module::check; then exit 1; fi
module::remove
[[ \"\$(stat -c %i \"\$XDG_CONFIG_HOME/waybar\")\" == \"\$bak_inode\" ]] || exit 1
[[ ! -e \"\$XDG_CONFIG_HOME/waybar.atlas-bak\" ]] || exit 1
grep -qx 'state=detached' \"\$(_hypr_marker)\"
"

assert_status "legacy remove restores hypr backup sentinel and marks detached" 0 bash -c "$PRE
seed_legacy
mkdir -p \"\$XDG_CONFIG_HOME/hypr.atlas-bak\"
printf 'custom\n' > \"\$XDG_CONFIG_HOME/hypr.atlas-bak/mine\"
module::remove
[[ -f \"\$XDG_CONFIG_HOME/hypr/mine\" ]] || exit 1
[[ \"\$(cat \"\$XDG_CONFIG_HOME/hypr/mine\")\" == \"custom\" ]] || exit 1
[[ ! -e \"\$XDG_CONFIG_HOME/hypr.atlas-bak\" ]] || exit 1
grep -qx 'state=detached' \"\$(_hypr_marker)\"
"
