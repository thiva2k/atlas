What this change does: The proposed preparation stage feeds Ubuntu's native APT
from a static HTTP service inside the isolated guest. It prepares authenticated
indexes and archives for a later unchanged Atlas Git installation, while QEMU
continues to have no network interface.

Date: 2026-10-31. Independent Ponytail review; **conditional design PASS**, not
execution approval. Reviewed design SHA-256:
`91816e8278e0a4a4fa26e0d6d96a53f112b8184201cc730b0a6955e552bc8937`.
The connected native-policy harness review is bound to
`db95bbc5fbe5f87c77c898987c67429f8db2462e1b5ac7366d7bddf90a729d0e`.
Review used saved files, file hashes, Context7 `/debian/apt`, and primary
documentation/source. No test, host probe, package/media download, VM action or
native package command was performed. The expected load is one disposable
Ubuntu 24.04 guest and one preparation operation at a time.

No confirmed must-fix or should-fix design finding. The following boundaries
are conditions of this PASS, rather than claims that feasibility has passed.

| Area | Assessment and evidence still required |
|---|---|
| Actual target | First capture the booted guest's APT version, source schemes/origins, architecture, effective configuration including hooks/proxies, keyrings, clock, installed package state and caches. The image manifest and container receipts cannot establish these. HTTPS, private/authenticated repositories or unsuitable defaults stop this candidate rather than trigger a source rewrite. |
| Isolation | Guest loopback with `-nic none` adds no host/LAN path. A nonroot static service with no upstream client, DNS, CONNECT or redirects fits the existing boundary. Host acquisition is a separate fixed-origin HTTPS operation; guest requests must never become host shell input or unrestricted URLs. No host credential/session mount is introduced. |
| Trust | Host HTTPS receipts and ISO hashes bind transported bytes; they do not authenticate an APT repository. Require native signature, index and archive verification with the original keys, sources and time checks. Never convert an initial URI list into an authenticated package manifest by assertion. |
| Discovery | Native print-URI output is a request proposal. Real update must account for by-hash, compression, optional targets and legitimate fallback requests. Same-anchor retries prevent silent mixing; native verification remains decisive. A missing request, budget exhaustion or expired anchor yields a preserved failed attempt. |
| Transaction | The native simulation and strong-hash archive queue must describe the exact Git transaction, including normal recommendations and any changes/removals. Empty-cache enumeration avoids omitted cached entries. No dependency solver or Release/Packages parser belongs in the helper. |
| Preparation state | Index/cache writes are intended. Package installation, removal or configuration is not. Record native status, auto/manual state and history before and after each preparation command; inspect any difference rather than infer nonmutation from `--download-only` alone. |
| Cached archive integrity | Native download into a clean normal archive cache and subsequent full archive hashes establish provenance before final-cache reuse. A later successful install alone is inadequate for manually placed, same-size archives. Damage fixtures must actually reach native acquisition rather than hit an earlier valid cache. |
| Return to ordinary execution | Stop/reap the helper and prove listener absence. Verify ordinary sources, keys, effective configuration, cache fingerprints, Git absence and freshness. The acceptance command remains Atlas's original `apt-get install -y git`, without proxy flags/environment, transport substitutions or a NIC. Root/nonroot journeys remain separate later stages. |

The [Ubuntu HTTP transport manual](https://manpages.ubuntu.com/manpages/noble/man1/apt-transport-http.1.html)
supports host-specific proxies and separates repository authentication from
transport. This supports the proposed mechanism, not proof of actual cache
identity or reuse in this image. The implementation must also handle ordinary
HTTP connection reuse/pipelining safely, or close each full response correctly;
it must not require changing native APT policy to accommodate a broken server.

The [Ubuntu APT manual](https://manpages.ubuntu.com/manpages/noble/man8/apt-get.8.html)
describes download-only as retrieval without installation. It does not promise
that every APT state/history file is byte-identical. In reviewed upstream
[2.7.14 install source](https://github.com/Debian/apt/blob/2.7.14/apt-private/private-install.cc),
the download-only branch returns before `DoInstall`, and the ordinary
auto-to-manual marking branch excludes download-only. An earlier state-file
write is conditional on an auto-mark change and no package transaction. These
observations support the proposed Git-absent case, but do not establish the
installed Noble build's behavior or effects of its hooks. Upstream main is
likewise explanatory evidence only.

Therefore the design's unchanged history/auto-state gate is a conservative
measured acceptance condition, not an established universal APT guarantee. If
actual default APT records a download-only bookkeeping change, preserve the
delta and native exit evidence and review its meaning before revising that
condition. Do not erase history, restore files to hide the change, or equate
bookkeeping alone with package installation. No demonstrated such change is
reported here, so it is not a fabricated feasibility blocker.

The [APT configuration manual](https://manpages.ubuntu.com/manpages/noble/man5/apt.conf.5.html)
confirms that date/expiry protection depends on the clock and repository
metadata. Keep the existing defaults; absence of a repository's Valid-Until
field is a recorded property, not permission to invent an expiry guarantee or
disable checks. A paused preparation cannot rely on a later install to repeat
all update-time validity checks.

Implementation and real-feasibility gates remain:

1. Bind the actual HTTP baseline and exact approved origin/path mappings before
   acquisition. Reject credentials, unexpected ports/origins, redirects,
   ambiguous encodings and nonpublic destinations at the host boundary. The
   server resolves only exact manifest keys to validated regular ISO files;
   request text never selects filesystem paths.
2. Test exact manifest/digest/length enforcement, unknown URL and traversal
   rejection, CONNECT rejection, full-body Range behavior and cleanup. Stream
   payloads with bounded buffers; cap total attempt bytes, request count,
   concurrent connections and receipt bytes. The proposed 512 MiB metadata,
   512 MiB archives and 1.5 GiB media ceilings do not authorize holding those
   bodies in RAM. Account for retained rounds, duplicate ISO copies and guest
   expanded indexes in the existing resource checks.
3. Preserve the bounded native update/download failures, including corrupt
   signature, same-length index/archive damage and missing required payload.
   Assert ordinary failure and unchanged installed state. Existing valid
   indexes/caches must not let the fixture exercise only a fallback success.
   No artificial crash, clock manipulation or newly signed expiry fixture is
   needed. Record an unavailable expiry fixture honestly.
4. Demonstrate one actual authenticated complete update, a complete SHA-256
   resolver manifest, native archive acquisition, measured state effects and
   successful cleanup before proposing the real Atlas transaction. The
   three-round limit is a stop bound, not a prediction of success. Package
   contention preserves the attempt; no automatic package process is killed.

Verdict: Ship this conditional design. No native package action, cache helper
execution or tuple promotion is approved by this review.

Not checked: actual guest baseline, installed-version state effects, concrete
helper/fetcher implementation and tests, archive sizes, real cache reuse, or
Git lifecycle/native-policy acceptance. Those remain separate evidence gates.
