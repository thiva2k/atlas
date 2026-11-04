# Ghostty theme and executable ownership repair

Date: 2026-11-04. Status: implemented after observed RED and accepted by fresh
connected Ponytail review; full isolated GREEN passed and final independent/root evidence review
accepted the repair. Local checkpoint pending. Scope: whole-code audit findings 9 and 19.

A first Ghostty enrollment could replace a preexisting user theme named
`themes/atlas-reference`. Symlinks and directories were refused only after
writing an installing marker, enabling the repository, installing packages and
writing the primary config. Separately, a failed package-owner query fell through
to executing the managed-path binary and could report that binary healthy.

The module now refuses every existing first-enrollment theme path before these
mutations. It also returns failure when RPM ownership cannot be established,
before invoking the binary. Successful owner matching retains the existing
`ghostty-*` rule. The README explains preservation and repair steps. These are
module-local corrections under accepted RFC-0007 ownership and RFC-0039
unverifiable-owned-state rules; no engine, schema, package source or support change is
needed. RPM ownership does not prove package-file integrity.

## Regression design and observed RED

The 28 new assertions supplement 38 existing Ghostty assertions:

- Five first-enrollment conflicts cover a regular theme, source-identical file,
  live symlink, dangling symlink and directory containing a user file. They check
  preservation of content, mode, path type and symlink target, and absence of new
  marker, repo, package activity, binary, launcher and primary config.
- A clean first install must create healthy managed state.
- Twenty real-hook scenarios cover check, verify, install and update against
  expected owner, wrong owner, no owner, query error and unavailable backend.
  A mock executable records every invocation; failed ownership must never
  execute it. Failed RPM fixtures pass through the real legacy owner helper.
- Absent and detached verify controls succeed without owner lookup or execution.

Each new hook call is conditional, matching the runner's disabled errexit
behavior. Assertions expect zero only after all expected hook outcomes and
preservation checks succeed.

Independent test/design review accepted the matrix before root ran the frozen
RED snapshot. Actual focused RED was **49 passed, 17 failed**: all five theme
conflicts and all twelve owner-query failures failed; other controls and existing
assertions passed. The probe exited zero (chunk `1f4fba`); session `24817`
terminated with exit 1 (chunk `464dde`). RED log SHA-256:
`8df1b6b89c9b3dfc010e27481a3eed3248653ada6f506eee4fcba342a0dd1a66`.
Only after root accepted this evidence was the production change applied.

## Validation boundary and remaining work

The test fixture uses private HOME, XDG config/state/data/cache/runtime and
search directories, GNUPGHOME and TMPDIR. It clears display/session activation
variables and points the session bus to a nonexistent private socket. RPM, DNF,
privileged repository enablement and Ghostty are mocked; unexpected privileged
commands fail with ordinary exit 97. Faults use ordinary nonzero exits.
Root runs actual workloads inside a separately reviewed bubblewrap enclosure;
the author runs no test, package, native or GUI workload.

Bash syntax and whitespace checks passed for the current edit. Fresh connected
Ponytail review accepted the module, README and unchanged tests with no new
findings. Root's GREEN enclosure probe passed (exit 0, chunk `5055e5`).

The full isolated GREEN suite passed **2,403 tests, 0 failures**, including all
66 Ghostty assertions, syntax checks and 31 module-contract checks. Session
`90675` terminated with exit 0 (chunk `c9e18d`) and `FULL_SUITE_EXIT=0`. Root
independently counted all 2,403 passing assertion labels and zero failure labels.
GREEN log SHA-256:
`5f6e2a8a90549b6bfa7dd69d3886df792f96297af7922e121bde1bd7c98cac29`.

The frozen GREEN source contains 399 files; its manifest SHA-256 is
`2f0d2c855c3fe2619dc68a547ae54af818a4987022b1b594fd2b78d4baf08304`.
It excludes 51 historical tracked `.superpowers/sdd/` files and these two new
public reports. Checks against its synthetic Git index do not establish live
checkout ignore cleanliness. Module and test hashes at validation:

- Module: `646ad328b8902c2b755397aa69f0218d3d6115c3d2d7c04408c8e5c4121f2b85`.
- Tests: `9bfc56a5717481946ed8b6722f40e3eed9bbbe4ec01e671d633fb65512773556`.

All workloads are terminal. Final independent and root reviews accepted the
reviewed source, observed results and reports; see the
[independent review](2026-11-04-ghostty-ownership-review.md). Recommendation: accept this
scoped repair as a local checkpoint; milestone publication remains pending.
The local checkpoint is not yet created. Private evidence lives under
`.local/state/atlas/ponytail-ghostty-fix-20261104/` and is excluded from commits.

No real Fedora installation or GUI validation was performed for this repair.
This mock regression evidence cannot qualify an exact distro release or prove
live package/repository integration. No compatibility tuple is enabled by this
change. Publication and the full milestone remain pending the user's review.
