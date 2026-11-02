# Whole-code audit: detailed slice reports

This tracked supplement preserves the detailed explanations, reproductions, coverage and limits behind [the consolidated audit](2026-11-02-ponytail-whole-code-audit.md). Finding numbers below are local to each named slice; use the main report numbers when selecting fixes. Private raw fixtures, generated test keys, credentials, console logs and backups are not included. Source/evidence hashes are recorded separately in the coverage manifest.

## Desktop

What this repo does: Atlas installs and manages Linux workstation tools and desktop settings to make switching from Windows easier. This slice reviews every desktop module, its assets, generated configuration, lifecycle hooks, and associated tests. The assumed load is one operator on a Linux workstation, including repeat runs, two monitors, interrupted operations, and ordinary laptop screen sizes.

Review basis: the explicitly requested `ponytail-review` and `ponytail-audit` skills; AGENTS.md ownership and recovery rules; the module contract and accepted desktop RFCs. This is a read-only audit of production code, not a qualification of a real desktop or distro release. Production code, public tests, plan.md and progress.md were not changed.

#### Must fix

1. **The boot unlock prompt is outside a common laptop screen** (`modules/desktop/plymouth/assets/atlas.script:26–33,180–182,189–205,217–223`).
   - **What this is:** Plymouth draws the prompt and feedback for an encrypted disk's passphrase before login.
   - **Problem:** The prompt uses the centered 1080-pixel artwork coordinate system instead of the actual screen bottom. At a 768-pixel framebuffer height, the prompt starts at y=848 and its bullets/error text at y=888, entirely below the screen.
   - **Fix:** Anchor the credential prompt and feedback within the actual framebuffer height, accounting for text height. Add coordinate checks at 600/768/1080 heights and an isolated rendered unlock check; the decorative artwork can retain its own positioning.
   - **If we skip it:** A newcomer can reach a blank-looking boot wait with no visible passphrase prompt or error feedback. This is an invisible prompt, not a claim that authentication is bypassed or the machine is permanently unbootable.
   - **Evidence:** Direct source arithmetic is saved as `plymouth-small-screen-coordinates` in the reproduction receipt. No Plymouth process ran. The lock-screen QML has the related fixed-position risk at `LockScreenUi.qml:254–260` (password field y=660, height=56); it also needs viewport-sized review, but no Qt rendering was performed here.

2. **Removing or updating wallpapers deletes another installed module's files** (`modules/desktop/wallpapers/module.sh:10–12,34–49`; `modules/desktop/login-canvas/module.sh:23`; `modules/desktop/hyprland/module.sh:31`).
   - **What this is:** The wallpaper module deploys three SVGs under the same `backgrounds/atlas` directory that login-canvas and Hyprland use for PNGs.
   - **Problem:** Its drift check hashes only SVGs, but its update/reinstall and remove delete the entire directory. Install wallpapers, then login-canvas, then remove wallpapers: the check passes and login-canvas's installed PNG is deleted too.
   - **Fix:** Replace/remove only the exact wallpaper files the module owns, and remove the directory only when empty. Preflight only those owned paths so another module's PNG directory does not prevent a first installation.
   - **If we skip it:** One healthy module breaks another, and non-SVG user files in the shared directory can also be lost without a drift refusal.
   - **Evidence:** `wallpapers-delete-login-canvas` executes the actual two install hooks and wallpaper remove against private files. Existing wallpaper tests cover one module at a time and miss the shared directory.

3. **A failed settings read can still change the desktop and destroy the restore record** (`modules/desktop/cursor/module.sh:79–87`; related reads below).
   - **What this is:** Activation reads the previous setting before saving it for a later undo.
   - **Problem:** A failing `kreadconfig6` read is not checked. In the runner's real conditional-hook context, a cursor read returning exit 1 still leads to writing Adwaita, reporting success, and saving an empty prior that the module's own parser rejects on the next call.
   - **Fix:** Check each read's exit status before any state or setting write, and reject values the state format cannot round-trip. Add a regression invoking the hook inside a conditional, with an ordinary nonzero read result and assertions that neither the setting nor state changes.
   - **If we skip it:** A transient read failure can become a lasting configuration change with no usable automatic undo. The analogous Plymouth path can proceed toward a boot-theme rebuild without a valid recorded prior.
   - **Evidence:** `cursor-failed-read-loses-prior` proves return 0, changed setting, empty prior, and subsequent parser refusal with fully substituted tools. This is a module callsite bug, not a separate request to change the documented runner architecture. The same unchecked capture pattern is present at `theme/module.sh:143`, `icons/module.sh:83`, `fonts/module.sh:403`, `lockscreen/module.sh:181`, `ksplash/module.sh:109`, `login-canvas/module.sh:209`, and `plymouth/module.sh:94`; those connected paths were read, but not each dynamically reproduced. Wallpaper prior capture at `wallpapers/module.sh:147` also needs the same read-status handling.

4. **The privileged login wallpaper copy overwrites files Atlas never owned** (`modules/desktop/login-canvas/module.sh:143,209–218,259–261`).
   - **What this is:** Login-canvas copies its user-staged image to a world-readable system path for the greeter.
   - **Problem:** Activation unconditionally installs over a pre-existing system file, without an ownership record or content guard. Deactivation then deletes that path; even a refused reactivation copies first, before checking whether the user changed the active configuration.
   - **Fix:** Refuse an existing unowned target and record that Atlas created the system copy, with its expected content. Check that ownership/content before replacement or removal, and finish drift preflight before deployment.
   - **If we skip it:** A pre-existing or later edited system wallpaper is overwritten or deleted. The careful ownership rules for the user-staged asset do not protect this privileged second copy.
   - **Evidence:** `login-canvas-unowned-system-copy` redirects the system path to private HOME and runs real install/activate/deactivate hooks with only privileged/KConfig adapters replaced; the seeded unowned bytes are replaced and the file later disappears.

