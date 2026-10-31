What this change does: The guest helper serves exact manifest-bound files from
a read-only ISO through guest loopback. It supplies transport for a later native
APT preparation stage; it does not authenticate repositories or install packages.

Independent Ponytail review, 2026-10-31. **Scoped candidate PASS; no findings.**
Reviewed `cache-draft/static_cache.py` SHA-256
`c01bef581b20d96998e97b692793eef80fd5ce8adf96248a97e412af6a756083`
and the full tests/interface. All eight entries in `freeze-v1.json` match;
freeze SHA-256 is
`fb1ba7ff71042dccf9a287bafadc34f47a76fc998466a5e8bf7f8084fdf4e554`.

Exact approved HTTP URL keys map to opaque payload names. Descriptor-relative,
no-follow regular-file checks verify length and SHA-256 before a 200 response;
the same descriptor streams bounded chunks. Runtime requires normal nonroot
guest identity, the bound UUID and a safe read-only ISO mount. The TCP server
binds only guest loopback and has no upstream client, DNS lookup or CONNECT
path. Requests and receipts are bounded; invalid targets do not leak raw rejected
credentials into logs. Full-body Range responses and explicit connection close
avoid fabricated partial/cache responses.

Read eight saved passing pure/stub tests, including actual handler/startup
execution with network APIs forbidden, malformed requests, missing URLs,
same-length corruption, symlinks, receipt limits and ordinary disconnects.
No reviewer tests, listener, VM, package command or download ran.

The declared 900-second deadline is checked between requests, not during an
active transfer. Controller integration still owns bounded preparation and
stop/reap evidence. The manifest interface needs actual reviewed HTTP origins,
original URL, opaque name, size and SHA-256; neither this helper nor an early
URI list establishes repository authenticity. Native APT remains authoritative.

Verdict: Ship this frozen candidate for integration review.

Not checked: actual guest loopback/APT compatibility, native authentication,
cache reuse, media acquisition/orchestration, runtime cleanup or qualification.
This is not execution approval.
