# Independent Plymouth default-read safety review

Date: 2026-11-08. Baseline: `43c5d72`.

What this change does: Activation and restoration now stop when reading the
current Plymouth theme fails or produces an unsafe value. Saved prior names
receive the same validation before restoration. The change preserves recovery
records and prevents unchecked output from reaching a boot-theme mutation.

Looks good. Ship this repair as a meaningful local checkpoint.

## Connected review

Applied `ponytail-review` to the complete module/README/test diff and connected
activation, deactivation, marker, privilege and raw-tool flows. Read accepted
RFC-0032 and the installed theme tool's implementation. The expected load is a
single local lifecycle operation. No concrete must-fix or should-fix finding
remains in the production correction.

The capture helper checks the raw command's exit status before returning a
value. Success framing retains extra trailing newlines so they cannot disappear
through Bash command substitution; only one ordinary output newline is removed.
Both hooks explicitly stop on capture failure, including active repeats and
interrupted recovery paths where a drift guard alone is insufficient.

One predicate accepts nonempty ASCII letters, digits, dots, underscores and
hyphens, excluding exact `.`, `..`, `default` and leading-hyphen names. Its local
C locale enforces the stated character boundary. This fits the real tool, which
treats `default` as reset, leading hyphens as options, and names as unquoted path
components and sed replacement text. Valid custom names retain their exact
bytes. The marker loader rejects invalid saved priors without rewriting them or
reaching the current-theme reader or privileged restore.

The change preserves the existing privilege preflight, active/inactive no-ops,
write-once prior, interrupted-recovery policy and write-after-rebuild terminal
state. Installation/update, layout assets, marker schema, engine and platform
declarations are unchanged. README guidance explains refusal and repair/retry
without instructing the user to discard recovery state.

The scoped gstack checklist supplement checked gate integrity, shell injection
and conditional effects. No test is weakened to hide a failed read. External
theme text is passed as data and checked before state writes; it is never
evaluated as shell. The test-only writer spy evaluates only the locally sourced
function definition. This is a scoped checklist application, not a complete
gstack release review or a new whole-repository audit.

## Tests and observed RED

All 22 original activation assertions and 13 lifecycle assertions remain.
The 66 added cases invoke real hooks conditionally, reproducing the runner's
errexit behavior, with faults at the raw no-argument tool boundary. They check
status independently from configuration/initramfs/rebuild bytes, marker bytes
and mode, and zero mutation/marker-write calls. The marker-write spy also
detects a same-byte rewrite. Valid names, retries, no-ops and install/update
independence remain covered.

The first attempt exposed a fixture command-string parse error, not production
RED. A one-line trailing-newline trim corrected it without changing assertions.
The independently reviewed r2 run then produced exactly **52 passes / 49 expected
failures**, matching all 49 preregistered failure labels and order. Its log hashes
to `eddb7c7e30f04e09e13d0fa7ad0db69d928a35712d8df922c12258f3f330dbcd`.

The 411-file RED manifest hashes to
`e3a50d6a74c91c6c23727a69a4bf7dc1438c3b30a2b9712754e3d77a2fb046ea`.
GREEN's freezer received only that literal binding change; it still requires
every test/source file outside module.sh, its README and the root trackers to
match frozen RED. The reviewed enclosure uses private HOME/XDG/runtime/temp,
isolated processes/network/devices, read-only system/source and mocked package,
privilege and boot operations. Its synthetic Git index does not prove real-index
cleanliness. No actual theme activation or initramfs rebuild is authorized by
this unit-validation review.

## Final GREEN verification

Independently inspected the completed GREEN log and frozen preparation receipt.
The full isolated suite reports **2,689 passed / 0 failed** and
`FULL_SUITE_EXIT=0`. Counted the connected sections independently: all 88
activation assertions, 13 lifecycle assertions and 10 existing layout assertions
pass. No failure line appears in the suite. Module-contract and recursive shell
syntax checks also pass. Root reports session 72177 terminal with exit zero;
this review started after completion and executed no workload.

GREEN log SHA-256:
`63fed3c36c976359085110263d0107e95c077eb23eaaca974ba08f8cb3dd326c`.
The 411-file GREEN manifest SHA-256 is
`037f8a32cfcc6e0dc42ba18b8835b9c9a55defcdd76885e4b7d1df840c0bf037`.
The receipt permits only the module, README and tracker changes from RED.
Independently rehashed current module, README and activation tests: all match the
reviewed/frozen source, with the tests unchanged from the accepted RED attempt.

Reviewed pins:

- Module: `87889a85840086ff5926aa025615db7cc2c709df16f45cde4e2c4a906ca5ceb5`
- README: `3398bb820c6e3059ffd031c359d625fcf492a52dcf49150cb1afb7230321c57e`
- Frozen activation tests: `f4718b081aa79c13e4041b489f0c527516e92b4c9619d5e8b62a1f50295182a6`
- Bound GREEN freezer: `a5a1b50654721fed2c5dfbbf5fdbbbdb8ca35a070cb1f32aadd2c2ccfb56d560`

Verdict: Ship as a local reviewed checkpoint. The Plymouth portion of whole-audit
finding 6 is resolved within the tested activation/read boundary; other modules'
instances and the full milestone remain separate work.
Not checked: no workload was executed by this reviewer. Native boot-tool
mutation, encrypted boot, initramfs propagation, exact distro/module support and
the full milestone remain outside this scoped review. Publication remains
pending the user's milestone review.
