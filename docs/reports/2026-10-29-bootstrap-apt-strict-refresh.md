# APT strict refresh: actual version and transient-error evidence

Date: 2026-10-29. Root requested a quick bounded check before accepting the
bootstrap candidate's refresh semantics. **All three pinned APT versions support
`--error-on=any`; plain update can return success after fetching nothing.**

| Userspace | APT | Plain update | Strict update |
| --- | --- | ---: | ---: |
| Debian 13 | 3.0.3 | 0 with failed-fetch warnings | 100 with failed-fetch errors |
| Ubuntu 24.04 | 2.8.3 | 0 with failed-fetch warnings | 100 with failed-fetch errors |
| Ubuntu 26.04 | 3.2.0 | 0 with failed-fetch warnings | 100 with failed-fetch errors |

Reused only the known stopped fresh-cache inspection containers, with their
no-network/no-new-privileges/rootless settings. No actual configured source
file was edited. Each test used a private temporary source containing only
`deb http://127.0.0.1:9 atlas-test main`, plus private list/cache paths via APT
`Dir::Etc::sourcelist`, `sourceparts=-`, `Dir::State::lists` and `Dir::Cache`.
The unused container-loopback port immediately refused connection; no external
repository traffic was possible. Retries were zero, connection timeout one
second, outer metadata-only timeout ten seconds with one-second kill grace.
No timeout fired and no package operation ran.

The command difference was only addition of `--error-on=any` before `update`.
Plain update printed an `Err:` connection-refused record but returned 0:

```text
W: Failed to fetch http://127.0.0.1:9/dists/atlas-test/InRelease  Could not connect to 127.0.0.1:9 (127.0.0.1). - connect (111: Connection refused)
W: Some index files failed to download. They have been ignored, or old ones used instead.
```

Strict update returned 100 with corresponding `E:` records. In the fresh empty
cache this means plain update can signal success even when no useful index was
fetched; on a partially populated cache it could proceed with stale/incomplete
information. A checked plain exit status alone therefore does not implement a
strict stop-on-refresh-error contract.

Recommend `apt-get --error-on=any update`, checked independently before the fixed
Git installation. It changes error handling, not sources, trust, upgrades or
package selection. This is supported by all three actual binaries and the
[official APT manual](https://manpages.debian.org/trixie/apt/apt-get.8.en.html).
No bootstrap candidate was modified or executed by this evidence task.

The first diagnostic additionally tried the flag with `--help`; APT rejected
that command/option combination, so that help result was not used as support
proof. Its initial private directory mode also caused an unrelated `_apt`
sandbox warning. Those logs remain preserved. A separately logged v2 fixture
made the private directory readable and removed the invalid help test; the
same 0-versus-100 behavior reproduced without that warning on all three.

Evidence under `/tmp/atlas-bootstrap-qualification-20261029/`:
`inspect-apt-error-on-v2.sh`, `debian13-error-on-v2.log`,
`ubuntu2404-error-on-v2.log`, `ubuntu2604-error-on-v2.log`; original diagnostic
script/logs are separate. Full commands, stdout, stderr and native DB hashes
are retained. Native dpkg status hashes matched before/after and real
`/var/lib/apt/lists` remained empty. Existing source configuration, native
metadata and packages were untouched. The three scripts exited and no live
process handle remains; final container state is confirmed separately.
