# Claude template upgrade repair

Date: 2026-11-04. Scope: Ponytail whole-repository audit finding 18.
Status: implemented, independently reviewed and full GREEN passed. Final
independent and root evidence reviews accepted the source, logs and reports.

## Problem and correction

Claude's marker loader compared recorded template hashes with the current
checkout. A valid Atlas template change made an existing marker unreadable to
every lifecycle hook, preventing install and update from reconciling the files.
Update also omitted marker refresh after writing managed files.

The loader now checks that each recorded hash is a lowercase 64-digit SHA-256
value. Check, verify and remove still require the marker, current templates and
managed files to agree. In particular, neither old files matching an old marker
nor new files beside a stale marker can be removed after a template change.
This preserves RFC-0016's current-source and marker removal contract.

Update writes both templates before atomically refreshing the installed marker.
Failure returns nonzero and preserves the prior marker for an explicit retry.
Install retains its existing installing-to-installed recovery. The consistency
check is separate from install's runtime validation, so a historical loaded
marker does not prevent install from reconciling current templates.

The change adds no package operations, runtime probes, key imports, platform
support, marker schema, or engine behavior. Existing signing-key and source
validation remain. Credentials, sessions, projects and personalization remain
user-owned. README now explains upgrade/retry and removal requirements.

## Test-first evidence

Root accepted the design and independent test review before production changes.
The 44 existing Claude assertions gained 12 regression assertions covering real
old-to-new transitions using private copied sources, each stale hash with new
managed bytes, update, reinstall, installing recovery, repeated lifecycle,
first/second file publication failure, marker publication failure, and malformed
hash syntax. Faults return ordinary nonzero status; hooks run in conditional
contexts matching the runner's error behavior.

On unchanged production, root's focused RED produced **48 passed, 8 failed**.
All eight intended upgrade regressions failed; all 44 existing assertions and
four new safety controls passed. The enclosure probe passed (exit 0,
`ceaa99`); session `71922` ended with exit 1 (`2a337f`). RED log SHA-256:
`2cfa1aca087a43b92c58ef1c7bae3aa6fbc71c7be9cab744ec932b3ed379ef61`.

Source pins after implementation:

| File | SHA-256 |
| --- | --- |
| `modules/development/claude/module.sh` | `057dcb4fcf8209b03eea6cb4f1ec9844f6696cd36986d0a367f9e1f5cf3129a3` |
| `modules/development/claude/README.md` | `b80148835f4bd38eb75803243c4e236203b3bcfb2ac7b65ace98bbca985ab021` |
| `tests/test_module_claude.sh` | `74b93e161b21d01d447e104729e1403ca8e674209eb76df125d773e5c9907045` |

Author shell syntax and `git diff --check` pass. Tests remain unchanged after
RED. Fresh independent connected Ponytail review passed with no findings.
Root's full isolated GREEN passed **2,415 tests, 0 failures**, including all
56 Claude assertions, Bash syntax and module-contract validation. Session
`83762` is terminal, exit 0 (`040e27`), with `FULL_SUITE_EXIT=0`. Root independently
counted 2,415 passing labels, zero failures and all 56 Claude assertions.
GREEN log SHA-256:
`741293a68f4cbaab33d05cac8379ad5bcbf4d53b5391bd7a128209f83137112a`.

The GREEN enclosure probe passed (exit 0, `b09410`). The reviewed 401-file
source manifest SHA-256 is
`2d9ab005121a87964be0a6aa28c3f0de7b6eb1dddc408e6c378a689521526aa5`.
The snapshot excludes 51 historical tracked `.superpowers/sdd/` files and the
two new public reports. Its synthetic index does not prove live-checkout ignore
cleanliness. All workloads are terminal. No duplicate focused GREEN was needed.

## Isolation and limits

Root runs workloads in reviewed bubblewrap with private HOME, XDG, Atlas config,
GPG, runtime and temporary directories, inaccessible desktop/session bus, and
mocked package, RPM/key and Claude commands. The fixture limits privileged
dispatch to expected commands and private destinations. The author ran only
source, syntax, diff and hash checks, no workloads.

This is module correctness evidence, not native Claude or Fedora qualification.
No real authentication, package installation, CLI or desktop journey is tested.
No new distribution support, full milestone completion or publication is
claimed. RFC-0040/0041 and the final milestone audit/review remain separate work.

Private evidence: `.local/state/atlas/ponytail-claude-fix-20261104/`.
The [independent review](2026-11-04-claude-source-upgrade-review.md) accepted
the connected code, tests, isolation boundary and final evidence without findings.
Root's final review also accepted the exact source, logs and reports.

Recommendation: accept this scoped repair and make the seven-file local
checkpoint as `thiva2k`.
Next module assessment is Docker audit finding 13 and related repository-template
consistency, followed by design and tests-first review before implementation.
No Docker changes belong to this checkpoint. Nothing is pushed.
