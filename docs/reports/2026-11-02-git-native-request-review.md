# Native APT request capture: independent scoped review

What this change does: prepares one fresh isolated Ubuntu 24.04 guest and captures
the native `apt-get --print-uris update` request list. It compares fresh package,
source, trust, configuration, history and cache fingerprints with the accepted
baseline and again after the command. It does not fetch or authenticate metadata,
start a listener, install Git or run an Atlas lifecycle action.

**Scoped verdict: PASS; no unresolved findings.** Root may accept the request-only
execution sequence in `host-draft/CACHE-REQUESTS.md`. This is candidate code
acceptance, not proof of a native result or distro qualification. Expected load:
one operator, one owned guest, one native request attempt.

Reviewed the complete new adapter/helper, the cleanup controller delta against
the accepted baseline controller, source and gate consumers, focused tests and
runbook. Reused earlier media, fixture, baseline and serial-boundary reviews.
The final pre-request addition reuses the existing normal-console idle proof
before sending sudo or the native command. Failure preserves its transcript and
`command_sent=false`. The snapshot does not reserve against future timers;
fresh post-command fingerprints remain necessary.

The connected path retains no NIC or host writable shares, private host session
state, normal PAM login followed by native sudo, unchanged source/trust/default
APT hooks, and the original resource floors. Hook jobs are observed without
stopping or disabling them. Source-bound gates precede dispatch. The static-cache
module is loaded solely for URL validation; its listener is not started.

Review findings fixed before this verdict:

1. Post-command observation errors could discard already captured native output.
   The helper now returns a held partial record. Invalid UTF-8 retains raw bytes,
   counts, hashes and terminal status; oversized JSON exports retained command
   bytes as base64 and explicitly summarizes omitted observations. Neither path
   can report successful preparation.
2. Cleanup required request success and therefore rejected a known terminal
   failure. It now accepts a structured terminal result bound to the same guest,
   token and four source hashes, with the root gate binding the exact request
   receipt. Fresh idle and native-hook checks still precede one graceful ACPI
   request. Missing frames, unknown terminality, preflight/context failures and
   missing structured results are not covered by this cleanup eligibility.

Independent file hashing verified all 16 connected freeze entries, all 12 helper
freeze entries and all seven dependency pins, with no mismatch:

| Binding | SHA-256 |
| --- | --- |
| `host-draft/cache-requests-freeze-v1.json` | `0130b23e1161209dba82156730fd7d9dfba9e8de670b474b15c84db9b6037041` |
| `host-draft/cache_requests.py` | `048a9a6439fac6fed1ac080800a363f3ee4a7d8c7edfef2a375b2c4dc3113ed1` |
| `host-draft/control-cache.py` | `48340f86a5cec6053688362faaa285f2abdc77012480a0218b8fcea15b091a2b` |
| `host-draft/cache-request-pins.json` | `3ddc268417c6d0c6341bbb6c2aa7f1ef84646f4788e2018fde56de46ba716123` |
| `cache-draft/prep-requests-freeze-v1.json` | `5c4d49e1c11379f467b28653e891691fcb2d92737fc033b4ecbd52f1fe33fd29` |
| `cache-draft/cache_prep.py` | `8bbe014151ddd76d17cb5c83b2101ebb39c4eb824507947ea270bbf154cc5a76` |

Paths above are relative to ignored
`.local/state/atlas/git-native-policy-20261031/`. Read saved helper ten-test PASS
and controller focused runs, including the new preflight RED followed by three
affected cases passing. Inspected assertions for exact argv, actual saved baseline
projection, output preservation, wrong gates, zero native sends after refused
preflight, terminal failures and cleanup refusal on unknown results. Tests use
substituted native/serial boundaries; isolated ordinary-exit Python children test
stream draining and encoding. This reviewer did not rerun tests or contact a VM.

Applied Ponytail and the installed gstack review critical/informational checklist.
The subsequently invoked Karpathy guidelines reinforce this bounded scope:
reuse accepted checks, repair concrete failures and leave later stages separate.
The genuine spawned preamble used private `/tmp/atlas-gstack-cache-review` state;
telemetry, artifact sync, updates and outside-provider review were off. Its Bun
minimum warning was retained; no installation or global setting changed. Full
gstack pre-landing workflow is **INCOMPLETE**: no whole-branch gate certification,
exploratory runtime QA, nested adversarial pass, remote review or release gate is
claimed. Ignored harness files are bound by the explicit hashes above, not an
invented gstack candidate receipt. Unrelated `.superpowers` content was excluded.

