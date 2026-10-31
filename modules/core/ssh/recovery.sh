#!/usr/bin/env bash
# RFC-0038 recovery input boundary. No public hooks or live ownership mutations.
# Checked outputs are valid ONLY after a zero return. Empty source-home requests
# syntax-only parsing; archive validation subsequently checks all archived bytes.
_SSH_R_ORIGIN=(); _SSH_R_PATH=(); _SSH_R_FP=(); _SSH_R_HASH=(); _SSH_R_MODE=(); _SSH_R_GH=()
_ssh_recovery_error() {
  log::error "SSH recovery input rejected: $1; use manual recovery for unsupported artifacts"
  return 1
}

_ssh_manifest_parse() {
  _ssh_manifest_parse_impl "$@" || {
    _ssh_recovery_error 'malformed manifest or inconsistent archived key state'; return 1;
  }
  return 0
}

_ssh_manifest_parse_impl() {
  local LC_ALL=C m="$1" home="$2" line hdr=0 n=0 i j size
  local -a fields=() origins=() paths=() fps=() hashes=() modes=() github=()
  [ -f "$m" ] && [ ! -L "$m" ] && [ -r "$m" ] || return 1
  size=$(stat -c %s -- "$m") || return 1
  ((size <= 1048576)) || return 1
  # Bash read discards NUL: reject it before the line parser sees the bytes.
  tr -d '\000' < "$m" | cmp -s -- "$m" - || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    ((${#line} <= 4096)) || return 1
    [[ "$line" != *[!$'\t'\ -~]* ]] || return 1
    if [ "$line" = '# atlas-ssh-manifest v1' ]; then
      ((hdr == 0)) || return 1
      hdr=1; continue
    fi
    case "$line" in ''|\#*) continue ;; esac
    ((hdr == 1)) || return 1
    IFS=$' \t' read -r -a fields <<< "$line" || return 1
    case "${fields[0]:-}" in
      key)
        ((${#fields[@]} == 6 && n < 32)) || return 1
        [[ ${fields[1]} = generated || ${fields[1]} = imported ]] || return 1
        case "${fields[2]}" in .ssh/?*) ;; *) return 1 ;; esac
        case "${fields[2]#.ssh/}" in */*|.|..|*[[:space:][:cntrl:]]*|*'*'*|*'?'*|*'['*|*']'*|*'\'*) return 1 ;; esac
        [[ ${fields[3]} =~ ^SHA256:[A-Za-z0-9+/]{42}[AEIMQUYcgkosw048]$ ]] || return 1
        [[ ${fields[4]} =~ ^[0-9a-f]{64}$ ]] || return 1
        [ "${fields[5]}" = 600 ] || { _ssh_recovery_error "unsafe private-key mode ${fields[5]}"; return 1; }
        for i in "${paths[@]}"; do
          [[ ${fields[2]} != "$i" && ${fields[2]} != "$i.pub" && "${fields[2]}.pub" != "$i" ]] || return 1
        done
        origins+=("${fields[1]}"); paths+=("${fields[2]}"); fps+=("${fields[3]}")
        hashes+=("${fields[4]}"); modes+=(600); n=$((n+1)) ;;
      github)
        ((${#fields[@]} == 2 && ${#github[@]} < 32)) || return 1
        [[ ${fields[1]} =~ ^SHA256:[A-Za-z0-9+/]{42}[AEIMQUYcgkosw048]$ ]] || return 1
        for i in "${github[@]}"; do [ "$i" != "${fields[1]}" ] || return 1; done
        github+=("${fields[1]}") ;;
      *) return 1 ;;
    esac
  done < "$m"
  ((hdr == 1)) || return 1
  for i in "${github[@]}"; do
    j=0
    for line in "${fps[@]}"; do [ "$i" != "$line" ] || j=1; done
    ((j == 1)) || return 1
  done
  _SSH_R_ORIGIN=("${origins[@]}"); _SSH_R_PATH=("${paths[@]}"); _SSH_R_FP=("${fps[@]}")
  _SSH_R_HASH=("${hashes[@]}"); _SSH_R_MODE=("${modes[@]}"); _SSH_R_GH=("${github[@]}")
  [ -z "$home" ] || _ssh_recovery_check_keys "$home" || return 1
  return 0
}

_ssh_recovery_check_keys() {
  local home="$1" i p value
  for ((i=0; i<${#_SSH_R_PATH[@]}; i++)); do
    p="$home/${_SSH_R_PATH[i]}"
    [ -f "$p" ] && [ ! -L "$p" ] && [ -f "$p.pub" ] && [ ! -L "$p.pub" ] || return 1
    value=$(stat -c %a -- "$p") || return 1
    [ "$value" = 600 ] || return 1
    _ssh_recovery_key_format "$p" || return 1
    value=$(_ssh_hash_of "$p") || return 1
    [ "$value" = "${_SSH_R_HASH[i]}" ] || return 1
    value=$(_ssh_fp_of_pub "$p.pub") || return 1
    [ "$value" = "${_SSH_R_FP[i]}" ] || return 1
  done
  return 0
}

_ssh_recovery_key_format() {
  # Inspect armor without capturing private bytes in Bash variables or xtrace.
  # This checks an opaque container, not its encryption, pairing or usability.
  awk '
    NR == 1 {
      if ($0 !~ /^-----BEGIN (OPENSSH|RSA|EC|DSA|ENCRYPTED)? ?PRIVATE KEY-----$/) exit 1
      end=$0; sub(/BEGIN/, "END", end); next
    }
    $0 == end { if (!body || done) exit 1; done=1; next }
    done { exit 1 }
    /^Proc-Type: 4,ENCRYPTED$/ { if (body || proc++) exit 1; next }
    /^DEK-Info: [A-Z0-9-]+,[0-9A-F]+$/ { if (body || dek++) exit 1; next }
    /^$/ { if (body || !proc || !dek) exit 1; next }
    /^[A-Za-z0-9+\/=]+$/ { body++; next }
    { exit 1 }
    END { if (!done || !body || proc != dek) exit 1 }
  ' "$1" || return 1
  (set -o pipefail
    sed '1d;$d;/^Proc-Type:/d;/^DEK-Info:/d;/^$/d' "$1" | base64 --decode >/dev/null
  ) || return 1
  return 0
}

# Helpers consume dynamically scoped numeric header array b. No raw NUL ever
# crosses command substitution. Strings must be printable ASCII, NUL terminated
# or field-width exact; bytes following a terminator must all be zero.
_ssh_tar_string() {
  local start="$1" width="$2" i c ended=0 ch
  _SSH_T_TEXT=''
  for ((i=start; i<start+width; i++)); do
    c=${b[i]}
    if ((c == 0)); then ended=1; continue; fi
    ((ended == 0 && c >= 33 && c <= 126)) || return 1
    printf -v ch '\\%03o' "$c"
    printf -v ch '%b' "$ch"
    _SSH_T_TEXT+=$ch
  done
  return 0
}
_ssh_tar_octal() {
  local start="$1" width="$2" i c digits='' tail=0
  for ((i=start; i<start+width; i++)); do
    c=${b[i]}
    if ((c == 0 || c == 32)); then
      [ -z "$digits" ] || tail=1
    elif ((c >= 48 && c <= 55 && tail == 0)); then
      digits+=$((c-48))
    else return 1; fi
  done
  [ -n "$digits" ] && ((${#digits} <= 11)) || return 1
  _SSH_T_NUM=$((8#$digits))
  return 0
}

_ssh_archive_validate() {
  _ssh_archive_validate_impl "$@" || {
    _ssh_recovery_error 'unsafe, unsupported or inconsistent archive'; return 1;
  }
  return 0
}

_ssh_archive_validate_impl() {
  local LC_ALL=C archive="$1" root="$2" total off=0 raw name type size mode checksum sum i zeros=0 count=0 idx=-1 limit
  local -a b=() names=() types=() sizes=() offsets=() modes=() allowed=()
  local -A seen=()
  [ -f "$archive" ] && [ ! -L "$archive" ] && [ -r "$archive" ] || return 1
  total=$(stat -c %s -- "$archive") || return 1
  ((total >= 1024 && total <= 33554432 && total % 512 == 0)) || return 1
  # Root must be absent: callers provide a fresh path beneath private staging.
  [ ! -e "$root" ] && [ ! -L "$root" ] || return 1
  while ((off < total)); do
    raw=$(od -An -v -tu1 -j "$off" -N 512 -- "$archive") || return 1
    raw=${raw//$'\n'/ }
    read -r -a b <<< "$raw" || return 1
    ((${#b[@]} == 512)) || return 1
    sum=0; for i in "${b[@]}"; do sum=$((sum+i)); done
    if ((sum == 0)); then
      ((total-off >= 1024)) || return 1
      raw=$(set -o pipefail
        dd if="$archive" iflag=skip_bytes,count_bytes,fullblock skip="$off" count="$((total-off))" status=none |
          tr -d '\000' | wc -c
      ) || return 1
      ((raw == 0)) || return 1
      zeros=2; off=$total; break
    fi
    ((zeros == 0 && count < 256)) || return 1
    _ssh_tar_octal 148 8 || return 1; checksum=$_SSH_T_NUM
    for ((i=148; i<156; i++)); do sum=$((sum-b[i]+32)); done
    ((sum == checksum)) || return 1
    # POSIX ustar or GNU ordinary header; all extension types are forbidden.
    [[ ${b[257]} = 117 && ${b[258]} = 115 && ${b[259]} = 116 && ${b[260]} = 97 && ${b[261]} = 114 ]] || return 1
    if ((b[262] == 0 && b[263] == 48 && b[264] == 48)); then
      # No prefix is necessary for bounded direct SSH paths.
      for ((i=345; i<500; i++)); do ((b[i] == 0)) || return 1; done
    elif ((b[262] == 32 && b[263] == 32 && b[264] == 0)); then
      # GNU sparse/extension fields must be empty on ordinary headers.
      for ((i=345; i<512; i++)); do ((b[i] == 0)) || return 1; done
    else return 1; fi
    type=${b[156]}; [[ $type = 0 || $type = 48 || $type = 53 ]] || return 1
    for ((i=157; i<257; i++)); do ((b[i] == 0)) || return 1; done
    _ssh_tar_string 0 100 || return 1; raw=$_SSH_T_TEXT; name=${raw#./}
    _ssh_tar_octal 124 12 || return 1; size=$_SSH_T_NUM
    _ssh_tar_octal 100 8 || return 1; mode=$_SSH_T_NUM
    if ((type == 53)); then
      ((size == 0)) || return 1
      [ "$name" != . ] || return 1
      if [ "$raw" = ./ ]; then name='.'; else name=${name%/}; fi
      case "$name" in .|home|home/.ssh|config|config/ssh) ;; *) return 1 ;; esac
    else
      [[ $name != */ && $name != . ]] || return 1
      case "$name" in
        config/ssh/manifest|config/ssh/known_hosts) limit=1048576 ;;
        home/.ssh/*) limit=1048576 ;;
        *) return 1 ;;
      esac
      ((size <= limit)) || return 1
      ((size > 0)) || [ "$name" = config/ssh/known_hosts ] || return 1
    fi
    [[ $name != /* && $name != *[[:space:][:cntrl:]\*\?\[\]\\]* ]] || return 1
    case "/$name/" in *//*|*/../*|*/./*) [ "$name" = . ] || return 1 ;; esac
    [ -z "${seen[$name]+x}" ] || return 1
    seen[$name]=$count
    names+=("$name"); types+=("$type"); sizes+=("$size"); offsets+=("$((off+512))"); modes+=("$mode")
    [ "$name" != config/ssh/manifest ] || idx=$count
    off=$((off+512+((size+511)/512)*512)); ((off <= total)) || return 1
    count=$((count+1))
  done
  ((zeros >= 2 && idx >= 0)) || return 1
  # The complete raw structure is safe. Extract only bounded manifest first.
  (umask 077; mkdir -p -- "$root/config/ssh") || return 1
  _ssh_tar_copy "$archive" "${offsets[idx]}" "${sizes[idx]}" "$root/config/ssh/manifest" || return 1
  _ssh_manifest_parse "$root/config/ssh/manifest" '' || return 1
  allowed=(config/ssh/manifest config/ssh/known_hosts)
  for name in "${_SSH_R_PATH[@]}"; do allowed+=("home/$name" "home/$name.pub"); done
  for ((i=0; i<count; i++)); do
    ((types[i] != 53)) || continue
    limit=0
    for name in "${allowed[@]}"; do [ "$name" != "${names[i]}" ] || limit=1; done
    ((limit == 1)) || return 1
  done
  for name in "${allowed[@]}"; do
    [ "$name" = config/ssh/known_hosts ] && continue
    [ -n "${seen[$name]+x}" ] || return 1
    i=${seen[$name]}; ((types[i] != 53)) || return 1
  done
  for name in "${_SSH_R_PATH[@]}"; do
    i=${seen[home/$name]}
    if ((modes[i] != 8#600)); then
      printf -v mode '%o' "${modes[i]}"
      _ssh_recovery_error "unsafe archived private-key mode $mode"; return 1
    fi
    i=${seen[home/$name.pub]}; ((sizes[i] <= 65536)) || return 1
  done
  (umask 077; mkdir -p -- "$root/home/.ssh") || return 1
  for ((i=0; i<count; i++)); do
    ((types[i] != 53)) || continue
    [ "${names[i]}" != config/ssh/manifest ] || continue
    _ssh_tar_copy "$archive" "${offsets[i]}" "${sizes[i]}" "$root/${names[i]}" || return 1
    limit=644
    for name in "${_SSH_R_PATH[@]}"; do [ "${names[i]}" != "home/$name" ] || limit=600; done
    chmod "$limit" -- "$root/${names[i]}" || return 1
  done
  _ssh_recovery_check_keys "$root/home" || return 1
  return 0
}

_ssh_tar_copy() {
  # Offsets/counts came only from the bounded raw scan. Exclusive creation,
  # restrictive modes, no archive-controlled GNU tar extraction semantics.
  (umask 077; set -C
    dd if="$1" iflag=skip_bytes,count_bytes,fullblock skip="$2" count="$3" status=none > "$4"
  ) || return 1
  return 0
}

# Inspect each lexical ancestor, including a dangling symlink. Missing components
# are allowed, but any existing component must be a directory and not a link.
_ssh_recovery_parents() {
  local path="$1" strict="${2:-0}" part current='' rest mode owner bits uid
  uid=$(id -u) || return 1
  case "$path" in /*) ;; *) return 1 ;; esac
  case "$path/" in *//*|*/./*|*/../*) return 1 ;; esac
  rest=${path#/}
  while [ -n "$rest" ]; do
    part=${rest%%/*}; current="$current/$part"
    if [ -L "$current" ] || { [ -e "$current" ] && [ ! -d "$current" ]; }; then return 1; fi
    if [ -d "$current" ]; then
      mode=$(stat -c %a -- "$current") || return 1
      owner=$(stat -c %u -- "$current") || return 1
      [[ $mode =~ ^[0-7]{3,4}$ ]] || return 1
      bits=$((8#$mode))
      ((owner == 0 || owner == uid)) || return 1
      if ((bits & 8#022)); then
        # Sticky, trusted-owner shared ancestors such as /tmp are acceptable;
        # the module's own directory must not be writable by others.
        ((bits & 8#1000)) || return 1
        [ "$strict" != 1 ] || [ "$current" != "$path" ] || return 1
      fi
    fi
    if [[ $rest = */* ]]; then rest=${rest#*/}; else rest=''; fi
  done
  return 0
}

