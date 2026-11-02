#!/usr/bin/env bash
# Private user-file fixtures with real Git and mocked native package boundaries.
# hook() invokes each production hook conditionally, matching the runner: errexit
# is suspended recursively, so every fallible operation must propagate failure.
PRE='
set -euo pipefail
export HOME="$(mktemp -d)"; trap "rm -rf \"$HOME\"" EXIT
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share" XDG_STATE_HOME="$HOME/.local/state"
export XDG_CACHE_HOME="$HOME/.cache" XDG_RUNTIME_DIR="$HOME/runtime"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
export GIT_CONFIG_SYSTEM=/dev/null
export ATLAS_CONFIG_HOME="$HOME/.config/atlas"
export ATLAS_STATE_DIR="$HOME/.local/state/atlas"
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/internal/env.sh"
os::dnf_install() { return 99; }
os::platform_detect() { printf "fedora\t44\tx86_64\tmutable\n"; }
os::native_pkg_probe() { return 0; }
os::native_pkg_owner() { printf "git-core.x86_64\n"; }
os::native_pkg_install() { printf "NATIVE:%s\n" "$*" >> "$HOME/package-calls"; return 0; }
hook() { local verb="$1"; shift; if "module::$verb" "$@"; then return 0; else return $?; fi; }
source "$ATLAS_ROOT/modules/core/git/module.sh"
'

# check is unsatisfied before install, satisfied after
assert_status "git check unsatisfied before install" 1 bash -c "$PRE"' hook check'
assert_status "git check satisfied after install"    0 bash -c "$PRE"' hook install >/dev/null 2>&1; hook check'

# install creates the Atlas-owned fragment
assert_status "git install writes the managed fragment" 0 \
  bash -c "$PRE"' hook install >/dev/null 2>&1; [ -r "$ATLAS_CONFIG_HOME/git/gitconfig" ]'

# a managed value resolves through the include
# NOTE: `git config --global --get` alone does NOT expand include.path (real,
# documented git behavior: --includes defaults to off whenever an explicit
# scope selector like --global/--system/--local/--file is given, verified
# against git 2.43.0 here). `--includes` forces expansion for this read while
# keeping the read scoped to the global file, exactly matching this test's
# intent ("a managed value resolves through the include").
assert_eq "git init.defaultBranch resolves to main" \
  "$(bash -c "$PRE"' hook install >/dev/null 2>&1; git config --global --includes --get init.defaultBranch')" "main"

# install is idempotent: exactly one include.path line after running twice
assert_eq "git install is idempotent (one include line)" \
  "$(bash -c "$PRE"' hook install >/dev/null 2>&1; hook install >/dev/null 2>&1; git config --global --get-all include.path | wc -l | tr -d " "')" "1"

# identity is written from env/atlas.env
assert_eq "git identity set from env" \
  "$(bash -c "$PRE"' export ATLAS_GIT_USER_NAME="Ada Lovelace"; hook install >/dev/null 2>&1; git config --global --get user.name')" "Ada Lovelace"

# a pre-existing identity is never overwritten
assert_eq "git existing identity not clobbered" \
  "$(bash -c "$PRE"' git config --global user.name "Pre Existing"; export ATLAS_GIT_USER_NAME="Ada"; hook install >/dev/null 2>&1; git config --global --get user.name')" "Pre Existing"

# install succeeds even with no identity available (non-blocking)
assert_status "git install succeeds without identity" 0 bash -c "$PRE"' hook install'

# Native package absence is tested through the resolution seam, never the host.
assert_status "git installs native package only after established absence" 0 bash -c "$PRE"'
  _git_native_executable_present() { [ -f "$HOME/package-calls" ]; }
  _git_resolve_executable() { [ -f "$HOME/package-calls" ] && { printf "/usr/bin/git\n"; return 0; }; return 1; }
  os::native_pkg_probe() { [ -f "$HOME/package-calls" ]; }
  hook install >/dev/null 2>&1 || exit 1
  grep -qx "NATIVE:git" "$HOME/package-calls"'

# verify: a clean pre-install workstation is valid, but adopted state must be healthy
assert_status "git verify passes before install (not installed)" 0 bash -c "$PRE"' hook verify'
assert_status "git verify passes after install" 0 bash -c "$PRE"' hook install >/dev/null 2>&1; hook verify'

assert_status "git verify fails when Atlas marker exists but fragment is missing" 1 bash -c "$PRE"'
  mkdir -p "$(dirname "$(_git_install_marker)")"
  : > "$(_git_install_marker)"
  hook verify'

assert_status "git verify fails when fragment exists but include is missing" 1 bash -c "$PRE"'
  mkdir -p "$ATLAS_CONFIG_HOME/git"
  cp "$_GIT_MODULE_DIR/config/gitconfig" "$ATLAS_CONFIG_HOME/git/gitconfig"
  hook verify'

# --- include placement: Atlas provides defaults, the user always wins ---------
# RFC-0001 §4.4. git resolves config positionally (last value wins) and expands
# an include at the position of the directive, so the Atlas [include] block must
# be the FIRST section of the global config. `git config --add` appends, which
# would make Atlas silently override the user's own settings.

# a user's pre-existing value survives; an unclaimed managed key still applies
assert_eq "git user's pull.rebase survives install" \
  "$(bash -c "$PRE"'
    printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
    hook install >/dev/null 2>&1
    git config --global --includes --get pull.rebase')" "false"

assert_eq "git unclaimed managed key still applies" \
  "$(bash -c "$PRE"'
    printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
    hook install >/dev/null 2>&1
    git config --global --includes --get init.defaultBranch')" "main"

# the user's file is preserved byte-for-byte below the include block
assert_status "git install preserves user content byte-for-byte" 0 bash -c "$PRE"'
  printf "# my config\n[user]\n\tname = Zed\n\n[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
  cp "$GIT_CONFIG_GLOBAL" "$HOME/orig"
  hook install >/dev/null 2>&1
  tail -n +4 "$GIT_CONFIG_GLOBAL" > "$HOME/after"
  cmp -s "$HOME/orig" "$HOME/after"'

# idempotent against a pre-populated file: one include line, byte-stable
assert_eq "git install idempotent on pre-populated config (one include)" \
  "$(bash -c "$PRE"'
    printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
    hook install >/dev/null 2>&1; hook install >/dev/null 2>&1
    git config --global --get-all include.path | wc -l | tr -d " "')" "1"

assert_status "git second install leaves config byte-identical" 0 bash -c "$PRE"'
  printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
  hook install >/dev/null 2>&1
  cp "$GIT_CONFIG_GLOBAL" "$HOME/first"
  hook install >/dev/null 2>&1
  cmp -s "$HOME/first" "$GIT_CONFIG_GLOBAL"'

