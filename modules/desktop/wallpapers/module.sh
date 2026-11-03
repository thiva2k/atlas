#!/usr/bin/env bash
# desktop/wallpapers - RFC-0021.
MODULE_NAME="wallpapers"
MODULE_DESCRIPTION="Wallpapers: installs a curated Atlas wallpaper collection without changing user selection."
MODULE_DEPENDS=()

_WALLPAPERS_MODULE_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_wallpapers_marker() { printf '%s\n' "${ATLAS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/atlas}/installed/desktop-wallpapers"; }
_wallpapers_source_dir() { printf '%s\n' "$_WALLPAPERS_MODULE_DIR/assets"; }
_wallpapers_dir() { printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}/backgrounds/atlas"; }
# Ownership is these shipped names, never every SVG or the containing directory.
_WALLPAPERS_FILES=(atlas-gradient.svg atlas-grid.svg atlas-orbit.svg)
_WALLPAPERS_CLEANUP=()
_wallpapers_cleanup() { local p; for p in "${_WALLPAPERS_CLEANUP[@]:-}"; do [ -n "$p" ] && rm -rf -- "$p"; done; return 0; }
_wallpapers_track() { [ -n "${_WALLPAPERS_TRAP_SET:-}" ] || { trap _wallpapers_cleanup EXIT; _WALLPAPERS_TRAP_SET=1; }; _WALLPAPERS_CLEANUP+=("$1"); }
_wallpapers_marker_init() { _WALLPAPERS_MARKER_STATE=absent; }
_wallpapers_marker_load() {
  _wallpapers_marker_init
  local marker="$(_wallpapers_marker)" line val seen_schema=0 seen_state=0
  [ -e "$marker" ] || return 0
  [ -f "$marker" ] && [ ! -L "$marker" ] && [ -r "$marker" ] || return 1
  [ "$(stat -c '%a' "$marker" 2>/dev/null)" = "600" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"; [ -z "$line" ] && continue
    case "$line" in schema=1) seen_schema=1 ;; state=*) val="${line#state=}"; case "$val" in installing|installed|detached) _WALLPAPERS_MARKER_STATE="$val" ;; *) return 1 ;; esac; seen_state=1 ;; *) ;; esac
  done < "$marker"
  [ "$seen_schema" -eq 1 ] && [ "$seen_state" -eq 1 ]
}
_wallpapers_marker_write() {
  local state="$1" marker dir tmp
  marker="$(_wallpapers_marker)"; dir="$(dirname "$marker")"; mkdir -p "$dir" || return 1; chmod 700 "$dir" || return 1
  tmp="$(mktemp "$dir/.desktop-wallpapers.XXXXXX")" || return 1
  { printf 'schema=1\nstate=%s\n' "$state"; } > "$tmp" || { rm -f "$tmp"; return 1; }
  chmod 600 "$tmp" || { rm -f "$tmp"; return 1; }; mv -f "$tmp" "$marker" || { rm -f "$tmp"; return 1; }
}
_wallpapers_paths_safe() {
  local dest="$(_wallpapers_dir)" path name
  for path in "$(dirname "$dest")" "$dest"; do
    if [ -L "$path" ] || { [ -e "$path" ] && [ ! -d "$path" ]; }; then
      log::error "wallpaper directory is a link or not a directory: $path; restore a regular directory before retrying"
      return 1
    fi
  done
  for name in "${_WALLPAPERS_FILES[@]}"; do
    path="$dest/$name"
    if [ -L "$path" ] || { [ -e "$path" ] && [ ! -f "$path" ]; }; then
      log::error "managed wallpaper is a link or not a regular file: $path; move it aside before retrying"
      return 1
    fi
  done
}
_wallpapers_file_matches() {
  local name="$1" src="$(_wallpapers_source_dir)" dest="$(_wallpapers_dir)"
  [ -f "$src/$name" ] && [ ! -L "$src/$name" ] && [ -r "$src/$name" ] || return 1
  [ -f "$dest/$name" ] && [ ! -L "$dest/$name" ] && [ -r "$dest/$name" ] || return 1
  cmp -s -- "$src/$name" "$dest/$name"
}
_wallpapers_match() {
  _wallpapers_paths_safe || return 1
  local name
  for name in "${_WALLPAPERS_FILES[@]}"; do _wallpapers_file_matches "$name" || return 1; done
}
_wallpapers_write() {
  _wallpapers_paths_safe || return 1
  local dest="$(_wallpapers_dir)" src="$(_wallpapers_source_dir)" parent tmp name
  for name in "${_WALLPAPERS_FILES[@]}"; do
    [ -f "$src/$name" ] && [ ! -L "$src/$name" ] && [ -r "$src/$name" ] || {
      log::error "shipped wallpaper missing or unreadable: $src/$name; repair the Atlas checkout and retry"; return 1;
    }
  done
  parent="$(dirname "$dest")"; mkdir -p "$parent" || return 1
  tmp="$(mktemp -d "$parent/.atlas-wallpapers.XXXXXX")" || return 1
  _wallpapers_track "$tmp"
  for name in "${_WALLPAPERS_FILES[@]}"; do
    cp -- "$src/$name" "$tmp/$name" && chmod 644 "$tmp/$name" || { rm -rf "$tmp"; return 1; }
  done
  _wallpapers_marker_write installing || { rm -rf "$tmp"; return 1; }
  [ -d "$dest" ] || mkdir -m 755 "$dest" || { rm -rf "$tmp"; return 1; }
  for name in "${_WALLPAPERS_FILES[@]}"; do
    mv -fT -- "$tmp/$name" "$dest/$name" || {
      rm -rf "$tmp"; log::error "failed to publish wallpaper $name; retry install/update to finish the collection"; return 1;
    }
  done
  rmdir "$tmp" || return 1
  _wallpapers_match
}
_wallpapers_preflight_absent() { [ ! -e "$(_wallpapers_dir)" ] && [ ! -L "$(_wallpapers_dir)" ]; }
module::check() { _wallpapers_marker_load || return 1; [ "$_WALLPAPERS_MARKER_STATE" = installed ] || return 1; _wallpapers_match; }
module::install() { os::is_fedora || return 1; _wallpapers_marker_load || return 1; case "$_WALLPAPERS_MARKER_STATE" in absent|detached) _wallpapers_preflight_absent || return 1 ;; esac; _wallpapers_write || return 1; _wallpapers_marker_write installed; }
module::verify() { _wallpapers_marker_load || return 1; case "$_WALLPAPERS_MARKER_STATE" in absent|detached) return 0 ;; installing) return 1 ;; esac; _wallpapers_match; }
module::update() { _wallpapers_marker_load || return 1; case "$_WALLPAPERS_MARKER_STATE" in absent|detached) return 0 ;; esac; _wallpapers_write || return 1; _wallpapers_marker_write installed; }
module::remove() {
  _wallpapers_marker_load || return 1
  case "$_WALLPAPERS_MARKER_STATE" in absent|detached) return 0 ;; esac
  _wallpapers_paths_safe || return 1
  local dest="$(_wallpapers_dir)" name
  # Preflight the whole set; absent files can be from an interrupted removal.
  for name in "${_WALLPAPERS_FILES[@]}"; do
    [ ! -e "$dest/$name" ] || _wallpapers_file_matches "$name" || {
      log::error "managed wallpaper changed or cannot be read: $dest/$name; preserve it or explicitly update before removal"; return 1;
    }
  done
  for name in "${_WALLPAPERS_FILES[@]}"; do
    rm -f -- "$dest/$name" || { log::error "failed to remove wallpaper $name; ownership retained, retry removal"; return 1; }
  done
  [ ! -d "$dest" ] || rmdir --ignore-fail-on-non-empty -- "$dest" || return 1
  _wallpapers_marker_write detached
}
module::backup() { log::info "nothing to back up: desktop/wallpapers is reconstructable from Atlas"; }
module::restore() { log::info "nothing to restore: reinstall desktop/wallpapers to reconstruct Atlas-owned wallpapers"; }

