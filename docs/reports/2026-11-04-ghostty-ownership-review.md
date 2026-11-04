# Ghostty ownership repair: independent review

Date: 2026-11-04. Scope: whole-code audit findings 9 and 19.

What this change does: Ghostty enrollment now preserves an existing
`themes/atlas-reference` path before taking ownership or changing packages and
configuration. Managed health checks stop before executing Ghostty when the RPM
owner query fails.

Looks good. Ship the scoped local checkpoint. No unresolved finding in this
repair; publication and milestone acceptance remain pending.

## Review coverage

Applied Ponytail Review, scoped Ponytail Audit follow-through, Karpathy
guidelines and the relevant gstack data-safety, gate-integrity, sideways-sweep
and completeness checks. Assumed load is one operator running sequential
workstation lifecycle operations. This is not a new whole-repository audit or a
complete release review.

Read the governing architecture/conventions/module-authoring documents,
CONTRIBUTING and RFC-0007/0034/0039; the full Ghostty module, configuration,
theme, README and tests; runner hook dispatch; `os::pkg_owner`, its regression
test and all other module callers. Reviewed the final nine-line production
addition and connected code again after implementation. The other owner-helper
consumers already reject query failure, so no shared helper change was needed.

The theme guard at `modules/development/ghostty/module.sh:252` is reached by
absent-marker enrollment at line 325, before the installing marker at line 329
and subsequent repository/package/config writes. It checks existence and
symlink identity, including dangling links. The marker remains the ownership
signal; matching theme bytes do not grant ownership.

The explicit failure return at `modules/development/ghostty/module.sh:226`
precedes the executable call at line 228. Check, install and managed verification
propagate that failure; update reaches the same verification helper. Absent and
detached verification return without querying package ownership or executing the
binary. Accepted RFC-0039 requires owned state to fail when its backend cannot
be verified, so this correction needs no architecture change. The existing
`ghostty-*` successful-owner match is unchanged and is not an integrity check.

Tests in `tests/test_module_ghostty.sh:213` cover five existing theme shapes and
preservation/no-mutation properties; line 263 covers clean enrollment. The
matrix at line 276 exercises check, verify, install and update through the real
legacy owner helper with healthy, wrong-owner and failed-query fixtures. Its
private execution log proves that a failed query does not run the binary.
Line 303 covers absent/detached verification. New hook calls are conditional as
in the runner; the test succeeds only after checking both the expected hook
outcome and the preservation or no-execution properties. No prior assertion was
removed or weakened.

## Observed evidence

Independent test/design review preceded root's isolated RED. RED produced
**49 passed, 17 failed**, exactly the five theme conflicts and twelve failed-query
hook cases. Root's probe exited 0; session `24817` ended with exit 1. The reviewer
read and reconciled every RED result before accepting implementation.

After fresh connected review, root's GREEN probe exited 0 (chunk `5055e5`). The
full unchanged suite completed **2,403 passed, 0 failed**, including all 66
Ghostty assertions, syntax checks and module-contract validation.
Session `90675` ended with exit 0 (chunk `c9e18d`); the log ends with
`FULL_SUITE_EXIT=0`. The reviewer independently counted 2,403 passing labels,
zero failing labels and all 66 Ghostty labels, and confirmed current production
and test hashes still match the reviewed frozen source. Scoped whitespace and
Bash syntax checks also pass.

| Evidence | SHA-256 |
| --- | --- |
| Module | `646ad328b8902c2b755397aa69f0218d3d6115c3d2d7c04408c8e5c4121f2b85` |
| README | `c6073ab35f85aeb1d28367bdf3e0bd6fdc706cc2506e08de5c9da2dcac02b6d9` |
| Tests, unchanged from RED | `9bfc56a5717481946ed8b6722f40e3eed9bbbe4ec01e671d633fb65512773556` |
| RED log | `8df1b6b89c9b3dfc010e27481a3eed3248653ada6f506eee4fcba342a0dd1a66` |
| GREEN log | `5f6e2a8a90549b6bfa7dd69d3886df792f96297af7922e121bde1bd7c98cac29` |
| GREEN source manifest | `2f0d2c855c3fe2619dc68a547ae54af818a4987022b1b594fd2b78d4baf08304` |

Both 399-file frozen manifests independently passed their complete hash checks.
The GREEN worker is identical to RED; only its wrapper evidence directory
changes. The freeze helper permits only reviewed module/README/plan/progress
changes and requires tests to remain identical to RED.

The fixture confines HOME/XDG/GnuPG/runtime/temporary paths, removes desktop
session discovery and substitutes package, repository and binary operations.
Unexpected privileged operations fail with ordinary exit 97. The reviewed outer
enclosure has read-only runtime/source mounts, private tmpfs writable roots,
fresh namespaces, a cleared environment and no host HOME or session bus. Its
synthetic Git index contains the approved 399-file set; 51 historical tracked
`.superpowers/sdd/` files and the two new public reports are excluded. This does
not establish live-checkout ignore cleanliness. Author and reviewer ran no
test, native, package or GUI workload; root alone operated validation.

Verdict: Ship this local repair checkpoint.

Not checked: real Fedora installation, native package/repository integration,
GUI behavior, concurrency, or exact distro qualification. No compatibility
tuple is enabled. The existing milestone audit and final Cloudflare audit
obligations remain separate.
