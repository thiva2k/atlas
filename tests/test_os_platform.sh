#!/usr/bin/env bash
# All roots and release files are synthetic; never source release text.
_os_platform_fixture() (
  source "$ATLAS_ROOT/internal/os.sh"
  declare -F _os_platform_detect_at >/dev/null || exit 1
  local t output rc=0
  t=$(mktemp -d /tmp/atlas-platform.XXXXXX) || exit 1
  trap 'rm -rf -- "$t"' EXIT
  mkdir -p "$t/etc" "$t/usr/lib/sysimage/rpm" "$t/var/lib/dpkg" "$t/run" || exit 1
  : > "$t/usr/lib/sysimage/rpm/rpmdb.sqlite"; : > "$t/var/lib/dpkg/status"
  printf 'ID=fedora\nVERSION_ID="44"\n' > "$t/etc/os-release"
  _os_platform_command_available() { case "${missing:-}:$1" in "$1:$1") return 1 ;; esac; [ "$1" != rpm-ostree ]; }
  _os_platform_rpm_native() { [ "${nonnative:-0}" = 0 ]; }
  _os_platform_mount_mutable() { [ "${readonly:-0}" = 0 ]; }
  case "$1" in
    debian) printf 'ID=debian\nVERSION_ID=13\n' > "$t/etc/os-release" ;;
    ubuntu) printf "ID='ubuntu'\nVERSION_ID=24.04\n" > "$t/etc/os-release" ;;
    duplicate) printf 'ID=fedora\nID=fedora\nVERSION_ID=44\n' > "$t/etc/os-release" ;;
    missing) printf 'ID=fedora\n' > "$t/etc/os-release" ;;
    malformed) printf 'ID=Fedora\nVERSION_ID=44\n' > "$t/etc/os-release" ;;
    malicious) printf 'ID=$(touch %s/pwn)\nVERSION_ID=44\n' "$t" > "$t/etc/os-release" ;;
    unknown) printf 'ID=centos\nID_LIKE=fedora\nVERSION_ID=9\n' > "$t/etc/os-release" ;;
    ostree_query)
      _os_platform_command_available() { return 0; }
      rpm-ostree() { printf '{"deployments":[]}'; }
      ;;
    duplicate_other) printf 'ID=fedora\nVERSION_ID=44\nNAME=one\nNAME=two\n' > "$t/etc/os-release" ;;
    malformed_other) printf 'ID=fedora\nVERSION_ID=44\nGARBAGE\n' > "$t/etc/os-release" ;;
    malformed_key) printf 'ID=fedora\nVERSION_ID=44\nID =evil\n' > "$t/etc/os-release" ;;
    unclosed_quote) printf 'ID=fedora\nVERSION_ID=44\nNAME="bad\n' > "$t/etc/os-release" ;;
    trailing_garbage) printf 'ID=fedora\nVERSION_ID=44\nNAME="good"bad\n' > "$t/etc/os-release" ;;
    symlink) mv "$t/etc/os-release" "$t/etc/release-target"; ln -s release-target "$t/etc/os-release" ;;
    oversized_symlink) mv "$t/etc/os-release" "$t/etc/release-target"; ln -s release-target "$t/etc/os-release"; head -c 70000 /dev/zero | tr '\0' '\n' >> "$t/etc/release-target" ;;
    oversized) printf 'ID=fedora\nVERSION_ID=44\n' > "$t/etc/os-release"; head -c 70000 /dev/zero | tr '\0' x >> "$t/etc/os-release" ;;
    duplicate_version) printf 'ID=fedora\nVERSION_ID=44\nVERSION_ID=44\n' > "$t/etc/os-release" ;;
    no_backend) missing=rpm ;;
    nonnative) nonnative=1 ;;
    dpkg_override) printf 'ID=debian\nVERSION_ID=13\n' > "$t/etc/os-release"; DPKG_ROOT=/alternate ;;
    no_db) rm "$t/usr/lib/sysimage/rpm/rpmdb.sqlite" ;;
    readonly) readonly=1 ;;
    ostree) : > "$t/run/ostree-booted" ;;
    transaction) : > "$t/run/transactional-update" ;;
    badarch) arch='x86 64' ;;
    descriptive) cat >> "$t/etc/os-release" <<'DATA'