# a symlinked ~/.gitconfig (chezmoi/stow) stays a symlink; the target is rewritten
assert_status "git symlinked config preserved and target rewritten" 0 bash -c "$PRE"'
  mkdir -p "$HOME/dots"
  printf "[pull]\n\trebase = false\n" > "$HOME/dots/gitconfig"
  ln -s "$HOME/dots/gitconfig" "$GIT_CONFIG_GLOBAL"
  hook install >/dev/null 2>&1
  [ -L "$GIT_CONFIG_GLOBAL" ] || exit 1
  [ "$(git config --global --includes --get pull.rebase)" = false ] || exit 1
  head -n 1 "$HOME/dots/gitconfig" | grep -qxF "[include]"'

# file mode is preserved (users keep 600 on configs holding credentials)
assert_eq "git install preserves config file mode" \
  "$(bash -c "$PRE"'
    printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
    chmod 600 "$GIT_CONFIG_GLOBAL"
    hook install >/dev/null 2>&1
    stat -c %a "$GIT_CONFIG_GLOBAL"')" "600"

# a pre-existing lock means another writer: refuse, and do not touch the file
assert_status "git install refuses when config is locked" 4 bash -c "$PRE"'
  printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
  : > "$GIT_CONFIG_GLOBAL.lock"
  hook install'

# die() exits, so contain the hook in a subshell exactly as the runner does
assert_status "git locked config left unmodified" 0 bash -c "$PRE"'
  printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
  cp "$GIT_CONFIG_GLOBAL" "$HOME/orig"
  : > "$GIT_CONFIG_GLOBAL.lock"
  ( hook install ) >/dev/null 2>&1 || true
  cmp -s "$HOME/orig" "$GIT_CONFIG_GLOBAL"'

# migration: an include appended at the BOTTOM by an older Atlas is relocated
assert_eq "git migrates a bottom-appended include (user wins)" \
  "$(bash -c "$PRE"'
    frag="$ATLAS_CONFIG_HOME/git/gitconfig"
    mkdir -p "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
    mkdir -p "$(dirname "$frag")"; : > "$frag"
    printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
    git config --global --add include.path "$frag"
    hook install >/dev/null 2>&1
    git config --global --includes --get pull.rebase')" "false"

assert_eq "git migration leaves exactly one include line" \
  "$(bash -c "$PRE"'
    frag="$ATLAS_CONFIG_HOME/git/gitconfig"
    mkdir -p "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
    mkdir -p "$(dirname "$frag")"; : > "$frag"
    printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
    git config --global --add include.path "$frag"
    hook install >/dev/null 2>&1
    git config --global --get-all include.path | wc -l | tr -d " "')" "1"

assert_eq "git migration puts the include block at the very top" \
  "$(bash -c "$PRE"'
    frag="$ATLAS_CONFIG_HOME/git/gitconfig"
    mkdir -p "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
    mkdir -p "$(dirname "$frag")"; : > "$frag"
    printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
    git config --global --add include.path "$frag"
    hook install >/dev/null 2>&1
    head -n 1 "$GIT_CONFIG_GLOBAL"')" "[include]"

# health is "the fragment resolves", not "Atlas'"'"'s value wins": a user who
# deliberately overrides a managed key must not be told the module is broken
assert_status "git verify passes when user overrides a managed key" 0 bash -c "$PRE"'
  printf "[init]\n\tdefaultBranch = master\n" > "$GIT_CONFIG_GLOBAL"
  hook install >/dev/null 2>&1
  [ "$(git config --global --includes --get init.defaultBranch)" = master ] || exit 1
  hook verify'

# an emptied fragment is broken even if the user happens to set the same key
assert_status "git verify fails on an emptied fragment" 1 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  : > "$ATLAS_CONFIG_HOME/git/gitconfig"
  git config --global init.defaultBranch main
  hook verify'

# the inline `[include] path = …` form git accepts but never writes itself
assert_eq "git migrates an inline include without duplicating it" \
  "$(bash -c "$PRE"'
    frag="$ATLAS_CONFIG_HOME/git/gitconfig"
    mkdir -p "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
    mkdir -p "$(dirname "$frag")"; : > "$frag"
    printf "[include] path = %s\n[pull]\n\trebase = false\n" "$frag" > "$GIT_CONFIG_GLOBAL"
    hook install >/dev/null 2>&1
    git config --global --get-all include.path | wc -l | tr -d " "')" "1"

# a user's own unrelated include must survive migration untouched
assert_eq "git migration leaves a foreign include alone" \
  "$(bash -c "$PRE"'
    frag="$ATLAS_CONFIG_HOME/git/gitconfig"
    mkdir -p "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
    mkdir -p "$(dirname "$frag")"; : > "$frag"; : > "$HOME/theirs"
    printf "[include]\n\tpath = %s\n\tpath = %s\n" "$HOME/theirs" "$frag" > "$GIT_CONFIG_GLOBAL"
    hook install >/dev/null 2>&1
    git config --global --get-all include.path | grep -cxF "$HOME/theirs"')" "1"

# `[includeIf]` is a different section and must never be stripped
assert_eq "git migration never strips an includeIf section" \
  "$(bash -c "$PRE"'
    frag="$ATLAS_CONFIG_HOME/git/gitconfig"
    mkdir -p "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
    mkdir -p "$(dirname "$frag")"; : > "$frag"; : > "$HOME/work"
    printf "[includeIf \"gitdir:~/w/\"]\n\tpath = %s\n" "$HOME/work" > "$GIT_CONFIG_GLOBAL"
    hook install >/dev/null 2>&1
    grep -c "includeIf" "$GIT_CONFIG_GLOBAL"')" "1"

# migrating must not leave the old, now-empty [include] header behind
assert_eq "git migration leaves no orphan include header" \
  "$(bash -c "$PRE"'
    frag="$ATLAS_CONFIG_HOME/git/gitconfig"
    mkdir -p "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
    mkdir -p "$(dirname "$frag")"; : > "$frag"
    printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
    git config --global --add include.path "$frag"
    hook install >/dev/null 2>&1
    grep -cxF "[include]" "$GIT_CONFIG_GLOBAL"')" "1"

