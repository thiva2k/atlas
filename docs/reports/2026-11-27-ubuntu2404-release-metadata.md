# Ubuntu 24.04 release metadata fetch: actual-result review

Status: **PASS for the bounded fetch claim only.** Four Ubuntu 24.04 (`noble`)
InRelease files were fetched. Their bytes and hashes agree with every receipt,
and the run was bound to the reviewed helper, plan, gate and bindings. The
payloads are **not authenticated**. Native APT authentication and cache
integration are still pending, and no Ubuntu 24.04 support is qualified.

- Date: 2026-11-27. Reviewer: t1h (Claude, `claude-opus-5-5`). Root executed
  the fetch; this review read the artifacts only.
- Scope of review: no helper, network, VM, package or test execution. Data
  files were hashed and read, never modified.
- `E` is the private `.local/state/atlas/git-native-policy-20261031`; `C` is
  `E/host-draft/cache-runtime-v1`. All hashes are SHA-256, recomputed for this
  review.

## Inputs match the reviewed bindings

| Input | Observed | Expected |
| --- | --- | --- |
| Helper `E/cache-draft/acquire_batch-v3.py` | `ef63543a…059ab`, 15762 bytes | v3 review, gate, `started.json` |
| Diff against v1 `acquire_batch.py` (`d22c7780…`) | one line, `:165` DNS bound `<= 16` → `<= 32` | v3 review |
| Transport `static_cache.py` | `c01bef58…6083` | helper `TRANSPORT_SHA`, `started.json` |
| Plan `…/ubuntu2404-inrelease-plan-v1/plan.json` | `94cfc1a2…78641` | gate, argv, `started.json`, `complete.json` |
| Plan copy `fetch-v2/input-plan.json` | byte-identical to the plan | — |
| Bindings `baseline.json` | `e9f68f9d…b8` | `started.json` |
| Bindings `native-requests.txt` | `79f17804…13c` | `started.json` |
| Bindings `source-inventory.json` | `dbf0657f…37b` | `started.json` |
| Gate `E/host-draft/execution-gates/initial-inrelease-fetch-v2.json` | `4c2f9670…8dd1`, mode 0600 | exact six-field contract |
| Environment `C/initial-inrelease-fetch-env.json` | `c1057f16…a9c6` | prior launch's private environment |

The gate holds exactly `schema`, `action: "acquire-apt-batch"`, the helper and
plan hashes, and absolute `bindings_dir` and `destination` paths. Those paths
equal the launch argv. The gate directory and `C` are mode 0700.

## Launch, exit and receipts

- **Launch** `C/initial-inrelease-fetch-v2-launch.json`: `python3 -I` with
  the v3 helper, plan, plan hash, bindings, the new `fetch-v2` destination and
  the v2 gate. It started at 2026-11-27 11:08:39 UTC.
- **Exit:** `0`. stdout and stderr are both empty. The exit file and
  `complete.json` were written at 11:08:58 UTC.
- **`started.json`:** `kind: metadata`,
  `input_authority: unauthenticated-metadata`,
  `native_authentication_performed: false`.
- **`complete.json`:**
  - `requests: 4` and `total_bytes: 634275`, which equals the sum of the four
    payloads;
  - `manifest_sha256` `34168886…05de` equals the recomputed
    `media/manifest.json`;
  - `native_authentication_performed: false`;
  - `archive_hashes_match_reviewed_resolver: false`. This is expected: the
    helper sets it true only for `archives` plans.

## The four data files

Each `attempt-00N.json` request equals its `result-00N.json` request. Each
fetch used the official `https://` mapping of the planned `http://` URL, with a
4 MiB cap. The helper refuses redirects and requires certificate and hostname
verification against the host's default trust store.

| Suite | Bytes (declared = written) | SHA-256 (payload = manifest = result) | HTTP | DNS records | `Date` |
| --- | --- | --- | --- | --- | --- |
| `noble-security` | 126127 | `a3849ffa…d203` | 200 | 18 | 2026-11-27 04:37:40 UTC |
| `noble` | 255850 | `cdb2f31d…64b0` | 200 | 18 | 2024-04-25 15:10:33 UTC |
| `noble-updates` | 126125 | `10dc47ad…43c7` | 200 | 18 | 2026-11-27 06:17:14 UTC |
| `noble-backports` | 126173 | `7cab0028…eaf8` | 200 | 18 | 2026-11-27 01:09:37 UTC |

- Every payload is a PGP clear-signed message with one signature block.
- Each has `Origin: Ubuntu`, `Label: Ubuntu`, `Version: 24.04`,
  `Codename: noble`, the expected `Suite` and `Acquire-By-Hash: yes`.
- None has a `Valid-Until` field.
- Payload files are mode 0400. Receipts and the manifest are 0600. The
  destination and `media/` are 0700.
- Each lookup returned 18 records. That is within v3's bound of 32 and above
  v1's bound of 16, which is consistent with the inferred v1 cause.

## Previous failed v1 is preserved

- `C/ubuntu2404-inrelease-fetch-v1/` is still dated 2026-11-02. It holds one
  attempt, and `media/` is empty.
- Its `result-000.json` is `246cddd1…aeb7`, matching the preparation record.
- `initial-inrelease-fetch.exit` is still `65`, and its stderr is still
  `BATCH_REFUSED: ValueError`.
- The failure checkpoint is still `8902edda…fb60de`. The v1 gate is still
  `3113d057…f590`.

## Limits

- **Unauthenticated.** No InRelease signature was checked against Ubuntu's
  archive keyring. HTTPS checks the transport against the host trust store
  only. These files are not trusted metadata until native APT verifies them.
- **Metadata only.** No `Packages` indexes, archives or `.deb` files were
  fetched. No APT run, cache integration, VM or package operation took place.
- **A moving snapshot.** Three suites are dated the fetch day and will change.
  The hashes identify this capture only; they are not stable release
  references. With no `Valid-Until`, the metadata itself gives no freshness
  bound.
- **Observation, not blocking:** the helper file is mode 0644, while the other
  inputs are 0600. The gate binds its content hash, so the content is bound
  even though the mode is looser.
- **Not a qualification.** This does not qualify Ubuntu 24.04, Git on Ubuntu,
  or any distro or module tuple.

## Recommendation

Accept this capture as the input for the next step: native APT authentication
and cache integration of these four InRelease files, under its own reviewed
gate. Keep the v1 failure and these v2 artifacts read-only.
