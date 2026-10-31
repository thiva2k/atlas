# Bootstrap portability implementation

Current status, 2026-10-30: the exact qualified bootstrap artifact
`ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c` is promoted
locally for mutable x86_64 Fedora 44, Debian 13, Ubuntu 24.04 and Ubuntu 26.04.
The [real qualification report](2026-10-30-bootstrap-real-qualification.md) and
[prior independent PASS](2026-10-29-bootstrap-qualification-review.md) record
662 qualifying checks. Their original `/tmp` receipts are unavailable in this
restored environment; no new execution or recount of those logs is claimed.
The candidate digest still matches exactly.

Post-promotion focused checks passed **385/0**. Following the documented crash
isolation repair and three test-only fixture corrections, the isolated full
suite passed **1,942/0, terminal exit 0** on matching production/test bytes.
See the [independent isolation closeout](2026-10-30-test-crash-isolation-review.md)
and [final promotion review](2026-10-30-bootstrap-final-review.md) for receipts
and scope. The earlier 1,938/0 execution caused desktop crash notifications and
is not safe-validation evidence. Module qualification, the complete newcomer
journey and final security audit remain open. No commit or push was performed.

## Historical implementation checkpoint — 2026-10-29

At this checkpoint implementation and independent review had passed; actual
bootstrap qualification remained pending. The initial
full suite passed 1,883 checks; final reviewed implementation validation passed
**1,931 checks with zero failures**. No platform entry is enabled in the
worktree. This is not a distro or module support claim.

## Behavior and ownership

The standalone script embeds the canonical detector from `internal/os.sh`, with
marked byte parity enforced by a contributor test. It checks exact identity and
the separate bootstrap qualification table before Git lookup or any mutation.
Unsupported hosts return 5; help is available without probes/writes and invalid
arguments return 2. The file and stdin entrypoints run main; sourcing defines
helpers without running bootstrap.

A working existing Git skips package commands. Missing Git selects only fixed
`dnf install -y git` or `apt-get install -y git`; root runs directly and other
users use sudo for package commands only. Based on clean-image evidence and
root's decision, APT explicitly refreshes configured package indexes with
`apt-get --error-on=any update` before installation, refusing partial failures.
The [actual APT strict-refresh evidence](2026-10-29-bootstrap-apt-strict-refresh.md)
confirms this exact option order on all three candidate APT versions. Refresh
failure stops before install/clone. Every package failure
stops before clone even if Git was installed; a fresh retry checks Git again.
Backend success must also leave Git runnable. No trust bypass, repository/key
change, forced database repair or package rollback is added.

Existing destinations are never overwritten or adopted. A fresh canonical main
checkout alone can receive the established schema-1 marker and launcher. An
existing or dangling marker is checked before creating a launcher. Existing
marker parent directories must already be owned by the invoking user with mode
700; modes are never changed on unowned paths. New marker parents use umask 077,
marker temp files are mode 600, and `ln -T` publishes exclusively without
replacing a racing file/symlink. Launcher publication uses `ln -sT --`, so a
racing directory cannot receive a nested symlink. Failed marker publication may
leave a created launcher, but explicitly reports unavailable self-management;
there is no speculative rollback of paths.

The script never executes downloaded Atlas code or automatically installs
modules. Success names the checkout, `./atlasctl --help`, and the compatibility
guide. A global launcher is mentioned only when its target matches the checkout;
PATH availability is not assumed. Documentation distinguishes pending bootstrap
entries from module/desktop qualification and fixes both custom-path environment
examples. HTTP(S) URI authorities with inline user information, password-bearing
URI authorities on other schemes, and literal control characters are rejected before
package/Git commands. Scheme comparisons for HTTP(S) are case-insensitive;
username-only SSH/scp forms, host ports, IPv6 addresses and @ in an HTTP path
remain accepted. Inherited xtrace is disabled before reading the repository URL.
Native Git transport/authentication behavior is otherwise retained.

## Related detector correction

Independent review reproduced a TERM-ignoring rpm-ostree status process surviving
the detector's old five-second timeout. Since all status results were already
refused, the approved correction simply refuses when rpm-ostree is available,
without executing its service query. The accepted host set is unchanged. A
sentinel regression requires status 1, empty stdout and zero query/timeout calls;
canonical and embedded copies receive exactly the same change.

The native adapter body is otherwise unchanged. Earlier adapter query/transaction
receipts refer to its prior whole-file hash; they are not presented as executions
of this new whole file. The final suite rechecks native regression behavior, and
actual bootstrap qualification will exercise the new detector copy.

## Test-first and validation receipts

The separate RED stages intentionally have different counts:

- Initial bootstrap matrix against unchanged production: **122 passed, 69 failed**,
  `/tmp/atlas-bootstrap-red.log`.
- Expanded matrix adding the approved APT-refresh behavior and rpm-ostree
  no-execution regression: **175 passed, 79 failed**,
  `/tmp/atlas-bootstrap-red-final.log`.
