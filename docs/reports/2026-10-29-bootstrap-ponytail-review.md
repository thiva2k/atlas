# Bootstrap portability — independent Ponytail review

What this change does: Bootstrap will identify an explicitly qualified platform
before making changes, install Git through that platform's native backend when
needed, and obtain an Atlas checkout. It preserves existing checkout and
self-management ownership and explains that downloading Atlas installs no
workstation modules.

Review date: 2026-10-29. Applied the installed `ponytail-review` skill. Reviewed
the design in `2026-10-29-bootstrap-portability-brief.md`,
accepted RFC-0039 and RFC-0027, AGENTS, architecture, conventions, module
authoring/contribution requirements, current bootstrap/detector code, connected
self-management marker reader and bootstrap fixtures. Expected use is one
workstation owner, including accidental concurrent/repeated invocations. The
final frozen implementation is identified below. Historical findings and their
rechecks are preserved; no finding remains open. This is implementation review,
not distribution qualification or publication authorization.

## Resolved finding

1. **The rpm-ostree probe can prevent bootstrap from returning**
   (`internal/os.sh:143–150`, also intended for the standalone detector copy).
   - **What this is:** Platform detection runs `timeout 5 rpm-ostree status
     --json` when rpm-ostree is available, then rejects the platform regardless
     of the result.
   - **Problem:** A command that ignores TERM survives that timeout. An actual
     `_os_platform_detect_at` call with a synthetic Debian release/database and
     a TERM-ignoring rpm-ostree fixture was still running after 6.51 seconds.
     The five-second deadline did not bound the query or detector.
   - **Fix:** Refuse immediately when rpm-ostree is available. Remove the
     external status invocation and its timeout dependency: neither success
     nor failure currently permits the host. Add a bounded sentinel regression
     asserting status 1, empty stdout and zero rpm-ostree executions; preserve
     byte parity between canonical and embedded detector blocks.
   - **If we skip it:** A nominally bounded unsupported-platform check can hang
     before bootstrap gives its recovery guidance. Copying it also duplicates
     the fault in the standalone entrypoint.

### Reproduction and cleanup evidence

Executed the repository's detector without editing it, using a disposable
`/tmp/atlas-detector-review-*` tree containing only `ID=debian`, `VERSION_ID=13`
and an empty native-layout fixture file. Overrode only command-availability
discovery; no host package queries or mutations occurred. A PATH-local
rpm-ostree Python fixture ignored SIGTERM, recorded its PID, then waited for
signals. The production `timeout 5` remained real. A Python supervisor used a
6.5-second outer deadline and child-subreaper cleanup, killed the fixture's
process group, waited for the detector and reaped its adopted descendant.

Observed output:

```text
Current detector still running after 6.51s (configured timeout: 5s)
TERM-ignoring rpm-ostree fixture alive: True
Detector exit: 1 ; fixture descendants reaped: 1
Fixture PID absent after cleanup: True
```

The reproduction touched no user HOME, package state, network or secrets; the
temporary tree was removed. Root approved the immediate-refusal repair.
Independent post-repair verification passed for both `internal/os.sh` and the
embedded `bootstrap.sh` detector. Each was run against a synthetic Fedora
layout with an available rpm-ostree sentinel under a two-second outer bound;
both returned 1, printed zero stdout bytes and invoked neither rpm-ostree nor
timeout. The unnecessary query is removed, with unchanged acceptance behavior.

## Resolved findings — first frozen implementation

2. **Password-bearing SSH URIs and control characters reach Git**
   (`bootstrap.sh`, first freeze SHA-256 `5a7d7009…`, `main` URL guard).
   - **What this is:** The new guard rejects HTTP(S) strings containing `@`
     before Git is invoked.
   - **Problem:** `ssh://user:synthetic-token@example.invalid/atlas.git` and
     an HTTPS URL with a literal newline both pass the guard. Network-free
     calls to the actual sourced `main` confirmed that both reached the clone
     fixture. The password-shaped value therefore reaches Git argv; an
     echoing diagnostic fixture also reproduced exposure in output. This does
     not assert that every real Git build prints every such input.
   - **Fix:** Reject control characters and password-bearing URI authority
     before Git, retain username-only SSH/scp forms, and constrain HTTP(S)
     userinfo checks to authority with case-insensitive scheme matching.
     Add rejection and valid-transport regressions; no general URL framework.
   - **If we skip it:** Credential-bearing input crosses the command boundary
     despite the secret-discipline requirement, and malformed input can reach
     downstream diagnostics instead of receiving a safe local error.

3. **Plain APT update can accept a partial metadata failure**
   (`bootstrap.sh`, first freeze `_bootstrap_ensure_git`).
   - **What this is:** Bootstrap promises to stop before install/clone if its
     newly explicit package-index refresh fails.
   - **Problem:** Plain `apt-get update` can return success for partial or
     transient fetch failures. The fresh-APT evidence report documents the
     stricter `--error-on=any` option; current tests cover only a nonzero
     refresh and cannot establish the promised partial-failure boundary.
   - **Fix:** Use `apt-get update --error-on=any` on the existing root/sudo
     path. Add a partial-refresh fixture that succeeds without the option but
     fails with it, asserting no install/clone. Verify option support and
     actual behavior on all three pinned APT candidates during qualification.
   - **If we skip it:** Bootstrap can install Git after some configured
     indexes failed to refresh while presenting refresh as a successful
     precondition. This is a failure-reporting issue, not evidence that APT
     signature verification was bypassed.