# --- through the real runner --------------------------------------------------
# Every assertion above calls the hooks directly. These drive the module the way
# `atlas` actually does: runner::run sources it into its own `set -euo pipefail`
# subshell and fans the verb out. Nothing else exercises that seam.
#
# `set +e; set -uo pipefail` mirrors the `atlas` entrypoint (note `set -uo pipefail`
# alone would NOT clear the `-e` PRE turned on).
# It matters: runner::run tallies failures via `out="$(_runner_run_module …)"`, so
# under a caller's `set -e` the shell would die on the first failing module and
# never reach the tally. Hooks still get `set -euo pipefail` from runner::run's
# own subshell.
RUN="$PRE"'
os::platform_detect() { printf "fedora\t44\tx86_64\tmutable\n"; }
set +e; set -uo pipefail
source "$ATLAS_ROOT/internal/module.sh"
source "$ATLAS_ROOT/internal/runner.sh"
'
assert_status "git installs cleanly through runner::run" 0 bash -c "$RUN"' runner::run install core/git'
assert_status "git verifies through runner::run"         0 bash -c "$RUN"' runner::run install core/git >/dev/null 2>&1; runner::run verify core/git'
assert_status "git verifies cleanly through runner::run before install" 0 bash -c "$RUN"' runner::run verify core/git'
assert_status "git updates through runner::run"          0 bash -c "$RUN"' runner::run install core/git >/dev/null 2>&1; runner::run update core/git'

# a second install is skipped by the runner, not re-run
assert_contains "runner skips an already-satisfied git" \
  "$(bash -c "$RUN"' runner::run install core/git >/dev/null 2>&1; runner::run install core/git 2>&1')" \
  "already satisfied"

# a module failure surfaces as exit 4 through the runner, not a stack trace
assert_status "runner reports git install failure as exit 4" 4 bash -c "$RUN"'
  printf "[pull\n" > "$GIT_CONFIG_GLOBAL"
  runner::run install core/git'

# --- optional hooks: update / remove (RFC-0001 §4.7) --------------------------

# update re-applies the managed fragment (picks up changes to Atlas's defaults)
assert_status "git update restores a tampered fragment" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  : > "$ATLAS_CONFIG_HOME/git/gitconfig"
  hook update >/dev/null 2>&1
  hook verify'

# update never sets identity and never installs a package
assert_eq "git update does not touch identity" \
  "$(bash -c "$PRE"'
    hook install >/dev/null 2>&1
    export ATLAS_GIT_USER_NAME="Ada"
    hook update >/dev/null 2>&1
    git config --global --get user.name')" ""

# remove: the include goes, the fragment goes, the user's file survives intact
assert_status "git remove restores the config byte-for-byte" 0 bash -c "$PRE"'
  printf "# mine\n[user]\n\tname = Zed\n[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
  cp "$GIT_CONFIG_GLOBAL" "$HOME/orig"
  hook install >/dev/null 2>&1
  hook remove  >/dev/null 2>&1
  cmp -s "$HOME/orig" "$GIT_CONFIG_GLOBAL"'

assert_status "git remove deletes the managed fragment" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  hook remove  >/dev/null 2>&1
  [ ! -e "$ATLAS_CONFIG_HOME/git/gitconfig" ]'

assert_status "git remove clears the installed-state marker" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  hook remove  >/dev/null 2>&1
  [ ! -e "$(_git_install_marker)" ]'

assert_status "git check is unsatisfied after remove" 1 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  hook remove  >/dev/null 2>&1
  hook check'

# remove is safely re-runnable and never touches the user's identity
assert_status "git remove is idempotent" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  hook remove  >/dev/null 2>&1
  hook remove'

assert_eq "git remove leaves identity alone" \
  "$(bash -c "$PRE"'
    git config --global user.name "Zed"
    hook install >/dev/null 2>&1
    hook remove  >/dev/null 2>&1
    git config --global --get user.name')" "Zed"

# remove on a machine Atlas never touched is a clean no-op
assert_status "git remove is a no-op when nothing is installed" 0 bash -c "$PRE"' hook remove'

# install after remove restores everything (full lifecycle round-trip)
assert_status "git install -> remove -> install round-trips" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  hook remove  >/dev/null 2>&1
  hook install >/dev/null 2>&1
  hook verify'

# remove refuses a locked config rather than half-editing it
assert_status "git remove refuses when config is locked" 4 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  : > "$GIT_CONFIG_GLOBAL.lock"
  hook remove'

# on a config git cannot read, remove must refuse -- not delete the fragment and
# leave a dangling include.path behind (a silent half-revert)
assert_status "git remove refuses an unparseable config" 4 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  printf "[pull\n" > "$GIT_CONFIG_GLOBAL"
  hook remove'

assert_status "git remove keeps the fragment when it refuses" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1
  printf "[pull\n" > "$GIT_CONFIG_GLOBAL"
  ( hook remove ) >/dev/null 2>&1 || true
  [ -r "$ATLAS_CONFIG_HOME/git/gitconfig" ]'

# --- refuse to proceed rather than damage a config we cannot safely rewrite ---
# Each asserts BOTH the exit code and that the file was left untouched. die()
# exits, so the hook is contained in a subshell exactly as internal/runner.sh does.

assert_status "git install refuses an unparseable config" 4 bash -c "$PRE"'
  printf "[pull\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
  hook install'

assert_status "git unparseable config left unmodified" 0 bash -c "$PRE"'
  printf "[pull\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
  cp "$GIT_CONFIG_GLOBAL" "$HOME/orig"
  ( hook install ) >/dev/null 2>&1 || true
  cmp -s "$HOME/orig" "$GIT_CONFIG_GLOBAL"'

assert_status "git install refuses a dangling symlink config" 4 bash -c "$PRE"'
  ln -s "$HOME/nowhere/gitconfig" "$GIT_CONFIG_GLOBAL"
  hook install'

assert_status "git install refuses a non-regular-file config" 4 bash -c "$PRE"'
  mkdir -p "$GIT_CONFIG_GLOBAL"
  hook install'

assert_status "git install refuses an unwritable config" 4 bash -c "$PRE"'
  printf "[pull]\n\trebase = false\n" > "$GIT_CONFIG_GLOBAL"
  chmod 444 "$GIT_CONFIG_GLOBAL"
  hook install'

# Portability/state regressions: every hook uses the runner conditional context.
assert_status "git publishes strict ready state" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1 || exit 1
  grep -qx "schema=atlas-git-v1" "$(_git_install_marker)" &&
  grep -qx "state=ready" "$(_git_install_marker)" &&
  [ "$(stat -c %a "$(_git_install_marker)")" = 600 ]'
