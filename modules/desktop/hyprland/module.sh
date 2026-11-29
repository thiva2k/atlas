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
# hyprland.lua needs the Lua config API, which arrived in Hyprland 0.57.
_HYPR_MIN_VERSION="0.57.0"

_hypr_marker() { printf '%s\n' "${ATLAS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/atlas}/installed/desktop-hyprland"; }
_hypr_repo_file() { printf '%s\n' "/etc/yum.repos.d/_${_HYPR_REPO_ID}.repo"; }
_hypr_cfg_src() { printf '%s\n' "$_HYPR_MODULE_DIR/config/$1"; }
_hypr_cfg_dst() { printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/$1"; }
_hypr_run_privileged() { if os::is_root; then "$@"; else sudo "$@"; fi; }
_hypr_hyprland_present() { os::has_cmd Hyprland || rpm -q hyprland >/dev/null 2>&1; }
_hypr_compositor_version() { rpm -q --qf '%{VERSION}\n' hyprland 2>/dev/null; }
_hypr_compositor_ok() {  # installed Hyprland is present and new enough to read hyprland.lua
  _hypr_hyprland_present || return 1
  local v cmp_v; v="$(_hypr_compositor_version 2>/dev/null)" || return 1
  [[ $v =~ ^[0-9]+\.[0-9]+ ]] || return 1
  cmp_v="$v"
  if [[ $cmp_v =~ ^[0-9]+\.[0-9]+$ ]]; then cmp_v="${cmp_v}.0"; fi
  [ "$(printf '%s\n%s\n' "$_HYPR_MIN_VERSION" "$cmp_v" | LC_ALL=C sort -V | head -n1)" = "$_HYPR_MIN_VERSION" ]
}
_hypr_compositor_label() {
  local v=""
  if _hypr_hyprland_present && v="$(_hypr_compositor_version 2>/dev/null)" && [[ $v =~ ^[0-9]+\.[0-9]+ ]]; then
    printf '%s\n' "$v"
  else
    printf 'not installed\n'
  fi
}
_hypr_require_compositor() {
  if _hypr_compositor_ok; then return 0; fi
  log::error "Hyprland is $(_hypr_compositor_label); the Atlas config needs $_HYPR_MIN_VERSION+ (Lua)."
  log::error "upgrade it, then rerun: sudo dnf upgrade --refresh hyprland aquamarine && ./atlasctl install desktop/hyprland"
  return 1
}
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

# --- migration from the pre-0.57 release ------------------------------------
# That release also deployed a kitty tree and a "supersession watcher" user timer.
# Atlas retires them only when they byte-match a version it shipped (sha256 of
# every committed revision); anything edited is left alone and reported.
_HYPR_LEGACY_HYPR_SHA="da6a6ead54bbc304313dfde81971acc9b21ef35e8de62e837198629b0631d50a"
_HYPR_LEGACY_KITTY_SHA="1d3f97bfd21e2b8ed14e2c46cf150ae68c960c8ffac1014da3a5da0edd2fc94d 56aa5577568071bbb3cf10aee6c9ab9bc26c1f79689a14cc0cbf101575be63c2 a72e9ecc035f1c112269ea8a266c409c259dba2ebf21301fd13a8a984bfe6aa0 c7eb9788c0adcad3b7fb44fc785ee81b693d01c6aba2f7523169f223c125ab82"
_HYPR_LEGACY_WATCHER_SHA="09b9ff4efee5838b565763a45f7c9c3bf94ed92ebc93d3e6b4ea7cdced9cc010 34c711fa638e6d59560f9afe486e269c79bad25b3a70797be5441bfcc8d734fb 4104628b8d0a909fb6c7d8e32cdd29b9c5bc009549b523cfcc0e59c06b125f91 bc66a5320475696e334bbb87fed73cb48e18700e08b93db428e223898fb829ab c40d47cff9c496b2a5e5fef8f01949444d8a3d1467db3e3b56641ee981b55737 d260cd431fe15df129cabbd464f3c077e856a7de223465cbd11d41c6d202bfdd e340e26823e5b70b5eb0db08abf70fc4c9e2f3a854f4ade2e33e96f294e45421"
_HYPR_LEGACY_SERVICE_SHA="b6f36daffdf8b27e56097f13ea0ad9de0b7579ab8e43780b9c375b7f758491db ce1f76c73614ff09c1c52275f779b5eda4ab94314b5bca0fa37d59a4f579ffe5"
_HYPR_LEGACY_TIMER_SHA="2a34003b7c401876cdbcc6879cedc559f8c16dd669a3cbd4b708950b2d83a38c db8193a15a2c9d7554b54048d167d06e44430ebd7d7b31bf9dacc796a1d9ecd2"

_hypr_systemctl_user() { systemctl --user "$@"; }
_hypr_sha_in() {  # $1 is a regular file whose sha256 is in the list $2
  local h; [ -f "$1" ] && [ ! -L "$1" ] || return 1
  h="$(sha256sum "$1" 2>/dev/null | awk '{print $1}')"
  case " $2 " in *" $h "*) return 0 ;; esac
  return 1
}

