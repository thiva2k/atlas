# Fastfetch detached reinstall ownership repair

Date: 2026-11-04. Status: implemented, validated and accepted by independent and
root final evidence review; local checkpoint pending. Scope: whole-code audit
finding 10 only.

After Atlas installed and removed its Fastfetch system default, a user could
create a new config at `/etc/xdg/fastfetch/config.jsonc`. Reinstall incorrectly
treated the detached marker as continuing ownership and replaced that file.
Symlink and directory conflicts were refused only after changing the ownership
marker and invoking the package adapter.

The repair routes both absent and detached state through the existing unowned
path preflight before any marker or package mutation. Existing installing and
installed reconciliation remains unchanged. This is a two-line module-local
correction under accepted RFC-0010 and RFC-0034; no architecture, schema or
platform-support change is involved. The README explains how to preserve a
conflicting system config before retrying, or leave the module detached.

## Regression design and RED evidence

Six new assertions follow actual mocked install → remove → reinstall journeys:

- Custom regular config and source-identical config must both refuse adoption.
- Regular-target symlink, dangling symlink and directory conflicts must refuse
  before mutating managed state or invoking package/Fastfetch commands.
- Clean detached reinstall must recreate healthy managed state.

Conflict cases check marker bytes/mode, config bytes/mode or symlink identity,
target preservation and unchanged command logs. Hooks run in conditions as the
runner invokes them. Each assertion expects zero only after all preservation
checks succeed, so an unexpected setup/assertion failure cannot pass as refusal.
The existing 28 assertions remain unchanged.

Root executed the independently reviewed, frozen RED snapshot. All five new
conflict regressions failed; the clean-reinstall control and all 28 old assertions
passed: **29 passed, 5 failed**. This reproduced the defect before the production
edit. The enclosure probe returned zero (tool chunk `684d87`); focused session
`7706` terminated with exit 1 (chunk `e708b3`).

- RED log SHA-256:
  `444744b8c4d7e10cfdc09a9c3c8b1c1b7dc3f88aa8e7f02182362351cb2ac162`
- RED source manifest SHA-256:
  `5b61db0d85141aa9d526c1d516ec7e26143421a092e2914a233005939cd459b3`
- Private evidence directory:
  `.local/state/atlas/ponytail-fastfetch-fix-20261103/`

## Isolation and limits

The fixture uses private HOME, XDG homes and lookup directories, Atlas/GnuPG
paths, temporary storage and runtime directory. It points the session bus at a
nonexistent private socket and removes display/session discovery variables.
Package and Fastfetch commands are substitutes; the privileged helper refuses
unexpected calls with an ordinary nonzero exit. System config writes resolve
inside the private fixture.

Root's reviewed workload enclosure uses read-only source/runtime mounts,
synthetic `/etc`, private tmpfs writable roots, fresh PID/network namespaces,
cleared environment/capabilities and unavailable host desktop/session paths.
This validation exercises sequential lifecycle behavior for one operator; it
does not establish protection against concurrent filesystem mutation, actual
package installation, live desktop behavior or distro qualification.

## GREEN evidence and recommendation

Fresh connected [Ponytail implementation review](2026-11-04-fastfetch-review.md)
accepted the repair with no findings. Syntax and whitespace checks passed.
Root's isolated full-suite GREEN run passed **2,375 assertions with zero failures**,
including all 34 Fastfetch assertions, syntax and module-contract checks. Session
`31720` terminated with exit 0 (chunk `70ac35`), and `green-r1/suite-r1.log`
records `FULL_SUITE_EXIT=0`. All 2,375 passing assertion labels were independently
counted. The GREEN log SHA-256 is
`876af24877e13478c32dc152a4e00720f0d42820f7a7a10b375e72276b9177af`.
Its enclosure probe passed (exit 0, chunk `84e3f1`).
The reviewed 397-file GREEN source manifest SHA-256 is
`8ca0e1e4f98605500052525c62c62603a53818825304fafb9cf7a8caeb276a8d`.
The isolated source excludes 51 historical tracked `.superpowers/sdd/` files and
the two new public reports. This does not establish live-checkout ignore
cleanliness. All validation workloads are terminal; no author workloads ran.

Final independent evidence review and root review accepted the logs, source and
reports. Recommendation: accept the scoped repair and record the seven-file
local checkpoint: module, README,
Fastfetch tests, this repair report, independent review report, plan and progress.
Keep unrelated changes and private evidence outside the checkpoint. Native
Fedora validation and distro qualification remain open; any later native replay
requires separate reviewed isolation and accurately limited scope. RFC-0040/0041
and the cross-distro milestone remain pending; nothing has been pushed.
