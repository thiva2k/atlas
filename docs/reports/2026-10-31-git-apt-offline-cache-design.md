# Git: Ubuntu 24.04 offline APT cache design

Date: 2026-10-31. **Design only; feasibility remains untested.** Read accepted
native-policy plan/design/review and current trackers. Research used Context7
first (`/debian/apt`); its apt-offline search had no matching library, so primary
Ubuntu manuals/package metadata and upstream source supplied that comparison.
No host metadata probe, package/media download, VM/container, native package
command, installation or production edit was performed. Root owns the trackers.

## Recommendation and prerequisites

Use native APT through a **guest-only static HTTP proxy serving a read-only
ISO**, conditional on the first boot's actual repositories using HTTP. Keep
QEMU `-nic none`. Loopback is internal to the guest; no host service, forwarding,
CONNECT tunnel, guest network device or outbound fetch is added. Original
source definitions stay byte-identical, so APT itself authenticates metadata
and creates the original repository cache identities. This avoids translating
`file:` list filenames back into HTTP identities after an update.

The [Ubuntu HTTP transport manual](https://manpages.ubuntu.com/manpages/noble/man1/apt-transport-http.1.html)
documents per-host APT proxies and explains that repository authentication is
independent of HTTP transport. Its proxy handling changes where requests are
sent, not the repository URL. The proposed static server is test-harness
transport only: no replacement apt/dpkg executable or acquire-method shim.

First record the booted image's exact package database, APT version, UTC clock,
architecture/foreign architectures, source files, preferences, keyrings,
effective APT configuration and native cache inventory. Confirm Git is absent.
The Minimal 20261027 manifest and previous containers cannot substitute for
this baseline. Check guest `python3` with its standard HTTP/socket modules,
native `apt-get`, `apt-cache`, signature verifier/keyrings, ISO mount capability
and working loopback. No package prerequisite is automatically installed.

All enabled source origins must be specifically reviewed official HTTP
origins; stop on HTTPS, authentication, a nonofficial mirror, unexpected proxy
configuration, missing tools or an unsuitable clock. Do not change HTTPS to
HTTP, install a CA, bypass TLS, change signing keys or switch repositories to
make this candidate fit. The clock must reflect actual current time; never
backdate it to accept expired metadata.

## Static transport and host/guest interface

The proposed guest helper has one job: serve exact manifest entries from the
read-only ISO. It binds only `127.0.0.1` on a recorded unprivileged port (example
18080), runs without root, and accepts bounded GET/HEAD requests for exact
absolute original URLs. Each URL maps to an opaque payload filename plus length
and SHA-256. Reject duplicate URLs, credentials, fragments, malformed encodings,
path traversal, symlinks, nonregular payloads and every method including CONNECT
other than GET/HEAD. Never derive filesystem paths directly from request text.
No directory listing, DNS lookup, upstream connection or redirect is available.
An absent entry returns ordinary 404 and a bounded missing-URL record. A full
200 response with exact Content-Length is sufficient for a clean fetch; support
or safely ignore Range by returning the full body, never fabricate partial data
or a 304 hit. Retain bounded request/response receipts.

Host acquisition consumes reviewed data, not guest shell commands. Metadata
records contain original URL, explicitly approved corresponding official HTTPS
fetch URL, payload identifier, size cap and observed digest. Package records
add the expected size and SHA-256 from the authenticated guest resolver. For
example, an approved original `http://archive.ubuntu.com/ubuntu/...` request
can map to the identical path on `https://archive.ubuntu.com/ubuntu/...`; this
changes host acquisition only. No arbitrary origin substitution is allowed.
The previously specified fixed-origin/DNS/address/proxy-credential/redirect
guards still apply. Keep exact downloaded bytes and receipts on versioned media.

Native APT remains the metadata signature/hash/validity authority. Early
metadata request lists are **not authenticated manifests**. Host HTTPS and size
bounds constrain acquisition; successful native update establishes usability.
Package acquisition is allowed only after that update and a reviewed complete
resolver manifest. No custom Release/Packages parser or signature engine is
needed. The controller's serial framing carries only bounded manifests and
receipts; large payloads travel on the separately bound read-only ISO.

## Candidate preparation sequence

These are proposed guest commands, not execution results. Use a separate owned
preparation branch, normal login and native sudo. Preserve each failed attempt.
The example proxy options apply only if these exact two origins appear in the
authoritative baseline; construct a fixed option per observed approved origin.
Never modify `/etc/apt`, `/etc/hosts`, trust settings or Atlas to inject them.

1. Enumerate native update requests before fetching:

   ```sh
   sudo apt-get --print-uris update
   ```

   Save complete output/status. The
   [update implementation](https://github.com/debian/apt/blob/main/apt-private/private-update.cc)
   returns before acquisition in this mode. It can expose initial index targets,
   but it does not authenticate them or guarantee the later compression/by-hash
   requests will be identical. Acquire initial signed metadata and requested
   indexes from the reviewed official HTTPS mapping; retain the exact InRelease
   bytes as the batch anchor. Include detached Release/Release.gpg only when the
   native source actually needs them; never synthesize either.

2. Start the reviewed static helper against that ISO, then run:

   ```sh
   sudo apt-get --error-on=any \
     -o Acquire::http::Proxy::archive.ubuntu.com=http://127.0.0.1:18080 \
     -o Acquire::http::Proxy::security.ubuntu.com=http://127.0.0.1:18080 \
     update
   ```

   Leave signing, date/expiry, source selection, architectures, translations,
   recommendations and index targets at baseline defaults. APT uses original
   signed metadata and its own index verification/decompression/publication.
   Missing by-hash/compression/other required targets are ordinary preparation
   failures: export the bounded missing request set, fetch only reviewed official
   paths into a new ISO, and repeat with the **same signed metadata anchor**.
   Do not disable by-hash or optional index settings merely to force success.
   If the anchor expires or disappears upstream, preserve this attempt and
   begin a distinct fresh batch; do not mix arbitrary repository generations.

   Require exit 0, no authentication/expiry/index-fetch warning or retained-old-
   index outcome, and a complete native target inventory. Save `apt-get
   indextargets`, `apt-cache policy git`, original source/key/config hashes and
   the update log. A 404 for an attempted fallback that APT legitimately replaces
   with a verified alternative is not alone a failure, but every required final
   target must be accounted for. No hand-populated `/var/lib/apt/lists` is used.

3. With the proxy stopped and no proxy option, derive the actual transaction:

   ```sh
   sudo apt-get --simulate install -y git
   sudo apt-get -o Acquire::ForceHash=SHA256 --print-uris \
     --download-only install -y git
   ```

   Bind outputs to baseline status/source/index digests. The
   [install implementation](https://github.com/debian/apt/blob/main/apt-private/private-install.cc)
   prints queued archive requests after the native resolver builds the
   transaction. Require SHA256-labelled 64-hex digests and positive sizes;
   unsupported/weak/missing hash output is a feasibility failure, not permission
   to accept MD5. Pin package/version/architecture additions and any changes or
   removals from the simulation before downloading; unexpected changes require
   review. Preserve default recommendations and dependency resolution.

   Already cached archives may be absent from the print queue. Require a clean
   empty archive cache in the disposable preparation branch, or repeat manifest
   enumeration with `-o Dir::Cache::archives=/var/tmp/atlas-apt-plan/archives/`
   pointing to a newly created empty owned directory with native-accessible
   `partial/`. Do not clear unrelated files or use a container's dependency list.
   Inventory and recheck the unchanged package database around these commands.

4. Fetch the exact complete archive manifest through the bounded host helper;
   compare expected size/SHA-256 before writing the new ISO manifest. Restart
   the guest static server with these entries and let native APT acquire them:

   ```sh
   sudo apt-get \
     -o Acquire::http::Proxy::archive.ubuntu.com=http://127.0.0.1:18080 \
     -o Acquire::http::Proxy::security.ubuntu.com=http://127.0.0.1:18080 \
     --download-only install -y git
   ```

   This must fetch into the normal archive cache from a clean state, validate
   hashes through native acquisition and exit without dpkg installation. Record
   archive hashes and identical package database/history/auto-state. Do not
   simply copy unverified `.deb` files into their final cache names: upstream
   [archive acquisition code](https://github.com/debian/apt/blob/main/apt-pkg/acquire-item.cc)
   has a same-size final-cache fast path. A later successful install alone is
   therefore insufficient proof that manually copied archive bytes were hashed.

5. Stop and reap the helper; prove its listener absent. Recheck ordinary source,
   trust, config and resolver fingerprints, cached hashes, Git absence and
   metadata freshness. Proxy overrides were command-local, so no config needs
   restoring. No helper/proxy environment or options enter acceptance. Snapshot
   this authenticated, Git-absent state for separate clean root/nonroot roles.
   Actual Atlas acceptance must invoke its unchanged `apt-get install -y git`
   and consume these caches successfully without a NIC. The actual transaction
   is a separate cleared stage, not part of this design-only assignment.

The [APT authentication manual](https://manpages.ubuntu.com/manpages/noble/man8/apt-secure.8.html)
describes the archive-signature → index → package integrity chain. The
[configuration manual](https://manpages.ubuntu.com/manpages/noble/man5/apt.conf.5.html)
documents native date/Valid-Until checks; retain those defaults and record any
repository that supplies no Valid-Until field honestly. Do not claim native
install necessarily revalidates expiry after a long pause: rerun authenticated
update in preparation if freshness cannot be established before acceptance.

## Small feasibility gate and unresolved details

Review the static helper and host fetcher first. Then, in one disposable guest
branch, bound discovery to three metadata-media rounds, 256 distinct requests,
512 MiB downloaded metadata and 512 MiB archives, with a 1.5 GiB media ceiling
and the accepted controller's memory/free-space checks. These are proposed stop
bounds, not measured dependency sizes. Give metadata/download-only preparation
a recorded deadline and retain failures; never apply a kill deadline to a later
dpkg transaction. Concurrent automatic package jobs must be absent at each
stage; retain native services/policy and handle contention without killing them.

Before any package install, require: one real native authenticated update;
complete SHA-256 archive manifest; native download-only success; unchanged
package/status/history/auto-state; unchanged repository/key/config bytes; exact
cache hashes; and proxy/listener cleanup. Exercise corrupt signed metadata,
same-length damaged index/archive and missing payload in disposable preparation
attempts, expecting ordinary native nonzero rejection and no package mutation.
Do not simulate expired metadata by altering the system clock or re-signing it.
Keep real freshness checks enabled and report whether an expired fixture was
actually available. Native success must subsequently be proved in both normal
login privilege branches; the feasibility gate alone qualifies no tuple.

Unknowns awaiting first boot are actual source schemes/origins, cached state,
native version/options, helper runtime availability, index request completeness,
archive retention hooks, metadata lifetime and exact transaction/resources.
Upstream `main` source explains the proposed mechanism; it is not a fingerprint
or executed proof of Ubuntu's installed APT version. The feasibility gate must
verify that version's actual behavior, especially strong print hashes and cache
reuse after removal of command-local proxy settings.

`apt-offline` is not selected for this first target. Ubuntu lists
[1.8.5-1 and its prerequisites](https://packages.ubuntu.com/noble/apt-offline),
including Python/magic and less; availability cannot be assumed. Its
[upstream 1.8.5 verifier](https://github.com/rickysarraf/apt-offline/blob/v1.8.5/apt_offline_core/AptOfflineCoreLib.py)
uses its own signature/checksum synchronization logic, including
`--ignore-time-conflict`, rather than a complete native update. That alone does
not establish normal source-specific trust and Release validity checks. Adding
it would introduce bootstrap/dependency work without resolving this acceptance
gate. Likewise, a native `file:` mirror can verify signed contents but creates
different source/cache identities; unproved manual list renaming is rejected.

If the observed baseline uses HTTPS or this bounded static route cannot complete,
report the exact failed prerequisite and stop package preparation. The next
simpler transport proposal is a separately reviewed isolated external-egress
network namespace with explicit official-origin egress and blocked host/LAN
routes, allowing native HTTPS unchanged. It **changes the no-NIC boundary** and
is not authorized by this report. Unrestricted slirp, TLS/signature weakening,
direct dpkg installation and production changes remain excluded.
