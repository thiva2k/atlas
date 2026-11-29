#!/usr/bin/env bash
# desktop/hyprland — the B&W Atlas Hyprland session (Hyprland 0.57+, Lua config),
# installed from COPR sdegler/hyprland. Owns: the COPR intent, the hypr* package
# set, the four ~/.config trees, and the wallpaper bake. Does NOT own user config or
# uninstall packages on remove (detach only; package rollback is dnf history undo).
MODULE_NAME="hyprland"
MODULE_DESCRIPTION="Atlas Hyprland desktop: sdegler/hyprland COPR + hypr stack + B&W configs."
# Terminal is Ghostty (launched, not managed here — development/ghostty owns it).
MODULE_DEPENDS=()

_HYPR_MODULE_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_HYPR_CONFIG_TREES="hypr waybar wofi mako"
_HYPR_PACKAGES="hyprland xdg-desktop-portal-hyprland hyprlock hypridle hyprpaper hyprpolkitagent waybar wofi mako grim slurp brightnessctl playerctl"
_HYPR_COPR="sdegler/hyprland"
_HYPR_REPO_ID="copr:copr.fedorainfracloud.org:sdegler:hyprland"

_hypr_marker() { printf '%s\n' "${ATLAS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/atlas}/installed/desktop-hyprland"; }
_hypr_repo_file() { printf '%s\n' "/etc/yum.repos.d/_${_HYPR_REPO_ID}.repo"; }
_hypr_cfg_src() { printf '%s\n' "$_HYPR_MODULE_DIR/config/$1"; }
_hypr_cfg_dst() { printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/$1"; }
_hypr_run_privileged() { if os::is_root; then "$@"; else sudo "$@"; fi; }
_hypr_hyprland_present() { os::has_cmd Hyprland || rpm -q hyprland >/dev/null 2>&1; }
_hypr_bake_wallpapers() { bash "$_HYPR_MODULE_DIR/assets/generate.sh" >/dev/null 2>&1 || log::warn "wallpaper bake skipped"; }
_hypr_wallpaper_files() { printf '%s\n%s\n' "$HOME/.local/share/backgrounds/atlas/atlas-lock-bg.png" "$HOME/.local/share/backgrounds/atlas/atlas-wall-bw.png"; }
_hypr_verify_wallpapers() { local f; while IFS= read -r f; do [ -s "$f" ] || log::warn "wallpaper missing after bake: $f"; done < <(_hypr_wallpaper_files); return 0; }
_hypr_reverse_wallpapers() { local f; while IFS= read -r f; do rm -f "$f" 2>/dev/null || true; done < <(_hypr_wallpaper_files); }
_hypr_is_fedora44() {
  [ -r /etc/os-release ] || return 1
  local ID="" VERSION_ID=""
  . /etc/os-release 2>/dev/null || return 1
  [ "$ID" = fedora ] && [ "$VERSION_ID" = 44 ]
}
_hypr_rehearse_additive() {  # abort if the resolved transaction removes/downgrades anything
  local out
  # shellcheck disable=SC2086
  out="$(_hypr_run_privileged dnf install --assumeno $_HYPR_PACKAGES 2>&1 || true)"
  if printf '%s\n' "$out" | grep -qiE '(^|[[:space:]])(Removing|Erasing|Obsoleting|Downgrading)([[:space:]]|:)'; then
    log::error "refusing install: resolved transaction is not additive (would remove/downgrade packages)"
    return 1
  fi
  return 0
}
_hypr_txn_file() { printf '%s\n' "${ATLAS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/atlas}/hypr-install-txn"; }
_hypr_record_txn() {  # best-effort: capture our just-run transaction id so remove/TTY can undo it
  local id txn; txn="$(_hypr_txn_file)"
  id="$(_hypr_run_privileged dnf history list 2>/dev/null | awk '$1 ~ /^[0-9]+$/ {print $1; exit}')"
  [ -n "$id" ] || { log::warn "could not record dnf transaction id; rollback stays manual"; return 0; }
  mkdir -p "$(dirname "$txn")" 2>/dev/null || true
  printf '%s\n' "$id" > "$txn" 2>/dev/null || log::warn "could not write $txn"
}

# The pre-0.57 install shipped a "supersession watcher" user timer for the local
# aquamarine rebuild. It is obsolete; remove only ever cleans up what that shipped.
_hypr_undeploy_legacy_watcher() {
  local units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
  systemctl --user disable --now atlas-hypr-check.timer >/dev/null 2>&1 || true
  rm -f "$HOME/.local/bin/atlas-hypr-check.sh" "$units/atlas-hypr-check.service" "$units/atlas-hypr-check.timer" || true
  systemctl --user daemon-reload >/dev/null 2>&1 || true
}

_hypr_dnf_copr_available() {
  command -v dnf >/dev/null 2>&1 || return 1
  dnf copr --help >/dev/null 2>&1
}

_hypr_repo_ok() {
  local repo; repo="$(_hypr_repo_file)"
  [ -f "$repo" ] || return 1
  grep -qxF "[$_HYPR_REPO_ID]" "$repo" || return 1
  grep -qxF "enabled=1" "$repo" || return 1
  grep -qxF "gpgcheck=1" "$repo" || { log::error "Hyprland COPR repo must keep gpgcheck=1"; return 1; }
}

_hypr_enable_copr() {
  if _hypr_repo_ok >/dev/null 2>&1; then
    log::info "Hyprland COPR repository already enabled"
    return 0
  fi
  if ! _hypr_dnf_copr_available; then
    os::dnf_install dnf-plugins-core || { log::error "cannot install dnf COPR support"; return 1; }
  fi
  _hypr_run_privileged dnf -y copr enable "$_HYPR_COPR" || { log::error "cannot enable COPR $_HYPR_COPR"; return 1; }
  _hypr_repo_ok || { log::error "COPR $_HYPR_COPR did not enable cleanly"; return 1; }
  log::info "enabled Hyprland COPR repository: $_HYPR_COPR"
}

# Install the hypr stack from the COPR in one dnf transaction.
_hypr_dnf_install() {
  # shellcheck disable=SC2086
  _hypr_run_privileged dnf install -y $_HYPR_PACKAGES
}

# --- directory manifest (drift detection over all four trees) ---------------
_hypr_manifest_src() { local d; for d in $_HYPR_CONFIG_TREES; do (cd "$(_hypr_cfg_src "$d")" 2>/dev/null && find . -type f -print | sort | xargs -r sha256sum | sed "s#\$# [$d]#"); done; }
_hypr_manifest_dst() { local d; for d in $_HYPR_CONFIG_TREES; do (cd "$(_hypr_cfg_dst "$d")" 2>/dev/null && find . -type f -print | sort | xargs -r sha256sum | sed "s#\$# [$d]#"); done; }
_hypr_configs_match() { [ "$(_hypr_manifest_src)" = "$(_hypr_manifest_dst)" ]; }

_hypr_tree_matches_src() {  # true iff the deployed tree byte-matches our source
  local d="$1" s c
  s="$(cd "$(_hypr_cfg_src "$d")" 2>/dev/null && find . -type f -print | sort | xargs -r sha256sum)"
  c="$(cd "$(_hypr_cfg_dst "$d")" 2>/dev/null && find . -type f -print | sort | xargs -r sha256sum)"
  [ "$s" = "$c" ]
}

_hypr_deploy_configs() {
  # $1: first-adoption flag. Back up pre-existing UNMANAGED content whenever the module
  # is not yet in a settled `installed` state (absent/detached/installing) — so a first
  # install AND a retry after a failed first install both protect user data. Once the
  # marker reads `installed`, update/reinstall just refresh Atlas-owned files (no backup),
  # so a later Atlas config change is never mistaken for user data.
  local first="${1:-0}" d src dst
  for d in $_HYPR_CONFIG_TREES; do
    src="$(_hypr_cfg_src "$d")"; dst="$(_hypr_cfg_dst "$d")"
    [ -d "$src" ] || { log::error "missing staged config: $src"; return 1; }
    mkdir -p "$(dirname "$dst")" || return 1
    if [ "$first" = 1 ] && [ -e "$dst" ] && ! _hypr_tree_matches_src "$d"; then
      if [ -e "${dst}.atlas-bak" ]; then
        log::error "unmanaged $dst present and ${dst}.atlas-bak already exists; refusing to clobber user data"
        return 1
      fi
      mv "$dst" "${dst}.atlas-bak" || return 1
      log::warn "backed up existing $dst -> ${dst}.atlas-bak"
    else
      rm -rf "$dst" || return 1
    fi
    cp -a "$src" "$dst" || return 1
  done
}

# --- marker (schema + state machine, atomic writes; ghostty pattern) --------
_hypr_marker_load() {  # sets _HYPR_STATE to absent|installing|installed|detached
  _HYPR_STATE=absent
  local m; m="$(_hypr_marker)"; [ -e "$m" ] || return 0
  [ -f "$m" ] && [ ! -L "$m" ] && [ -r "$m" ] || { log::error "hyprland marker not a readable file"; return 1; }
  [ "$(stat -c '%a' "$m" 2>/dev/null)" = 600 ] || { log::error "hyprland marker mode must be 600"; return 1; }
  local line s=0 t=0 val
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"; case "$line" in ""|\#*) continue ;; esac
    case "$line" in
      schema=1) s=1 ;;
      state=*) val="${line#state=}"; case "$val" in installing|installed|detached) _HYPR_STATE="$val" ;; *) return 1 ;; esac; t=1 ;;
      *) return 1 ;;
    esac
  done < "$m"
  [ "$s" -eq 1 ] && [ "$t" -eq 1 ]
}
_hypr_marker_write() {
  local state="$1" m dir tmp; m="$(_hypr_marker)"; dir="$(dirname "$m")"
  mkdir -p "$dir" || return 1; chmod 700 "$dir" || return 1
  tmp="$(mktemp "$dir/.desktop-hyprland.XXXXXX")" || return 1
  { printf 'schema=1\nstate=%s\n' "$state"; } > "$tmp" || { rm -f "$tmp"; return 1; }
  chmod 600 "$tmp" || { rm -f "$tmp"; return 1; }
  mv -f "$tmp" "$m" || { rm -f "$tmp"; return 1; }
}