_hypr_retire_owned_kitty() {
  local d bak; d="$(_hypr_cfg_dst kitty)"; bak="${d}.atlas-bak"
  if [ -e "$d" ] || [ -L "$d" ]; then
    if [ -d "$d" ] && [ ! -L "$d" ] && [ "$(cd "$d" && find . -mindepth 1 -print)" = "./kitty.conf" ] &&
       _hypr_sha_in "$d/kitty.conf" "$_HYPR_LEGACY_KITTY_SHA"; then
      rm -rf "$d" || return 1
      log::info "retired the old Atlas kitty config ($d)"
    else
      if [ -e "$bak" ] || [ -L "$bak" ]; then
        log::warn "left $d in place (changed since Atlas installed it); your original kitty config is saved at $bak"
      fi
      return 0
    fi
  fi
  return 0
}

_hypr_restore_kitty_only() {
  local d bak; d="$(_hypr_cfg_dst kitty)"; bak="${d}.atlas-bak"
  if { [ -e "$bak" ] || [ -L "$bak" ]; } && [ ! -e "$d" ] && [ ! -L "$d" ]; then
    mv "$bak" "$d" || return 1
    log::info "restored your kitty config: $bak -> $d"
  fi
  return 0
}

_hypr_retire_legacy_watcher() {
  local units bin svc tmr f present=0
  units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
  bin="$HOME/.local/bin/atlas-hypr-check.sh"; svc="$units/atlas-hypr-check.service"; tmr="$units/atlas-hypr-check.timer"
  for f in "$bin" "$svc" "$tmr"; do { [ -e "$f" ] || [ -L "$f" ]; } && present=1; done
  [ "$present" = 1 ] || return 0
  # all-or-nothing: retire only if every file still present is an exact shipped copy
  { [ ! -e "$bin" ] && [ ! -L "$bin" ]; } || _hypr_sha_in "$bin" "$_HYPR_LEGACY_WATCHER_SHA" || { log::warn "left the old Hyprland watcher in place: $bin was changed"; return 0; }
  { [ ! -e "$svc" ] && [ ! -L "$svc" ]; } || _hypr_sha_in "$svc" "$_HYPR_LEGACY_SERVICE_SHA" || { log::warn "left the old Hyprland watcher in place: $svc was changed"; return 0; }
  { [ ! -e "$tmr" ] && [ ! -L "$tmr" ]; } || _hypr_sha_in "$tmr" "$_HYPR_LEGACY_TIMER_SHA" || { log::warn "left the old Hyprland watcher in place: $tmr was changed"; return 0; }
  _hypr_systemctl_user disable --now atlas-hypr-check.timer >/dev/null 2>&1 || true
  rm -f "$bin" "$svc" "$tmr" || return 1
  _hypr_systemctl_user daemon-reload >/dev/null 2>&1 || true
  log::info "retired the obsolete Hyprland supersession watcher"
}