assert_status "git refuses locked absent config before fragment or marker writes" 0 bash -c "$PRE"'
  : > "$GIT_CONFIG_GLOBAL.lock"
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  [ ! -e "$(_git_fragment)" ] && [ ! -e "$(_git_install_marker)" ] && [ ! -e "$HOME/package-calls" ]'
assert_status "git refuses locked empty config before fragment or marker writes" 0 bash -c "$PRE"'
  : > "$GIT_CONFIG_GLOBAL"; : > "$GIT_CONFIG_GLOBAL.lock"
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  [ ! -s "$GIT_CONFIG_GLOBAL" ] && [ ! -e "$(_git_fragment)" ] && [ ! -e "$(_git_install_marker)" ]'
assert_status "git markerless fragment is not mutation authority" 0 bash -c "$PRE"'
  mkdir -p "$(_git_fragment_dir)"; printf "user data\n" > "$(_git_fragment)"
  cp "$(_git_fragment)" "$HOME/before"
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  cmp "$HOME/before" "$(_git_fragment)" && [ ! -e "$(_git_install_marker)" ]'
assert_status "git preserves explicitly empty identity" 0 bash -c "$PRE"'
  git config --global user.name ""
  export ATLAS_GIT_USER_NAME=Ada
  hook install >/dev/null 2>&1 || exit 1
  [ "$(git config --global --get user.name)" = "" ]'
assert_status "git pending ready-publication failure resumes safely" 0 bash -c "$PRE"'
  mv() { if [ "${*: -1}" = "$(_git_install_marker)" ] && grep -qx "state=ready" "${*: -2:1}"; then return 1; fi; command mv "$@"; }
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  grep -qx "state=installing" "$(_git_install_marker)" || exit 1
  unset -f mv
  hook install >/dev/null 2>&1 && hook verify'

for tuple in 'fedora 44 git-core.x86_64' 'debian 13 git' 'ubuntu 24.04 git:amd64' 'ubuntu 26.04 git'; do
  read -r distro release owner <<< "$tuple"
  assert_status "git exact mapping $distro $release" 0 bash -c "$PRE"'
    os::platform_detect() { printf "%s\t%s\tx86_64\tmutable\n" "$1" "$2"; }
    distro="$1"; release="$2"; expected_owner="$3"
    os::platform_detect() { printf "%s\t%s\tx86_64\tmutable\n" "$distro" "$release"; }
    os::native_pkg_owner() { printf "%s\n" "$expected_owner"; }
    hook install >/dev/null 2>&1 && hook verify' _ "$distro" "$release" "$owner"
done
for tuple in 'fedora 45 x86_64' 'debian 12 x86_64' 'ubuntu 24.04 aarch64'; do
  assert_status "git refuses unreviewed tuple $tuple" 0 bash -c "$PRE"'
    tuple="$1"
    os::platform_detect() { printf "%s\t%s\t%s\tmutable\n" $tuple; }
    if ( hook install ) >/dev/null 2>&1; then exit 1; fi
    [ ! -e "$(_git_fragment)" ] && [ ! -e "$(_git_install_marker)" ] && [ ! -e "$HOME/package-calls" ]' _ "$tuple"
done
for bad in schema duplicate missing mode symlink dangling foreign path source hash state unknown nul unterminated; do
  assert_status "git rejects $bad marker unchanged" 0 bash -c "$PRE"'
    hook install >/dev/null 2>&1 || exit 1
    marker="$(_git_install_marker)"
    case "$1" in
      schema) sed -i s/atlas-git-v1/atlas-git-v2/ "$marker" ;;
      duplicate) printf "state=ready\n" >> "$marker" ;;
      missing) sed -i /native_identity=/d "$marker" ;;
      mode) chmod 644 "$marker" ;;
      symlink) mv "$marker" "$HOME/realmarker"; ln -s "$HOME/realmarker" "$marker" ;;
      dangling) rm "$marker"; ln -s "$HOME/missing-marker" "$marker" ;;
      foreign) sed -i s/fedora:44/debian:13/ "$marker" ;;
      path) sed -i "s|^global_config=.*|global_config=$HOME/other|" "$marker" ;;
      source) sed -i s/git-core.x86_64/git:arm64/ "$marker" ;;
      hash) sed -i "s/^fragment_after=.*/fragment_after=absent/" "$marker" ;;
      state) sed -i s/state=ready/state=surprise/ "$marker" ;;
      unknown) printf "surprise=value\n" >> "$marker" ;;
      nul) printf "\0" >> "$marker" ;;
      unterminated) truncate -s -1 "$marker" ;;
    esac
    cp -P "$marker" "$HOME/marker-before"
    cp "$(_git_fragment)" "$HOME/fragment-before"; cp "$GIT_CONFIG_GLOBAL" "$HOME/global-before"
    if ( hook update ) >/dev/null 2>&1; then exit 1; fi
    if hook verify >/dev/null 2>&1; then exit 1; fi
    if [ -L "$marker" ]; then [ "$(readlink "$marker")" = "$(readlink "$HOME/marker-before")" ] || exit 1
    else cmp "$marker" "$HOME/marker-before" || exit 1; fi
    cmp "$(_git_fragment)" "$HOME/fragment-before" && cmp "$GIT_CONFIG_GLOBAL" "$HOME/global-before" && [ ! -e "$HOME/package-calls" ]' _ "$bad"
done
assert_status "git read-only unmanaged never creates state" 0 bash -c "$PRE"'
  hook verify >/dev/null 2>&1 || exit 1
  if hook check; then exit 1; fi
  [ ! -e "$ATLAS_STATE_DIR/installed" ] && [ ! -e "$ATLAS_CONFIG_HOME" ]'
assert_status "git legacy marker cannot migrate onto Debian" 0 bash -c "$PRE"'
  mkdir -p "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
  os::platform_detect() { printf "debian\t13\tx86_64\tmutable\n"; }
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  [ ! -s "$(_git_install_marker)" ] && [ ! -e "$(_git_fragment)" ]'
assert_status "git markerless healthy remnants remain read-only compatible" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1 || exit 1
  rm "$(_git_install_marker)"
  hook verify >/dev/null 2>&1 || exit 1
  if ( hook remove ) >/dev/null 2>&1; then exit 1; fi
  hook verify'
assert_status "git ordinary spaces and relative foreign includes survive" 0 bash -c "$PRE"'
  export ATLAS_CONFIG_HOME="$HOME/config with spaces/atlas"
  mkdir "$HOME/global config"
  export GIT_CONFIG_GLOBAL="$HOME/global config/git config"
  printf "[user]\n name = Included Identity\n" > "$HOME/global config/identity"
  printf "[include]\n path = identity\n" > "$GIT_CONFIG_GLOBAL"
  export ATLAS_GIT_USER_NAME=Ignored
  hook install >/dev/null 2>&1 && hook verify &&
  [ "$(git config --global --includes --get user.name)" = "Included Identity" ]'
