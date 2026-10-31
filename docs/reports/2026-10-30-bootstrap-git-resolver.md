# Bootstrap Git and sudo resolver evidence

Date: 2026-10-30; run identity retained as 20261029. Metadata/simulation only in
separate inventory containers. **No packages were installed by this stage.**
Root reviewed and accepted the exact bounds below before actual qualification.

Scripts under `/tmp/atlas-bootstrap-qualification-20261029/`:

```text
7fb73fc06b8cb808d400be20e4d42bc12a28af332b0735d314f24c4bd7cbe919  run-resolver-host.sh
4f98b95e8ad324c6f0fd35e7250e1dd02d7e00ba67ee29a23876af5d545d2d94  resolve-git-inside.sh
2042b717ae91cf2b41730c9ae92b13d6addfa983541956d7cbccc637e507bb9e  run-fedora-resolver-retry2.sh
0fd7347a07b5bbc2c1def903a772e73c7a31e54bf24e3caad41ce72fa2f6a593  resolve-git-inside-fedora-retry2.sh
```

Existing official immutable image pins were used with `--pull=never`; new
`atlas-bootstrap-resolver-20261029-*` inventory containers were rootless,
no-new-privileges, without host mounts/network or privileged mode. Native
isolated networking fetched only the configured distro metadata. Actual Git
was absent before each refresh. Git and sudo were resolved separately; APT also
resolved their combined set. Defaults/recommendations/signature settings were
not weakened. All simulations select zero upgrades and zero removals.

## Exact bounds

| Target | Git alone | Sudo preparation alone | Combined |
| --- | --- | --- | --- |
| Fedora 44 | 91 new; native estimate 37 MiB archive / 142 MiB installed | already installed | same Git set |
| Debian 13 | 55 new; 29,061,260 archive bytes /131,609 KiB Installed-Size | 2 new; 2,130,144 bytes /6,820 KiB | 57 new; 31,191,404 bytes /138,429 KiB |
| Ubuntu 24.04 | 46 new; 18,892,596 bytes /90,522 KiB | 2 new; 1,000,460 bytes /3,592 KiB | 48 new; 19,893,056 bytes /94,114 KiB |
| Ubuntu 26.04 | 53 new; 22,595,876 bytes /104,078 KiB | 21 new; 11,093,596 bytes /37,622 KiB | 69 new; 32,170,388 bytes /138,305 KiB |

APT totals are sums of signed-index candidate `Size` and `Installed-Size`
fields, not measured downloads/disk consumption. Native Git defaults bring Perl,
OpenSSH, TLS and other dependencies/recommendations. Ubuntu 26.04 sudo preparation
retains sudo-rs and its Python dependency chain. These are not Atlas module
installation/ownership claims. Root accepted these defaults rather than quietly
changing flags or substituting git-core.

Exact candidate names, versions, archive paths, sizes, SHA256, Depends and
Recommends fields are preserved in the raw logs and per-APT
`*-git-resolver-summary.json`; `all-apt-git-resolver-summary.json` combines them.
Fedora's complete 91-package/version/repository/size list is in the successful
retry log. These exact lists, not only the aggregate sizes, were reviewed by root.

## Fedora deadline and controlled retry

The first Fedora metadata refresh reached its 180-second metadata-only deadline,
returning 124 after reporting 37.7 MiB Fedora, 12.4 MiB updates and 5.3 KiB openh264
metadata downloads. No solver or package operation ran. Its original script/log
remain unchanged. This was a metadata deadline, not a package failure.

Root explicitly cleared one versioned retry after confirming the original
session/container were terminal. The known owned inventory container and its
cache were reused; only DNF makecache's deadline changed to 600 seconds plus
five-second kill grace. The retry completed normally, both assume-no resolver
checks completed, and the package DB hash remained identical. DNF's deliberate
`Operation aborted by the user` status 1 was classified separately from errors;
sudo was already present and returned 0.

No transaction was killed or time-limited. The temporary retry controller was
metadata-only; it cannot execute candidate bootstrap or install packages.

## Trust, state and exact logs

Repositories/signing defaults match the official image configurations already
recorded in [the native metadata report](2026-10-29-native-api-metadata-resolver.md):
Fedora official HTTPS metalinks and package GPG keys, Debian/Ubuntu official
archive/security sources with their native Signed-By keyrings. APT used the
verified strict `apt-get --error-on=any update` behavior. No source or trust
configuration changed. This stage did not fetch or verify package archives.

All successful inventory runs printed matching native database before/after
hashes, equal to the fresh-image baselines. Final read-only inspection confirmed
all four inventory containers exited/keepalive137 with expected image config
IDs. The metadata jobs themselves completed 0 after the separately preserved
Fedora deadline failure. Session 71086 failed terminally; sessions 1106, 88124, 51679 and
retry 38822 completed; no inventory process/tool handle remains. Fresh actual
qualification roles were not reused from inventory containers.

Logs under `/tmp/atlas-bootstrap-qualification-20261029/logs/`, SHA256:

```text
9e4b479316a78a9f45440aef2ce5f400cf579a2a363efade184308d3f77d0fae  fedora44-git-resolver.log (deadline failure)
58bb41ab501322240da48d4157ba02e84575323cdbc2d0e4a223d5522882b4ce  fedora44-git-resolver-retry2.log
55d1823f86f23b47137f372508167490d0a6485c5538f82305b6a852bc45f52f  debian13-git-resolver.log
505479729fb4592bf0fbab95583f17fc4a79c686e25e8f46fa06a574316f03b3  ubuntu2404-git-resolver.log
e1a128940e317ac44f2e1d4b771e8e42182a6b68e7c8b4ef5b252e4a76528feb  ubuntu2604-git-resolver.log
```

No production code or qualification tuple changed. Actual bootstrap execution
has its own authorization and [separate staged plan](2026-10-29-bootstrap-real-qualification-plan.md).
This evidence does not qualify a module, booted OS or desktop journey.
