What this change does: The host helper retrieves an explicitly reviewed APT
batch from two official HTTPS origins into exclusive bounded files. It produces
a static-media manifest while leaving repository authentication to native APT.

Independent Ponytail review, 2026-10-31. **Scoped candidate PASS; no unresolved
findings.** Current source SHA-256:
`d22c77800cd6db29e5cb84d7ff38565fcd762c9e2aaadb203d3be23e9eaf60d7`.
All 13 `acquisition-freeze-v2.json` bindings match; freeze SHA-256:
`4ae7175ea25c8246158df39106a1c2b39288666d2b3be825fda9258861d10ede`.
All nine archived v1 bindings also match their preserved original freeze.

Read the complete acquisition path, interface and tests. Typed plan/evidence
hashes and an exact private action gate precede output creation. Archives must
match the complete reviewed native resolver URL/size/SHA-256 set. Metadata is
explicitly unauthenticated. Evidence hashes bind files; root review must still
establish that their contents prove the claimed native update/resolution.

The helper validates the entire bounded DNS result set before connecting to one
numeric public address, retains the official TLS hostname/SNI with default
certificate verification, checks the actual peer and disables HTTP reconnect.
No proxy, redirect, client authentication or custom trust path is introduced.
Exact same-origin HTTPS mapping preserves the original repository path.
Response framing, byte caps and expected digests gate success. Exclusive output
and attempt/result receipts preserve partial failures; a complete manifest is
published only after every body passes. Deadline limits remain documented,
including blocking DNS/read intervals.

One review finding is resolved: zero tuple flow/scope did not reject an IPv6
address containing a textual zone. The new explicit `scope_id` check rejects it
before socket creation. Saved RED reaches the forbidden socket boundary;
four focused GREEN tests cover this refusal, ordinary IPv6, numeric IPv4/TLS
hostname binding and certificate-failure cleanup. The prior nine-test result
and archive remain intact. No reviewer test or network request was performed.

Verdict: Ship this frozen candidate for integration review, conditional on a
real reviewed native request plan and separately bound execution gate.

Not checked: actual DNS/TLS/endpoint behavior, native APT authentication,
dependency resolution, cache reuse or guest transport integration. No download,
package operation or support promotion is authorized by this report.