5. **A half-finished login wallpaper restore cannot resume** (`modules/desktop/login-canvas/module.sh:237–256`).
   - **What this is:** Deactivation restores the previous greeter plugin and image as two separate writes.
   - **Problem:** If restoring the plugin succeeds and restoring the image fails, the saved state remains active with a mixed prior/Atlas configuration. The next run accepts only both-Atlas or both-prior, calls its own partial restore user drift, and refuses to finish.
   - **Fix:** Classify each key independently before writing, skip keys already at their recorded prior, and restore the remaining Atlas values. Reuse the per-key restore approach already present in `fonts/module.sh:426–451`; retain both priors until both keys are restored.
   - **If we skip it:** A normal write failure leaves the greeter configured with a mismatched plugin/image, and the suggested disown action throws away the remaining recovery information.
   - **Evidence:** `login-canvas-partial-restore` makes only the image write fail with exit 1, then repairs that stub and retries; the retry still refuses and leaves the Atlas image selection. RFC-0030 already explains the identical two-key failure and its minimal fix for fonts.

6. **Resuming a two-monitor wallpaper restore changes the already-restored monitor** (`modules/desktop/wallpapers/module.sh:172–186`; `tests/fixtures/wp_mocks.sh:67`).
   - **What this is:** Wallpaper deactivation restores each monitor, then optionally calls a tool that applies one image to every screen.
   - **Problem:** After monitor 1 has already been restored to A and monitor 3 still needs B restored, the code computes uniformity only across newly restored values. It therefore calls the global tool with B, overwrites A, and has already erased both saved priors by marking the operation inactive.
   - **Fix:** Omit the global nudge on deactivation unless every affected current desktop is proven to need the same value, including already-restored desktops. The smallest safe fix is to keep the per-desktop writes and report that restoration applies at next login.
   - **If we skip it:** Interrupted recovery silently loses the original wallpaper selection on one monitor while reporting a successful restore.
   - **Evidence:** `wallpaper-partial-restore-global-nudge` models the global tool's all-monitor effect and finishes with B/B instead of A/B. The existing interrupted-restore test uses a recording-only apply stub, so it cannot expose the overwrite; RFC-0033 explicitly states the real tool sets a uniform image across all screens.

7. **Hyprland's helper files bypass its ownership protections** (`modules/desktop/hyprland/module.sh:62–75,177,219–220`; related wallpaper cleanup at `:33`).
   - **What this is:** The module deploys a user executable and two systemd user units for its availability watcher.
   - **Problem:** These files are copied over existing paths without the first-install protection used for the five main config trees. Removal unconditionally deletes them even if the user edited them; generated wallpaper cleanup follows the same unguarded pattern.
   - **Fix:** Preflight the exact helper/unit/wallpaper paths before installation, record which files Atlas created, and refuse to replace/remove unowned or modified content. Extend the existing ownership logic rather than introducing another service framework.
   - **If we skip it:** Installing or removing Hyprland can erase a pre-existing helper or later user edits, despite the module's stated ownership guarantee.
   - **Evidence:** `hyprland-watcher-unowned-files` proves an unowned helper is overwritten and later edits are deleted. `systemctl` is a recording shell function, so no user service is touched. Existing lifecycle tests substitute the entire watcher deployment/removal helpers and miss their actual file behavior.

8. **Fastfetch reinstallation treats released ownership as permission to overwrite** (`modules/desktop/fastfetch/module.sh:183–193,240–258`).
   - **What this is:** Removing Fastfetch's Atlas configuration leaves a detached marker and keeps the package installed.
   - **Problem:** If the user creates their own system config after removal, a later install skips the unowned-file preflight for the detached state and overwrites it. The same file would be protected if there were no marker at all.
   - **Fix:** Run `_fastfetch_preflight_absent` for `detached` as well as `absent`, as login-canvas already does. Add an install → remove → user config → reinstall refusal test.
   - **If we skip it:** A deliberate detach does not protect subsequent user work; reinstall silently takes it back.
   - **Evidence:** `fastfetch-detached-reinstall` uses the actual lifecycle and marker code with a private system-config path, a no-op package adapter, and a substituted runnable check.

9. **Hyprland's shipped backgrounds point to the maintainer's home directory** (`modules/desktop/hyprland/config/hypr/hyprpaper.conf:6–7`; `hyprlock.conf:15`; `modules/desktop/hyprland/module.sh:117–119`).
   - **What this is:** Hyprpaper and Hyprlock load the PNGs generated for the installing user.
   - **Problem:** The generator writes under the current user's HOME, but the copied configuration contains literal `/home/thiva/...` paths. A user whose home is `/home/alice` receives configs that request another user's files.
   - **Fix:** Generate those config paths from the actual destination at deployment, or use a native home-relative form after checking its supported syntax. Add a non-maintainer HOME fixture that compares the generated asset path with each deployed reference.
   - **If we skip it:** Other users get missing desktop/lock backgrounds, defeating the out-of-box desktop setup the module claims to provide.
   - **Evidence:** Source tracing only: `_hypr_deploy_configs` copies the config trees without substitution and `assets/generate.sh:17` derives its output from HOME. No Hyprland or Hyprlock process ran.

10. **Hyprland verification can pass after Hyprland itself is removed** (`modules/desktop/hyprland/module.sh:149–153,183–191`).
    - **What this is:** `verify` is the user's check that the managed desktop is still healthy.
    - **Problem:** `check` requires Hyprland to exist, but `verify` checks only configuration hashes. A retained installed marker and unchanged configs therefore report healthy even when the compositor is absent.
    - **Fix:** Include the existing runtime-presence check in managed-state verification and cover the missing-runtime case. Keep the healthy never-installed/detached behavior unchanged.
    - **If we skip it:** Atlas gives a successful health result for a desktop session the user cannot start.
    - **Evidence:** `hyprland-missing-runtime-verify` deploys actual configs privately and substitutes only `_hypr_hyprland_present` to return false; `check` fails while `verify` succeeds.

#### Evidence and limits

