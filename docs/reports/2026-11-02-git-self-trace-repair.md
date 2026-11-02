# Git and self-update trace repair

The whole-code Ponytail audit found two paths that exposed credentials when a
caller enabled Bash tracing: self-update captured a credential-bearing remote
URL, and Git's include-position check captured the entire global config.
This repair changes only those paths and their regression tests. It does not
change remote authorization, Git ownership, package behavior or lifecycle rules.

## Change

`internal/self.sh` now checks the remote through a boolean predicate. It turns
tracing off locally before reading the URL, keeps normalization and comparison
inside that boundary, and restores the caller's options on return. No URL is
passed from a traced caller or returned to it. Other preflight work and normal
success/refusal messages retain their existing behavior.

`modules/core/git/module.sh` now uses a direct-file AWK predicate for the first
two nonblank, noncomment lines. Config values never enter shell variables or
trace output. The expected fragment path is passed through raw `ARGV`, avoiding
AWK assignment escape decoding; trimming and literal quoted-path matching remain
unchanged. The rest of the file need not be read by this predicate.

## Regression matrix and evidence

Tests were added before production edits. The 37 new assertions cover:

- Actual self-update dispatch and preflight with an accepted remote, wrong
  identity and ordinary remote-read failure, with tracing initially on and off.
  Git operations and post-update validation are substituted; fetch boundaries,
  return codes and success/refusal logs remain asserted.
- Git's actual `check` path with a valid first include and later synthetic HTTP
  credential, a credential-bearing first/second significant line before the
  include, and comment-only config, with tracing on and off.
- A separate `BASH_XTRACEFD` capture plus ordinary output checks, restoration of
  the caller's tracing setting, and continued unrelated tracing after the call.
- Literal quoted fragment paths containing `#` and `;`, intervening comments and
  whitespace, and empty/missing-file refusal.

Two initial outer-sandbox runs are retained as harness failures: unmapped owners
on `/home` and `/tmp` made existing Git ownership checks refuse the fixtures.
No ownership guard was changed or substituted to make those runs pass.

The valid RED run used the established Bubblewrap enclosure with private user,
network and PID namespaces, fresh tmpfs HOME/XDG/runtime/tmp/source copy, a
synthetic Git index and read-only reviewed source/tools. It passed the isolation
probe, then finished with **218 passed, 4 failed**. Only the intended tracing
cases failed: accepted/refused self-update URLs and valid/non-first Git include
layouts. All existing assertions passed. No network, package, service, desktop,
operator credential or real Git-history access was needed.

Evidence is retained privately under
`.local/state/atlas/ponytail-audit-20261102/trace-fix/`, including the test design,
failed harness attempts, frozen source manifest and `enclosure-red.log` / `.exit`.
Each changed file passed `bash -n`; the scoped `git diff --check` passed.

## Review and completed validation

Karpathy's surgical-change guidance and Ponytail's connected-code review were
applied. Independent review and root review found no actionable issue in this
candidate. The independent reviewer also used the scoped gstack checklist;
this is not a claim that the full gstack release workflow is complete.

**Full isolated suite / GREEN: 2,067 passed, 0 failed.** Root operated session
51954 to terminal exit 0; the saved log ends with `FULL_SUITE_EXIT=0`. All 37 new
assertions passed in that complete run, so no separate focused GREEN run was
needed. The harmless isolation probe passed before execution.

The run used the frozen 368-file source snapshot, including the exact four
implementation/test hashes below and this report's earlier pending-results
version. All 368 saved snapshot hashes were rechecked after completion. Only
report/receipt documentation is updated afterward; the tested implementation
and tests remain unchanged. The [independent review](2026-11-02-git-self-trace-review.md)
records its separately scoped verdict. Native distro qualification and
publication remain outside this repair's validation scope.

Actual run receipts under
`.local/state/atlas/ponytail-trace-suite-20261102/`:

| Saved file | SHA-256 |
| --- | --- |
| `full-suite-r1.log` | `ca15b84c40e70fc32e0d9b28e3ccd7a1ef6045de2f772bab76b84e34fd011ad3` |
| `full-suite-r1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |
| `full-suite-r1.started` | `537770eede6f42b977c6ba854a6ead78937016e0e93bd11ea315af9583780d42` |
| `snapshot-r1.sha256` | `2c2ed2a179d881bcb136ba88fcf7fb86a9296b916a479e40db531411ad35681a` |
| `full-suite-bwrap-r1.sh` | `4cc6ec3deecd8cf270d91206a0dc600053621025b078fdfa08b177b02169a12f` |
| `worker-r1.sh` | `59377283524897afce69375c68888e200643c83f35e0b35a68a6ee50f894d60d` |

These receipts establish the isolated regression result. They do not replace
the preserved intended RED result or turn the initial outer-sandbox fixture
failures into product failures.

Frozen implementation/test SHA-256 values:

| File | SHA-256 |
| --- | --- |
| `internal/self.sh` | `608f708b83d4d32c86d47e8d0dccbc3759113ba6ff260dc4bb285cedb4fba587` |
| `modules/core/git/module.sh` | `2d2b7c1f14a4de2b1ee172b1754bfa03eb09d337f0b8064186adf10661350f93` |
| `tests/test_self_update.sh` | `76ddcdc5d2d0a867e04da392e91c18ece599b0aad4fdc77e31c6a66241cb1ae2` |
| `tests/test_module_git.sh` | `d7e4997770045707d108803bd233fc94f65a29f607480e8de12b89df2f146ca8` |