assert_status "git source switches cannot adopt native or external installs" 0 bash -c "$PRE"'
  mkdir "$HOME/bin"
  printf "#!/usr/bin/bash\nexec /usr/bin/git \"\$@\"\n" > "$HOME/bin/git"; chmod 700 "$HOME/bin/git"
  export PATH="$HOME/bin:$PATH"
  hook install >/dev/null 2>&1 || exit 1
  grep -qx source=external "$(_git_install_marker)" && grep -qx native_identity=none "$(_git_install_marker)" || exit 1
  [ ! -e "$HOME/package-calls" ] || exit 1
  export PATH=/usr/bin:/bin
  if ( hook update ) >/dev/null 2>&1; then exit 1; fi
  grep -qx source=external "$(_git_install_marker)"'
for kind in error installed_missing hidden broken unexpected_owner; do
  assert_status "git refuses $kind without package or config mutation" 0 bash -c "$PRE"'
    case "$1" in
      error) _git_resolve_executable() { return 1; }; _git_native_executable_present() { return 1; }; os::native_pkg_probe() { return 2; } ;;
      installed_missing) _git_resolve_executable() { return 1; }; _git_native_executable_present() { return 1; } ;;
      hidden) _git_resolve_executable() { return 1; } ;;
      broken) mkdir "$HOME/bin"; printf "#!/usr/bin/bash\nexit 1\n" > "$HOME/bin/git"; chmod 700 "$HOME/bin/git"; export PATH="$HOME/bin:$PATH" ;;
      unexpected_owner) os::native_pkg_owner() { printf "git:arm64\n"; } ;;
    esac
    if ( hook install ) >/dev/null 2>&1; then exit 1; fi
    [ ! -e "$(_git_fragment)" ] && [ ! -e "$(_git_install_marker)" ] && [ ! -e "$HOME/package-calls" ]' _ "$kind"
done
assert_status "git partial package failure retries fresh native state" 0 bash -c "$PRE"'
  _git_native_executable_present() { [ -e "$HOME/package-calls" ]; }
  _git_resolve_executable() { [ -e "$HOME/package-calls" ] || return 1; printf "/usr/bin/git\n"; }
  os::native_pkg_probe() { [ -e "$HOME/package-calls" ]; }
  os::native_pkg_install() { printf "attempt\n" >> "$HOME/package-calls"; return 2; }
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  [ ! -e "$(_git_install_marker)" ] && [ ! -e "$(_git_fragment)" ] || exit 1
  hook install >/dev/null 2>&1 && hook verify && [ "$(wc -l < "$HOME/package-calls")" -eq 1 ]'
for verb in install update; do
  for boundary in pending fragment global ready; do
    assert_status "git $verb resumes failure at $boundary publication" 0 bash -c "$PRE"'
      verb="$1"; boundary="$2"
      if [ "$verb" = update ]; then hook install >/dev/null 2>&1 || exit 1; printf "\n# user edit\n" >> "$(_git_fragment)"; fi
      mv() {
        local dest="${*: -1}" src="${*: -2:1}"
        case "$boundary" in
          pending) if [ "$dest" = "$(_git_install_marker)" ] && ! grep -qx state=ready "$src"; then return 1; fi ;;
          ready) if [ "$dest" = "$(_git_install_marker)" ] && grep -qx state=ready "$src"; then return 1; fi ;;
          fragment) [ "$dest" != "$(_git_fragment)" ] || return 1 ;;
          global) [ "$dest" != "$GIT_CONFIG_GLOBAL" ] || return 1 ;;
        esac
        command mv "$@"
      }
      if ( hook "$verb" ) >/dev/null 2>&1; then exit 1; fi
      unset -f mv
      [ ! -e "$GIT_CONFIG_GLOBAL.lock" ] && [ ! -e "$(_git_install_marker).lock" ] || exit 1
      hook "$verb" >/dev/null 2>&1 && hook verify' _ "$verb" "$boundary"
  done
done
for boundary in global fragment marker; do
  assert_status "git removal resumes failure at $boundary" 0 bash -c "$PRE"'
    hook install >/dev/null 2>&1 || exit 1
    boundary="$1"
    mv() { if [ "$boundary" = global ] && [ "${*: -1}" = "$GIT_CONFIG_GLOBAL" ]; then return 1; fi; command mv "$@"; }
    rm() { if [ "$boundary" = fragment ] && [ "${*: -1}" = "$(_git_fragment)" ]; then return 1; fi
      if [ "$boundary" = marker ] && [ "${*: -1}" = "$(_git_install_marker)" ]; then return 1; fi; command rm "$@"; }
    if ( hook remove ) >/dev/null 2>&1; then exit 1; fi
    unset -f rm mv
    grep -qx state=removing "$(_git_install_marker)" || exit 1
    if ( hook install ) >/dev/null 2>&1; then exit 1; fi
    hook remove >/dev/null 2>&1 && hook remove >/dev/null 2>&1 && hook verify' _ "$boundary"
done
assert_status "git pending fragment divergence refuses rebinding" 0 bash -c "$PRE"'
  mv() { [ "${*: -1}" != "$(_git_fragment)" ] || return 1; command mv "$@"; }
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  unset -f mv
  printf "unrelated content\n" > "$(_git_fragment)"
  cp "$(_git_install_marker)" "$HOME/before"
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  if ( hook remove ) >/dev/null 2>&1; then exit 1; fi
  cmp "$HOME/before" "$(_git_install_marker)"'
assert_status "git pending update safely rebinds a changed template" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1 || exit 1
  mv() { [ "${*: -1}" != "$(_git_fragment)" ] || return 1; command mv "$@"; }
  if ( hook update ) >/dev/null 2>&1; then exit 1; fi
  unset -f mv
  mkdir -p "$HOME/module/config"; cp "$_GIT_MODULE_DIR/config/gitconfig" "$HOME/module/config/gitconfig"
  printf "\n# changed template\n" >> "$HOME/module/config/gitconfig"
  _GIT_MODULE_DIR="$HOME/module"
  hook update >/dev/null 2>&1 && hook verify && cmp "$HOME/module/config/gitconfig" "$(_git_fragment)"'
for boundary in fragment global; do
  assert_status "git remove can cancel interrupted install at $boundary" 0 bash -c "$PRE"'
    boundary="$1"
    mv() { if [ "$boundary" = fragment ] && [ "${*: -1}" = "$(_git_fragment)" ]; then return 1; fi
      if [ "$boundary" = global ] && [ "${*: -1}" = "$GIT_CONFIG_GLOBAL" ]; then return 1; fi; command mv "$@"; }
    if ( hook install ) >/dev/null 2>&1; then exit 1; fi
    unset -f mv
    hook remove >/dev/null 2>&1 && hook verify && [ ! -e "$(_git_fragment)" ]' _ "$boundary"