Eight controlled shell reproductions completed with their asserted buggy outcomes (all fixture exits 0), plus the direct Plymouth coordinate calculation. The driver is `desktop-reproduce.py`; the receipt is `desktop-reproduction-results.json`, beside this report. Each shell gets a separate private HOME, all XDG directories, TMPDIR, Atlas state directory, a minimal environment without a desktop display or real session bus, and substituted desktop/package/privilege/service entrypoints. Only private fixture files and this audit's evidence were written; temporary fixture homes were cleaned by the Python context manager. No crash signals, native package operations, downloads, system services, renderer, greeter, reboot, or live session were used.

The shell driver verifies concrete control flow and ownership failures; it does not claim to qualify real KConfig, Plasma, Qt/PAM, systemd, Plymouth, Hyprland, or image generation. Existing tests were read rather than rerun as a broad suite. No speculative performance/scale concerns or cosmetic refactors are presented as findings. Managed update semantics that the RFCs explicitly authorize were not automatically treated as bugs; the ownership findings above demonstrate unrelated or relinquished ownership instead.

Coverage inventories and hashes follow. All desktop text sources/configs/READMEs listed were read; the PNGs were inventoried as binary assets, not rendered. The identity directory is assets-only and is included alongside all 17 module entrypoints. Shared engine files were traced only where needed for these module findings; other audit agents own their full review.

#### Exact coverage

`desktop-coverage.json` records SHA-256 for every listed source, test and RFC. Production text read (72 files):

- `modules/desktop/cursor/README.md`
- `modules/desktop/cursor/module.sh`
- `modules/desktop/fastfetch/README.md`
- `modules/desktop/fastfetch/config/config.jsonc`
- `modules/desktop/fastfetch/module.sh`
- `modules/desktop/fonts/README.md`
- `modules/desktop/fonts/module.sh`
- `modules/desktop/hyprland/README.md`
- `modules/desktop/hyprland/assets/atlas-hypr-check.service`
- `modules/desktop/hyprland/assets/atlas-hypr-check.timer`
- `modules/desktop/hyprland/assets/generate.sh`
- `modules/desktop/hyprland/assets/watch-availability.sh`
- `modules/desktop/hyprland/build/build-aquamarine.sh`
- `modules/desktop/hyprland/config/hypr/hypridle.conf`
- `modules/desktop/hyprland/config/hypr/hyprland.conf`
- `modules/desktop/hyprland/config/hypr/hyprlock.conf`
- `modules/desktop/hyprland/config/hypr/hyprpaper.conf`
- `modules/desktop/hyprland/config/kitty/kitty.conf`
- `modules/desktop/hyprland/config/mako/config`
- `modules/desktop/hyprland/config/waybar/config.jsonc`
- `modules/desktop/hyprland/config/waybar/style.css`
- `modules/desktop/hyprland/config/wofi/config`
- `modules/desktop/hyprland/config/wofi/style.css`
- `modules/desktop/hyprland/module.sh`
- `modules/desktop/icons/README.md`
- `modules/desktop/icons/module.sh`
- `modules/desktop/identity/assets/atlas-mark-16.svg`
- `modules/desktop/identity/assets/atlas-mark.svg`
- `modules/desktop/identity/tokens.env`
- `modules/desktop/kde/README.md`
- `modules/desktop/kde/module.sh`
- `modules/desktop/kde-profile/README.md`
- `modules/desktop/kde-profile/module.sh`
- `modules/desktop/kde-profile/profile.tsv`
- `modules/desktop/ksplash/README.md`
- `modules/desktop/ksplash/module.sh`
- `modules/desktop/lockscreen/README.md`
- `modules/desktop/lockscreen/assets/org.atlas.hud/contents/lockscreen/LockScreen.qml`
- `modules/desktop/lockscreen/assets/org.atlas.hud/contents/lockscreen/LockScreenUi.qml`
- `modules/desktop/lockscreen/assets/org.atlas.hud/contents/splash/Splash.qml`
- `modules/desktop/lockscreen/assets/org.atlas.hud/metadata.json`
- `modules/desktop/lockscreen/module.sh`
- `modules/desktop/login-canvas/README.md`
- `modules/desktop/login-canvas/assets/atlas-login-canvas.svg`
- `modules/desktop/login-canvas/module.sh`
- `modules/desktop/notifications/README.md`
- `modules/desktop/notifications/module.sh`
- `modules/desktop/notifications/profile.tsv`
- `modules/desktop/plymouth/README.md`
- `modules/desktop/plymouth/assets/atlas.plymouth`
- `modules/desktop/plymouth/assets/atlas.script`
- `modules/desktop/plymouth/generate.sh`
- `modules/desktop/plymouth/module.sh`
- `modules/desktop/power/README.md`
- `modules/desktop/power/module.sh`
- `modules/desktop/power/profile.tsv`
- `modules/desktop/sddm/README.md`
- `modules/desktop/sddm/assets/Main.qml`
- `modules/desktop/sddm/assets/metadata.desktop`
- `modules/desktop/sddm/assets/theme.conf`
- `modules/desktop/sddm/config/90-atlas-theme.conf`
- `modules/desktop/sddm/module.sh`
- `modules/desktop/theme/README.md`
- `modules/desktop/theme/assets/Atlas.colors`
- `modules/desktop/theme/module.sh`
- `modules/desktop/utilities/README.md`
- `modules/desktop/utilities/module.sh`
- `modules/desktop/wallpapers/README.md`
- `modules/desktop/wallpapers/assets/atlas-gradient.svg`
- `modules/desktop/wallpapers/assets/atlas-grid.svg`
- `modules/desktop/wallpapers/assets/atlas-orbit.svg`
- `modules/desktop/wallpapers/module.sh`

Binary assets inventoried only:

- `modules/desktop/login-canvas/assets/atlas-login-canvas.png`
- `modules/desktop/plymouth/assets/cursor.png`
- `modules/desktop/plymouth/assets/letter-A1.png`
- `modules/desktop/plymouth/assets/letter-A2.png`
- `modules/desktop/plymouth/assets/letter-L.png`
- `modules/desktop/plymouth/assets/letter-S.png`
- `modules/desktop/plymouth/assets/letter-T.png`
- `modules/desktop/plymouth/assets/progress-fill.png`
- `modules/desktop/plymouth/assets/progress-track.png`

Associated tests/fixtures read (not rerun as a suite):

- `tests/fixtures/wp_mocks.sh`
- `tests/lib/power_kconfig_fixture.sh`
- `tests/test_activation.sh`
- `tests/test_activation_ksplash.sh`
- `tests/test_activation_lockscreen.sh`
- `tests/test_activation_login_canvas.sh`
- `tests/test_activation_look.sh`
- `tests/test_activation_plymouth.sh`
- `tests/test_activation_wallpapers.sh`
- `tests/test_hyprland_build_helper.sh`
- `tests/test_hyprland_terminal.sh`
- `tests/test_module_cursor.sh`
- `tests/test_module_fastfetch.sh`
- `tests/test_module_fonts.sh`
- `tests/test_module_hyprland.sh`
- `tests/test_module_icons.sh`
- `tests/test_module_kde_profile.sh`
- `tests/test_module_ksplash.sh`
- `tests/test_module_lockscreen.sh`
- `tests/test_module_login_canvas.sh`
- `tests/test_module_notifications.sh`
- `tests/test_module_plymouth.sh`
- `tests/test_module_power.sh`
- `tests/test_module_sddm.sh`
- `tests/test_module_theme.sh`
- `tests/test_module_utilities.sh`
- `tests/test_module_wallpapers.sh`
- `tests/test_modules.sh`

Accepted RFCs read:

- `docs/rfcs/RFC-0008-fonts-module.md`
- `docs/rfcs/RFC-0010-fastfetch-module.md`
- `docs/rfcs/RFC-0012-kde-profile-module.md`
- `docs/rfcs/RFC-0017-theme-module.md`
- `docs/rfcs/RFC-0018-icons-module.md`
- `docs/rfcs/RFC-0019-cursor-module.md`
- `docs/rfcs/RFC-0020-utilities-module.md`
- `docs/rfcs/RFC-0021-wallpapers-module.md`
- `docs/rfcs/RFC-0022-power-module.md`
- `docs/rfcs/RFC-0023-notifications-module.md`
- `docs/rfcs/RFC-0024-plymouth-module.md`
- `docs/rfcs/RFC-0024a-plymouth-plugin-dependency.md`
- `docs/rfcs/RFC-0024b-plymouth-passphrase-prompt.md`
- `docs/rfcs/RFC-0024c-plymouth-visual-redesign.md`
- `docs/rfcs/RFC-0025-sddm-module.md`
- `docs/rfcs/RFC-0029-activation-framework.md`
- `docs/rfcs/RFC-0030-kde-look-activation.md`
- `docs/rfcs/RFC-0032-plymouth-boot-activation.md`
- `docs/rfcs/RFC-0033-wallpaper-activation.md`
- `docs/rfcs/RFC-0034-atlas-hud-identity-terminal.md`
- `docs/rfcs/RFC-0035-lockscreen-hud.md`
- `docs/rfcs/RFC-0036-login-canvas.md`
- `docs/rfcs/RFC-0037-ksplash.md`

Normative contract consulted: `AGENTS.md`, `docs/architecture.md`, `docs/conventions.md`, `docs/module-authoring.md`, `CONTRIBUTING.md`. Connected engine trace: `internal/runner.sh` conditional hook invocation and platform preflight, with the full engine audit owned by the other reviewer. Historical Superpowers design/build plans were not separately audited; this review covers their executable results and current module READMEs/RFCs. No production text file under `modules/desktop` was omitted.

Verdict: Fix 1–8 before recommending these desktop mutation/recovery paths to newcomers, and fix 9–10 before claiming the Hyprland setup works for other users. This audit performed no implementation or fetch retry; fixes remain separately scoped work under the existing goal.

Not checked: real boot/unlock/login/authentication rendering, actual service/package transactions, live multi-monitor Plasma behavior, image-generation execution, or other distro releases. These require isolated integration evidence after the concrete defects are fixed; this report makes no runtime qualification claim.

## Development and apps

### Development and apps review — 2026-11-02

#### What this repo does

Atlas manages a personal Linux workstation through module lifecycle hooks. This slice installs developer tools and manages selected terminal configuration, while preserving user projects, credentials and settings outside recorded Atlas ownership. Review assumption: one local operator, not a hostile multi-tenant service; ordinary source upgrades and interrupted installations still need reliable recovery.

Applied the full Ponytail review and audit skills. No production files changed. This is a module slice of the wider audit, not a release or distro-qualification review.

#### Must fix

##### 1. Exported GitHub tokens leak into an operator's shell trace

**What:** `modules/development/github-cli/module.sh:18-20` checks GH_TOKEN/GITHUB_TOKEN before install authentication and verify (`:39`, `:115`). The helper prints only the name, but expands the secret in a traced test.

**Problem:** With `set -x`, `[ -n "${GH_TOKEN:-}" ]` puts the complete token in stderr, violating the explicit credential contract. The private synthetic-token reproduction confirms the value appears; existing xtrace tests cover ATLAS_GH_TOKEN's resolver, not these two direct branches.

**Fix:** Suppress xtrace before either expansion and restore the caller's prior setting, using the existing `internal/env.sh` discipline. Add regressions for both exported variable names through authentication/verify, asserting no secret in trace and preservation of the xtrace setting.

**If we skip it:** An operator can disclose a real token while collecting routine diagnostic output.

##### 2. A first Ghostty enrollment overwrites an existing user theme

**What:** `_ghostty_preflight_unmanaged` in `modules/development/ghostty/module.sh:242-258` rejects existing config and installation paths but omits the theme path. `_ghostty_write_managed_config` at `:197-199` then replaces `ghostty/themes/atlas-reference`.