_hypr_migrate_legacy() {
  local mode="$1"
  if [ "$mode" = legacy ]; then
    _hypr_retire_legacy_watcher || return 1
    _hypr_retire_owned_kitty || return 1
    _hypr_marker_write installed legacy-restoring || return 1
  fi
  _hypr_restore_kitty_only
}
_hypr_legacy_package_present() {
  local vr
  vr="$(rpm -q --qf '%{VERSION}-%{RELEASE}' aquamarine 2>/dev/null)" || return 1
  [ "$vr" = "0.9.5-2.fc44.atlas1" ]
}
_hypr_whole_legacy_tree_matches() {
  local h entry count=0
  h="$(_hypr_cfg_dst hypr)"
  [ -d "$h" ] && [ ! -L "$h" ] || return 1
  while IFS= read -r -d '' entry; do
    count=$((count + 1))
    case "${entry#"$h/"}" in
      hypridle.conf|hyprland.conf|hyprlock.conf|hyprpaper.conf) ;;
      *) return 1 ;;
    esac
  done < <(find "$h" -mindepth 1 -maxdepth 1 -print0 2>/dev/null || printf 'x\0')
  [ "$count" -eq 4 ] || return 1
  _hypr_sha_in "$h/hypridle.conf" "8333dc029ad8d9ccac79ad33cfdf3ede4136ac4c1da57eccb816f952918c7647" &&
    _hypr_sha_in "$h/hyprland.conf" "$_HYPR_LEGACY_HYPR_SHA" &&
    _hypr_sha_in "$h/hyprlock.conf" "26895a1d1f66c1c1311f53ee2c038abe171eef85959bf7b5938647b8ddda0f49" &&
    _hypr_sha_in "$h/hyprpaper.conf" "795c3b76721c920e0c39d02d349660a8aba7afefa8d391d11939818236385719"
}
# Legacy retirement/restore runs ONLY with proven lifecycle provenance: an already-settled
# Atlas-managed install either explicitly marked config=legacy/legacy-restoring across an
# interrupted/failed upgrade, or carrying an untagged pre-Lua installed marker with the exact
# historically shipped pre-0.57 hyprland.conf and Atlas aquamarine 0.9.5-2.fc44.atlas1.
_hypr_legacy_mode() {
  [ "$_HYPR_STATE" = installed ] || return 1
  case "$_HYPR_CONFIG" in
    legacy) printf 'legacy\n'; return 0 ;;
    legacy-restoring) printf 'legacy-restoring\n'; return 0 ;;
    lua) return 1 ;;
    "") _hypr_legacy_package_present && _hypr_whole_legacy_tree_matches && { printf 'legacy\n'; return 0; }; return 1 ;;
    *) return 1 ;;
  esac
}
_hypr_is_legacy_managed() { _hypr_legacy_mode >/dev/null; }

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
  local d="$1" src dst bad
  src="$(_hypr_cfg_src "$d")" || return 1
  dst="$(_hypr_cfg_dst "$d")" || return 1
  [ ! -L "$dst" ] && [ -d "$dst" ] || return 1
  bad="$(find -P "$dst" ! -type d ! -type f -print -quit 2>/dev/null)" || return 1
  [ -z "$bad" ] || return 1
  diff -qr --no-dereference -- "$src" "$dst" >/dev/null 2>&1
}