module::check() {
  _hypr_marker_load || return 1
  [ "$_HYPR_STATE" = installed ] || return 1
  _hypr_hyprland_present || return 1
  _hypr_configs_match || return 1
}

module::install() {
  _hypr_is_fedora44 || { log::error "hyprland module supports Fedora 44 only"; return 1; }
  if module::check >/dev/null 2>&1; then
    log::info "Atlas Hyprland already installed and healthy; nothing to do"
    return 0
  fi
  _hypr_marker_load || return 1
  # Treat an interrupted install (state=installing, e.g. a failed source build left it
  # mid-flight) as first-adoption too: the retry must still back up pre-existing user
  # config rather than rm -rf it. Only a settled `installed` marker means Atlas owns the
  # trees and deploy may refresh them without a backup.
  local _first=0; case "$_HYPR_STATE" in absent|detached|installing) _first=1 ;; esac
  _hypr_marker_write installing || return 1
  _hypr_enable_copr || { log::error "aborting: Hyprland COPR unavailable"; return 1; }
  _hypr_rehearse_additive || { log::error "aborting: non-additive transaction"; return 1; }
  _hypr_dnf_install || { log::error "hyprland package install failed"; return 1; }
  _hypr_record_txn
  _hypr_deploy_configs "$_first" || return 1
  _hypr_bake_wallpapers || true
  _hypr_verify_wallpapers
  _hypr_configs_match || return 1
  _hypr_marker_write installed || return 1
  log::info "Atlas Hyprland is installed; pick it at the login screen"
}