**Problem:** A user theme at that path, with no Atlas marker/config/binary/repo, passes preflight and is overwritten. The private reproduction uses the actual preflight and actual writer against private files and observes this data loss; the detached branch already has the missing theme check (`:267-270`).

**Fix:** Apply the same existing-file/symlink theme refusal before first-enrollment mutation. Add regular-file and symlink regressions proving unchanged theme bytes, no package command and no ownership marker.

**If we skip it:** Atlas silently destroys user configuration before it has any ownership claim.

##### 3. Docker repair rejects Atlas's own active containerd service

**What:** `modules/development/docker/module.sh:379-386` treats every active `containerd.service` as a conflict; managed repair calls it at `:455`. The module itself installs `containerd.io` as part of its rootful Docker package set.

**Problem:** On a managed machine where that service is active, a missing Compose plugin or other repairable defect makes `check` fail, but repair refuses its own expected runtime. A private stub reproduction isolates exactly that service condition and confirms refusal; RFC-0005 limits the initial container-runtime conflict rule to an unmarked host.

**Fix:** Distinguish expected Atlas-recorded containerd.io service/package provenance from foreign runtime conflicts in managed repair, retaining strict refusal on unowned/conflicting installations. Test an active owned containerd service with a missing component, alongside unmanaged and foreign-runtime refusal cases.

**If we skip it:** A normal partial failure can require manual service intervention before Atlas can repair its own installation.

#### Should fix

##### 4. Claude source upgrades invalidate the ownership marker before update can reconcile

**What:** `modules/development/claude/module.sh:119-127` requires recorded source hashes to equal the current checkout's templates. `update`, `install` and the remove hook all load this marker before doing work; update at `:388-395` also does not refresh it after rewriting settings.

**Problem:** A legitimate later Atlas settings/template edit makes an otherwise valid old installation refuse every reconciliation path. The private test records a marker, changes only a copied source template, then observes update refusal; RFC-0034 already describes and fixes the same source-upgrade defect for Fish/fastfetch.

**Fix:** Validate marker structure and recorded hash syntax separately from current desired source, retain recorded hashes for ownership decisions, and refresh the marker after successful reconciliation. Add a true old-template-to-new-template update test with repeat verify/remove ownership checks; Docker's similar repo-source equality deserves the same upgrade check when its template changes.

**If we skip it:** Routine Atlas template upgrades can strand healthy managed installations behind a misleading corrupt-marker error.

##### 5. Ghostty executes an unowned replacement when the RPM owner query fails

**What:** `modules/development/ghostty/module.sh:215-224` rejects a successful wrong-owner result, but a failed `os::pkg_owner` query falls through to executing the binary. `internal/os.sh:28-32` returns failure for an unowned path.

**Problem:** An executable at the managed path with no RPM owner is accepted if its version command succeeds. The private reproduction records that the unowned stub was both executed and accepted; this is a verification/provenance gap, not a claim of privilege escalation from an attacker already controlling system paths.

**Fix:** Fail managed validation when expected package ownership cannot be established, reporting unavailable metadata separately if useful. Add no-owner and backend-error regressions proving the version command was not executed.

**If we skip it:** Verify can report a replaced, non-package Ghostty binary as healthy managed software.

##### 6. GitHub CLI verify fails for an unmanaged broken executable

**What:** `modules/development/github-cli/module.sh:96-110` checks the Atlas marker only when `gh` is absent. If an unowned gh command exists but `--version` fails, verification returns failure regardless of ownership.

**Problem:** A never-enrolled workstation can fail verify/doctor for an unrelated user shim, contrary to architecture §7.3 and RFC-0039's unmanaged-state contract. The private reproduction confirms this; the existing module test intentionally expects the older behavior, so this is a contract inconsistency rather than an uncovered typo.

**Fix:** Gate hard health failures on recorded Atlas state and report unmanaged tools without claiming ownership. Update the old unmanaged-failure expectation and retain a managed-broken failure test.

**If we skip it:** A newcomer gets an Atlas failure and install advice for software Atlas never installed or adopted.

#### Coverage and evidence

All production files and READMEs in `modules/development/**` and `modules/apps/**` were read, including config/repository templates and bundled public keys. All eleven matching module test files and `tests/test_activation_starship.sh` were read. `development-coverage.json` lists every read file, exact SHA-256 and full/targeted scope, including normative docs, connected engine helpers and RFC sections.

| Module | Coverage/result |
| --- | --- |
| development/claude | Full implementation/config/README/tests; finding 4 |
| development/codex | Full implementation/README/tests; no additional concrete finding |
| development/docker | Full implementation/config/README/tests; finding 3 |
| development/fish | Full implementation/README/tests; upgrade regression used as precedent |
| development/ghostty | Full implementation/config/README/tests; findings 2 and 5 |
| development/github-cli | Full implementation/README/tests; findings 1 and 6 |
| development/node | Full implementation/README/tests; no additional concrete finding |
| development/pnpm | Full implementation/README/tests; no additional concrete finding |
| development/python | Full implementation/README/tests; no additional concrete finding |
| development/starship | Full implementation/config/README/module+activation tests; recorded-hash restoration path traced |
| development/uv | Full implementation/README/tests; no additional concrete finding |
| apps/brave | Full implementation/README; explicit placeholder, no dedicated test/RFC found; no false implementation claim |

`development-repro.py` generated six focused private reproductions; `development-repros/results.json` and each case's script/stdout/stderr preserve actual outcomes. All six harness cases completed with exit 0 after asserting the indicated defects. These are demonstrations of current defects, not fixed-code GREEN tests. Each child had an explicit private HOME, XDG config/state/data/cache/runtime and TMPDIR, no desktop/session/agent environment, and stubs for package/service/network commands; no real package, desktop, network or service operations ran.