_hypr_deploy_configs() {
  # $1: first-adoption flag. Back up pre-existing UNMANAGED content whenever the module
  # is not yet in a settled `installed` state (absent/detached/installing) — so a first
  # install AND a retry after a failed first install both protect user data. Once the
  # marker reads `installed`, update/reinstall just refresh Atlas-owned files (no backup),
  # so a later Atlas config change is never mistaken for user data or clobbered over *.atlas-bak.
  local first="${1:-0}" d src dst
  for d in $_HYPR_CONFIG_TREES; do
    src="$(_hypr_cfg_src "$d")"; dst="$(_hypr_cfg_dst "$d")"
    [ -d "$src" ] || { log::error "missing staged config: $src"; return 1; }
    if [ "$first" = 1 ] && { [ -e "$dst" ] || [ -L "$dst" ]; } && ! _hypr_tree_matches_src "$d" &&
       { [ -e "${dst}.atlas-bak" ] || [ -L "${dst}.atlas-bak" ]; }; then
      log::error "unmanaged $dst present and ${dst}.atlas-bak already exists; refusing to clobber user data"
      return 1
    fi
  done
  for d in $_HYPR_CONFIG_TREES; do
    src="$(_hypr_cfg_src "$d")"; dst="$(_hypr_cfg_dst "$d")"
    mkdir -p "$(dirname "$dst")" || return 1
    if [ "$first" = 1 ] && { [ -e "$dst" ] || [ -L "$dst" ]; } && ! _hypr_tree_matches_src "$d"; then
      mv "$dst" "${dst}.atlas-bak" || return 1
      log::warn "backed up existing $dst -> ${dst}.atlas-bak"
    else
      rm -rf "$dst" || return 1
    fi
    cp -a "$src" "$dst" || return 1
  done
}

# --- marker (schema + state machine, atomic writes; ghostty pattern) --------
_hypr_marker_load() {  # sets _HYPR_STATE (absent|installing|installed|detaching|restoring|detached), _HYPR_CONFIG (""|legacy|legacy-restoring|lua)
  _HYPR_STATE=absent
  _HYPR_CONFIG=""
  local m; m="$(_hypr_marker)"
  [ -e "$m" ] || [ -L "$m" ] || return 0
  [ -f "$m" ] && [ ! -L "$m" ] && [ -r "$m" ] || { log::error "hyprland marker not a readable file"; return 1; }
  [ "$(stat -c '%a' "$m" 2>/dev/null)" = 600 ] || { log::error "hyprland marker mode must be 600"; return 1; }
  local line s=0 t=0 c=0 val
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"; case "$line" in ""|\#*) continue ;; esac
    case "$line" in
      schema=1) [ "$s" -eq 0 ] || { log::error "invalid hyprland marker: $m"; return 1; }; s=1 ;;
      state=*)
        [ "$t" -eq 0 ] || { log::error "invalid hyprland marker: $m"; return 1; }
        val="${line#state=}"
        case "$val" in installing|installed|detaching|restoring|detached) _HYPR_STATE="$val" ;; *) log::error "invalid hyprland marker: $m"; return 1 ;; esac
        t=1
        ;;
      config=*)
        [ "$c" -eq 0 ] || { log::error "invalid hyprland marker: $m"; return 1; }
        val="${line#config=}"
        case "$val" in legacy|legacy-restoring|lua) _HYPR_CONFIG="$val" ;; *) log::error "invalid hyprland marker: $m"; return 1 ;; esac
        c=1
        ;;
      *) log::error "invalid hyprland marker: $m"; return 1 ;;
    esac
  done < "$m"
  [ "$s" -eq 1 ] && [ "$t" -eq 1 ] || { log::error "invalid hyprland marker: $m"; return 1; }
  case "$_HYPR_CONFIG" in
    legacy|legacy-restoring)
      case "$_HYPR_STATE" in
        installed|detaching|restoring) ;;
        *) log::error "invalid hyprland marker: $m"; return 1 ;;
      esac
      ;;
  esac
  return 0
}
_hypr_marker_write() {
  local state="$1" cfg="${2:-}" m dir tmp; m="$(_hypr_marker)"; dir="$(dirname "$m")"
  mkdir -p "$dir" || return 1; chmod 700 "$dir" || return 1
  tmp="$(mktemp "$dir/.desktop-hyprland.XXXXXX")" || return 1
  {
    printf 'schema=1\nstate=%s\n' "$state"
    if [ -n "$cfg" ]; then printf 'config=%s\n' "$cfg"; fi
  } > "$tmp" || { rm -f "$tmp"; return 1; }
  chmod 600 "$tmp" || { rm -f "$tmp"; return 1; }
  mv -f "$tmp" "$m" || { rm -f "$tmp"; return 1; }
}

