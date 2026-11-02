What this change does: This repair prevents credential-bearing Git URLs and global configuration contents from appearing in Bash traces. It keeps self-update remote matching and Git's include-order predicate unchanged. Expected load is one operator running ordinary lifecycle commands, possibly with shell tracing enabled.

Independent scoped verdict: PASS, no actionable findings. The root-operated isolated full suite completed successfully: 2,067 passed, 0 failed, terminal exit 0. This recommendation covers the four-file credential-trace repair only.

## Connected review

- Read the complete four-file diff and current implementations. Traced `atlasctl` dispatch into `self::verify` and `self::update`, `_self_validate_preflight`, URL normalization, fast-forward refusal and post-validation calls. The new `_self_remote_matches` accepts no secret arguments and returns only status. `local -` preserves caller options; tracing is disabled before the remote capture, helper argument expansion and comparison, including ordinary read failure.
- Traced Git's `check`, `verify` and installed-state install short-circuit through `_git_health` into `_git_include_is_first`. The AWK predicate consumes the file directly, skips the same blank/comment lines, trims leading/trailing whitespace, and compares the same literal first two significant lines. `ARGV` supplies the expected fragment without assignment escape decoding. Early mismatch, short/empty input and read failure remain false; no configuration value enters a shell variable or output.
- Read `_git_path_ok`, current source/ownership selection and the module's safe configuration path handling. No ownership, package, platform, state or remote-identity gate is relaxed. Existing Git include precedence remains: Atlas defaults first, later user values win.
- Read both new test blocks in full. They exercise actual conditional Git check and self-update/preflight calls, separate `BASH_XTRACEFD=3` and ordinary output capture, tracing initially on/off, return status and post-call tracing, accepted/refused/read-failure remote cases, fetch refusal boundaries, success/refusal logs, credential-bearing first/second or later config lines, comment-only/empty/missing inputs and literal quoted fragment paths with `#` and `;`. No old assertion was removed or weakened.

## Method and limits

Applied Ponytail Review's connected-code, concrete-case and smallest-complete-fix checks. Read the installed gstack review skill, shared preamble and full critical/informational checklist; applied its secret/data-flow, scope, gate-integrity, failure-path, completeness and shared-code checks to this exact candidate. No extra extraction is justified: one boolean self predicate contains its private URL flow, while direct-file AWK eliminates Git's unnecessary shell capture.

This is a scoped independent review, not the complete gstack prelanding workflow. No gstack runtime, telemetry, artifact synchronization, outside-provider call, remote PR review, exploratory native QA or nested review was run. No new durable learning beyond the already recorded audit defect was identified. The separate GitHub CLI token-trace defect remains outside this patch.

No tests were run by this reviewer. Read the root's valid isolated RED receipt: `enclosure-red.exit` is 1 and the log records 218 passed, 4 failed, exclusively the expected self accepted/refused and Git included/header-first trace disclosures. Earlier owner-mapping harness failures are not credited as RED evidence. Root performed the single final full-suite execution; this reviewer independently read its terminal exit, started receipt and actual log, including all 37 newly added successful assertions. No duplicate suite was run.

RED log SHA-256: `c518d2e2d508562c238f59ac5f7ca8bff6170989176305bae6e468108868f302`.

## Reviewed source bindings

| File | SHA-256 |
| --- | --- |
| `internal/self.sh` | `608f708b83d4d32c86d47e8d0dccbc3759113ba6ff260dc4bb285cedb4fba587` |
| `modules/core/git/module.sh` | `2d2b7c1f14a4de2b1ee172b1754bfa03eb09d337f0b8064186adf10661350f93` |
| `tests/test_self_update.sh` | `76ddcdc5d2d0a867e04da392e91c18ece599b0aad4fdc77e31c6a66241cb1ae2` |
| `tests/test_module_git.sh` | `d7e4997770045707d108803bd233fc94f65a29f607480e8de12b89df2f146ca8` |

Verdict: The scoped repair passes independent source review and its required isolated validation. Recommend the reviewed local checkpoint. This reviewer wrote review reports only; no implementation, staging, commit, tracker or operator-system change was made.

Not checked: actual network self-update, native distro package behavior or release readiness. Isolated tests use synthetic credentials and substituted remote operations, not operator credentials.
## Final validation bindings

The root-owned run started at `2026-11-02T10:00:35Z`. Its actual log records `2067 passed, 0 failed` and `FULL_SUITE_EXIT=0`; the separate exit receipt contains `0`. All 37 new assertions are successful. The readiness probe also exited 0 and confirmed the private writable source copy, isolated namespaces and synthetic Git index for 368 files.

Rehashed each of the four files above in both the current working tree and the executed `source-r1` snapshot: every pair matches the reviewed hash. The snapshot manifest binds the complete copied source set. The author report was subsequently updated with final receipts; no production or test change followed the frozen candidate.

Evidence resides under the ignored `.local/state/atlas/ponytail-trace-suite-20261102/` directory. Only receipt hashes and review conclusions are recorded here; raw traces and fixtures remain private.

| Receipt | SHA-256 |
| --- | --- |
| `snapshot-r1.sha256` | `2c2ed2a179d881bcb136ba88fcf7fb86a9296b916a479e40db531411ad35681a` |
| `full-suite-r1.log` | `ca15b84c40e70fc32e0d9b28e3ccd7a1ef6045de2f772bab76b84e34fd011ad3` |
| `full-suite-r1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |
| `full-suite-r1.started` | `537770eede6f42b977c6ba854a6ead78937016e0e93bd11ea315af9583780d42` |
| `probe-r1.log` | `621db7a97d4bd4e361da8a3c6582b3263b8ca7f91cd5b02b281c78fde92e963c` |
| `probe-r1.exit` | `9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa` |

The inspected enclosure wrapper uses private HOME/XDG/runtime directories, isolated network and process namespaces, a cleared environment, read-only system/source mounts and a private writable source copy. Operator credentials and desktop/session bus are outside that boundary. Remote operations use test substitutes. This provides regression evidence for the code change, not native distro qualification or a successful live self-update.