A suspected Docker unit-existence bug was discarded after Context7 retrieval of upstream systemd `systemctl-list-unit-files.c` showed an empty result returns `-ENOENT`. The audit does not report that hypothesis. The runner's conditional-hook errexit behavior was traced and is already documented; it is not an independent finding. Module-local marker parsing is retained as part of the frozen architecture, not labeled bloat by line count.

#### Verdict

Fix the three Must items before claiming safe module lifecycle behavior. The three Should items repair concrete upgrade and verification inconsistencies. No speculative architecture rewrite or lean-code finding is proposed.

#### Not checked

No full suite, real Fedora package integration, graphical session, actual credentials, live gh authentication, remote repository availability, independent signing-key authentication, or cross-distro qualification ran. Historical RFC sections outside the recorded ranges and other module categories are outside this slice. Source hashes bind what was reviewed; private stub evidence does not establish native service/package behavior on every release. Unsupported-distro gates and intentionally unimplemented Brave behavior are known contracts, not defects.

## Infrastructure and validation checks

What this repo does: Atlas manages Linux workstation setup with explicit module ownership and lifecycle operations. Its validation tooling prepares isolated distro evidence. Assumed load is one local operator and one explicitly assigned native-runtime operator.

**Should fix:**

1. **The tracked-file ignore check can never find the condition it claims to test** (`tests/test_secret_discipline.sh:88-91`).
   - **What this is:** The check is intended to detect tracked files matched by ignore rules.
   - **Problem:** `git check-ignore` excludes tracked files by default, but its entire input comes from `git ls-files`. A synthetic tracked file matched by `.gitignore` returned1, while the same query with `--no-index` returned0.
   - **Fix:** Use `git check-ignore --no-index` for this assertion and add a planted tracked-file case. Keep the separate credential exclusion checks.
   - **If we skip it:** This assertion remains green regardless of whether its stated policy is violated. This is a false-negative test, not evidence that a secret is currently tracked.

2. **CI's whitespace check examines an empty working-tree diff** (`.github/workflows/test.yml:28-29`).
   - **What this is:** CI advertises a whitespace check on changes submitted to GitHub.
   - **Problem:** After checkout, `git diff --check` has no uncommitted change to inspect. A synthetic committed trailing-whitespace line passed that exact command; `git show --format= --check HEAD` found it and returned2.
   - **Fix:** Check the submitted commit range explicitly, with the required base history available; exercise both push and pull-request selection. Do not compare unrelated local work.
   - **If we skip it:** The advertised CI check continues to pass whitespace defects already present in commits.

Verdict: Repair these checks in a focused validation-maintenance change. They are lower priority than the confirmed production ownership and credential findings in the other slices.

Not checked: No full suite, real desktop/package/service/network execution, or native VM run was performed for this slice. Historical private harness versions and unrelated `.superpowers/sdd` artifacts are excluded. Native package authentication and installation remain unqualified.

Coverage and evidence:

- Read `.github/workflows/test.yml`, `.github/dependabot.yml`, `.gitattributes`, `.gitignore`, `tests/run.sh`, all four `tests/lib/*.sh`, `tests/test_harness.sh`, `tests/test_ci.sh`, `tests/test_log.sh`, `tests/test_secret_discipline.sh`, `tests/test_os_native_timeout.sh`, and power/notifications test setup and integration boundaries.
- Read active private `cache-draft/acquire_batch-v3.py`, its pinned original `acquire_batch.py` semantics (sole version delta is the DNS count bound), `static_cache.py`, `cache_prep-v2.py`, `convert_initial_anchors.py`, and `convert_requests-v3.py`. Read their acquisition, DNS, static transport, initial-anchor and config-boundary tests. No additional concrete defect established in this helper slice. Guest-controller lifetime/deadline handling is referred to the connected controller audit, not guessed from a helper alone.
- Reviewed current task-owned AGENTS/plan/progress changes and linked native discovery/review reports. Corrected stale plan/progress wording that still described the completed failed fetch as pending. No production/test implementation changed during audit.
- Both Git findings reproduced entirely in a disposable local repository, private HOME, no global/system Git configuration and no network. Receipt: `root-git-checks.json`. The temporary repository was removed; Atlas's Git index and identity were not changed.
- Other production modules, engine/core tests, and module-specific tests are assigned to the named parallel audit slices. This report alone is not a whole-repository verdict.

## Active private validation controllers

### Active private validation controller audit — 2026-11-02

#### What this repo does

These ignored tools provision a disposable, networkless Ubuntu guest and collect source-bound native APT prerequisite evidence through normal login and native sudo. They retain exact media/source/guest identity, distinguish observation deadlines from guest command completion, and allow graceful cleanup only after terminal evidence and fresh idle checks. Assumption: one trusted local operator and a private evidence tree, not a multi-user execution service.

Applied the Ponytail review/audit workflow. No controller or production source changed; no guest, network, package, policy, service or desktop operation ran. Root separately audits acquisition, native-preparation helpers, converters and static transport.

#### Should fix

##### 1. Omitted inventory subtrees can be mistaken for a complete unchanged fingerprint

**What:** `host-draft/baseline_collect-v2.py:127-141` silently drops symlink directories and descendants deeper than three directory levels, while `os.walk` has no error callback. Its consumer `cache-draft/cache_prep-v2.py:85-92,111-123` rejects explicit incomplete rows but accepts the partial list, including an empty list.

**Problem:** A file at `/usr/share/keyrings/one/two/three/four/keyring` is not fingerprinted: changing it leaves the projected keyring inventory identical, and an unchanged source file with a fixed Signed-By path leaves active_origins/apt-config unchanged too. The private reproduction also shows a directory-walk PermissionError and symlink subtree yield empty accepted inventories; none produces the incomplete marker expected by the consumer.

**Fix:** Retain the depth/symlink traversal limits, but emit explicit incomplete rows for pruned nonempty subtrees, skipped directory links, and walk errors so existing consumers hold rather than certify completeness. Add filesystem-only regressions for those shapes and prove file_projection refuses each incomplete inventory.