# --- RFC-0033 activation ---------------------------------------------------------
# Reversible, opt-in switch of every desktop's wallpaper to the Atlas primary image,
# captured per discovered desktop containment (multi-monitor faithful). Activation is
# refused up front if any desktop's active wallpaper plugin is not org.kde.image.
_WP_ACT_ABSENT="__ATLAS_ABSENT__"
declare -gA _WP_ACT_PRIOR=()
_wp_appletsrc() { printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"; }
_wp_act_marker() { printf '%s\n' "${ATLAS_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/atlas}/activated/desktop-wallpapers"; }
_wp_atlas_image() { printf '%s\n' "$(_wallpapers_dir)/atlas-gradient.svg"; }
_wp_atlas_url() { printf '%s\n' "file://$(_wp_atlas_image)"; }
_wp_norm() { local v="$1"; printf '%s\n' "${v#file://}"; }   # strip file:// for comparison
# Discover desktop containment ids (plugin folder/desktopcontainment; panels ignored).
_wp_discover() {
  local src id plugin headers ids rc; src="$(_wp_appletsrc)"
  [ -f "$src" ] && [ -r "$src" ] || { log::error "cannot read Plasma appletsrc; restore access before retrying wallpaper activation/recovery"; return 1; }
  if headers="$(grep -oE '^\[Containments\]\[[0-9]+\]$' "$src" 2>/dev/null)"; then :
  else
    rc=$?
    [ "$rc" -eq 1 ] && return 0  # A successfully read file with no containments.
    log::error "failed to enumerate Plasma containments; no wallpaper settings changed, retry after fixing the read error"
    return 1
  fi
  ids="$(printf '%s\n' "$headers" | grep -oE '[0-9]+' | sort -un)" || return 1
  while IFS= read -r id; do
    plugin="$(kreadconfig6 --file "$src" --group Containments --group "$id" --key plugin --default "")" || {
      log::error "failed to read desktop $id plugin; no wallpaper settings changed, retry after fixing the read error"; return 1;
    }
    case "$plugin" in org.kde.plasma.folder|org.kde.desktopcontainment) printf '%s\n' "$id" ;; esac
  done <<< "$ids"
}
_wp_read_plugin() { kreadconfig6 --file "$(_wp_appletsrc)" --group Containments --group "$1" --key wallpaperplugin --default ""; }
_wp_read_image() { kreadconfig6 --file "$(_wp_appletsrc)" --group Containments --group "$1" --group Wallpaper --group org.kde.image --group General --key Image --default "$_WP_ACT_ABSENT"; }
# Preserve terminal value newlines until validation; ordinary substitution strips
# them and can silently turn an unrestorable prior into a different path.
_wp_capture_image() {
  local value
  value="$(_wp_read_image "$1" && printf '\034')" || {
    log::error "failed to read wallpaper on desktop $1; no settings/state changed, retry after fixing the read error"; return 1;
  }
  value="${value%$'\034'}"; value="${value%$'\n'}"  # Strip only the tool's output newline.
  case "$value" in *$'\n'*|*$'\r'*)
    log::error "desktop $1 image contains a line break the restore record cannot represent; select a single-line image path before activating"
    return 1 ;;
  esac
  printf '%s\n' "$value"
}
_wp_write_image() { kwriteconfig6 --file "$(_wp_appletsrc)" --group Containments --group "$1" --group Wallpaper --group org.kde.image --group General --key Image "$2"; }
_wp_delete_image() { kwriteconfig6 --file "$(_wp_appletsrc)" --group Containments --group "$1" --group Wallpaper --group org.kde.image --group General --key Image --delete ""; }
_wp_act_init() { _WP_ACT_STATE=absent; _WP_ACT_CONTAINMENTS=""; _WP_ACT_PRIOR=(); }
_wp_act_load() {
  _wp_act_init
  local marker line key val seen_schema=0 seen_state=0 seen_conts=0 id
  marker="$(_wp_act_marker)"; [ -e "$marker" ] || return 0
  [ -f "$marker" ] && [ ! -L "$marker" ] && [ -r "$marker" ] || { log::error "wallpapers activation marker not a readable regular file: $marker"; return 1; }
  [ "$(stat -c '%a' "$marker" 2>/dev/null)" = "600" ] || { log::error "wallpapers activation marker mode must be 600: $marker"; return 1; }
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"; [ -z "$line" ] && continue
    case "$line" in *=*) key="${line%%=*}"; val="${line#*=}" ;; *) log::error "wallpapers activation marker invalid line: $line"; return 1 ;; esac
    case "$key" in
      schema) [ "$val" = 1 ] || { log::error "wallpapers activation schema unsupported: $val"; return 1; }; seen_schema=1 ;;
      state) case "$val" in activating|active|inactive) _WP_ACT_STATE="$val" ;; *) log::error "wallpapers activation state invalid: $val"; return 1 ;; esac; seen_state=1 ;;
      containments) _WP_ACT_CONTAINMENTS="$val"; seen_conts=1 ;;
      prior_image_*) id="${key#prior_image_}"; case "$id" in ''|*[!0-9]*) log::error "wallpapers activation marker bad containment id: $key"; return 1 ;; esac; _WP_ACT_PRIOR["$id"]="$val" ;;
      *) log::error "wallpapers activation marker unknown key: $key"; return 1 ;;
    esac
  done < "$marker"
  [ "$seen_schema" -eq 1 ] && [ "$seen_state" -eq 1 ] || { log::error "wallpapers activation marker missing schema/state"; return 1; }
  case "$_WP_ACT_STATE" in
    inactive)
      [ "$seen_conts" -eq 0 ] && [ "${#_WP_ACT_PRIOR[@]}" -eq 0 ] || { log::error "wallpapers activation marker has containments/prior under inactive"; return 1; } ;;
    activating|active)
      [ "$seen_conts" -eq 1 ] || { log::error "wallpapers activation marker missing containments under $_WP_ACT_STATE"; return 1; }
      # exactly one prior_image_<id> per listed id, and none extra
      for id in $_WP_ACT_CONTAINMENTS; do
        case "$id" in ''|*[!0-9]*) log::error "wallpapers activation marker bad containment id in list: $id"; return 1 ;; esac
        [ -n "${_WP_ACT_PRIOR[$id]+x}" ] || { log::error "wallpapers activation marker missing prior_image_$id"; return 1; }
      done
      [ "${#_WP_ACT_PRIOR[@]}" -eq "$(printf '%s\n' $_WP_ACT_CONTAINMENTS | grep -c .)" ] || { log::error "wallpapers activation marker has an extra prior_image_*"; return 1; } ;;
  esac
}
_wp_act_write() {
  local state="$1" marker dir tmp id
  marker="$(_wp_act_marker)"; dir="$(dirname "$marker")"
  mkdir -p "$dir" || return 1; chmod 700 "$dir" || return 1
  tmp="$(mktemp "$dir/.desktop-wallpapers.act.XXXXXX")" || return 1
  {
    printf 'schema=1\nstate=%s\n' "$state"
    case "$state" in
      activating|active)
        printf 'containments=%s\n' "$_WP_ACT_CONTAINMENTS"
        for id in $_WP_ACT_CONTAINMENTS; do printf 'prior_image_%s=%s\n' "$id" "${_WP_ACT_PRIOR[$id]}"; done ;;
    esac
  } > "$tmp" || { rm -f "$tmp"; return 1; }
  chmod 600 "$tmp" || { rm -f "$tmp"; return 1; }; mv -f "$tmp" "$marker" || { rm -f "$tmp"; return 1; }
}
_wp_live_nudge() { command -v plasma-apply-wallpaperimage >/dev/null 2>&1 && plasma-apply-wallpaperimage "$1" >/dev/null 2>&1; }
module::activate() {
  _wallpapers_marker_load || return 1
  [ "$_WALLPAPERS_MARKER_STATE" = installed ] || { log::error "desktop/wallpapers is not installed; run 'atlas install desktop/wallpapers' before activating"; return 1; }
  _wallpapers_match || { log::error "wallpaper collection is missing, changed or unsafe; resolve any reported path conflicts, then run 'atlasctl update desktop/wallpapers' to repair it before activating"; return 1; }
  { command -v kreadconfig6 && command -v kwriteconfig6; } >/dev/null 2>&1 || { log::error "kreadconfig6/kwriteconfig6 not found"; return 1; }
  [ -f "$(_wp_appletsrc)" ] || { log::error "Plasma appletsrc not found; is this a Plasma session?"; return 1; }
  local ids id; ids="$(_wp_discover)" || return 1
  [ -n "$ids" ] || { log::error "no desktop containments found to activate"; return 1; }
  # Refuse-at-activate: every desktop must be a single capturable image.
  for id in $ids; do
    local wp; wp="$(_wp_read_plugin "$id")" || { log::error "failed to read wallpaper plugin on desktop $id; no settings/state changed, retry after fixing the read error"; return 1; }
    [ "$wp" = org.kde.image ] || { log::error "desktop $id uses '$wp'; Atlas can only reversibly activate over a single-image wallpaper — switch it to an image first, or leave the wallpaper user-owned"; return 1; }
  done
  _wp_act_load || return 1
  ids="${ids//$'\n'/ }"
  if [ "$_WP_ACT_STATE" = activating ] && [ "$ids" != "$_WP_ACT_CONTAINMENTS" ]; then
    log::error "desktop containments changed during activation; no settings/state changed, deactivate the saved transition before activating again"
    return 1
  fi
  local atlas_url atlas_path; atlas_url="$(_wp_atlas_url)"; atlas_path="$(_wp_atlas_image)"
  if [ "$_WP_ACT_STATE" = active ]; then
    local all_atlas=1
    local cur
    for id in $_WP_ACT_CONTAINMENTS; do
      cur="$(_wp_capture_image "$id")" || return 1
      [ "$(_wp_norm "$cur")" = "$atlas_path" ] || all_atlas=0
    done
    [ "$all_atlas" = 1 ] && { log::info "Atlas wallpaper already active"; return 0; }
    log::error "wallpaper changed since activation; refusing to clobber — delete $(_wp_act_marker) to disown"; return 1
  fi
  # Record prior write-once: reuse an interrupted activating record; else capture now.
  if [ -z "$_WP_ACT_CONTAINMENTS" ]; then
    _WP_ACT_CONTAINMENTS="$ids"
    _WP_ACT_PRIOR=()
    for id in $ids; do _WP_ACT_PRIOR["$id"]="$(_wp_capture_image "$id")" || return 1; done
  fi
  _wp_act_write activating || return 1
  for id in $_WP_ACT_CONTAINMENTS; do _wp_write_image "$id" "$atlas_url" >/dev/null 2>&1 || { log::error "failed to set wallpaper on desktop $id"; return 1; }; done
  _wp_act_write active || return 1
  if _wp_live_nudge "$atlas_path"; then log::info "Atlas wallpaper activated (applied live)"; else log::info "Atlas wallpaper activated (applies at next login)"; fi
}
module::deactivate() {
  _wp_act_load || return 1
  case "$_WP_ACT_STATE" in absent|inactive) log::info "desktop/wallpapers is not activated by Atlas"; return 0 ;; esac
  { command -v kreadconfig6 && command -v kwriteconfig6; } >/dev/null 2>&1 || { log::error "kreadconfig6/kwriteconfig6 not found"; return 1; }
  local id ids cur atlas_path; atlas_path="$(_wp_atlas_image)"
  ids="$(_wp_discover)" || return 1
  # Per-containment classify (restore/skip/drift) before touching anything.
  declare -A act=() present=()
  for id in $ids; do present["$id"]=1; done
  for id in $_WP_ACT_CONTAINMENTS; do
    if [ -z "${present[$id]+x}" ]; then
      log::warn "recorded desktop $id is no longer present; skipping its wallpaper restore"
      act["$id"]=skip; continue
    fi
    cur="$(_wp_capture_image "$id")" || return 1
    cur="$(_wp_norm "$cur")"
    if [ "$cur" = "$atlas_path" ]; then act["$id"]=restore
    elif [ "$cur" = "$(_wp_norm "${_WP_ACT_PRIOR[$id]}")" ]; then act["$id"]=skip
    else act["$id"]=drift; fi
  done
  if [ "$_WP_ACT_STATE" = active ]; then
    for id in $_WP_ACT_CONTAINMENTS; do
      [ "${act[$id]}" = drift ] && { log::error "wallpaper on desktop $id changed since activation; refusing to restore — delete $(_wp_act_marker) to disown"; return 1; }
    done
  fi
  for id in $_WP_ACT_CONTAINMENTS; do
    [ "${act[$id]}" = restore ] || continue
    local prior="${_WP_ACT_PRIOR[$id]}"
    if [ "$prior" = "$_WP_ACT_ABSENT" ]; then
      _wp_delete_image "$id" >/dev/null 2>&1 || { log::error "failed to remove wallpaper key on desktop $id; state left unchanged"; return 1; }
    else
      _wp_write_image "$id" "$prior" >/dev/null 2>&1 || { log::error "failed to restore wallpaper on desktop $id; state left unchanged"; return 1; }
    fi
  done
  _wp_act_write inactive || return 1
  # The live tool applies to every monitor, including already-restored or newly
  # appeared desktops. Only per-containment writes preserve their exact choices.
  log::info "desktop/wallpapers deactivated; restored prior wallpaper (applies at next login)"
}
