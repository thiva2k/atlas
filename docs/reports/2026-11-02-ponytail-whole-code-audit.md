What this repo does: Atlas helps people switch from Windows to Linux by setting up a useful workstation through explicit ownership, repeatable installation and recovery. This audit assumes one local operator; concurrent invocations matter only where the current implementation permits them. It covers all 31 module entrypoints, the CLI/bootstrap/engine, connected configuration and tests, CI checks, and the active private validation path described below.

What this change does: The current task adds durable audit reports and reviews the task-owned AGENTS/plan/progress and native-request evidence documents, together with the current request/acquisition/cache helper path. The report-only review changed no production implementation or tests and ran no fetch retry or VM; the review records open defects rather than claiming they were fixed. Earlier native request discovery is evidence of that narrow completed action, not package authentication, cache feasibility or distro qualification.

Applied the full [Ponytail Review](https://github.com/DietrichGebert/ponytail) and Ponytail Audit instructions to connected code, tests and contracts. The 20 main findings below group related cases without dropping their distinct fixes. Three lower-priority validation/tooling findings are omitted from this main list and fully preserved in the [tracked detailed supplement](2026-11-02-ponytail-whole-code-audit-details.md): the ineffective tracked-ignore check, clean-checkout whitespace check, and incomplete private inventory projection. The final reviewer classifies all 20 production findings as Must fix because each describes a concrete correctness, security or data-loss defect; repair order expresses their relative priority. Original slice classifications remain in the supplement as historical review judgments. There is no separate lean-only finding and no architecture rewrite proposed.

## Must fix

### 1. **Credential-bearing values leak through three shell-trace paths** (`internal/self.sh:51–69,194–195`; `modules/core/git/module.sh:53–58`; `modules/development/github-cli/module.sh:18–20,39,115`).

- **What this is:** Self-update validates a remote URL, Git inspects the global config, and GitHub CLI checks exported authentication tokens.
- **Problem:** With caller `set -x`, a credential-bearing remote URL, an unrelated HTTP header from the whole `.gitconfig`, and GH_TOKEN/GITHUB_TOKEN values can be printed to stderr. Private synthetic-token/URL/header reproductions confirm the exposed values; resolver-only tests do not cover these direct reads.
- **Fix:** Suppress tracing before each secret-bearing expansion and throughout its handling, restoring the caller's original options; narrow Git's include inspection as well. Add call-path regressions for both exported token names and the URL/config reads, covering refusal and success without printing secrets.
- **If we skip it:** Routine diagnostic traces can disclose credentials even when Atlas only checks configuration.
- **Evidence:** Core trace fixtures and development's `gh-token-trace` fixture used synthetic sentinels, private environments and no account access. Raw traces are intentionally excluded from this tracked report.

### 2. **SSH writers overwrite or delete files without proving ownership** (`modules/core/ssh/module.sh:280–288,312–334,529–533,554–568,654–659`).

- **What this is:** SSH install/update refresh the pinned known-host file; opt-in key generation creates a private/public pair.
- **Problem:** Pin refresh follows an existing destination symlink and replaces its unrelated target. Key generation checks only the private half, so an existing `.pub` is overwritten; in a reproduced two-invocation interleaving, the losing generation's failure cleanup deletes the other invocation's newly published pair.
- **Fix:** For pin refresh, share a writer that refuses linked parents/targets before chmod or write and publishes staged content atomically. For generation, reserve the complete pair, refuse either existing half or dangling link, generate privately, and clean up only objects this invocation created.
- **If we skip it:** A routine update can destroy unrelated data, while opt-in generation can overwrite a public key or delete a newly created identity.
- **Evidence:** The pin and orphan-public-half cases used private files and one synthetic key; the concurrent case used a deterministic substituted command, not natural stress. These are distinct cases with distinct fixes, grouped only to keep the main report within 20 findings.

### 3. **The live SSH manifest accepts paths that escape backup staging** (`modules/core/ssh/module.sh:169-178`, `modules/core/ssh/module.sh:219-227`, `modules/core/ssh/module.sh:711-716`).

- **What this is:** The user-editable manifest is parsed before keys are checked and linked into backup staging.
- **Problem:** The live parser never applies the existing owned-path check: a valid key recorded as `../../spill` passed load/integrity checks, and backup created symlinks in the staging parent that survived its failure and cleanup. A normal out-of-`.ssh` path also passed live checks while the recovery parser refused the same manifest.
- **Fix:** Apply the existing `_ssh_path_ownable` constraint to every live key record before it enters the arrays or reaches any side effect, and add a traversal regression asserting no escaped files or directories are created. Preserve deliberate recovery-only bounds rather than replacing the live parser wholesale.
- **If we skip it:** A malformed editable manifest can write outside the temporary directory and claim unsupported ownership; backup and recovery disagree about what state is valid. This was reproduced with synthetic keys entirely inside the private audit tree, without encryption or network use.

### 4. **The boot unlock prompt is outside a common laptop screen** (`modules/desktop/plymouth/assets/atlas.script:26–33,180–182,189–205,217–223`).

- **What this is:** Plymouth draws the prompt and feedback for an encrypted disk's passphrase before login.
- **Problem:** The prompt uses the centered 1080-pixel artwork coordinate system instead of the actual screen bottom. At a 768-pixel framebuffer height, the prompt starts at y=848 and its bullets/error text at y=888, entirely below the screen.
- **Fix:** Anchor the credential prompt and feedback within the actual framebuffer height, accounting for text height. Add coordinate checks at 600/768/1080 heights and an isolated rendered unlock check; the decorative artwork can retain its own positioning.
- **If we skip it:** A newcomer can reach a blank-looking boot wait with no visible passphrase prompt or error feedback. This is an invisible prompt, not a claim that authentication is bypassed or the machine is permanently unbootable.
- **Evidence:** Direct source arithmetic is saved as `plymouth-small-screen-coordinates` in the reproduction receipt. No Plymouth process ran. The lock-screen QML has the related fixed-position risk at `LockScreenUi.qml:254–260` (password field y=660, height=56); it also needs viewport-sized review, but no Qt rendering was performed here.

### 5. **Removing or updating wallpapers deletes another installed module's files** (`modules/desktop/wallpapers/module.sh:10–12,34–49`; `modules/desktop/login-canvas/module.sh:23`; `modules/desktop/hyprland/module.sh:31`).

- **What this is:** The wallpaper module deploys three SVGs under the same `backgrounds/atlas` directory that login-canvas and Hyprland use for PNGs.
- **Problem:** Its drift check hashes only SVGs, but its update/reinstall and remove delete the entire directory. Install wallpapers, then login-canvas, then remove wallpapers: the check passes and login-canvas's installed PNG is deleted too.
- **Fix:** Replace/remove only the exact wallpaper files the module owns, and remove the directory only when empty. Preflight only those owned paths so another module's PNG directory does not prevent a first installation.
- **If we skip it:** One healthy module breaks another, and non-SVG user files in the shared directory can also be lost without a drift refusal.
- **Evidence:** `wallpapers-delete-login-canvas` executes the actual two install hooks and wallpaper remove against private files. Existing wallpaper tests cover one module at a time and miss the shared directory.

### 6. **A failed settings read can still change the desktop and destroy the restore record** (`modules/desktop/cursor/module.sh:79–87`; related reads below).

- **What this is:** Activation reads the previous setting before saving it for a later undo.
- **Problem:** A failing `kreadconfig6` read is not checked. In the runner's real conditional-hook context, a cursor read returning exit 1 still leads to writing Adwaita, reporting success, and saving an empty prior that the module's own parser rejects on the next call.
- **Fix:** Check each read's exit status before any state or setting write, and reject values the state format cannot round-trip. Add a regression invoking the hook inside a conditional, with an ordinary nonzero read result and assertions that neither the setting nor state changes.
- **If we skip it:** A transient read failure can become a lasting configuration change with no usable automatic undo. The analogous Plymouth path can proceed toward a boot-theme rebuild without a valid recorded prior.
- **Evidence:** `cursor-failed-read-loses-prior` proves return 0, changed setting, empty prior, and subsequent parser refusal with fully substituted tools. This is a module callsite bug, not a separate request to change the documented runner architecture. The same unchecked capture pattern is present at `theme/module.sh:143`, `icons/module.sh:83`, `fonts/module.sh:403`, `lockscreen/module.sh:181`, `ksplash/module.sh:109`, `login-canvas/module.sh:209`, and `plymouth/module.sh:94`; those connected paths were read, but not each dynamically reproduced. Wallpaper prior capture at `wallpapers/module.sh:147` also needs the same read-status handling.

### 7. **The privileged login wallpaper copy overwrites files Atlas never owned** (`modules/desktop/login-canvas/module.sh:143,209–218,259–261`).

- **What this is:** Login-canvas copies its user-staged image to a world-readable system path for the greeter.
- **Problem:** Activation unconditionally installs over a pre-existing system file, without an ownership record or content guard. Deactivation then deletes that path; even a refused reactivation copies first, before checking whether the user changed the active configuration.
- **Fix:** Refuse an existing unowned target and record that Atlas created the system copy, with its expected content. Check that ownership/content before replacement or removal, and finish drift preflight before deployment.
- **If we skip it:** A pre-existing or later edited system wallpaper is overwritten or deleted. The careful ownership rules for the user-staged asset do not protect this privileged second copy.
- **Evidence:** `login-canvas-unowned-system-copy` redirects the system path to private HOME and runs real install/activate/deactivate hooks with only privileged/KConfig adapters replaced; the seeded unowned bytes are replaced and the file later disappears.

### 8. **Hyprland's helper files bypass its ownership protections** (`modules/desktop/hyprland/module.sh:62–75,177,219–220`; related wallpaper cleanup at `:33`).

- **What this is:** The module deploys a user executable and two systemd user units for its availability watcher.
- **Problem:** These files are copied over existing paths without the first-install protection used for the five main config trees. Removal unconditionally deletes them even if the user edited them; generated wallpaper cleanup follows the same unguarded pattern.
- **Fix:** Preflight the exact helper/unit/wallpaper paths before installation, record which files Atlas created, and refuse to replace/remove unowned or modified content. Extend the existing ownership logic rather than introducing another service framework.
- **If we skip it:** Installing or removing Hyprland can erase a pre-existing helper or later user edits, despite the module's stated ownership guarantee.
- **Evidence:** `hyprland-watcher-unowned-files` proves an unowned helper is overwritten and later edits are deleted. `systemctl` is a recording shell function, so no user service is touched. Existing lifecycle tests substitute the entire watcher deployment/removal helpers and miss their actual file behavior.

### 9. **A first Ghostty enrollment overwrites an existing user theme**

- **What this is:** `_ghostty_preflight_unmanaged` in `modules/development/ghostty/module.sh:242-258` rejects existing config and installation paths but omits the theme path. `_ghostty_write_managed_config` at `:197-199` then replaces `ghostty/themes/atlas-reference`.

- **Problem:** A user theme at that path, with no Atlas marker/config/binary/repo, passes preflight and is overwritten. The private reproduction uses the actual preflight and actual writer against private files and observes this data loss; the detached branch already has the missing theme check (`:267-270`).

- **Fix:** Apply the same existing-file/symlink theme refusal before first-enrollment mutation. Add regular-file and symlink regressions proving unchanged theme bytes, no package command and no ownership marker.

- **If we skip it:** Atlas silently destroys user configuration before it has any ownership claim.

### 10. **Fastfetch reinstallation treats released ownership as permission to overwrite** (`modules/desktop/fastfetch/module.sh:183–193,240–258`).

- **What this is:** Removing Fastfetch's Atlas configuration leaves a detached marker and keeps the package installed.
- **Problem:** If the user creates their own system config after removal, a later install skips the unowned-file preflight for the detached state and overwrites it. The same file would be protected if there were no marker at all.
- **Fix:** Run `_fastfetch_preflight_absent` for `detached` as well as `absent`, as login-canvas already does. Add an install → remove → user config → reinstall refusal test.
- **If we skip it:** A deliberate detach does not protect subsequent user work; reinstall silently takes it back.
- **Evidence:** `fastfetch-detached-reinstall` uses the actual lifecycle and marker code with a private system-config path, a no-op package adapter, and a substituted runnable check.

### 11. **A half-finished login wallpaper restore cannot resume** (`modules/desktop/login-canvas/module.sh:237–256`).

- **What this is:** Deactivation restores the previous greeter plugin and image as two separate writes.
- **Problem:** If restoring the plugin succeeds and restoring the image fails, the saved state remains active with a mixed prior/Atlas configuration. The next run accepts only both-Atlas or both-prior, calls its own partial restore user drift, and refuses to finish.
- **Fix:** Classify each key independently before writing, skip keys already at their recorded prior, and restore the remaining Atlas values. Reuse the per-key restore approach already present in `fonts/module.sh:426–451`; retain both priors until both keys are restored.
- **If we skip it:** A normal write failure leaves the greeter configured with a mismatched plugin/image, and the suggested disown action throws away the remaining recovery information.
- **Evidence:** `login-canvas-partial-restore` makes only the image write fail with exit 1, then repairs that stub and retries; the retry still refuses and leaves the Atlas image selection. RFC-0030 already explains the identical two-key failure and its minimal fix for fonts.

### 12. **Resuming a two-monitor wallpaper restore changes the already-restored monitor** (`modules/desktop/wallpapers/module.sh:172–186`; `tests/fixtures/wp_mocks.sh:67`).

- **What this is:** Wallpaper deactivation restores each monitor, then optionally calls a tool that applies one image to every screen.
- **Problem:** After monitor 1 has already been restored to A and monitor 3 still needs B restored, the code computes uniformity only across newly restored values. It therefore calls the global tool with B, overwrites A, and has already erased both saved priors by marking the operation inactive.
- **Fix:** Omit the global nudge on deactivation unless every affected current desktop is proven to need the same value, including already-restored desktops. The smallest safe fix is to keep the per-desktop writes and report that restoration applies at next login.
- **If we skip it:** Interrupted recovery silently loses the original wallpaper selection on one monitor while reporting a successful restore.
- **Evidence:** `wallpaper-partial-restore-global-nudge` models the global tool's all-monitor effect and finishes with B/B instead of A/B. The existing interrupted-restore test uses a recording-only apply stub, so it cannot expose the overwrite; RFC-0033 explicitly states the real tool sets a uniform image across all screens.

### 13. **Docker repair rejects Atlas's own active containerd service**

- **What this is:** `modules/development/docker/module.sh:379-386` treats every active `containerd.service` as a conflict; managed repair calls it at `:455`. The module itself installs `containerd.io` as part of its rootful Docker package set.

- **Problem:** On a managed machine where that service is active, a missing Compose plugin or other repairable defect makes `check` fail, but repair refuses its own expected runtime. A private stub reproduction isolates exactly that service condition and confirms refusal; RFC-0005 limits the initial container-runtime conflict rule to an unmarked host.

- **Fix:** Distinguish expected Atlas-recorded containerd.io service/package provenance from foreign runtime conflicts in managed repair, retaining strict refusal on unowned/conflicting installations. Test an active owned containerd service with a missing component, alongside unmanaged and foreign-runtime refusal cases.

- **If we skip it:** A normal partial failure can require manual service intervention before Atlas can repair its own installation.

### 14. **GitHub key lookup compares a key against an entire JSON response** (`modules/core/ssh/module.sh:379-387`, `tests/test_module_ssh.sh:52-69`).

- **What this is:** Before adding an owned public key, Atlas checks whether the account already has it.
- **Problem:** `gh api user/keys` returns JSON, but the code searches for a line containing only the key blob; a realistic one-record JSON fixture returns “absent.” The test double instead returns raw key lines, hiding the mismatch.
- **Fix:** Ask the existing `gh` command to select key fields and cover all response pages, then compare those values. Change the fixture to exercise the actual JSON/selection contract and prove an already registered key records ownership without attempting another add.
- **If we skip it:** A key registered by hand is repeatedly treated as missing; a duplicate upload fails and the local registration record never converges. No live GitHub API or account mutation was used in this audit.

### 15. **SSH metadata initialization hides missing recovery helpers** (`modules/core/ssh/module.sh:16-18`, callers `internal/module.sh:36`, `internal/module.sh:54`).

- **What this is:** Module discovery and platform preflight source metadata in a conditional context, so Bash does not automatically stop on a failed command.
- **Problem:** SSH does not propagate either helper `source` failure; later declarations make the module source return success. A private copy of the current entry file without its two helper files printed both errors but returned 0, letting metadata preflight accept an incomplete module.
- **Fix:** Add explicit failure returns to directory resolution and both helper loads, matching the Git module's pattern. Add a conditional-source/preflight regression with one missing helper and assert no hook runs.
- **If we skip it:** An incomplete checkout can pass metadata validation and reach lifecycle operations without its required recovery implementation.

### 16. **Hyprland's shipped backgrounds point to the maintainer's home directory** (`modules/desktop/hyprland/config/hypr/hyprpaper.conf:6–7`; `hyprlock.conf:15`; `modules/desktop/hyprland/module.sh:117–119`).

- **What this is:** Hyprpaper and Hyprlock load the PNGs generated for the installing user.
- **Problem:** The generator writes under the current user's HOME, but the copied configuration contains literal `/home/thiva/...` paths. A user whose home is `/home/alice` receives configs that request another user's files.
- **Fix:** Generate those config paths from the actual destination at deployment, or use a native home-relative form after checking its supported syntax. Add a non-maintainer HOME fixture that compares the generated asset path with each deployed reference.
- **If we skip it:** Other users get missing desktop/lock backgrounds, defeating the out-of-box desktop setup the module claims to provide.
- **Evidence:** Source tracing only: `_hypr_deploy_configs` copies the config trees without substitution and `assets/generate.sh:17` derives its output from HOME. No Hyprland or Hyprlock process ran.

### 17. **Hyprland verification can pass after Hyprland itself is removed** (`modules/desktop/hyprland/module.sh:149–153,183–191`).

- **What this is:** `verify` is the user's check that the managed desktop is still healthy.
- **Problem:** `check` requires Hyprland to exist, but `verify` checks only configuration hashes. A retained installed marker and unchanged configs therefore report healthy even when the compositor is absent.
- **Fix:** Include the existing runtime-presence check in managed-state verification and cover the missing-runtime case. Keep the healthy never-installed/detached behavior unchanged.
- **If we skip it:** Atlas gives a successful health result for a desktop session the user cannot start.
- **Evidence:** `hyprland-missing-runtime-verify` deploys actual configs privately and substitutes only `_hypr_hyprland_present` to return false; `check` fails while `verify` succeeds.

### 18. **Claude source upgrades invalidate the ownership marker before update can reconcile**

- **What this is:** `modules/development/claude/module.sh:119-127` requires recorded source hashes to equal the current checkout's templates. `update`, `install` and the remove hook all load this marker before doing work; update at `:388-395` also does not refresh it after rewriting settings.

- **Problem:** A legitimate later Atlas settings/template edit makes an otherwise valid old installation refuse every reconciliation path. The private test records a marker, changes only a copied source template, then observes update refusal; RFC-0034 already describes and fixes the same source-upgrade defect for Fish/fastfetch.

- **Fix:** Validate marker structure and recorded hash syntax separately from current desired source, retain recorded hashes for ownership decisions, and refresh the marker after successful reconciliation. Add a true old-template-to-new-template update test with repeat verify/remove ownership checks; Docker's similar repo-source equality deserves the same upgrade check when its template changes.

- **If we skip it:** Routine Atlas template upgrades can strand healthy managed installations behind a misleading corrupt-marker error.

### 19. **Ghostty executes an unowned replacement when the RPM owner query fails**

- **What this is:** `modules/development/ghostty/module.sh:215-224` rejects a successful wrong-owner result, but a failed `os::pkg_owner` query falls through to executing the binary. `internal/os.sh:28-32` returns failure for an unowned path.

- **Problem:** An executable at the managed path with no RPM owner is accepted if its version command succeeds. The private reproduction records that the unowned stub was both executed and accepted; this is a verification/provenance gap, not a claim of privilege escalation from an attacker already controlling system paths.

- **Fix:** Fail managed validation when expected package ownership cannot be established, reporting unavailable metadata separately if useful. Add no-owner and backend-error regressions proving the version command was not executed.

- **If we skip it:** Verify can report a replaced, non-package Ghostty binary as healthy managed software.

### 20. **Verification fails for tools and settings Atlas does not own** (`modules/core/ssh/module.sh:578–594`; `modules/development/github-cli/module.sh:96–110`).

- **What this is:** Verify/doctor should fail for broken managed state and accept never-installed or unmanaged state.
- **Problem:** SSH fails for missing tools or an external `.ssh` directory's permissions before establishing ownership; GitHub CLI fails for an unowned `gh` executable whose version check fails. Private fixtures with no relevant Atlas ownership confirm both failures; older tests/RFC wording conflict with the current architecture and RFC-0039 contract.
- **Fix:** Establish managed state before hard health assertions, report external-state observations informationally, and keep malformed ownership markers or broken owned state as failures. Update the old unmanaged expectation and add missing-tool/external-directory plus managed-broken regressions.
- **If we skip it:** Newcomers receive Atlas repair failures for software and configuration Atlas never installed or adopted.
- **Evidence:** Private SSH and `gh-unmanaged-broken-verify` fixtures; no real permission changes outside fixture HOME or native authentication occurred.

## Coverage and evidence

The [detailed supplement](2026-11-02-ponytail-whole-code-audit-details.md) retains all five source reports, including their individual exact cases, line references, reproduction limits and source coverage. The [coverage manifest](2026-11-02-ponytail-whole-code-audit-coverage.json) records reviewed-file hashes and full/targeted/binary-only scope; a hash identifies the reviewed bytes, not proof of runtime correctness.

| Area | Completed review |
| --- | --- |
| Core and engine | `atlasctl`, `bootstrap.sh`, all `internal/*.sh`, both core module entrypoints and their recovery/verification helpers, connected tests and contracts; full source coverage in the manifest. |
| Development and apps | All 11 development modules and `apps/brave`, their production templates/public signing-key files and READMEs; all 11 matching module tests and Starship activation tests. Brave remains an explicit placeholder, not implemented browser support. |
| Desktop | All 17 module entrypoints plus identity assets; 72 text files including shell/build/generator scripts, QML, systemd units and configuration; 28 tests/fixtures and 23 RFCs read. Nine PNGs inventoried, not rendered. |
| Shared validation and CI | Test runner and shared fixtures, harness/CI/log/secret/timeout tests, workflow, Dependabot, ignore/attributes rules, and current task-owned tracking/evidence documents. |
| Active private tooling | Current VM controller/request adapter, host acquisition/setup and collector, connected worker and tests; current acquisition v3, static cache, preparation v2 and converters. Prior frozen variants were traced only where imported/pinned; inactive historical controllers were not exhaustively audited. |

Independent coverage reconciliation matched all 200 scoped nonbinary tracked paths to explicit full-read attestations: 91 production/config/text-asset paths, 31 module READMEs and 78 tests/helpers/fixtures. Its scope is defined in the embedded `coverage_reconciliation.scope` manifest field; it excludes nine PNGs from text coverage. It rehashed 266 existing coverage entries with zero mismatch and found no missing or partial-only scoped paths. This checks read-scope claims, not a second full content audit; historical documents are not claimed fully read. Infrastructure's original report supplied read attestations rather than original per-file hashes, so its newly recorded hashes bind current bytes only.

Private reproductions established the reported defects using isolated HOME/XDG/TMPDIR and substituted package, network, service and desktop boundaries. The development slice ran six such cases, the desktop slice eight plus a coordinate calculation, the core slice its linked focused cases/trace checks, and infrastructure used a disposable local Git repository. The tooling case imported the collector/helper for filesystem/pure projection checks with zero native commands. One synthetic SSH key was generated inside the private audit tree; no operator keys or credentials were read or included here. These are demonstrations of existing defects, not fixed-code passing regressions.

No full suite was rerun for this report-only audit. No real desktop/session bus, package transaction, GitHub account action, VM execution, crash signal, network acquisition or production mutation occurred during the audit. Traced native interfaces and saved earlier results do not substitute for new integration qualification. Unrelated pre-existing `.superpowers/sdd` edits were excluded. The existing frozen architecture, module-local ownership and separate recovery boundaries remain in force.

Verdict: Code is not ready for a release or a newcomer-safety claim. Fix the credential leaks and ownership/data-loss paths first, then complete scoped regressions and the remaining recovery/health corrections; this audit itself implements none of them. Fixes follow the repository's module workflow and independent review.

Not checked: real boot/unlock/login/PAM rendering, live multi-monitor behavior, natural concurrent stress, actual package/service policy and labels, complete distro lifecycle qualification, remote key authenticity, full-suite execution, and the final Cloudflare audit/full gstack release review. No support tuple, native authentication result, milestone completion or publication is claimed.