module::check() {
  _hypr_marker_load || return 1
  case "$_HYPR_STATE" in
    detaching|restoring) log::error "hyprland detach incomplete; rerun: ./atlasctl remove desktop/hyprland"; return 1 ;;
    installed) ;;
    *) return 1 ;;
  esac
  _hypr_require_compositor || return 1
  ! _hypr_is_legacy_managed || return 1
  _hypr_configs_match || return 1
}

module::install() {
  _hypr_is_fedora44 || { log::error "hyprland module supports Fedora 44 only"; return 1; }
  if module::check >/dev/null 2>&1; then
    log::info "Atlas Hyprland already installed and healthy; nothing to do"
    return 0
  fi
  _hypr_marker_load || return 1
  # Treat an interrupted first/re-enroll install (absent|detached|installing) as
  # first-adoption: a retry must still back up pre-existing user config rather than
  # rm -rf it, and any failure leaves state=installing (never settled). An already
  # `installed` marker retains state=installed (plus explicit legacy/legacy-restoring
  # provenance when upgrading from pre-0.57) across failures, protecting *.atlas-bak backups.
  local _first=0 _legacy=""
  case "$_HYPR_STATE" in
    detaching|restoring)
      log::error "hyprland detach incomplete; rerun: ./atlasctl remove desktop/hyprland"
      return 1
      ;;
    absent|detached|installing)
      _first=1
      _hypr_marker_write installing || return 1
      ;;
    installed)
      if _legacy="$(_hypr_legacy_mode)"; then
        _hypr_marker_write installed "$_legacy" || return 1
      else
        _hypr_marker_write installed lua || return 1
      fi
      ;;
  esac
  _hypr_enable_copr || { log::error "aborting: Hyprland COPR unavailable"; return 1; }
  _hypr_rehearse_additive || { log::error "aborting: non-additive transaction"; return 1; }
  _hypr_dnf_install || { log::error "hyprland package install failed"; return 1; }
  _hypr_record_txn
  if ! _hypr_compositor_ok; then
    log::error "Hyprland is $(_hypr_compositor_label) after install; the Atlas config needs $_HYPR_MIN_VERSION+ (Lua). Your current config is unchanged."
    log::error "upgrade it, then rerun: sudo dnf upgrade --refresh hyprland aquamarine && ./atlasctl install desktop/hyprland"
    return 1
  fi
  _hypr_deploy_configs "$_first" || return 1
  _hypr_configs_match || return 1
  if [ -n "$_legacy" ]; then
    _hypr_migrate_legacy "$_legacy" || return 1
  fi
  _hypr_bake_wallpapers || true
  _hypr_verify_wallpapers
  _hypr_marker_write installed lua || return 1
  log::info "Atlas Hyprland is installed; pick it at the login screen"
}

module::verify() {
  _hypr_marker_load || return 1
  case "$_HYPR_STATE" in
    absent|detached) return 0 ;;
    installing) log::error "hyprland install incomplete; rerun install"; return 1 ;;
    detaching|restoring) log::error "hyprland detach incomplete; rerun: ./atlasctl remove desktop/hyprland"; return 1 ;;
  esac
  _hypr_require_compositor || return 1
  if _hypr_is_legacy_managed; then
    log::error "hyprland legacy migration incomplete; rerun: ./atlasctl install desktop/hyprland"
    return 1
  fi
  _hypr_configs_match || { log::error "hyprland managed config has drifted"; return 1; }
  log::info "Atlas Hyprland config is healthy"
}