done
assert_status "git module-state lock is never stolen" 0 bash -c "$PRE"'
  mkdir -p "$(dirname "$(_git_install_marker)")"; printf "other writer\n" > "$(_git_install_marker).lock"
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  grep -qx "other writer" "$(_git_install_marker).lock" && [ ! -e "$GIT_CONFIG_GLOBAL.lock" ]'
assert_status "git public runner doctor status and second install" 0 bash -c "$RUN"'
  runner::run install core/git >/dev/null 2>&1 && runner::run doctor core/git >/dev/null 2>&1 &&
  runner::run status core/git >/dev/null 2>&1 && runner::run install core/git >/dev/null 2>&1'
assert_status "git backup restore hooks do not change ownership or user files" 0 bash -c "$PRE"'
  hook backup >/dev/null 2>&1 && hook restore >/dev/null 2>&1 && [ ! -e "$ATLAS_CONFIG_HOME" ] && [ ! -e "$(_git_install_marker)" ]'
assert_status "git reuses Fedora git-core without git metapackage" 0 bash -c "$PRE"'
  os::native_pkg_probe() { [ "$1" = git-core ]; }
  hook install >/dev/null 2>&1 && hook verify && [ ! -e "$HOME/package-calls" ]'

# Executable fixtures preserve real Git config parsing while injecting ordinary
# nonzero statuses at a single requested operation. No signals or real services.
IDENTITY_FIXTURE='
mkdir "$HOME/bin"
cat > "$HOME/bin/git" <<"GIT_STUB"
#!/usr/bin/bash
case "${ATLAS_TEST_GIT_FAULT:-}:$*" in
  query_error:*"--get user.name"*) exit 3 ;;
  query_diagnostic:*"--get user.name"*) printf "fixture query failure\n" >&2; exit 1 ;;
  email_write:*"user.email "*) case "$*" in *--get*) ;; *) exit 1 ;; esac ;;
  competing:*"--get user.name"*)
    if GIT_CONFIG_GLOBAL="$HOME/.gitconfig" /usr/bin/git config --global user.name Racer >/dev/null 2>&1; then exit 3; fi
    printf "blocked\n" > "$HOME/competing-result" ;;
esac
exec /usr/bin/git "$@"
GIT_STUB
chmod 700 "$HOME/bin/git"
export PATH="$HOME/bin:$PATH"
'
for fault in query_error query_diagnostic email_write; do
  assert_status "git identity $fault fails before publication" 0 bash -c "$PRE$IDENTITY_FIXTURE"'
    printf "[pull]\n rebase = false\n" > "$GIT_CONFIG_GLOBAL"; cp "$GIT_CONFIG_GLOBAL" "$HOME/before"
    export ATLAS_GIT_USER_NAME=Ada ATLAS_GIT_USER_EMAIL=ada@example.invalid ATLAS_TEST_GIT_FAULT="$1"
    if ( hook install ) >/dev/null 2>&1; then exit 1; fi
    cmp "$HOME/before" "$GIT_CONFIG_GLOBAL" && [ ! -e "$(_git_fragment)" ] && [ ! -e "$(_git_install_marker)" ] && [ ! -e "$GIT_CONFIG_GLOBAL.lock" ]' _ "$fault"
done
assert_status "git holds real global lock during conditional identity writes" 0 bash -c "$PRE$IDENTITY_FIXTURE"'
  export ATLAS_GIT_USER_NAME=Ada ATLAS_TEST_GIT_FAULT=competing
  hook install >/dev/null 2>&1 && [ "$(/usr/bin/git config --global --get user.name)" = Ada ] && grep -qx blocked "$HOME/competing-result"'
assert_status "git rejects invalid rendered fragment before publication" 0 bash -c "$PRE"'
  mkdir -p "$HOME/module/config"; printf "[broken\n" > "$HOME/module/config/gitconfig"
  _GIT_MODULE_DIR="$HOME/module"
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  [ ! -e "$(_git_install_marker)" ] && [ ! -e "$(_git_fragment)" ] && [ ! -e "$GIT_CONFIG_GLOBAL" ]'
assert_status "git invalid foreign included file fails before publication" 0 bash -c "$PRE"'
  printf "[include]\n path = invalid\n" > "$GIT_CONFIG_GLOBAL"
  printf "[invalid\n" > "$HOME/invalid"
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  [ ! -e "$(_git_install_marker)" ] && [ ! -e "$(_git_fragment)" ]'
assert_status "git read-only rejects dangling marker without other evidence" 0 bash -c "$PRE"'
  mkdir -p "$(dirname "$(_git_install_marker)")"; ln -s "$HOME/nonexistent" "$(_git_install_marker)"
  if hook verify >/dev/null 2>&1; then exit 1; fi'
assert_status "git unsafe parent is not repaired or chmodded" 0 bash -c "$PRE"'
  mkdir -p "$(_git_fragment_dir)"; chmod 777 "$(_git_fragment_dir)"
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  [ "$(stat -c %a "$(_git_fragment_dir)")" = 777 ] && [ ! -e "$(_git_fragment)" ]'
assert_status "git fragment symlink never grants mutation authority" 0 bash -c "$PRE"'
  mkdir -p "$(_git_fragment_dir)" "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
  printf "mine\n" > "$HOME/real-fragment"; ln -s "$HOME/real-fragment" "$(_git_fragment)"
  if ( hook update ) >/dev/null 2>&1; then exit 1; fi
  [ -L "$(_git_fragment)" ] && grep -qx mine "$HOME/real-fragment"'
assert_status "git mode failure preserves prior marker and user files" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1 || exit 1
  cp "$(_git_install_marker)" "$HOME/marker"; cp "$GIT_CONFIG_GLOBAL" "$HOME/global"; cp "$(_git_fragment)" "$HOME/fragment"
  chmod() { case "$*" in *--reference=*) return 1 ;; esac; command chmod "$@"; }
  if ( hook update ) >/dev/null 2>&1; then exit 1; fi
  cmp "$HOME/marker" "$(_git_install_marker)" && cmp "$HOME/global" "$GIT_CONFIG_GLOBAL" && cmp "$HOME/fragment" "$(_git_fragment)"'
