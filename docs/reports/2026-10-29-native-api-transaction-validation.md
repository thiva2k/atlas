# Actual native API transactions and failure recovery

Date: 2026-10-29. **All approved checks passed:**80 normal root/sudo assertions,
18 APT partial-failure assertions, and4 separate aggregate policy-failure checks.
Together with the separate [155/155 query run](2026-10-29-native-api-query-r3-validation.md),
this completes the reviewed headless native-adapter validation scope. It does
not qualify modules, bootstrap, a booted distribution or a desktop workstation.

## Authorization, code and isolation

Root reviewed and explicitly approved the
[exact resolver sets](2026-10-29-native-api-metadata-resolver.md), including
Ubuntu26.04's24-package default dependency/recommendation set. Containers,
source hashes, image pins and isolation were revalidated before execution.
At most two targets had active transaction/check work. No transaction timeout
was applied; metadata-only timeouts were not reused for installation.

Executed unchanged production code and existing query/transaction harness:

```text
94fd81ddb40647604bc91366379067035ca90f45105a9179aa4b335b95d2bf07  internal/os.sh
6aa5fd9c12b3271ab3ff49320d48fb90e5cde6f64796606efbfbe0b764500664  run-host.sh
332bcf10e4471e76fdb4fad98fc6af14208a8ae0deb0efb744e815a2b985308d  bundle/run-inside.sh
89ed5656bef57232bad3ea498204d078038034b760e5b17c84c37e5420f28b0f  policy-failure-inside.sh
```

The small separate policy script was syntax-checked and copied into the owned
containers; it did not modify API definitions or the existing harness. All
sources/harness/logs are retained under
`/tmp/atlas-native-api-validation-20261029-r3/`. r1/r2/query evidence remains
unchanged. Production files/tests and root-owned plan/progress were not edited.

Existing transaction containers used rootless `pasta` networking, zero host
mounts, no host network, no privileged flag or added capabilities. Normal setuid
sudo was permitted inside their private mapped-root namespace. No host package
or service configuration changed; no host home, credential or user-key directory
was mounted or read. Official
sources and native signature checks remained in force; no trust bypass,
repository addition, recommendation suppression or forced config replacement.

## Exact outcomes

| Target | Root assertions | Actual sudo-user assertions | Outside-rule aggregate | APT partial assertions |
| --- | ---: | ---: | ---: | ---: |
| Fedora44 | 19/19 | 7/7 | 1/1 | not attempted |
| Debian13 | 13/13 | 5/5 | 1/1 | 6/6 |
| Ubuntu24.04 | 13/13 | 5/5 | 1/1 | 6/6 |
| Ubuntu26.04 | 13/13 | 5/5 | 1/1 | 6/6 |

Zero unexpected assertion failures, package-set expansion, upgrades or removals.
All host transaction, policy and partial-stage executions exited0. Expected
native backend/sudo failures were captured as API2 and tested inside those
successful harness executions; they were not silently ignored.

Normal matrix on each target:

- actual root installation of sudo when absent, then absent tree→installed;
- native maps flushed after successful transaction, repeat already-present
  tree installation0 without package changes, and failed nonexistent-package
  transaction2 with cache clearing and subsequent healthy query0;
- create container-only `atlasapi` user and a passwordless rule for **only**
  `/usr/bin/dnf install -y ed` or `/usr/bin/apt-get install -y ed`;
- actual unprivileged API invocation successfully installs absent ed through
  normal sudo, returns0/no stdout, flushes caches and verifies ed present;
- on Fedora, native install clears an actual cached legacy absence and legacy
  queries see new tree/ed; legacy `os::dnf_install bash` clears the native map
  and its next query succeeds. Both API directions were exercised directly in
  the cache-owning module-like shell, without mutator command substitution.

The actual user UID was1000 on Fedora/Debian and1001 on Ubuntu (their images
already contain an ordinary UID1000 account). This is normal image state, not a
host user mapping or existing user adoption.

## Actual packages, downloads and native defaults

Final package queries confirmed precisely the reviewed candidates and versions:
Fedora added only tree2.2.1-4.fc44 and ed1.22.5-2.fc44, retaining installed
sudo1.9.17-10.p2.fc44. Debian/Ubuntu24 each added the5 approved candidates;
Ubuntu26 added all24 approved candidates. Host parsing of final installed/ok
records matched the resolver's package→version maps exactly (5,5,24 entries).
All package managers reported zero upgrades and zero removals.

Native reported actual fetch sizes, with their original rounded units:

| Target | sudo/dependency fetch | tree fetch | ed via sudo fetch | hello fault-stage fetch |
| --- | --- | --- | --- | --- |
| Fedora44 | already installed | 62.7 KiB progress total | 85.4 KiB progress total | not attempted |
| Debian13 | 2130 kB | 59.4 kB | 61.7 kB | 53.2 kB |
| Ubuntu24.04 | 1000 kB | 47.4 kB | 56.1 kB | 26.0 kB |
| Ubuntu26.04 | 11.1 MB | 53.5 kB | 58.7 kB | 26.1 kB |

DNF recorded successful downloads/installations with normal GPG checking enabled;
installed tree and ed headers both show RSA/SHA256 signatures, Fedora key ID
`dbfcf71c6d9f90a6`. APT used the previously accepted native signed-metadata/
archive checksum trust chain. Exact archive metadata sums and package versions
are retained in the resolver report; rounded fetch sizes are not substituted
for exact network-byte measurement or post-install disk usage.