NAME="Fedora Linux"
PRETTY_NAME="Fedora Linux 44 (KDE Plasma Desktop Edition)"
HOME_URL="https://fedoraproject.org/"
ANSI_COLOR="0;38;2;60;110;180"
DATA
      ;;
    missing_cmp) cmp() { return 127; } ;;
    wc_error) wc() { command wc "$@"; return 1; } ;;
    wc_invalid) wc() { printf 'invalid\n'; } ;;
    tr_error) set +o pipefail; tr() { command tr "$@"; return 1; } ;;
    nul_release) printf 'ID=fedora\000\nVERSION_ID=44\n' > "$t/etc/os-release" ;;
    fedora) ;;
    *) exit 1 ;;
  esac
  output=$(_os_platform_detect_at "$t" "${arch:-x86_64}") || rc=$?
  [ ! -e "$t/pwn" ] || exit 1
  case "$1" in
    fedora|descriptive|symlink|missing_cmp) [ "$rc:$output" = $'0:fedora\t44\tx86_64\tmutable' ] ;;
    debian) [ "$rc:$output" = $'0:debian\t13\tx86_64\tmutable' ] ;;
    ubuntu) [ "$rc:$output" = $'0:ubuntu\t24.04\tx86_64\tmutable' ] ;;
    *) [ "$rc" = 1 ] && [ -z "$output" ] ;;
  esac
)
for platform_case in fedora missing_cmp wc_error wc_invalid tr_error nul_release descriptive symlink oversized_symlink debian ubuntu duplicate missing malformed malicious unknown duplicate_other malformed_other malformed_key unclosed_quote trailing_garbage oversized duplicate_version ostree_query no_backend nonnative dpkg_override no_db readonly ostree transaction badarch; do
  assert_status "platform detection $platform_case" 0 _os_platform_fixture "$platform_case"
done

_os_platform_probe_fixture() (
  source "$ATLAS_ROOT/internal/os.sh"
  case "$1" in
    rpm_ok) rpm() { printf '/usr/lib/sysimage/rpm\n'; }; _os_platform_rpm_native ;;
    rpm_bad) rpm() { printf '/tmp/other\n'; }; ! _os_platform_rpm_native ;;
    rpm_error) rpm() { return 1; }; ! _os_platform_rpm_native ;;
    rpm_extra) rpm() { printf '/usr/lib/sysimage/rpm\nextra\n'; }; ! _os_platform_rpm_native ;;
    mount_rw) findmnt() { printf 'rw,relatime\n'; }; _os_platform_mount_mutable ;;
    mount_btrfs) findmnt() { printf '%s\n' 'rw,relatime,subvol=/@'; }; _os_platform_mount_mutable ;;
    mount_escaped) findmnt() { printf '%s\n' 'rw,lowerdir=/path\040with\040spaces'; }; _os_platform_mount_mutable ;;
    mount_ro) findmnt() { printf 'ro,relatime\n'; }; ! _os_platform_mount_mutable ;;
    mount_no_rw) findmnt() { printf 'relatime,foo\n'; }; ! _os_platform_mount_mutable ;;
    mount_mixed) findmnt() { printf 'rw,ro,relatime\n'; }; ! _os_platform_mount_mutable ;;
    mount_empty_token) findmnt() { printf 'rw,,relatime\n'; }; ! _os_platform_mount_mutable ;;
    mount_error) findmnt() { return 1; }; ! _os_platform_mount_mutable ;;
    mount_missing) _os_platform_command_available() { return 1; }; ! _os_platform_mount_mutable ;;
    mount_multiline) findmnt() { printf 'rw,relatime\nrw,other\n'; }; ! _os_platform_mount_mutable ;;
    public_args) _os_platform_detect_at() { return 0; }; ! os::platform_detect /tmp ;;
  esac
)
for probe_case in rpm_ok rpm_bad rpm_error rpm_extra mount_rw mount_btrfs mount_escaped mount_ro mount_no_rw mount_mixed mount_empty_token mount_error mount_missing mount_multiline public_args; do
  assert_status "platform probe $probe_case" 0 _os_platform_probe_fixture "$probe_case"
done

_os_platform_no_ostree_execution() (
  source "$ATLAS_ROOT/internal/os.sh"
  local t output rc=0
  t=$(mktemp -d /tmp/atlas-platform-ostree.XXXXXX) || exit 1
  trap 'rm -rf -- "$t"' EXIT
  mkdir -p "$t/etc" "$t/usr/lib/sysimage/rpm" || exit 1
  printf 'ID=fedora\nVERSION_ID=44\n' > "$t/etc/os-release"
  : > "$t/usr/lib/sysimage/rpm/rpmdb.sqlite"
  _os_platform_command_available() { return 0; }
  _os_platform_rpm_native() { return 0; }
  # A sentinel stands in for a hung status process. Neither helper may execute.
  timeout() { printf invoked > "$t/invoked"; return 0; }
  rpm-ostree() { printf invoked > "$t/invoked"; return 0; }
  output=$(_os_platform_detect_at "$t" x86_64) || rc=$?
  [ "$rc" = 1 ] && [ -z "$output" ] && [ ! -e "$t/invoked" ]
)
assert_status "platform refuses rpm-ostree without executing status" 0 _os_platform_no_ostree_execution
