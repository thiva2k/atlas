# Plymouth default-theme read safety

Status: reviewed, GREEN passed and root accepted; local checkpoint pending.
Date: 2026-11-08. Committed baseline: `43c5d72`.

The Plymouth portion of whole-audit finding 6 concerns unchecked reads before
activation/deactivation. In the runner's conditional hook context, a failed
`plymouth-set-default-theme` read could still save an invalid prior, rebuild the
boot theme, consume recovery state or falsely report an active repeat as healthy.

The repair checks the read status before accepting output, preserves trailing
line breaks for validation and removes only the tool's output newline. Both hooks
explicitly stop on failure. A shared ASCII name check rejects values the theme
tool cannot safely restore; the same check protects existing saved priors before
any read or mutation. Valid custom names retain their exact bytes. Failed reads
and invalid records leave settings and escrow unchanged, with retry guidance.

This enforces accepted RFC-0032's concrete-prior, write-once and write-after-apply
rules. Ownership, marker format, installation/update, privilege checks, interrupted
recovery policy and the previously repaired layout remain unchanged. Changes are
limited to the module, README, activation tests and reporting.

The accepted name boundary is ASCII letters/digits/dot/underscore/hyphen, excluding
`.`/`..`, `default` and a leading hyphen. The installed primary tool treats
`default` as reset, parses leading dashes as options and uses unquoted paths and
sed replacement; its SHA-256 is
`29e96db851254c0c3013262076730b8805329b88a30b03703e49cfcaa0f30632`.
It was read, not executed. Context7 located the official source but returned only
generic documentation; it did not independently establish this detailed policy.

## Tests-first evidence

All 22 existing activation assertions and 13 lifecycle assertions are retained.
The 66 new scenarios call real hooks conditionally, fault the raw mocked reader,
compare marker/setting/rebuild bytes and spy on actual marker and boot-tool writes.
They cover lifecycle branches, partial failed output, empty/malformed names,
invalid saved priors, exact valid custom names, retries and independent install/
update/no-op behavior. A non-ASCII input is tested under C.UTF-8.

The first run exposed a fixture syntax defect: **35 passed / 66 failed**, with all
new scenarios exiting 2. READ_PRE ended with a newline before an appended
semicolon. A one-line trim, matching the existing PRE pattern, was independently
reviewed; the failed evidence remains in private `red-r1/`.

Root's corrected RED produced **52 passed / 49 expected failures**, exactly the
predicted failing labels/order. All 35 existing assertions passed. Session 18576
is terminal, exit 1; the enclosure probe passed. The frozen 411-file manifest is
`e3a50d6a74c91c6c23727a69a4bf7dc1438c3b30a2b9712754e3d77a2fb046ea`.
The `red-r2/focused-r2.log` SHA-256 is
`eddb7c7e30f04e09e13d0fa7ad0db69d928a35712d8df922c12258f3f330dbcd`.
Private evidence root: `.local/state/atlas/ponytail-plymouth-read-fix-20261108/`.

The accepted tests remain unchanged at SHA-256
`f4718b081aa79c13e4041b489f0c527516e92b4c9619d5e8b62a1f50295182a6`.
Validation uses private HOME/XDG/GPG/runtime/temp paths, no host desktop/session
bus and mocked package, privilege and boot commands. Faults return ordinary
nonzero statuses. No real theme change or initramfs rebuild was performed.

## Completed GREEN and recommendation

Fresh connected Ponytail review and root review accepted the repair. The full
isolated suite with unchanged tests passed **2,689 / 0**, `FULL_SUITE_EXIT=0`,
including all 88 activation, 13 lifecycle and 10 layout assertions. Recursive
shell syntax and all module contract checks passed. The isolation probe passed;
session 72177 is terminal, exit 0. No live workload remains.

The frozen 411-file GREEN manifest SHA-256 is
`037f8a32cfcc6e0dc42ba18b8835b9c9a55defcdd76885e4b7d1df840c0bf037`.
The `green-r2/full-suite-r2.log` SHA-256 is
`63fed3c36c976359085110263d0107e95c077eb23eaaca974ba08f8cb3dd326c`.

Root accepted the fix: close the Plymouth portion of finding 6 and create the
reviewed local checkpoint as thiva2k. That commit remains pending; no push is
planned. Proceed next to the theme module's portion of finding 6 through its own
design/tests-first cycle; other portions remain open.

This evidence proves read failure handling and recovery-state preservation
through isolated hooks; it does not qualify a native boot path or distro/module
tuple. Finding 4 remains separately closed at `43c5d72`. No broader milestone
completion is claimed.
