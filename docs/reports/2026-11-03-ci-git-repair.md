# CI Git policy repair — 2026-11-03

The two infrastructure findings in the
[whole-code audit](2026-11-02-ponytail-whole-code-audit-details.md#infrastructure-and-validation-checks)
describe checks that passed without inspecting their stated inputs. The tracked
ignore check excluded tracked files from its own query. The CI whitespace check
examined the clean checkout's working-tree diff instead of submitted changes.

This repair changes only contributor validation. No module, lifecycle contract,
runtime engine, package, credential resolver, or distribution support changes.
The architecture remains frozen and RFC-0040 remains Proposed.

## Behavior

The secret-discipline check uses `git ls-files --cached --ignored
--exclude-standard` to list tracked files matched by ignore rules. It requires
both a successful Git query and empty output. Git's quoted filename output is
only checked for emptiness, preserving detection of filenames containing spaces.
The independent root and nested `atlas.env` exclusion checks remain intact.

The workflow fetches complete history and checks explicit commit trees:

| Event | Whitespace scope |
| --- | --- |
| Pull request | Merge base of event base/head to the submitted head |
| Push | Event `before` tree to event `after` tree, including force pushes |
| New branch, all-zero `before` | Empty tree to submitted head; conservatively checks the complete tree |

The PR comparison uses the submitted head even though the normal checkout is
GitHub's synthetic merge commit. Each check evaluates the final net change;
whitespace introduced and removed within the submitted range does not fail.
Missing or malformed commit IDs, unavailable objects, merge-base failures,
unsupported events, and Git errors fail closed. Context values enter through
the whitespace step's environment and quoted variables, never interpolated
shell source. Creating the empty tree writes only a Git object in the CI checkout.

Root fetched Git's indexed-ignore selection,
[checkout v6 history and PR behavior](https://github.com/actions/checkout/blob/v6/README.md),
and [GitHub context safety](https://docs.github.com/en/actions/reference/security/secure-use)
through Context7 before authoring. The official GitHub page supplied the
[push payload fields](https://docs.github.com/en/webhooks/webhook-events-and-payloads#push).

## Test design and completed evidence

`tests/test_ci_git.sh` executes the actual secret-discipline rule 6 block and
the workflow's actual whitespace command. Its fixtures cover tracked and
untracked ignored files, spaces in filenames, separate root/nested credential
exclusions, Git enumeration failure, historical whitespace, multi-commit and
corrected pushes, divergent PR history, synthetic merge checkout, force pushes,
new branches, missing refs, merge-base failure, and diff failure. Workflow
assertions check full history under checkout and event bindings under the
whitespace step. They also forbid expression interpolation in shell source.

Independent Ponytail review accepted the test design after strengthening two
cases: distinguishing merge-base comparison from direct target-to-topic
comparison, and checking environment/history settings within their actual steps.
The author performed Bash syntax checks only. Root ran the reviewed isolated
RED fixture before implementation: **10 passed, 18 failed**, exit 1, matching
the independent review's prediction. Private receipts are retained under
`.local/state/atlas/ponytail-ci-fix-20261103/red-r1/`; the focused log is
`focused-r1.log`. The enclosure probe succeeded before the run.

The RED enclosure used network and PID namespaces, cleared inherited session
environment, read-only runtime/source, and private tmpfs HOME, configuration,
state, runtime, and temporary paths. Git mutations affected synthetic fixture
repositories with fixture-only identities; system/global Git configuration was
disabled. Fault fixtures returned ordinary nonzero exits. No desktop, package,
service, network, or native distro validation ran for this repair.

## Local checkout boundary

Root found an unrelated untracked, ignored `.superpowers/sdd/.gitignore`
containing `*` in the working checkout. It matches **51 tracked historical
artifacts**. Those files and that ignore rule were preserved. The repaired guard
correctly reports such local matches; they are not evidence of tracked secrets.
The isolated validation snapshots exclude unrelated `.superpowers` history and
this local ignore state. Snapshot results therefore do not establish that the
live working checkout has no tracked ignored files.

## Final validation and recommendation

Fresh independent connected-code review accepted the implementation with no
remaining findings. Root then ran the unchanged full suite against the reviewed
390-file snapshot: **2,275 passed, zero failed**, including all 28 new CI
assertions. The enclosure probe and suite both exited zero. The suite included
entrypoint and recursive shell syntax checks, module tests, and the repaired
secret-discipline check. Scoped `git diff --check` and the new test's Bash syntax
check also passed. No separate native module validation was required for this
contributor-only change, and none is claimed.

Private GREEN receipts are under
`.local/state/atlas/ponytail-ci-fix-20261103/green-r1/`:

- Probe terminal chunk: `121449`, exit 0.
- Full suite session: `66119`; terminal chunk `880451`, exit 0.
- Suite log SHA-256: `b4568d6362b466d4a2ca53e1cb1ea00384b3f117dba4933c4208cafde5b03610`.
- Snapshot manifest SHA-256: `84f0cfb0b9ec0f78fcf0befba97d50dd561a6be25a69c566dcdf3ca7687f6252`.

The independent reviewer reconciled these results and rehashed the unchanged
source. The [independent review](2026-11-03-ci-git-review.md) records all three
source hashes and the scope of Ponytail review/audit and the gstack checklist.
No test was weakened, skipped or rerun for a different result. All workload
handles are terminal. Root added this receipt closeout after reviewing the
independent evidence reconciliation.

Recommendation: commit this scoped repair locally as `thiva2k`. The two recorded
infrastructure findings are closed. Hosted GitHub event execution remains
untested, and the local checkout boundary above still applies. This is not a
full release review, native distribution qualification, or permission to publish
the cross-distribution milestone.