Not checked: actual native output, metadata conversion/acquisition, cache media,
loopback APT compatibility, authenticated update, resolver/download-only/cache
reuse, Git lifecycle or native-policy qualification. Those remain following
stages; the converter is not a prerequisite for this request-only slice.

## Following converter review

The separate host-local converter candidate is **PASS; no findings**. Reviewed
`cache-draft/convert_requests.py`, its six fixture groups and `CONVERSION.md`
against the unchanged acquisition validator/writer contract. All 11 entries in
`conversion-freeze-v1.json` independently match; freeze SHA-256 is
`54f9a5f55050d176d6d70d563c5946cdb0292689a90eab9713ce47f1251736ef`,
converter SHA-256 is
`8eb893c5e577af0e5acc4d97d0b22bbb43d8e031af1ca3d045a5db6ca91fa369`.

Explicit receipt/caps hashes, matching console/native/end frames, prepared guest
identity and frozen helper pins precede exclusive output creation. Caps must
cover the exact native URL set and satisfy the existing positive per-file,
512-MiB aggregate and 256-request bounds. The metadata plan binds fresh guest
snapshot/source/raw-stdout evidence; expected size and digest remain null even
when discovery reports a strong digest. Conversion invokes no native command,
listener or network operation and does not authorize acquisition.

Read the saved six-test PASS, including damaged provenance/streams, invalid caps
and preserved existing output. No tests or conversion were run by this reviewer.
Actual receipt, caps and resulting plan still require review before acquisition.
The same scoped gstack/Ponytail/Karpathy method and full-workflow limitations
apply. No additional durable learning arose from this small conversion review.

## Actual transport failure: v1 request path held

The first live request attempt exposed a transport defect missed by the earlier
static/stub review. The saved Python diagnostic shows literal wrapper newlines
removed and statements joined (`import ...hashlibpayload=...`), causing a
line-one `SyntaxError` before the wrapper or embedded helper executed. The
matching terminal frame records exit1; no native result frame exists. Thus this
attempt did not execute the helper's native print-URIs command. Preflight passed
separately and does not establish request success.

Independently checked original request receipt SHA-256
`64b83dd6bb82cb9620bf3de2230836e749c3b441fa652051171fa67b9cef037c`
and its 129608-byte console log
`9736ac6f23035cf9a4861a3e65e41d13c8c5101d0d877361e69ff334cdc8617f`.
The earlier test directly executed the constructed Python program; it did not
exercise the observed newline-removal boundary. The v1 request path is held.
A minimal versioned whole-program compressed bootstrap and corresponding
regression require review before a same-guest retry. The helper, original
failure, completed provisioning and VM identity remain unchanged.

The versioned correction is now **scoped PASS**. Independently verified all 20
entries in `host-draft/cache-requests-freeze-v2.json` and its seven dependency
pins, with no mismatch. Freeze SHA-256:
`46a1a96bc24742d66f22a13c5e2f9860aadc7cf122d137386d542dbbb744c356`;
`cache_requests-v2.py` SHA-256:
`fe6b1c73978b47387e735404802714a61f2ea1ebd9691647fa265232a229b581`.
Read the saved regression reproducing the observed newline removal against v1,
then passing with v2 while preserving source bytes and exactly one stub helper
call. A second focused check passes original-failure binding and new cleanup
receipt routing. These are stub/static results, not native retry success.

The bootstrap reconstructs the complete program before executing it, reusing the
accepted compressed transport pattern. Dispatch is restricted to requests and
graceful cleanup, with the original failure hashes and exact existing UUID
`a3f3273c-72c9-487f-8984-982a85e7119a` required. Evidence goes to
`cache-v2-requests.json/.log`; original receipts are untouched. Recommend one
root-authorized request attempt on that same guest, retaining all context,
fingerprint, preflight and cleanup guards. No reboot, provisioning or completed
stage repetition is part of this acceptance. Converter receipt-name pairing
requires a following small adaptation before using successful v2 evidence.

## V2 result and configuration-context diagnosis