Root approved both minimal repairs. The author captured failing regressions
before changing production code. Both are independently resolved on the final
snapshot below.

## Design assessment

No additional architecture conflict found. RFC-0039's bootstrap section permits
this fixed native Git boundary and requires unsupported refusal, root/non-root
paths and partial-failure handling. RFC-0027 §4, §8, §9 and its implementation
resolution preserve explicit ownership, marker modes, credential-safe logs,
Git transport and fresh canonical-main-only enrollment. The copied detector
with an exact parity test is bounded reuse for the standalone script, not a new
runtime framework. An existing/dangling marker must be checked before launcher
creation, unsafe existing parent modes must cause refusal without chmod, and
exclusive marker publication must prevent a concurrent overwrite; these are
already explicit implementation requirements from root.

Root subsequently approved an announced, checked `apt-get update` before the
fixed Git install only after successful platform qualification and only when
Git is missing. Reported fresh-image evidence found no Git or apt lists on all
three candidate APT releases, with simulated installation unable to locate
Git. The same root/sudo path must apply, refresh failure must stop before
install/clone, and no repository/trust change is authorized. The brief now
records this approval and the subsequent strict-error option amendment.

Candidate bootstrap entries remain empty until exact candidate-artifact real
qualification and byte-identical promotion, without a runtime bypass. This
review does not enable tuples or count fixture tests as real qualification.
The final implementation rejects HTTP(S) authority userinfo, password-bearing
URI authorities and control characters before Git or package handling, and
disables inherited xtrace before processing the repository variable. Normal
SSH usernames, scp syntax, ports, IPv6 and `@` in an HTTP path remain accepted.

## Final independent verification

- Re-ran bootstrap dispatch, canonical platform and embedded platform tests:
  **378 passed, 0 failed**, exit 0. Log:
  `/tmp/atlas-bootstrap-independent-focused.log`. This covers actual sourced
  main under conditional failure handling; root/sudo and strict APT ordering;
  failed/partial operations before clone; existing and conflicting paths;
  source/file/stdin entrypoints; marker and launcher races; no checkout
  execution; detector parity; xtrace; and executable documentation snippets.
- Added no production tests or code. Ran **34 independent actual-main probes**
  for password-bearing SSH input, uppercase HTTP credentials and every ASCII
  control byte representable in an environment variable (1–31 and 127).
  All refused with status 1 before the Git/package boundary, without printing
  the synthetic token. NUL cannot be carried in an environment variable and
  was not claimed as an input probe.
- Independently checked both detector copies' no-query refusal under two-second
  outer bounds, as recorded above. Inspected `ln -sT --` launcher publication
  and `ln -T --` marker publication; regression fixtures confirm an appearing
  directory receives no nested link and a competing marker is not overwritten.
- Read the separately produced
  [actual APT strict-refresh evidence](2026-10-29-bootstrap-apt-strict-refresh.md).
  The final command is exactly `apt-get --error-on=any update`, matching the
  observed APT 2.8.3/3.0.3/3.2.0 behavior: plain update returned 0 on an isolated
  refused fetch; strict update returned 100. This receipt was produced by the
  evidence agent, not independently re-executed here. Root/sudo partial-refresh
  fixtures now stop before install and clone.
- Compared the candidate artifact against the worktree: its only difference is
  one case enabling the four exact proposed tuples. The worktree table remains
  empty. No runtime qualification bypass was introduced.
- Scoped `git diff --check` passed. The focused run includes bootstrap syntax;
  the author's broader syntax checks and full-suite runs remain in the
  implementation report. The initial 1,883/0 full-suite receipt predates these
  final repairs and is not counted as validation of the final bytes here.
  Subsequently inspected the author's final log: **1,931 passed, 0 failed**,
  `/tmp/atlas-bootstrap-full-final.log`, SHA-256
  `d5ada78218fe2c15e817360ab041b33bae91713bd007da54abaa421e018f7666`.
  The author reports session 87327 exited 0 on the unchanged frozen bytes;
  this reviewer did not rerun the full suite.

Final independently hashed snapshot:

```text
6af027a5699f35131860de4f2f65ca2001a559b05393e2752e90cbc707f802d2  bootstrap.sh
0e4241160b92971d61fa7abb64c4edeadf10bcec2611eab46f5cc6c4d3fe5f6f  internal/os.sh
5ab194fadc5e56bb57cc481642ba10efb8ebae2868b04e2aec51272c8c54230d  tests/test_bootstrap.sh
950dda4ef375a8d76c06e5c12f1edf5d395d286ab355fe0f58f2df534f766757  tests/test_bootstrap_platform.sh
2f737d652ab1664a95285b0d10c2ab02fdefca75c16b25253d230986df133c74  tests/lib/bootstrap_fixture.sh
16d2e12432adc24827f9a2aaefd14d10fe0123a5c2456015c53cf44c8ce19e2b  tests/test_os_platform.sh
ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c  /tmp/atlas-bootstrap-candidate-20261029/bootstrap.sh
```

Verdict: Ship. **Implementation-review PASS**, with all three findings resolved.
This permits proceeding to real qualification; reviewed exact-artifact
qualification and byte-identical promotion remain gates
before enabling entries. It does not certify the whole milestone.

Not checked: real bootstrap lifecycle qualification, desktop/newcomer milestone,
or the separately requested final security audit.