assert_status "git cleanup never deletes a replacement lock" 0 bash -c "$PRE"'
  _git_apply_identity() {
    mv "$GIT_CONFIG_GLOBAL.lock" "$HOME/our-original-lock"
    printf "other writer\n" > "$GIT_CONFIG_GLOBAL.lock"
    return 1
  }
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  grep -qx "other writer" "$GIT_CONFIG_GLOBAL.lock"'
assert_status "git source is rechecked under locks" 0 bash -c "$PRE"'
  mkdir "$HOME/bin"
  printf "#!/usr/bin/bash\nexec /usr/bin/git \"\$@\"\n" > "$HOME/bin/git"; chmod 700 "$HOME/bin/git"
  hook install >/dev/null 2>&1 || exit 1
  cp "$(_git_install_marker)" "$HOME/before"
  _git_resolve_executable() { if [ -e "$GIT_CONFIG_GLOBAL.lock" ]; then printf "%s\n" "$HOME/bin/git"; else printf "/usr/bin/git\n"; fi; }
  if ( hook update ) >/dev/null 2>&1; then exit 1; fi
  cmp "$HOME/before" "$(_git_install_marker)" && [ ! -e "$GIT_CONFIG_GLOBAL.lock" ]'
assert_status "git non-newline user content survives install and remove" 0 bash -c "$PRE"'
  printf "[user]\n name = Ada" > "$GIT_CONFIG_GLOBAL"
  cp "$GIT_CONFIG_GLOBAL" "$HOME/before"
  hook install >/dev/null 2>&1 && hook remove >/dev/null 2>&1 && cmp "$HOME/before" "$GIT_CONFIG_GLOBAL"'
assert_status "git legacy malformed owned defaults can be repaired" 0 bash -c "$PRE"'
  mkdir -p "$(_git_fragment_dir)" "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
  printf "[broken\n" > "$(_git_fragment)"
  _git_include_block > "$GIT_CONFIG_GLOBAL"
  hook update >/dev/null 2>&1 && hook verify'
assert_status "git refuses a writable-by-others marker parent during verify" 0 bash -c "$PRE"'
  hook install >/dev/null 2>&1 || exit 1
  chmod 777 "$(dirname "$(_git_install_marker)")"
  if hook verify >/dev/null 2>&1; then exit 1; fi'
assert_status "git concurrent install is excluded and a subsequent install is stable" 0 bash -c "$PRE"'
  cat > "$HOME/other-install" <<"OTHER"
#!/usr/bin/bash
set -uo pipefail
source "$ATLAS_ROOT/internal/log.sh"
source "$ATLAS_ROOT/internal/error.sh"
source "$ATLAS_ROOT/internal/os.sh"
source "$ATLAS_ROOT/internal/env.sh"
os::platform_detect() { printf "fedora\t44\tx86_64\tmutable\n"; }
os::native_pkg_probe() { return 0; }
os::native_pkg_owner() { printf "git-core.x86_64\n"; }
os::native_pkg_install() { return 99; }
source "$ATLAS_ROOT/modules/core/git/module.sh"
if module::install; then exit 0; else exit $?; fi
OTHER
  _git_apply_identity() { if bash "$HOME/other-install" >/dev/null 2>&1; then return 1; fi; [ -f "$GIT_CONFIG_GLOBAL.lock" ]; }
  hook install >/dev/null 2>&1 || exit 1
  cp "$(_git_install_marker)" "$HOME/marker-before"; cp "$GIT_CONFIG_GLOBAL" "$HOME/global-before"
  bash "$HOME/other-install" >/dev/null 2>&1 && cmp "$HOME/marker-before" "$(_git_install_marker)" &&
  cmp "$HOME/global-before" "$GIT_CONFIG_GLOBAL" && [ ! -e "$GIT_CONFIG_GLOBAL.lock" ] && [ ! -e "$(_git_install_marker).lock" ]'
for suffix in 'unexpected=value' 'state=ready'; do
  assert_status "git rejects unterminated appended marker data $suffix" 0 bash -c "$PRE"'
    hook install >/dev/null 2>&1 || exit 1
    printf "%s" "$1" >> "$(_git_install_marker)"
    cp "$(_git_install_marker)" "$HOME/before"
    if hook verify >/dev/null 2>&1; then exit 1; fi
    if ( hook update ) >/dev/null 2>&1; then exit 1; fi
    cmp "$HOME/before" "$(_git_install_marker)"' _ "$suffix"
done
assert_status "git module metadata and required hook contract are intact" 0 bash -c "$PRE"'
  [ "$MODULE_NAME" = git ] && [ "${#MODULE_DEPENDS[@]}" -eq 0 ] &&
  [ -z "${MODULE_PLATFORMS+x}" ] && declare -F module::check module::install module::verify >/dev/null'
for include_form in commented uppercase; do
  for verb in install remove; do
    assert_status "git refuses unsupported owned $include_form include before $verb publication" 0 bash -c "$PRE"'
      mkdir -p "$(_git_fragment_dir)" "$(dirname "$(_git_install_marker)")"; : > "$(_git_install_marker)"
      cp "$_GIT_MODULE_DIR/config/gitconfig" "$(_git_fragment)"
      printf "[pull]\n rebase = false\n[include]\n" > "$GIT_CONFIG_GLOBAL"
      if [ "$1" = commented ]; then printf " path = \"%s\" # defaults\n" "$(_git_fragment)" >> "$GIT_CONFIG_GLOBAL"
      else printf " PATH = \"%s\"\n" "$(_git_fragment)" >> "$GIT_CONFIG_GLOBAL"; fi
      cp "$GIT_CONFIG_GLOBAL" "$HOME/before-global"; cp "$(_git_fragment)" "$HOME/before-fragment"
      if ( hook "$2" ) >/dev/null 2>&1; then exit 1; fi
      cmp "$HOME/before-global" "$GIT_CONFIG_GLOBAL" && cmp "$HOME/before-fragment" "$(_git_fragment)" && [ ! -s "$(_git_install_marker)" ]' _ "$include_form" "$verb"
  done
done
for layout in identity empty_identity defaults empty_file; do
  assert_status "git implicit XDG-only $layout uses one locked target" 0 bash -c "$PRE"'
    unset GIT_CONFIG_GLOBAL
    mkdir -p "$XDG_CONFIG_HOME/git"
    case "$1" in
      identity) printf "[user]\n name = Existing XDG\n email = existing@example.invalid\n" > "$XDG_CONFIG_HOME/git/config" ;;
      empty_identity) printf "[user]\n name = \"\"\n email = \"\"\n" > "$XDG_CONFIG_HOME/git/config" ;;
      defaults) printf "[pull]\n rebase = false\n" > "$XDG_CONFIG_HOME/git/config" ;;
      empty_file) : > "$XDG_CONFIG_HOME/git/config" ;;
    esac
    chmod 640 "$XDG_CONFIG_HOME/git/config"
    cp "$XDG_CONFIG_HOME/git/config" "$HOME/before-xdg"
    if [ "$1" = identity ] || [ "$1" = empty_identity ]; then export ATLAS_GIT_USER_NAME=Ada ATLAS_GIT_USER_EMAIL=ada@example.invalid; fi
    hook install >/dev/null 2>&1 && hook verify || exit 1
    [ ! -e "$HOME/.gitconfig" ] && [ "$(stat -c %a "$XDG_CONFIG_HOME/git/config")" = 640 ] && [ ! -e "$HOME/package-calls" ] || exit 1
    tail -n +4 "$XDG_CONFIG_HOME/git/config" > "$HOME/after"
    cmp "$HOME/before-xdg" "$HOME/after" || exit 1
    cp "$XDG_CONFIG_HOME/git/config" "$HOME/first"; cp "$(_git_install_marker)" "$HOME/marker-first"
    hook install >/dev/null 2>&1 && cmp "$HOME/first" "$XDG_CONFIG_HOME/git/config" && cmp "$HOME/marker-first" "$(_git_install_marker)"' _ "$layout"
