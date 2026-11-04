# Independent Claude source-upgrade review

Date: 2026-11-04. Baseline: `a2570ca4fbd09064be71bc1b7e36ca315c58948d`.
Scope: whole-repository Ponytail audit finding 18, `development/claude`.

What this change does: A valid historical Claude marker remains readable after
Atlas templates change, so install or update can reconcile the managed files.
Check, verify and removal still require the recorded hashes, current sources and
managed files to agree. Update refreshes the marker after both writes succeed.

**Looks good. Ship.** No must-fix, should-fix or lean findings remain in this
scoped correction. This verdict recommends the local checkpoint; publication
and the cross-distribution milestone remain subject to the user's review.

## Connected review

The review read the complete module, tests, README, repo/settings templates,
runner hook dispatch and test harness, alongside AGENTS.md, architecture,
conventions, module-authoring, CONTRIBUTING and RFC-0016/0034/0039. It applied
ponytail-review and karpathy-guidelines, scoped ponytail-audit coverage discipline,
and the gstack checklist for widened validators, connected consumers, ownership,
write ordering, explicit shell failure propagation and regression gate integrity.
Assumed load: one workstation's existing serialized lifecycle.

- `module.sh:119` validates both recorded hashes as lowercase 64-digit SHA-256
  values without requiring them to identify the latest templates.
- `module.sh:126` retains the prior marker/current-source comparison. Its calls
  at lines 355, 393 and 413 preserve check, verify and removal consistency.
  Removal also retains both managed-file/current-source checks before deletion.
  Historical-file/marker equality alone still cannot authorize removal under
  RFC-0016 §7.5.
- `module.sh:402` writes the repository and settings before publishing the
  installed marker, with explicit failure propagation at every step. Install's
  existing installing-to-installed recovery remains unchanged and avoids
  comparing new files with stale in-memory hashes.
- `tests/test_module_claude.sh` retains all 44 prior assertions and adds 12
  assertions. Private copied templates exercise real content transitions,
  stale markers beside current files, reinstall, installing recovery, repeated
  operations, per-file and marker publication failure, retry and malformed
  digests. Conditional hook calls match the runner's error behavior. Existing
  gates were not relaxed; fixture isolation and privileged-command bounds were
  strengthened.

The README accurately describes retry and removal behavior. No engine, schema,
package source, signing key, platform declaration or user-state boundary changes.

## Evidence reconciled independently

Root alone executed workloads. The reviewer read the actual RED log and GREEN
Claude section and terminal summary, and independently checked log/source hashes.

| Evidence | Result |
| --- | --- |
| Focused RED against unchanged production | 48 passed, 8 failed; exactly the eight pre-registered upgrade failures |
| GREEN full suite | 2415 passed, 0 failed; all 56 Claude assertions pass; `FULL_SUITE_EXIT=0` |
| GREEN terminal receipt | session `83762`, exit 0, chunk `040e27` |
| RED log SHA-256 | `2cfa1aca087a43b92c58ef1c7bae3aa6fbc71c7be9cab744ec932b3ed379ef61` |
| GREEN log SHA-256 | `741293a68f4cbaab33d05cac8379ad5bcbf4d53b5391bd7a128209f83137112a` |
| GREEN 401-file manifest SHA-256 | `2d9ab005121a87964be0a6aa28c3f0de7b6eb1dddc408e6c378a689521526aa5` |

Final source pins match the reviewed GREEN snapshot:

| File | SHA-256 |
| --- | --- |
| `modules/development/claude/module.sh` | `057dcb4fcf8209b03eea6cb4f1ec9844f6696cd36986d0a367f9e1f5cf3129a3` |
| `modules/development/claude/README.md` | `b80148835f4bd38eb75803243c4e236203b3bcfb2ac7b65ace98bbca985ab021` |
| `tests/test_module_claude.sh` | `74b93e161b21d01d447e104729e1403ca8e674209eb76df125d773e5c9907045` |

The RED and GREEN enclosures were independently read before execution. They use
private HOME/XDG/runtime/configuration and temporary paths, no operator desktop
or session bus, isolated network/PID namespaces, read-only system/frozen-source
mounts and a synthetic private Git index. Claude package, key and CLI commands
are mocked. Tests are byte-identical between RED and GREEN. The frozen source
excludes historical `.superpowers/sdd/` files and the new public reports; it does
not certify live-checkout ignore cleanliness. All workloads are terminal.

Not checked: real Fedora/Claude package installation, native signing-key or
authentication operations, desktop newcomer journey, new distribution support,
full gstack release review, whole-repository milestone re-audit and final
Cloudflare security audit. This correction claims none of those outcomes.