**If we skip it:** A later evidence capture can claim unchanged source/trust/cache/history state while changes in an omitted subtree were never observed. This does not assert that the accepted frozen Ubuntu baseline or request-discovery run contained any such subtree.

#### Coverage and findings disposition

`active-tooling-coverage.json` records exact SHA-256 and read scope for all files. Fully read current control-cache.py, cache_requests-v3.py, host.py, setup_guest.py, baseline_collect-v2.py and the imported payload/worker.py; traced gate, payload, sentinel, normal/root HOME/loginuid, serial/sudo, process identity, QMP, source fingerprints, failure receipts, and graceful terminality paths. Read connected focused tests and current request/test-design notes. No additional concrete defect was found in those paths.

The current v3 adapter deliberately exposes only requests and shutdown-firstboot on its exact prior guest UUID and bound failure/diagnostic receipts. Retained preparation/login functions are unreachable through that frozen retry CLI; they are historical reuse, not approval to repeat a boot or rerun a completed request. The original wrapper-newline and apt-config stdin defects are repaired in this active path and are not new open findings.

The request helper intentionally has no transaction-kill timeout. The controller stops serial observation at its recorded budget (360 seconds for requests), preserves unknown state and leaves the same guest running. Cleanup requires a bound native terminal object, known stage exit, guest-command terminality gate and fresh native idle observations; a timeout is never treated as completion. No finding is raised for this deliberate safety choice.

The nativeinstall worker gate remains closed (`CACHE_CONTRACT_VERSION=0`). This audit performed no future lifecycle execution, APT refresh/install, arbitrary serial command, forced shutdown, or network transport. Root-owned fixture guards and read-only media checks were reviewed as technical boundaries, not as additional user approval requirements.

#### Evidence

`tooling-inventory-repro.py` imported the frozen collector/helper without invoking their native entrypoints and exercised only private filesystem inventory plus the pure file_projection consumer. `tooling-inventory-repro.json` records unchanged projections after a deep-file change and accepted empty projections after ordinary traversal refusal/symlink pruning. Exit 0 confirms the assertions; native command count is zero. Explicit env-i/private HOME/XDG/TMPDIR and no desktop/session environment were used. No broad suite was rerun.

#### Verdict

One scoped evidence-completeness correction is warranted before using these inventories to support broader trust/unchanged-state claims. Preserve the existing byte/entry/depth bounds and refusal behavior; no new controller framework or package-timeout mechanism is needed.

#### Not checked

No new VM execution, actual guest filesystem probe, network/DNS/TLS operation, package transaction, real sudo/PAM interaction or full suite occurred. Historical inactive controllers, unexecuted future lifecycle scenarios, complete frozen production bundle internals and acquisition/transport/converter implementation belong to separate audit slices. Existing actual discovery/clean-shutdown acceptance is not replaced by these static and synthetic results. Per-file permissions and native tool availability were not re-probed on the host.

## Core and engine

What this repo does: Atlas sets up Linux workstations through isolated module lifecycle hooks, with explicit ownership and recovery rules. This slice reviews its CLI, bootstrap, engine, Git and SSH implementation. The assumed load is one local operator; concurrent invocations are assessed where the implementation permits them.

What this change does: This is an audit of the current connected implementation, not a proposed production patch. It applies both Ponytail Review and Ponytail Audit to the assigned files, including their callers, tests and normative contracts; no production code was changed.

**Must fix:**

1. **Credential-bearing Git values leak into shell traces** (`internal/self.sh:194-195`, `internal/self.sh:51-69`, `modules/core/git/module.sh:53-58`).
   - **What this is:** Self-update reads the configured remote URL to validate its identity; Git's include check reads the user's global configuration.
   - **Problem:** Under caller `set -x`, both capture potentially secret text in ordinary shell variables: a URL containing a password and an unrelated `http.extraHeader` in `.gitconfig` appeared in the private traces. The Git include check captures the whole file although it needs only two significant lines.
   - **Fix:** Suppress xtrace locally before reading these values and throughout their handling, restoring the caller's options afterward; narrow the include inspection without assuming its first lines cannot themselves contain secrets. Add call-path trace regressions with synthetic URL credentials and a global HTTP header, covering refusal as well as success.
   - **If we skip it:** A troubleshooting trace can disclose working credentials even when Atlas only checks configuration. The existing secret-resolver guards do not protect these other reads.

2. **SSH pin refresh overwrites the target of a user-created symlink** (`modules/core/ssh/module.sh:529-533`, `modules/core/ssh/module.sh:654-659`).
   - **What this is:** Install and update copy Atlas's pinned host key into its configuration directory.
   - **Problem:** Both paths use `cp -f` without rejecting a destination symlink; the isolated update returned success after replacing a separate user file reached through `known_hosts`. The directory creation/chmod path also follows an existing linked configuration directory.
   - **Fix:** Use one module-local pin writer for both callers, rejecting unsafe linked parents and destinations before any chmod/write, then staging and atomically publishing the file. Add install/update regressions that preserve both the link and its target on refusal.
   - **If we skip it:** A routine update can destroy unrelated user data despite the module's promise to touch only its own pinned file. The existing health predicate rejects a symlink but does not protect the repair path.

3. **SSH generation does not reserve or protect the complete key pair** (`modules/core/ssh/module.sh:280-288`, `modules/core/ssh/module.sh:312-334`, `modules/core/ssh/module.sh:554-568`).
   - **What this is:** Opt-in generation checks the private-key path and runs `ssh-keygen` directly at the final destination.
   - **Problem:** If the private half is absent but its `.pub` file exists, real `ssh-keygen` overwrites that public file; the private reproduction confirmed it. In an allowed two-invocation interleaving, another invocation can publish a pair after the absence check, then the losing encrypted generation unconditionally deletes both files on failure; a deterministic substituted command reproduced that deletion.
   - **Fix:** Protect the absence check, complete-pair publication and ownership recording with a module-local reservation; reject either existing half, including dangling links. Generate in private staging and clean up only objects this invocation created, with tests for an orphan public half and the losing invocation.
   - **If we skip it:** Generation can overwrite user data or delete the identity another invocation just created. The concurrent case is a reproduced interleaving, not a claim that a natural race was observed.