Ubuntu26 retained its native default:
`/usr/bin/sudo` resolves to `/usr/lib/cargo/bin/sudo`, reporting
`sudo-rs 0.2.13-0ubuntu1.2`. Both classic sudo and sudo-rs accepted the same narrow
ed-only rule and performed actual ed installation. No alternative was forced
and the rule was never generalized.

Minimal images emitted native debconf no-terminal/frontend fallback messages;
Ubuntu26 update-alternatives also warned about excluded/missing manpage links.
Those logs remain intact. Executables and all assertions worked, package state
is installed/ok, and no harness/frontend override was added to hide warnings.
These container observations are not booted service/session validation.

## Separate real sudo-policy failure

After each normal matrix passed, the new user seeded actual tree presence in
the native map (and the legacy map on Fedora), then directly called
`os::native_pkg_install tree`, outside the ed-only passwordless rule. All four
returned2/no stdout, cleared both maps, and retained identical native DB hashes.

Classic sudo on Fedora, Debian and Ubuntu24 reported:

```text
sudo: a terminal is required to read the password; either use the -S option to read from standard input or configure an askpass helper
sudo: a password is required
```

This demonstrates failure outside the passwordless rule without credentials;
it does not prove an authenticated sudoers authorization denial. No password,
stdin credential channel, askpass or rule expansion was used. Ubuntu26 sudo-rs
reported the explicit refusal:

```text
sudo: I'm sorry atlasapi. I'm afraid I can't do that
```

Matched before/after DB SHA256 values for each policy check:

| Target | Unchanged SHA256 |
| --- | --- |
| Fedora44 | `2e2c46e8ecedf81cfa7e9dc172bb6642e01276b176881e5373cba52a37431931` |
| Debian13 | `5b572f8acd94ed7072029686a3bf06c9efd37108799fab3577983f90c8db2667` |
| Ubuntu24.04 | `a3756654ec984c2964651274865860c83afdc6d39a226c728a8a453f0f415c48` |
| Ubuntu26.04 | `94b1b455213ad069548f75d2700170e258cbd278f0a5a6adfb84c90a58536790` |

## Real APT partial-failure and recovery

Only after normal/policy checks passed, each APT target installed signed hello
with a unique disposable-container-only configuration hook:

```text
DPkg::Post-Invoke { "/bin/false"; };
```

Observed on all three: absent hello returned1; APT downloaded/unpacked/configured
hello, then reported:

```text
E: Problem executing scripts DPkg::Post-Invoke '/bin/false'
E: Sub-process returned an error code
```

The actual API returned2/no stdout, both maps were empty, and a subsequent
native query found installed hello0. This proves failed installation can still
change real package state and that the cached absence was invalidated. The hook
was removed; repeated API install returned0 with no new package action. No
package rollback/removal attempted to erase the partial result.

All final APT receipts explicitly confirm
`INJECTED_HOOK_ABSENT=1`; hello is installed/ok at the exact reviewed version.
No DNF scriptlet-failing RPM or unsigned repository was constructed. Real DNF
lookup failure and cache clearing were tested; DNF post-transaction partial
failure remains covered by deterministic unit tests, not claimed as an observed
real DNF fault.

## Final state, handles and evidence

All four owned transaction keepalives were stopped after their selected stages.
Final read-only inspect:

| Container under `atlas-api-20261029-r3-` | State | Keepalive exit | PID | Config prefix |
| --- | --- | ---: | ---: | --- |
| fedora44 | exited | 137 | 0 | `10c7d78e3a35` |
| debian13 | exited | 137 | 0 | `e94e0ef01400` |
| ubuntu2404 | exited | 137 | 0 | `d9b8c34d61a9` |
| ubuntu2604 | exited | 137 | 0 | `febc1a2eec1f` |

Exit137 belongs to the controller-stopped `sleep infinity` keepalive, not the
API/transaction harness. Every harness stage completed0; no package transaction
was timed out or killed. No live tool/process handle remains. Normal transaction
sessions24065/29029/78970/82383, partial sessions83259/33181/73401, policy session
1019 and all stop sessions completed; other short policy checks returned0
without persistent sessions. Logs, package state and narrow container-only
sudo rules are retained for inspection. No unrelated resource cleanup occurred.

`logs/transaction-summary.json` contains parsed counts, fetch strings, policy
hash comparisons and evidence hashes. Exact streams are in per-target
`*-transactions.log`, `*-sudo-policy.log`, `*-partial.log`, `*-final-state.log`
and host/stop logs. Normal transaction log SHA256:

```text
5a10f1fe01cc2659e768b036c364af45e724bbb1df8a1677ea3b46a2a6e50f31  fedora44-transactions.log
e8f977f52960200351201db819dfd84405245fa7bff6da9ef2f865a670b27caa  debian13-transactions.log
206b3a5d0d10abd93b1c226401d7c9953e1eac526dd36fbb7aa1c9c294580929  ubuntu2404-transactions.log
89af230eb2e585921aab7aad7c1a4db825e0e5d8600df9dc3fdf4256444a5201  ubuntu2604-transactions.log
```

APT partial log SHA256:

```text
c64198e8840830807870b8771ca04d7ad2291d388c13147fed2b71206463da02  debian13-partial.log
f9574d24ee6a1da70c2d804da9dab5ac72acd07344525aef06914daec42c9ff1  ubuntu2404-partial.log
f2ea7692364cb29eee2e4585db21806326957a506eff1175ce2275f82e3af49c  ubuntu2604-partial.log
```

Recommendation: accept these actual headless adapter results with the precise
limits above. Bootstrap, sequential module ownership/lifecycle and recovery,
newcomer setup and booted desktop validation, plus the final security audit,
remain separate milestone gates. Native package existence never grants Atlas
ownership, and no compatibility tuple was enabled by this work.