_ssh_recovery_destinations() {
  local src="$1" home="$2" config="$3" p
  _SSH_W_SRC=(); _SSH_W_DST=(); _SSH_W_MODE=()
  if [ -f "$src/config/ssh/known_hosts" ]; then
    _SSH_W_SRC+=("$src/config/ssh/known_hosts"); _SSH_W_DST+=("$config/ssh/known_hosts"); _SSH_W_MODE+=(644)
  fi
  for p in "${_SSH_R_PATH[@]}"; do
    _SSH_W_SRC+=("$src/home/$p" "$src/home/$p.pub")
    _SSH_W_DST+=("$home/$p" "$home/$p.pub"); _SSH_W_MODE+=(600 644)
  done
  _SSH_W_SRC+=("$src/config/ssh/manifest"); _SSH_W_DST+=("$config/ssh/manifest"); _SSH_W_MODE+=(600)
}

_ssh_recovery_mode_safe() {
  local mode="$1" expected="$2" bits
  [[ $mode =~ ^[0-7]{3,4}$ ]] || return 1
  if [ "$expected" = 600 ]; then [ "$mode" = 600 ]; return; fi
  bits=$((8#$mode))
  (( (bits & 8#400) != 0 && (bits & 8#7133) == 0 ))
}

_ssh_restore_preflight() {
  local src="$1" home="$2" config="$3" i dst mode failed=0
  _ssh_recovery_destinations "$src" "$home" "$config"
  for ((i=0; i<${#_SSH_W_DST[@]}; i++)); do
    dst=${_SSH_W_DST[i]}
    if ! _ssh_recovery_parents "${dst%/*}" 1; then
      log::error "unsafe destination parent: $dst"; failed=1; continue
    fi
    if [ -L "$dst" ]; then log::error "destination is a symlink: $dst"; failed=1
    elif [ -e "$dst" ]; then
      if [ ! -f "$dst" ] || ! cmp -s -- "${_SSH_W_SRC[i]}" "$dst"; then
        log::error "destination conflicts with backup: $dst"; failed=1
      else
        mode=$(stat -c %a -- "$dst") || { failed=1; continue; }
        if ! _ssh_recovery_mode_safe "$mode" "${_SSH_W_MODE[i]}"; then
          log::error "destination has unsafe mode: $dst"; failed=1
        fi
      fi
    fi
  done
  ((failed == 0))
}

# Track device/inode for created objects; a replaced path is never removed.
_ssh_writer_identity() { stat -c '%d:%i' -- "$1"; }
_ssh_writer_rollback() {
  local i id failed=0
  for ((i=${#_SSH_W_CREATED[@]}-1; i>=0; i--)); do
    [ ! -L "${_SSH_W_CREATED[i]}" ] || { failed=1; continue; }
    id=$(_ssh_writer_identity "${_SSH_W_CREATED[i]}" 2>/dev/null) || { failed=1; continue; }
    [ "$id" = "${_SSH_W_ID[i]}" ] || { failed=1; continue; }
    if [ "${_SSH_W_KIND[i]}" = d ]; then
      rmdir -- "${_SSH_W_CREATED[i]}" || failed=1
    else rm -- "${_SSH_W_CREATED[i]}" || failed=1; fi
  done
  ((failed == 0)) || log::error 'recovery rollback incomplete; inspect newly created paths'
  ((failed == 0))
}
_ssh_writer_track() {
  local id
  id=$(_ssh_writer_identity "$1") || return 1
  _SSH_W_CREATED+=("$1"); _SSH_W_ID+=("$id"); _SSH_W_KIND+=("$2")
}
_ssh_writer_mkdirs() {
  local path="$1" rest part current=''
  _ssh_recovery_parents "$path" 1 || return 1
  rest=${path#/}
  while [ -n "$rest" ]; do
    part=${rest%%/*}; current="$current/$part"
    if [ ! -d "$current" ]; then
      (umask 077; mkdir -- "$current") || return 1
      _ssh_writer_track "$current" d || return 1
    fi
    [ ! -L "$current" ] && [ -d "$current" ] || return 1
    if [[ $rest = */* ]]; then rest=${rest#*/}; else rest=''; fi
  done
}
_ssh_writer_copy() { cat -- "$1" >&"$2"; }
_ssh_writer_chmod() { chmod "$1" -- "$2"; }
_ssh_restore_materialize() {
  local src="$1" home="$2" config="$3" i dst fd old_umask failed=0
  local -a _SSH_W_CREATED=() _SSH_W_ID=() _SSH_W_KIND=()
  _ssh_restore_preflight "$src" "$home" "$config" || return 1
  for ((i=0; i<${#_SSH_W_DST[@]}; i++)); do
    dst=${_SSH_W_DST[i]}
    _ssh_recovery_parents "${dst%/*}" 1 || { failed=1; break; }
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      # Recheck after preflight; existing files are never altered.
      [ ! -L "$dst" ] && [ -f "$dst" ] && cmp -s -- "${_SSH_W_SRC[i]}" "$dst" && \
        _ssh_recovery_mode_safe "$(stat -c %a -- "$dst")" "${_SSH_W_MODE[i]}" || { failed=1; break; }
      continue
    fi
    _ssh_writer_mkdirs "${dst%/*}" || { failed=1; break; }
    # noclobber opens only an absent destination; use the open descriptor for copy.
    old_umask=$(umask) || { failed=1; break; }
    umask 077
    if ! { local -; set -C; exec {fd}>"$dst"; }; then umask "$old_umask"; failed=1; break; fi
    umask "$old_umask"
    if ! _ssh_writer_track "$dst" f; then exec {fd}>&-; failed=1; break; fi
    if ! _ssh_writer_copy "${_SSH_W_SRC[i]}" "$fd"; then exec {fd}>&-; failed=1; break; fi
    if ! _ssh_writer_chmod "${_SSH_W_MODE[i]}" "/proc/$BASHPID/fd/$fd"; then exec {fd}>&-; failed=1; break; fi
    exec {fd}>&-
  done
  if ((failed)); then
    log::error 'recovery write failed; removing files created by this attempt'
    _ssh_writer_rollback || return 1
    return 1
  fi
  return 0
}

_ssh_recovery_live_guard() (
  local home="$1" config="$2" m="$2/ssh/manifest" i p mode
  _ssh_recovery_parents "$home" && _ssh_recovery_parents "$config/ssh" 1 || return 1
  if [ ! -e "$m" ] && [ ! -L "$m" ]; then return 0; fi
  [ ! -L "$m" ] && [ -f "$m" ] && [ -r "$m" ] || return 1
  mode=$(stat -c %a -- "$m") || return 1
  [ "$mode" = 600 ] || return 1
  _ssh_manifest_parse "$m" '' || return 1
  _ssh_recovery_parents "$home/.ssh" 1 || return 1
  for ((i=0; i<${#_SSH_R_PATH[@]}; i++)); do
    p="$home/${_SSH_R_PATH[i]}"
    [ ! -L "$p" ] && [ ! -L "$p.pub" ] || return 1
    mode=$(stat -c %a -- "$p.pub") || return 1
    _ssh_recovery_mode_safe "$mode" 644 || return 1
  done
  _ssh_recovery_check_keys "$home" || return 1
)
