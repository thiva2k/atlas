# Git qualification fixture admin-path review

Date: 2026-10-31. Independent file-only review using `ponytail-review`.

What this change does: Root-only container preparation uses explicit trusted
paths for `useradd` and `visudo`. The next attempt has its own bundle, controller,
gate and role identity, preserving the failed Debian attempt.

**PASS for the frozen additive correction. No remaining confirmed finding.**
The reviewer inspected source, exact diffs, saved path evidence and synthetic
results; no container, package, account or test workload was executed by this
review. Compile-only syntax checks and checksum comparisons passed.

## Confirmed defect and narrow fix

Debian's original `create-user` stage returned 1 because its fixed
`PATH=/usr/bin:/bin` could not find `/usr/sbin/useradd`. The saved probe reports
lookup exit 1, the absolute executable present, no fixture user and no fixture
home. Root stopped exact container
`68ed69571b4f6580a39c7090a5ab9165a265f41ad1a3135982fa818647ed74de`;
its saved final inspection is exited with PID 0 and stop exit 0. The failed
`create-user.exit=1` remains unchanged.

The new preparation script changes exactly three lines: the useradd lookup and
invocation select `/usr/sbin/useradd`, and sudoers validation selects
`/usr/sbin/visudo`. The latter had the same restricted-PATH assumption and was
corrected before attempting the later stage. PATH, user arguments, sudo grant,
rule cleanup and nonroot worker behavior are unchanged. Neither Atlas production
code nor host account configuration is changed.

Saved read-only path evidence comes from four known, stopped bootstrap-sudo
containers. The reviewer matched each saved inspection to its recorded container
ID and exact pinned image. Recorded archive headers show both admin paths as
regular mode-755 files on all four targets. The author inspected headers without
starting containers, extracting archives or executing those tools. This is
fixture-path evidence, not a new account-creation or package-authenticity test.

## Regression and preservation evidence

Extracted preparation branches run only against private HOME/XDG paths and
recording substitutes. Useradd's original branch passed 3/failed 2; the corrected
branch passed **5/0**, including a final rerun after the visudo correction. Cases
check exact arguments, absolute-path selection, ignored PATH shadows, missing
tool, existing user and role refusal. Visudo's original branch passed 1/failed 3;
the corrected branch passed **4/0**, checking validation arguments, ignored PATH
shadow, removal of its own rejected rule and preservation of an existing rule.
These are control-flow tests, not real user or sudo authorization results.

Independently verified all **148 new manifest entries**, including all **91
unchanged prior entries**. The copied bundle has exactly the same 37 file names;
only `prepare-inside.sh` and its bundle manifest differ. All 22 production/
candidate source copies and the 11 live production files match the accepted
binding. The recorded diff exactly matches both source comparisons.

The new controller changes only bundle/manifest/gate selection and appends
`-useradd-v3` consistently to container names, role directories and bound role
identity. It retains the shared controller lock, four original inventory gates,
all previously recorded-role terminality checks and the accepted state-aware
guard. It neither copies an old ledger nor overwrites an attempted stage.
No new gate was present at this review checkpoint.

## Exact binding

Paths are relative to ignored
`.local/state/atlas/git-qualification-20261030-r3/`.

| Artifact | SHA-256 |
| --- | --- |
| `harness-useradd-v3.sha256` | `9ad021e49e984fb7521d7ac7ecc70d545c7dc7916129f45cf473b0534bab5cd5` |
| `run-host-useradd-v3.sh` | `9013c9a213d9609aa6b1c633a7cac62fc6bf647eaff1e6ac891a86be94e460b1` |
| `bundle-useradd-v3/bundle.sha256` | `74834a3a871305d3bdf31755aabf17d404e8d7e7877403dba5834e6c1206f2f5` |
| Unchanged `harness-terminal-v2.sha256` | `dd30ca3ca1841d3d4fbf07ccadc107a2bffb86b66e5c5adf51470c6494770d52` |

**Verdict: Ship this fixture correction to root's next selected attempt.**
Root can bind the distinct gate to these artifacts and resume the planned matrix.
Actual user creation, narrow sudo authorization and subsequent package/lifecycle
results still require the new role's recorded execution.

Not checked: execution of the revised preparation on a fresh target, remaining
module qualification, booted native-security or desktop behavior.