V2 transport succeeded, but the helper held before calling APT: request receipt
`390fcda034b062ee31a88a6d77c2351baf59268d814a0681f6e710d43b64897f`
matches its single native frame and log
`933007a64ff5c52b074bee49377e45e24b86ccb0de3313354c2d0df8daa2c10b`.
The terminal result is exit65, `ok:false`, with no command member. Independent
projection comparison found only `sources.apt_config_sha256` different; all
other package, source, trust, state and cache fields matched.

Two separately authorized, fixed read-only diagnostics establish the context
difference on this installed guest. The helper's DEVNULL-stdin dump, receipt
`73ea364cdf87efd3f1b646526cf9f2acc7c3e78815f4dd951e69e61e002aa65f`,
returned the exact held fingerprint. The original collector's inherited-stdin
dump, receipt
`082371b73857a7d3e7b97e35e6df1277213d5869837e0573e0e134e9d84c147e`,
returned the exact 10863 baseline bytes and hash. Both were complete, unsuppressed
and exit0. The only textual change was `binary::apt::DPkg::Lock::Timeout` from
`-1` to `120`. Nearby upstream [APT 2.8.1 source](https://raw.githubusercontent.com/Debian/apt/2.8.1/apt-private/private-cmndline.cc)
corroborates terminal-dependent initialization; Context7 returned newer source,
and exact 2.8.3 source retrieval was unavailable. The paired installed-version
observations, not nearby-version code alone, justify correcting query stdin.

Retain the full configuration comparison and the native APT command's DEVNULL
stdin. No field should be ignored or normalized. No native request has yet run.

The separate converter filename adaptation also passed scoped review: exactly
the original/v2 receipt names are allowed and each uses its paired `.log`.
All 15 entries in freeze
`fb7bf86f04b6a17882de9baefdf3dc0aa737bc66a98203962b8ddebb35b41ecd`
match; converter source is
`2e86f675aabfc8d46150fdb3e02ea236614482562cd336bbdd816b527568cdc9`.
Saved RED and two passing focused cases cover v2 pairing, original success and
unknown-name refusal. The actual held result remains ineligible for conversion.

The query correction and connected v3 controller are now **scoped PASS**.
`cache_prep-v2.py` reuses the frozen collector only for the read-only config dump,
requires its exact seven-field successful/unsuppressed/complete schema and
validates text byte count/hash. No configuration field is omitted. Native command
execution and DEVNULL stdin are unchanged. Read the three final focused helper
passes and two affected controller passes; no reviewer execution occurred.

Independently verified 17 connected entries, ten helper entries and seven pins:

- Connected freeze: `51cdb8d4ac409ab5e5393e9dd98b2dba509e0a7c63be5d2cef2cab52d76a61f1`.
- Helper freeze: `d017661fd8c716712b9012d8e5eb05c9039a829943eba148e09fe2a4ba4669f1`.
- Helper: `c4da1fb2d83766e4a7a73f2a2fa8860d3d2e52aaa67ba5d69ed795d4d0352756`.
- Adapter: `a6375841e7ab0801d341a554c51edfa10711bc626c9db60269ac2e278a237db8`.

V3 binds the exact preserved v2 hold and inherited-stdin diagnosis, uses separate
`cache-v3-requests` evidence, and retains the same guest and requests/cleanup-only
dispatch. Recommend one authorized v3 request attempt, followed by actual result
review and graceful closure. Converter v3 pairing/helper selection is a following
interface change, not evidence that any native request or acquisition succeeded.

The following converter v3 interface change is also **scoped PASS**: exactly
three lines select the reviewed v2 helper/hash and require
`cache-v3-requests.json`, retaining its paired log and every validation rule.
All 12 bindings in freeze
`e3bc6f9691824265ec50d9693ab01e042bc9019b4ca0461ef4480d244039a31f`
match; source SHA-256 is
`97c58764ae6415d2cb3d91193bd808c8b9e8e8fc32398aa6fdab55ce403e160e`.
Read the two saved focused passes for the complete v3 fixture, wrong old helper
pin and other receipt-name refusal. Actual receipt/caps acceptance and conversion
remain unperformed by this reviewer.

## Actual v3 discovery and closure accepted

**PASS for native request discovery and graceful closure only.** Independently
matched receipt
`671694cdd98cf0b3b68d94fa6b7c31178b7d0606b6988bd1615acda1b3ca7466`
to its console hash, single native frame and terminal exit0. The exact native
print-URIs command returned 8376 complete stdout bytes, no stderr, 52 distinct
URLs, no holds and identical before/after fingerprints; 284 packages remained
installed and Git remained absent. Every URI reports size0 and no digest, which
establishes neither object size nor authenticity.

The saved fresh idle proof retained only the reviewed persistent shutdown helper,
with no children/held locks and terminal apt-news/esm-cache units. Exactly one
`system_powerdown` request was acknowledged. Original supervisor receipt
`9fb670fff484ba09935433fad7e6f1b13e5690cd809b1918e712d4d03886b202`
records QEMU exit0; actual-host receipt
`6a87efce24314b70ec378e78e5c56a3c69ec504d07caa46d4b00bbb08c2bd7d8`
records session43225 exit0 and QEMU20845/supervisor20824 absent. No forced stop is
claimed or needed. All 27 checkpoint bindings match:
`ab346c4c7c25c6009d7b607ce370bd041d09ef6bc16671c6766b67612ce8107d`.
Reviewed the operator's [discovery report](2026-11-02-git-ubuntu2404-native-request-discovery.md),
SHA-256 `49d018d23a03ddf3d5b54d5ab34833a9f96ea418cafbec7348203ec84b0fc1c1`.

The actual list changes the smallest useful next acquisition plan. It contains
four InRelease anchors and 48 preliminary index URLs, including 16 binary-all
targets. No endpoint availability was tested; this review does not claim any
index returns404. Recommend an explicit first phase selecting exactly the four
observed InRelease anchors for noble, updates, backports and security, preserving
all52 original rows as evidence and marking the48 index rows deferred.

The existing all-URLs converter contract needs an explicit, separately reviewed
anchor-phase selection/cap rule; silently omitting caps would be incorrect. Then
unchanged native APT can process those anchors through the read-only media and
loopback transport and reveal required index/by-hash requests. Preserve ordinary
missing-target failures, the same anchor bytes and the existing three-round
budget. Do not parse Release files ourselves, disable index defaults or treat
an anchor-only partial update as success. Metadata authentication, completed
update, cache feasibility and Git qualification remain open.

The separate initial-anchor converter implements that contract and is **scoped
PASS**. All 14 bindings in freeze
`52145c4f709edad1421fc9ffc7ee580c87b8ddbc50fab2740909cecbf0b51c40`
match; source SHA-256 is
`5ff07925949442f0f8c929179a45897d459e6ff56883d2300b1e2996b2c6799a`.
Read the saved RED and four passing focused cases. Required phase, exact four
observed anchors and positive caps of at most4MiB each are enforced; all52 raw
and parsed rows remain, with a hashed four-selected/48-deferred selection record.
Existing receipt checks and null expected size/hash semantics are unchanged.
Actual caps and generated plan require review before fetching; this code review
performed neither conversion nor acquisition.

## Actual initial-anchor plan accepted

**PASS for the generated four-anchor plan and caps.** Independently rehashed
`plan.json` (`94cfc1a2bb613f36a554c1a80899c0fef6f13719d1b512ee24428e0a06b78641`),
`selection.json` (`38bd89925a500c76264f90a66ece17d5894aec2e7b7159c6a16720920d0b839e`)
and `conversion.json` (`de6348fd6cb4a357c7f85bbc88b15cc70ae0be1d203f3229e7958a4085c83701`)
under the private `host-draft/cache-runtime-v1/ubuntu2404-inrelease-plan-v1`
evidence directory. The plan contains exactly the four observed official
Ubuntu InRelease URLs, transported over their corresponding HTTPS URLs, with
4MiB per object and 16MiB total. Expected size and digest remain null.

The three evidence bindings match their actual files. The snapshot and sources
are exactly the successful native receipt's before-state; UUID, token, adapter,
action gate, prepared hash and receipt hash remain bound. The copied receipt and
raw stdout are byte-identical to accepted discovery evidence. Selected plus
deferred observations account for all52 rows, with exactly48 deferred and no
authentication claim. Private parent/output/bindings directories are0700 and
files0600. The operator reported preserving the earlier0755-parent refusal and
relocating into an existing private parent; no permission relaxation is needed.

Recommend the separately gated first acquisition using this exact plan and the
reviewed acquirer. This review performed only saved-file reads and hashing:
no fetch, native authentication, complete update or Git qualification is claimed.
The scoped gstack/Ponytail/Karpathy review status remains as stated above; this
is not the full milestone prelanding review.
