#!/usr/bin/env bash
# Synthetic identities only; every validator invocation uses runner-style conditionals.
(
  source "$ATLAS_ROOT/modules/core/ssh/module.sh"
  if [ -f "$ATLAS_ROOT/modules/core/ssh/recovery.sh" ]; then
    source "$ATLAS_ROOT/modules/core/ssh/recovery.sh"
  fi
  log::error() { printf '%s\n' "$*" >&2; }
  t=$(mktemp -d /dev/shm/atlas-archive-test.XXXXXX) || exit 1
  trap 'rm -rf -- "$t"' EXIT
  mkdir -p "$t/src/home/.ssh" "$t/src/config/ssh" || exit 1
  ssh-keygen -q -t ed25519 -N '' -f "$t/src/home/.ssh/key" || exit 1
  fp=$(_ssh_fp_of_pub "$t/src/home/.ssh/key.pub") || exit 1
  hash=$(_ssh_hash_of "$t/src/home/.ssh/key") || exit 1
  printf '# atlas-ssh-manifest v1\ngithub %s\nkey generated .ssh/key %s %s 600\n' "$fp" "$fp" "$hash" > "$t/src/config/ssh/manifest"
  chmod 600 "$t/src/config/ssh/manifest"
  tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --dereference -cf "$t/good.tar" -C "$t/src" . || exit 1
  if _ssh_archive_validate "$t/good.tar" "$t/out"; then
    printf 'PASS producer archive\n'
  else printf 'FAIL producer archive\n'; exit 1; fi
  cmp "$t/src/home/.ssh/key" "$t/out/home/.ssh/key" || exit 1
  [ "${_SSH_R_PATH[0]}" = .ssh/key ] || exit 1
  : > "$t/src/config/ssh/known_hosts"
  tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --dereference -cf "$t/empty-known-hosts.tar" -C "$t/src" . || exit 1
  rm -rf -- "$t/out" || exit 1
  if ! _ssh_archive_validate "$t/empty-known-hosts.tar" "$t/out"; then
    printf 'FAIL empty known_hosts producer archive\n'; exit 1
  fi
  cmp "$t/src/config/ssh/known_hosts" "$t/out/config/ssh/known_hosts" || exit 1
  printf 'PASS empty known_hosts producer archive\n'
  rm "$t/src/config/ssh/known_hosts" || exit 1
  reject() {
    rm -rf -- "$t/out" || return 1
    if _ssh_archive_validate "$1" "$t/out" 2>/dev/null; then
      printf 'FAIL accepted %s\n' "$2"; return 1
    fi
    printf 'PASS rejected %s\n' "$2"
  }
  tar --format=pax -cf "$t/pax.tar" -C "$t/src" . || exit 1
  reject "$t/pax.tar" pax || exit 1
  tar -cf "$t/dup.tar" -C "$t/src" . ./home/.ssh/key || exit 1
  reject "$t/dup.tar" duplicate || exit 1
  ln -s key "$t/src/home/.ssh/link" || exit 1
  tar -cf "$t/link.tar" -C "$t/src" . || exit 1
  reject "$t/link.tar" symlink || exit 1
  rm "$t/src/home/.ssh/link" || exit 1
  printf x > "$t/src/home/.ssh/extra"
  tar -cf "$t/extra.tar" -C "$t/src" . || exit 1
  reject "$t/extra.tar" extra || exit 1
  rm "$t/src/home/.ssh/extra" || exit 1
  # Raw type records invisible to ordinary GNU tar listings must still fail.
  long=$(printf '%0101d' 0)
  printf x > "$t/src/$long" || exit 1
  tar --format=gnu -cf "$t/long.tar" -C "$t/src" . || exit 1
  reject "$t/long.tar" GNU-longname || exit 1
  rm "$t/src/$long" || exit 1
  tar -cf "$t/alias.tar" -C "$t/src" ./config/ssh/manifest ./home/./.ssh/key ./home/.ssh/key.pub || exit 1
  reject "$t/alias.tar" interior-dot || exit 1
  tar -cf "$t/missing.tar" -C "$t/src" ./config/ssh/manifest ./home/.ssh/key || exit 1
  reject "$t/missing.tar" missing-public || exit 1
  chmod 644 "$t/src/home/.ssh/key" || exit 1
  tar -cf "$t/mode.tar" -C "$t/src" . || exit 1
  reject "$t/mode.tar" unsafe-private-mode || exit 1
  chmod 600 "$t/src/home/.ssh/key" || exit 1
  cp "$t/good.tar" "$t/checksum.tar" || exit 1
  printf X | dd of="$t/checksum.tar" conv=notrunc status=none || exit 1
  reject "$t/checksum.tar" checksum || exit 1
  head -c 1024 "$t/good.tar" > "$t/truncated.tar" || exit 1
  reject "$t/truncated.tar" truncated || exit 1
  cp "$t/good.tar" "$t/after-end.tar" || exit 1
  printf X >> "$t/after-end.tar" || exit 1
  reject "$t/after-end.tar" trailing-garbage || exit 1
  cp "$t/good.tar" "$t/aligned-garbage.tar" || exit 1
  printf X | dd of="$t/aligned-garbage.tar" bs=1 seek=10239 conv=notrunc status=none || exit 1
  reject "$t/aligned-garbage.tar" aligned-nonzero-padding || exit 1
  truncate -s 33554944 "$t/oversize.tar" || exit 1
  reject "$t/oversize.tar" archive-limit || exit 1
  truncate -s 1048577 "$t/src/config/ssh/known_hosts" || exit 1
  tar -cf "$t/member-limit.tar" -C "$t/src" . || exit 1
  reject "$t/member-limit.tar" member-limit || exit 1
  rm "$t/src/config/ssh/known_hosts" || exit 1
  # The 32-key grammar boundary is independent of archived bytes.
  printf '# atlas-ssh-manifest v1\n' > "$t/boundary"
  for ((i=0; i<32; i++)); do
    printf 'key imported .ssh/key%s %s %s 600\n' "$i" "$fp" "$hash" >> "$t/boundary"
  done
  if ! _ssh_manifest_parse "$t/boundary" ''; then printf 'FAIL 32-key boundary\n'; exit 1; fi
  printf 'key imported .ssh/key32 %s %s 600\n' "$fp" "$hash" >> "$t/boundary"
  if _ssh_manifest_parse "$t/boundary" ''; then printf 'FAIL 33-key boundary\n'; exit 1; fi
  printf 'PASS key-count boundaries\n'
  for mutation in header origin hash mode orphan fields collision unknown nul duplicate-header duplicate-github; do
    cp "$t/src/config/ssh/manifest" "$t/manifest" || exit 1
    case "$mutation" in
      header) sed -i '1d' "$t/manifest" ;;
      origin) sed -i s/generated/unknown/ "$t/manifest" ;;
      hash) sed -i "s/$hash/abc/" "$t/manifest" ;;
      mode)
        hash600="600${hash:3}"
        sed -i "s/$hash/$hash600/" "$t/manifest" || exit 1
        _ssh_manifest_parse "$t/manifest" '' || exit 1
        sed -i '/^key /s/ 600$/ 644/' "$t/manifest" || exit 1
        grep -qxF "key generated .ssh/key $fp $hash600 644" "$t/manifest" || exit 1
        ;;
      orphan) sed -i '3d' "$t/manifest" ;;
      fields) printf 'key generated\n' >> "$t/manifest" ;;
      collision) printf 'key imported .ssh/key.pub %s %s 600\n' "$fp" "$hash" >> "$t/manifest" ;;
      unknown) printf 'unknown record\n' >> "$t/manifest" ;;
      nul) printf '\000' >> "$t/manifest" ;;
      duplicate-header) printf '# atlas-ssh-manifest v1\n' >> "$t/manifest" ;;
      duplicate-github) printf 'github %s\n' "$fp" >> "$t/manifest" ;;
    esac
    if _ssh_manifest_parse "$t/manifest" '' 2>/dev/null; then
      printf 'FAIL parser %s\n' "$mutation"; exit 1
    fi
    printf 'PASS parser rejected %s\n' "$mutation"
  done
  sed 's/$/\r/' "$t/src/config/ssh/manifest" > "$t/crlf"
  if ! _ssh_manifest_parse "$t/crlf" "$t/src/home"; then printf 'FAIL CRLF manifest\n'; exit 1; fi
  printf 'PASS CRLF manifest\n'
  cp "$t/good.tar" "$t/exact-limit.tar" || exit 1
  truncate -s 33554432 "$t/exact-limit.tar" || exit 1
  rm -rf -- "$t/out" || exit 1
  if ! _ssh_archive_validate "$t/exact-limit.tar" "$t/out"; then printf 'FAIL exact archive limit\n'; exit 1; fi
  printf 'PASS exact archive limit\n'
  cp "$t/src/home/.ssh/key" "$t/save" || exit 1
  printf '\n' >> "$t/src/home/.ssh/key"
  tar -cf "$t/hash.tar" -C "$t/src" . || exit 1
  reject "$t/hash.tar" private-byte-mismatch || exit 1
  cp "$t/save" "$t/src/home/.ssh/key" || exit 1
  # A private basename ending .pub is legitimate; roles derive from records.
  mv "$t/src/home/.ssh/key.pub" "$t/src/home/.ssh/key.pub.pub" || exit 1
  mv "$t/src/home/.ssh/key" "$t/src/home/.ssh/key.pub" || exit 1
  sed -i 's@ .ssh/key @ .ssh/key.pub @' "$t/src/config/ssh/manifest" || exit 1
  tar -cf "$t/suffix.tar" -C "$t/src" . || exit 1
  rm -rf -- "$t/out" || exit 1
  if ! _ssh_archive_validate "$t/suffix.tar" "$t/out"; then printf 'FAIL private .pub suffix\n'; exit 1; fi
  [ "$(stat -c %a "$t/out/home/.ssh/key.pub")" = 600 ] || exit 1
  [ "$(stat -c %a "$t/out/home/.ssh/key.pub.pub")" = 644 ] || exit 1
  printf 'PASS private .pub suffix\n'
  # A deliberately public disposable fixture passphrase, never a user secret.
  rm "$t/src/home/.ssh/key.pub" "$t/src/home/.ssh/key.pub.pub" || exit 1
  ssh-keygen -q -t rsa -b 2048 -m PEM -N synthetic-fixture-only -f "$t/src/home/.ssh/pem" || exit 1
  fp=$(_ssh_fp_of_pub "$t/src/home/.ssh/pem.pub") || exit 1
  hash=$(_ssh_hash_of "$t/src/home/.ssh/pem") || exit 1
  printf '# atlas-ssh-manifest v1\nkey imported .ssh/pem %s %s 600\n' "$fp" "$hash" > "$t/src/config/ssh/manifest"
  tar -cf "$t/pem.tar" -C "$t/src" . || exit 1
  rm -rf -- "$t/out" || exit 1
  if ! _ssh_archive_validate "$t/pem.tar" "$t/out"; then printf 'FAIL encrypted RSA PEM\n'; exit 1; fi
  printf 'PASS encrypted RSA PEM\n'
  printf 'SYNTHETIC_PRIVATE_CANARY\ninvalid\nSYNTHETIC_PRIVATE_CANARY\n' > "$t/src/home/.ssh/pem"
  hash=$(_ssh_hash_of "$t/src/home/.ssh/pem") || exit 1
  printf '# atlas-ssh-manifest v1\nkey imported .ssh/pem %s %s 600\n' "$fp" "$hash" > "$t/src/config/ssh/manifest"
  tar -cf "$t/canary.tar" -C "$t/src" . || exit 1
  rm -rf -- "$t/out" || exit 1
  if (set -x; _ssh_archive_validate "$t/canary.tar" "$t/out") > "$t/trace" 2>&1; then
    printf 'FAIL malformed private envelope\n'; exit 1
  fi
  if grep -q SYNTHETIC_PRIVATE_CANARY "$t/trace"; then printf 'FAIL xtrace private leak\n'; exit 1; fi
  printf 'PASS malformed private envelope without xtrace leak\n'
) && _t_ok 'SSH recovery archive validation' || _t_fail 'SSH recovery archive validation'