4. **The live SSH manifest accepts paths that escape backup staging** (`modules/core/ssh/module.sh:169-178`, `modules/core/ssh/module.sh:219-227`, `modules/core/ssh/module.sh:711-716`).
   - **What this is:** The user-editable manifest is parsed before keys are checked and linked into backup staging.
   - **Problem:** The live parser never applies the existing owned-path check: a valid key recorded as `../../spill` passed load/integrity checks, and backup created symlinks in the staging parent that survived its failure and cleanup. A normal out-of-`.ssh` path also passed live checks while the recovery parser refused the same manifest.
   - **Fix:** Apply the existing `_ssh_path_ownable` constraint to every live key record before it enters the arrays or reaches any side effect, and add a traversal regression asserting no escaped files or directories are created. Preserve deliberate recovery-only bounds rather than replacing the live parser wholesale.
   - **If we skip it:** A malformed editable manifest can write outside the temporary directory and claim unsupported ownership; backup and recovery disagree about what state is valid. This was reproduced with synthetic keys entirely inside the private audit tree, without encryption or network use.

5. **GitHub key lookup compares a key against an entire JSON response** (`modules/core/ssh/module.sh:379-387`, `tests/test_module_ssh.sh:52-69`).
   - **What this is:** Before adding an owned public key, Atlas checks whether the account already has it.
   - **Problem:** `gh api user/keys` returns JSON, but the code searches for a line containing only the key blob; a realistic one-record JSON fixture returns “absent.” The test double instead returns raw key lines, hiding the mismatch.
   - **Fix:** Ask the existing `gh` command to select key fields and cover all response pages, then compare those values. Change the fixture to exercise the actual JSON/selection contract and prove an already registered key records ownership without attempting another add.
   - **If we skip it:** A key registered by hand is repeatedly treated as missing; a duplicate upload fails and the local registration record never converges. No live GitHub API or account mutation was used in this audit.

6. **SSH verification reports failure when Atlas owns nothing** (`modules/core/ssh/module.sh:578-594`).
   - **What this is:** `verify` is a health check for Atlas-managed state; the current architecture §7.3 and RFC-0039 require unmanaged state to succeed.
   - **Problem:** It requires SSH tools and marks any existing `.ssh` directory with mode 755 as a failure before considering ownership. With no manifest or pinned file and only external keys, the isolated fixture returned 1; RFC-0004's older permission wording has not been reconciled with the current unmanaged-state contract.
   - **Fix:** Establish whether managed state exists before applying managed-health failures; leave external-state observations informational. Retain failure for malformed ownership markers and owned broken state, and add fresh-missing-tool and external-directory regressions.
   - **If we skip it:** A newcomer gets a failed health check and repair instructions for configuration Atlas neither installed nor adopted.

7. **SSH metadata initialization hides missing recovery helpers** (`modules/core/ssh/module.sh:16-18`, callers `internal/module.sh:36`, `internal/module.sh:54`).
   - **What this is:** Module discovery and platform preflight source metadata in a conditional context, so Bash does not automatically stop on a failed command.
   - **Problem:** SSH does not propagate either helper `source` failure; later declarations make the module source return success. A private copy of the current entry file without its two helper files printed both errors but returned 0, letting metadata preflight accept an incomplete module.
   - **Fix:** Add explicit failure returns to directory resolution and both helper loads, matching the Git module's pattern. Add a conditional-source/preflight regression with one missing helper and assert no hook runs.
   - **If we skip it:** An incomplete checkout can pass metadata validation and reach lifecycle operations without its required recovery implementation.

Evidence and coverage:

- `core-coverage.json` records every file read in this slice with its current SHA-256 and separates production, tests/fixtures and documentation. All assigned engine/core tests, including `test_env_secret.sh` and `test_secret_discipline.sh`, were read; this review did not rerun the repository suite.
- `core-reproduce.sh` / `.log` prove the pin overwrite, public-half overwrite, JSON mismatch, live/recovery parser disagreement and unmanaged verification failure. Log suffix `=0` on the predicate lines means the unwanted property was observed, not that it was refused.
- `additional-core-reproduce.sh` / `.log` prove staging escape, the simulated losing generation's cleanup and missing-helper success. `self-trace-reproduce.sh` / `.log` and `git-trace-reproduce.sh` / `.log` contain only synthetic credential sentinels.
- Reproductions used `env -i`, a private HOME/config/state/runtime/TMPDIR, no desktop or session bus, substituted package and GitHub operations, and ordinary nonzero failure statuses. One synthetic unencrypted key was generated locally; no operator keys or credentials were read. No VM, package transaction, network request, crash signal or production mutation was performed.
- Runner conditional-errexit behavior is explicit in the architecture/conventions and is not a new engine defect. The desktop auditor owns concrete hook-read failure findings; this report does not duplicate them.
- Root's two infrastructure findings were independently sanity-checked against their source and `root-git-checks.json`: tracked-file `check-ignore` needs `--no-index`, and a clean-checkout `git diff --check` misses committed whitespace. They remain in the root report rather than being counted twice here.
- No separate lean-only finding is justified. Fix 2 should share the existing duplicate write operation; the standalone bootstrap platform detector intentionally cannot depend on a not-yet-downloaded checkout, and its parity test is valuable. Different live/recovery bounds are not automatically redundant code.

Verdict: Fix 1–7 before treating this core slice as ready; prioritize credential leakage and the three ownership/data-loss paths (1–4).

Not checked: Native distro policy/labels, real package transactions, live GitHub behavior, natural concurrent stress, and the full suite were not executed. Other modules, shared test/CI infrastructure, active ignored harnesses and whole-repository consolidation belong to the other assigned audit slices; this is not a full gstack release/prelanding verdict. No qualification or publication claim is made.