module::update() {
  _hypr_marker_load || return 1
  case "$_HYPR_STATE" in
    absent|detached) return 0 ;;
    installing) log::error "hyprland install incomplete; rerun install"; return 1 ;;
    detaching|restoring) log::error "hyprland detach incomplete; rerun: ./atlasctl remove desktop/hyprland"; return 1 ;;
  esac
  local _legacy=""
  if _legacy="$(_hypr_legacy_mode)"; then
    _hypr_marker_write installed "$_legacy" || return 1
  fi
  if ! _hypr_compositor_ok; then
    log::error "Hyprland is $(_hypr_compositor_label); the Atlas config needs $_HYPR_MIN_VERSION+ (Lua). Your current config is unchanged."
    log::error "migrate the packages first: ./atlasctl install desktop/hyprland"
    return 1
  fi
  _hypr_deploy_configs 0 || return 1
  _hypr_configs_match || return 1
  if [ -n "$_legacy" ]; then
    _hypr_migrate_legacy "$_legacy" || return 1
  fi
  _hypr_marker_write installed lua || return 1
  _hypr_configs_match
}

module::remove() {  # detach: drop Atlas-owned configs; leave packages (rollback = dnf history undo)
  _hypr_marker_load || return 1
  case "$_HYPR_STATE" in absent|detached) return 0 ;; esac
  local kind="" d txn dst
  case "$_HYPR_STATE" in
    detaching|restoring)
      case "$_HYPR_CONFIG" in
        lua|legacy|legacy-restoring) kind="$_HYPR_CONFIG" ;;
        *) log::error "invalid hyprland marker config for $_HYPR_STATE"; return 1 ;;
      esac
      ;;
    installing|installed)
      case "$_HYPR_CONFIG" in
        legacy|legacy-restoring) kind="$_HYPR_CONFIG" ;;
        "")
          if [ "$_HYPR_STATE" = installed ] && kind="$(_hypr_legacy_mode)"; then
            :
          else
            kind=lua
          fi
          ;;
        lua) kind=lua ;;
      esac
      _hypr_marker_write detaching "$kind" || return 1
      _HYPR_STATE=detaching
      ;;
  esac
  if [ "$_HYPR_STATE" = detaching ]; then
    for d in $_HYPR_CONFIG_TREES; do
      dst="$(_hypr_cfg_dst "$d")"
      if [ -e "$dst" ] || [ -L "$dst" ]; then
        if _hypr_tree_matches_src "$d" || { [ "$d" = hypr ] && [ "$kind" = legacy ] && _hypr_whole_legacy_tree_matches; }; then
          rm -rf "$dst" || return 1
        else
          log::warn "leaving drifted/unmanaged $dst in place (not Atlas-managed)"
        fi
      fi
    done
    if [[ "$kind" == "legacy" ]]; then
      _hypr_retire_legacy_watcher || return 1
      _hypr_retire_owned_kitty || return 1
    fi
    _hypr_reverse_wallpapers
    _hypr_marker_write restoring "$kind" || return 1
    _HYPR_STATE=restoring
  fi
  for d in $_HYPR_CONFIG_TREES; do
    dst="$(_hypr_cfg_dst "$d")"
    if { [ -e "${dst}.atlas-bak" ] || [ -L "${dst}.atlas-bak" ]; } && [ ! -e "$dst" ] && [ ! -L "$dst" ]; then
      mv "${dst}.atlas-bak" "$dst" || return 1
      log::info "restored ${dst}.atlas-bak -> $dst"
    fi
  done
  if [[ "$kind" == "legacy" || "$kind" == "legacy-restoring" ]]; then
    _hypr_restore_kitty_only || return 1
  fi
  _hypr_marker_write detached lua || return 1
  txn="$(_hypr_txn_file)"
  if [ -f "$txn" ]; then
    log::info "detached Hyprland configs; packages remain — roll them back with: sudo dnf history undo $(cat "$txn")"
  else
    log::info "detached Hyprland configs; packages remain — to roll them back, find the hyprland install in 'sudo dnf history' and run 'sudo dnf history undo <id>'"
  fi
}

module::backup() { log::info "nothing to back up: desktop/hyprland is reconstructable"; }
module::restore() { log::info "nothing to restore: reinstall desktop/hyprland"; }