module::verify() {
  _hypr_marker_load || return 1
  case "$_HYPR_STATE" in
    absent|detached) return 0 ;;
    installing) log::error "hyprland install incomplete; rerun install"; return 1 ;;
  esac
  _hypr_configs_match || { log::error "hyprland managed config has drifted"; return 1; }
  log::info "Atlas Hyprland config is healthy"
}

module::update() {
  _hypr_marker_load || return 1
  case "$_HYPR_STATE" in
    absent|detached) return 0 ;;
    installing) log::error "hyprland install incomplete; rerun install"; return 1 ;;
  esac
  _hypr_deploy_configs || return 1
  _hypr_marker_write installed || return 1
  _hypr_configs_match
}

module::remove() {  # detach: drop Atlas-owned configs; leave packages (rollback = dnf history undo)
  _hypr_marker_load || return 1
  case "$_HYPR_STATE" in absent|detached) return 0 ;; esac
  local d txn dst
  for d in $_HYPR_CONFIG_TREES; do
    dst="$(_hypr_cfg_dst "$d")"
    if _hypr_tree_matches_src "$d"; then
      rm -rf "$dst" || return 1
    else
      log::warn "leaving drifted/unmanaged $dst in place (not Atlas-managed)"
    fi
    if [ -e "${dst}.atlas-bak" ] && [ ! -e "$dst" ]; then
      mv "${dst}.atlas-bak" "$dst" 2>/dev/null && log::info "restored ${dst}.atlas-bak -> $dst" || true
    fi
  done
  _hypr_undeploy_legacy_watcher
  _hypr_reverse_wallpapers
  _hypr_marker_write detached || return 1
  txn="$(_hypr_txn_file)"
  if [ -f "$txn" ]; then
    log::info "detached Hyprland configs; packages remain — roll them back with: sudo dnf history undo $(cat "$txn")"
  else
    log::info "detached Hyprland configs; packages remain — to roll them back, find the hyprland install in 'sudo dnf history' and run 'sudo dnf history undo <id>'"
  fi
}

module::backup() { log::info "nothing to back up: desktop/hyprland is reconstructable"; }
module::restore() { log::info "nothing to restore: reinstall desktop/hyprland"; }
