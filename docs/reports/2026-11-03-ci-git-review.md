# CI Git checks — independent review, 2026-11-03

What this change does: The repair makes the tracked-ignore check inspect tracked
files and makes CI inspect submitted commit changes. It preserves the separate
credential-path exclusions and rejects unavailable Git evidence. Assumed load is
one contributor checkout or one CI job.

Applied Ponytail review, a focused Ponytail audit of the connected infrastructure
paths, and Karpathy guidelines. Also applied the relevant two-pass gstack review
checklist: shell input boundaries, event values, gate integrity, completeness and
CI wiring. This is not a completed full gstack branch/release workflow or a fresh
whole-repository milestone audit.

## Coverage and findings

Read the complete changed source and its connected callers:
`.github/workflows/test.yml`, `tests/test_ci_git.sh`, `tests/test_ci.sh`,
`tests/test_secret_discipline.sh`, `tests/run.sh`, `tests/lib/assert.sh`, and
`.gitignore`. Read the engineering report, design, normative architecture and
contributor documents, RFC index and relevant credential rules. Searched the
repository's workflow/test references to the new helpers and event inputs.

The two infrastructure findings in the
[whole-code audit](2026-11-02-ponytail-whole-code-audit-details.md#infrastructure-and-validation-checks)
are addressed as follows:

1. `tests/test_secret_discipline.sh:89` uses native indexed-ignore selection.
   Its checked assignment distinguishes a failed query from a successful empty
   result. It never splits returned filenames; spaces and Git-quoted names remain
   detectable. The root/nested credential exclusion checks remain intact.
2. `.github/workflows/test.yml:17` fetches full history; its whitespace step at
   line 30 binds event data through environment entries, validates commit ID
   shape, checks objects, and compares explicit trees. PRs compare merge base to
   submitted head, pushes compare before to after, and new branches compare the
   empty tree to the complete head tree. Missing objects, merge-base failures and
   Git errors remain failures. Nonancestor push trees do not require an ancestry
   relationship. Quoted values never become executable shell source.

The shell flow was traced through the real harness. The workflow's own
`set -euo pipefail` runs in a separate Bash process; checked commands are not
hidden inside conditional shell functions. The secret guard uses an explicit
conditional rather than relying on errexit. The regression child observes actual
assertion counters, since the assertion library reports failures without
necessarily returning a failure status.

Two initial test-review findings were resolved before RED: the PR fixture now
distinguishes merge-base selection from direct target-to-head selection, and
configuration assertions check the correct workflow step and section. The suite
also distinguishes submitted head from the synthetic PR merge, persistent
whitespace in an earlier submitted commit from a clean final commit, and final
net changes from whitespace introduced then removed within the range.

No remaining Must fix, Should fix or lean findings in this scoped revision.
No module, engine, lifecycle, ownership or architecture change is included.
RFC-0040 remains Proposed.

## Evidence and isolation

The reviewer inspected root's RED log: **10 passed, 18 failed**, exactly matching
the recorded pre-execution failure/control map. The original workflow and ignore
check were still present. The author performed syntax checks; root alone operates
test workloads.

Reviewed source hashes, SHA-256:

```text
22ece870a7022e2072c4bc744ea1176b07475a9dedc5b922de301035c74cfe0f .github/workflows/test.yml
b9cb5b99070d8e94a38fa7b13650dacc4803607db6d3b9bc3f8e8a66e0430287 tests/test_secret_discipline.sh
efa529ed4e5afac619ea83042692936df0f6389e4a7442a8a94012509fdc0a43 tests/test_ci_git.sh
```

Inspected both prepared wrappers/workers and source bindings. RED differs from
the accepted wallpaper enclosure only by evidence-root path and focused test
list. GREEN retains the identical worker; its wrapper changes only the root
path. GREEN source hashes match those above; its manifest is
`84f0cfb0b9ec0f78fcf0befba97d50dd561a6be25a69c566dcdf3ca7687f6252`.

The enclosure has private network/PID namespaces, a cleared session environment,
read-only runtime/source, and tmpfs HOME/work/runtime/temp. Only disposable Git
indexes are modified. Fixture children disable system/global Git configuration,
use fixture-only identities, and return ordinary nonzero fault statuses. This
reviewer executed no tests, network, desktop, package or index operations.

Root separately found 51 tracked historical files matched by an unrelated local
untracked `.superpowers/sdd/.gitignore`. The repaired check correctly reports
that state; it is not evidence of tracked credentials. Those files and the local
rule are preserved. The prepared validation snapshot excludes `.superpowers`
history and its local ignore state. A snapshot pass must not be reported as a
clean ignore-policy result for the live checkout.

## Final evidence reconciliation

After root execution, the reviewer inspected `green-r1/results.json` and the
full-suite log's CI, secret-discipline and terminal sections. The normal suite
reported **2,275 passed, 0 failed**, `FULL_SUITE_EXIT=0`; all **28 new CI
assertions** passed. Root's enclosure probe also exited zero. Recorded root
handles are probe terminal chunk `121449`, suite session `66119`, and suite
terminal chunk `880451`.

Recomputed current hashes of all three reviewed source files; they still match
the reviewed GREEN source above. Recomputed the suite-log and snapshot-manifest
hashes and matched the results receipt. The log SHA-256 is
`b4568d6362b466d4a2ca53e1cb1ea00384b3f117dba4933c4208cafde5b03610`.
No code changed during this reconciliation and no workload was rerun by the
reviewer. The snapshot/live-checkout distinction remains in force.

Verdict: Ship this scoped repair to a local checkpoint after root's final
repository checks. No unresolved findings in the reviewed source. This verdict
does not authorize publication or establish release readiness.

Not checked: Hosted GitHub event execution, native distro/desktop qualification,
or the final Cloudflare audit. Root records final syntax/module/diff checks in
the [engineering report](2026-11-03-ci-git-repair.md).