done
assert_status "git implicit dual global layout refuses before mutation" 0 bash -c "$PRE"'
  unset GIT_CONFIG_GLOBAL
  mkdir -p "$XDG_CONFIG_HOME/git"
  printf "[user]\n name = XDG\n" > "$XDG_CONFIG_HOME/git/config"
  printf "[pull]\n rebase = false\n" > "$HOME/.gitconfig"
  cp "$XDG_CONFIG_HOME/git/config" "$HOME/before-xdg"; cp "$HOME/.gitconfig" "$HOME/before-global"
  export ATLAS_GIT_USER_NAME=Ada
  if ( hook install ) >/dev/null 2>&1; then exit 1; fi
  cmp "$HOME/before-xdg" "$XDG_CONFIG_HOME/git/config" && cmp "$HOME/before-global" "$HOME/.gitconfig" &&
  [ ! -e "$(_git_fragment)" ] && [ ! -e "$(_git_install_marker)" ] && [ ! -e "$HOME/package-calls" ]'
assert_status "git explicit XDG global target preserves existing identity and defaults" 0 bash -c "$PRE"'
  mkdir -p "$XDG_CONFIG_HOME/git"
  export GIT_CONFIG_GLOBAL="$XDG_CONFIG_HOME/git/config"
  printf "[user]\n name = Existing XDG\n[pull]\n rebase = false\n" > "$GIT_CONFIG_GLOBAL"
  export ATLAS_GIT_USER_NAME=Ada
  hook install >/dev/null 2>&1 && hook verify &&
  [ "$(git config --global --includes --get user.name)" = "Existing XDG" ] &&
  [ "$(git config --global --includes --get pull.rebase)" = false ]'
assert_status "git symlink-relative include identity is preserved or refused unchanged" 0 bash -c "$PRE"'
  mkdir "$HOME/dots"
  printf "[user]\n name = Existing\n" > "$HOME/identity"
  printf "[include]\n path = identity\n" > "$HOME/dots/config"
  ln -s "$HOME/dots/config" "$GIT_CONFIG_GLOBAL"
  [ "$(git config --global --includes --get user.name)" = Existing ] || exit 1
  cp "$HOME/dots/config" "$HOME/before"
  export ATLAS_GIT_USER_NAME=Different
  if ( hook install ) >/dev/null 2>&1; then
    [ "$(git config --global --includes --get user.name)" = Existing ]
  else cmp "$HOME/before" "$HOME/dots/config" && [ ! -e "$(_git_fragment)" ] && [ ! -e "$(_git_install_marker)" ]; fi'
assert_status "git symlink includeIf with absolute path preserves active identity" 0 bash -c "$PRE"'
  mkdir "$HOME/dots"
  git init --quiet "$HOME/dots/repo" || exit 1
  printf "[user]\n name = Existing Conditional\n" > "$HOME/identity"
  printf "[includeIf \"gitdir:./repo/\"]\n path = \"%s\"\n" "$HOME/identity" > "$HOME/dots/config"
  ln -s "$HOME/dots/config" "$GIT_CONFIG_GLOBAL"
  cd "$HOME/dots/repo" || exit 1
  if observed="$(git config --global --includes --get user.name)"; then :; else exit 1; fi
  [ "$observed" = "Existing Conditional" ] || exit 1
  export ATLAS_GIT_USER_NAME=Different
  hook install >/dev/null 2>&1 && hook verify &&
  [ "$(git config --global --includes --get user.name)" = "Existing Conditional" ]'


# The include-position check must not capture unrelated credentials in shell
# variables, including when the first significant section is itself sensitive.
for trace_mode in on off; do
  for layout in included header_first empty; do
    assert_status "git check trace $trace_mode/$layout protects config and options" 0 bash -c "$PRE"'
      hook install >/dev/null 2>&1 || exit 1
      case "$2" in
        included) printf "[http]\n extraHeader = TRACE_CONFIG_SENTINEL\n" >> "$GIT_CONFIG_GLOBAL"; expected=0 ;;
        header_first)
          cp "$GIT_CONFIG_GLOBAL" "$HOME/config-before"
          { printf "[http \"https://TRACE_CONFIG_SENTINEL@example.invalid/\"]\n extraHeader = TRACE_CONFIG_SENTINEL\n"; cat "$HOME/config-before"; } > "$GIT_CONFIG_GLOBAL"
          expected=1 ;;
        empty) printf "# comment only\n\n" > "$GIT_CONFIG_GLOBAL"; expected=1 ;;
      esac
      exec 3>"$HOME/trace"
      BASH_XTRACEFD=3
      [ "$1" != on ] || set -x
      if hook check >"$HOME/ordinary" 2>&1; then rc=0; else rc=$?; fi
      case $- in *x*) after=on;; *) after=off;; esac
      printf "after-call-marker\n" >/dev/null
      set +x
      [ "$rc" = "$expected" ] && [ "$after" = "$1" ] || exit 1
      ! grep -F TRACE_CONFIG_SENTINEL "$HOME/trace" "$HOME/ordinary" || exit 1
      if [ "$1" = on ]; then grep -F after-call-marker "$HOME/trace" >/dev/null
      else [ ! -s "$HOME/trace" ]; fi
    ' _ "$trace_mode" "$layout"
  done
done
assert_status "git include predicate preserves literal quoted path/comments and missing-file refusal" 0 bash -c "$PRE"'
  export ATLAS_CONFIG_HOME="$HOME/config # semi;colon"
  { printf "  # comment\n ; comment\n\n [include]  \n\n ; between\n\tpath = \"%s\"  \n" "$(_git_fragment)"; } > "$GIT_CONFIG_GLOBAL"
  _git_include_is_first "$GIT_CONFIG_GLOBAL" || exit 1
  if _git_include_is_first "$HOME/absent"; then exit 1; fi
  : > "$GIT_CONFIG_GLOBAL"
  if _git_include_is_first "$GIT_CONFIG_GLOBAL"; then exit 1; fi'