- Root identified a concrete launcher directory race after implementation.
  Its added regression reproduced **208 passed, 2 failed**,
  `/tmp/atlas-bootstrap-launcher-race-red.log`, before the `ln -sT --` fix.
- Initial focused bootstrap, canonical detector and embedded detector checks:
  **330 passed, 0 failed**; preserved as
  `/tmp/atlas-bootstrap-candidate-20261029/focused-v1.log`.
- Independent review found plain APT update could return 0 on partial refresh
  failures and the URL guard missed password-bearing SSH authorities/controls.
  Expanded regressions reproduced **355 passed, 23 failed** against v1,
  `/tmp/atlas-bootstrap-review-red.log`. Root/sudo fixtures model plain-update
  success versus strict-option failure and require no later install/clone.
- Exact APT argv was then aligned with the real evidence (option before `update`).
  The order-specific assertions reproduced **269 passed, 5 failed** before that
  one-line adjustment, `/tmp/atlas-bootstrap-argv-red.log`.
- Current focused checks after those repairs: **378 passed, 0 failed**,
  `/tmp/atlas-bootstrap-focused.log`.

Coverage includes unsupported identities with Git present/absent; zero mutation;
root/sudo exact arguments; missing/denied sudo; backend and metadata errors;
partial install followed by retry; backend success without runnable Git;
clone failures; existing/custom/non-main checkouts; existing/dangling/racing
markers and launchers; parent permissions; repeated runs; no checkout execution;
file/stdin help and argument handling; inherited xtrace; detector byte parity and
all canonical parsing/layout/probe fixtures replayed against the embedded copy;
and the actual documented environment snippets executed with network-free curl
fixtures. Unit dispatch overrides sourced functions; no production environment
bypass exists. Package and Git fixtures do not qualify real distributions.

Bash syntax checks passed for both entrypoints and every shell file under
`internal`, `modules` and `tests`. `git diff --check` passed.
Initial full suite completed with **1,883 passed, 0 failed**, session `72494`
exited 0; output `/tmp/atlas-bootstrap-full.log`, also preserved under
`/tmp/atlas-bootstrap-candidate-20261029/full-v1.log`. This predates the review
repairs and is not counted as their validation. An intermediate post-review suite
passed **1,931/0**, session `47576` exited 0, output
`/tmp/atlas-bootstrap-full-v2.log`; it began before the exact APT option-order
adjustment. The final full run passed **1,931/0** on the frozen hashes below;
session `87327` exited 0, output `/tmp/atlas-bootstrap-full-final.log`. No
implementation test process remains live.
Module discovery/contract checks cover all 31 modules.
No host packages, user configuration, real credentials, Git commits or pushes
were changed by this implementation.

## Frozen review candidate

```text
6af027a5699f35131860de4f2f65ca2001a559b05393e2752e90cbc707f802d2  bootstrap.sh
0e4241160b92971d61fa7abb64c4edeadf10bcec2611eab46f5cc6c4d3fe5f6f  internal/os.sh
5ab194fadc5e56bb57cc481642ba10efb8ebae2868b04e2aec51272c8c54230d  tests/test_bootstrap.sh
950dda4ef375a8d76c06e5c12f1edf5d395d286ab355fe0f58f2df534f766757  tests/test_bootstrap_platform.sh
2f737d652ab1664a95285b0d10c2ab02fdefca75c16b25253d230986df133c74  tests/lib/bootstrap_fixture.sh
16d2e12432adc24827f9a2aaefd14d10fe0123a5c2456015c53cf44c8ce19e2b  tests/test_os_platform.sh
ed28f135bfa4f5bc896eca0dece4f5ccf56266cea9c213f120d77b07ddb7422c  /tmp/atlas-bootstrap-candidate-20261029/bootstrap.sh
```

The prior candidate is preserved as
`/tmp/atlas-bootstrap-candidate-20261029/bootstrap-v1.sh`, SHA-256
`945f7fd4c21c1c60fdaedaaafb853c07ec0b5d1ac67695c87f26a1311709bd51`, with its
implementation report saved as `implementation-report-v1.md` alongside it.

The current scratch candidate differs from the worktree bootstrap only by enabling
the four proposed exact tuples in the marked qualification case. It is intended for
reviewed real-bootstrap testing before identical bytes are promoted to the
worktree; no runtime test bypass is added. Candidate tuples are Fedora 44,
Debian 13, Ubuntu 24.04 and Ubuntu 26.04, all x86_64 mutable installations.
Do not enable them merely from this report or mock tests.

Independent [Ponytail implementation review](2026-10-29-bootstrap-ponytail-review.md)
passed on the frozen final bytes. The reviewer independently reran all 378
focused checks and 34 actual-main URL/control probes; all findings are closed.
That verdict does not replace the remaining real-bootstrap qualification gate.

The historical next step was the real bootstrap lifecycle matrix. It is now
complete for the four exact bootstrap tuples, as recorded above. The next module
is `core/git`; module and newcomer journey qualification remain separate.
