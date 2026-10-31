# Bootstrap promotion checklist — locally applied and validated

Current status, 2026-10-30: the reviewed seven-file promotion is applied locally.
All seven live files match the durable staged manifest in
`.local/state/atlas/bootstrap-promotion-20261030/`; bootstrap matches the exact
qualified `ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`
artifact. The [prior independent qualification PASS](2026-10-29-bootstrap-qualification-review.md)
and its 662-check record remain the real-system evidence; unavailable historical
`/tmp` receipts were not rerun or recounted in this restored session.

Focused post-promotion checks passed **385/0**. The final isolated suite passed
**1,942/0, exit 0** after the crash isolation repair and three fixture corrections;
its production/test bytes match the current tree. The
[independent closeout](2026-10-30-test-crash-isolation-review.md) records the
confinement and existing conditional-test limitation. See the
[final promotion review](2026-10-30-bootstrap-final-review.md) for the completed
local verdict. No module tuple or publication is enabled by this checklist;
module qualification, newcomer evaluation and final security audit remain open.

## Historical preparation checklist

The following text preserves the pre-promotion requirements, hashes and draft
receipt locations. Its pending/apply instructions describe that earlier
checkpoint, superseded by the status above. The reconstructed, reviewed draft
and new validation receipts are stored in the workspace paths linked above.

Date: 2026-10-30. Root requested preparation while real qualification runs.
**Nothing in this checklist enables a platform.** The worktree bootstrap still
has an empty qualification table and SHA-256
`6af027a5699f35131860de4f2f65ca2001a559b05393e2752e90cbc707f802d2`.
The candidate remains
`ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c`.

## Gate before any promotion

Root must read and accept the completed
`docs/reports/2026-10-30-bootstrap-real-qualification.md`, its actual per-target
receipts and limitations. All four candidate tuples must have the approved
matrix completed on this exact candidate hash. A pending, failed, skipped or
insufficient result is not promotion clearance. If any target fails, preserve
its evidence and repair/review/requalify as needed; do not silently promote the
four-entry artifact or narrow the milestone to the convenient results.

The real gate covers package/privilege/checkout/ownership behavior in clean
userspaces. It does not qualify modules, desktop/login sessions or a complete
Windows-to-Linux newcomer journey. The staged evidence paragraph names both
local fixture clone tests and the reviewed public default HTTPS clone stage;
apply that wording only once both stages pass and root accepts their receipts.
No GitHub credentials or real SSH keys are part of these tests.

## Prepared files

The reviewable draft is `/tmp/atlas-bootstrap-promotion-20261030/promotion.patch`.
Complete proposed files are beside it under their repository-relative paths.
`before.sha256` records current source fingerprints; `staged.sha256` records the
proposed files. Recheck the source fingerprints before applying to avoid
clobbering intervening work. These artifacts are drafts, not an apply go.

- `bootstrap.sh`: byte-identical copy of the reviewed candidate. The only
  difference from the current worktree is the exact four-tuple case entry.
  Verify both SHA-256 and `cmp` after copying; do not regenerate or edit code.
- `docs/installation.md`: exact bootstrap table, evidence link, explicit
  headless/fixture scope and module/legacy-Fedora boundary. Remove pending and
  worktree-only wording. Keep Git-missing APT behavior, ownership/recovery and
  tested custom-path examples. Name curl as the one-line download prerequisite.
- `README.md`: normal download followed by repository-local `./atlasctl --help`;
  no unconditional all-modules install or whole-distro claim.
- `docs/quick-start.md`: align the linked newcomer path, remove unqualified
  all-modules/desktop success instructions, correct the launcher target to
  `atlasctl`, and retain explicit self-management guidance. Bootstrap reports a
  validated launcher but marker creation is silent on success; use `self-verify`
  to check managed state rather than claim a successful-creation message.
- `docs/architecture.md` and `docs/module-authoring.md`: replace only the stale
  bootstrap-later status with the real evidence and separate module gate.
- `tests/test_bootstrap_platform.sh`: append seven real-declaration checks,
  without a qualification-function override. Existing dispatch fixtures
  override that function locally and make no assumption that the production
  table is empty, so they require no changes.

After promotion, update the implementation report to distinguish the prior
empty-table implementation validation from the enabled artifact's real evidence
and post-promotion checks. Preserve its historical hashes and reports. Root
owns corresponding `plan.md` and `progress.md` updates. Publication remains
separate: no commit, push or main-branch change is authorized by this checklist.
The default download URL continues to serve published main until publication;
record that in the handoff, not as a permanent product-flow warning.

## Declaration regression already rehearsed in scratch

`declaration-regression.sh` calls the actual sourced
`bootstrap_platform_qualified` function. It accepts the four exact candidate
tuples, and rejects Fedora 45, Debian aarch64 and Ubuntu immutable variants.
It performs no package, Git, network or checkout operation.

- Against the unchanged empty-table worktree: **3 passed, 4 failed**,
  `/tmp/atlas-bootstrap-promotion-20261030/declaration-red.log`.
- Against the staged byte-identical candidate: **7 passed, 0 failed**,
  `/tmp/atlas-bootstrap-promotion-20261030/declaration-green.log`.

The test block is staged only; no repository test file was changed. This is a
narrow declaration guard, not a duplicate parser or distribution qualification.

## Checks after results clearance and promotion

1. Recheck all source fingerprints, review the final docs against the actual
   report, and promote the exact candidate bytes. `cmp` and SHA-256 must match
   the qualified artifact. No module `MODULE_PLATFORMS` entries change.
2. Run the focused sourced bootstrap/platform suite, including the new seven
   declaration assertions. Its existing tests execute both custom-path docs
   snippets with a network-free curl fixture and verify detector copy parity.
3. Run Bash syntax checks, `git diff --check`, and the full test suite once on
   the promoted snapshot; its module-contract checks cover all 31 modules.
   Previous 1,931/0 is a baseline, not the promoted snapshot's result.
4. Review README, installation and quick-start commands together; check links
   to the now-completed qualification report and the exact bootstrap table.
   Confirm there is no stale `./atlas` path, unconditional module installation,
   broad distro-family support claim or pending-bootstrap wording in that path.
5. Have the independent reviewer inspect the exact promotion and support claims,
   then record evidence, limitations and the next module (`core/git`). The final
   security audit and complete newcomer journey remain milestone gates.

No production code, support docs, test files, module metadata, containers or
Git publication state were changed by this preparation. Only this checklist
and isolated draft artifacts were written.
