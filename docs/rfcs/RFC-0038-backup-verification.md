# RFC-0038: Backup verification and isolated SSH recovery rehearsal

Status: Accepted (2026-10-27; user authorization conditional on independent reviewer PASS)

## Decision requested

Approve `atlasctl backup-verify [module...]`, the optional
`module::backup_verify` hook, and the SSH recovery design below. This changes the
platform verb and module contract. The user authorized proceeding after an
independent review passed; that review passed on 2026-10-27. RFC-0004 remains
normative except for the explicit amendments here.

## Purpose and boundaries

An encrypted file existing is insufficient evidence of recoverability. Rehearse
restoration from an immutable snapshot of that artifact, validate the resulting
ownership and bytes, and repeat the restore to prove idempotency. This proves
recovery of that snapshot; it cannot prove an older backup covers current live
state or that an off-box copy is available.

The runner remains module-agnostic and follows existing module selection,
dependency ordering, subshell isolation and summary conventions. Map the CLI
spelling `backup-verify` to `backup_verify`. A missing optional hook is skipped.
Approve `__SKIP__` as a generic, exact stdout control token for an optional hook
that has nothing to verify and returns zero; user output remains on `log::*`.
Do not change the existing missing-hook behavior of other verbs incidentally.
A hook failure uses the existing module-failure summary and exit 4; usage
errors use exit 2. An all-skipped run succeeds but reports zero verified modules.

SSH is the first implementation. No installation, package transaction, network
probe, upload, SSH connection, GitHub registration or ownership adoption occurs.
No real user key is used in development fixtures. The operation preserves live
key, manifest, configuration and artifact contents and modes; filesystem access
times may change. Existing CLI logging can append nonsecret operational logs.

## SSH state and result semantics

| Situation | Result |
| --- | --- |
| No ownership manifest and no artifact | Skip; never-installed state is valid. |
| Valid ownership manifest with no restorable key records and no artifact | Skip; report no restorable state. |
| Malformed, unreadable or symlink live manifest | Fail with repair guidance; never reinterpret as absent. |
| Live managed restorable state but no artifact | Fail; report the missing backup and how to create one. |
| Artifact exists without live state | Verify as disaster-recovery input; artifact presence grants no live ownership. |
| Artifact exists and live state is divergent or newer | Verify the artifact independently; warn that success does not establish current-state coverage. |
| Artifact is symlink, nonregular, empty, unreadable or unsafe | Fail without modifying it. |
| Artifact is corrupt, cannot decrypt or cannot restore safely | Fail without modifying live state. |

Parse a present live manifest structurally before classifying state; distinguish
structural invalidity from a structurally valid manifest whose recorded bytes
no longer match live files. Rehearsal may succeed in the latter case because it
does not write live destinations. Ordinary `restore` will enforce refusal of live
divergence through the proposed guard; `backup` already refuses divergence. Report current-state coverage
only if a separate complete comparison establishes it; default success wording
is “artifact recovery rehearsal passed,” with an explicit coverage limitation.

## Snapshot, staging and secrets

Open a validated regular artifact and create a private ciphertext snapshot
before decryption. Reject symlinks and check the open descriptor's file type,
identity and metadata against the validated source. Copy from that descriptor,
check copy completion and reject observed changes during capture. All subsequent
checks consume that exact snapshot, never reopen the published path. Concurrent
Atlas backup uses unique candidates and atomic publication under RFC-0004;
replacement after opening must not mix two artifact generations. Tests must
prove descriptor-based copying under replacement. This is not a defense against
a malicious same-UID process able to race every check or rewrite an open inode;
such a process can also read staging. Unexplained changes fail closed, and full
decryption/integrity validation remains mandatory for the resulting snapshot.

Create a unique mode-700 staging root on a verified tmpfs, normally `/dev/shm`,
with restrictive umask. A configured `ATLAS_SSH_STAGING_DIR` must also resolve
to tmpfs for this verb; unavailable, full, unverifiable or disk-backed staging
fails before decryption. There is no disk fallback for this new rehearsal.
This is stricter than existing restore staging and does not silently change
that workflow. Proposed conservative limits are 32 MiB ciphertext, 32 MiB
decrypted tar, 256 members, 32 key records, 1 MiB per private key, 64 KiB per
public key, and 1 MiB each for manifest and known_hosts. Stop bounded decryption
at the tar limit, reject oversized member headers before extraction and enforce
aggregate limits while extracting; never merely check size after unlimited
output. These intentionally conservative limits are reviewed here, with boundary
fixtures required before implementation; oversized existing artifacts receive
explicit manual recovery guidance rather than silent truncation.

Plaintext archive and restored key files exist temporarily inside this private
tmpfs. Do not claim “no plaintext files” or “never reaches disk”: tmpfs may be
swapped and SIGKILL or system failure can prevent cleanup. Do not alter host
swap/security settings. Remove staging immediately on every normal exit path,
check removal, and fail if cleanup fails. A module-scope trap is a checked safety
net for interruption and failure, not a substitute for immediate cleanup.

Use `env::get_secret ATLAS_BACKUP_PASSPHRASE` directly into a secret file
descriptor. Never capture, log, persist or pass the passphrase in argv, including
under caller xtrace. Use isolated private GPG homes and agent/cache lifecycles
for the successful decrypt and independent empty-passphrase probe, so
cached credentials cannot make a negative probe appear to succeed. Never touch
the user's GPG home or kill the user's agent. Check process termination and
cleanup. Wrong-passphrase probes belong to fixture tests, not production secret
generation. No new runtime framework or parser dependency is proposed.

## One validator and one materializer

Refactor SSH-local helpers so ordinary restore and rehearsal share archive
validation, manifest validation, destination conflict preflight and materialization.
Pass explicit archive, home root and config root arguments; never reassign
`HOME` to redirect restore. Public `module::restore` supplies live roots and its
live-divergence guard; `module::backup_verify` supplies new empty roots beneath
the private tmpfs. The runner never calls private SSH functions.

Proposed private interfaces are `_ssh_archive_validate <tar> <extract-root>`,
`_ssh_manifest_parse <manifest> <source-home>`,
`_ssh_restore_preflight <source-root> <home-root> <config-root>`, and
`_ssh_restore_materialize <source-root> <home-root> <config-root>`. Validation
produces only checked module-local arrays; materialization rechecks destination
assumptions before exclusive creation. Callers explicitly propagate failures.

Before extraction, enumerate every member with a fail-closed listing that checks
both names and types without losing errors through process substitution. Define
and test an unambiguous listing format and locale. Permit regular files and only
the necessary directory ancestors; reject symlinks, hardlinks, devices, FIFOs,
sockets, unexpected metadata records and unsupported archive extensions.
Reject absolute paths, traversal components, controls, whitespace, globs,
noncanonical aliases, duplicate normalized names, file/directory collisions,
unsafe directory entries, unexpected members and repeated members. Directories
are validated as strictly as files, including apparently empty directories.
Support the existing GNU tar producer's ordinary ustar/GNU regular-file and
directory headers, including a single leading `./`, a root `./` directory and
one trailing slash for directories. Normalize only those forms before duplicate
checks; root may appear once, and `home/`, `home/.ssh/`, `config/`, `config/ssh/`
are the only other directory entries. Reject interior `.` components, repeated
slashes, extension headers (including pax and GNU longname/longlink), sparse
members and all other aliases. Existing bounded short SSH paths need none of
those extensions. Pin `LC_ALL=C` and test exact GNU tar listing behavior and
escaped-name rejection; do not split a human listing on guessed whitespace.
Ordinary tar listings can hide PAX and GNU extension headers. Before extraction,
scan bounded raw tar headers using existing GNU utilities and reject extension
headers even when their resulting filenames look benign. Include benign PAX and
GNU longname fixtures that a normal listing would otherwise conceal.

The allowlist is `config/ssh/manifest`, optional `config/ssh/known_hosts`, and
`home/.ssh/<basename>` plus its `.pub` for each approved manifest key. Only
their exact directory ancestors are permitted. Initially extract only the
already bounded allowlisted manifest into private staging, parse it, derive
the exact complete member set, and reject extra or missing members before
extracting keys. No archive destination writes occur outside private staging.

The shared parser enforces the recognized header before records, exact field
counts, generated/imported origins, valid SHA256 fingerprints, exactly 64
lowercase hex hash characters, permitted octal modes, direct `.ssh` key paths,
no path/companion collisions, duplicate paths or duplicate/orphan GitHub records.
GitHub references may precede subsequently imported key records; resolve them
against the complete key set, preserving the producer's append-oriented order.
The private-key record mode must be `600`, matching current healthy-state
`verify`; other octal modes are structurally recognized but rejected as unsafe
for this recovery operation. Restore creates public keys and known_hosts at
`644`, the manifest at `600`, and new SSH/config directories at `700`. Archived
public/config modes are not trusted as restoration instructions: the shared
writer uses those fixed modes, as the existing restore does. Require archived
private-key mode `600` and agreement with its record. Current backup can capture
an imported key with an unhealthy recorded mode; such an artifact is not
promised compatible merely because the old producer emitted it. Report the
specific unsafe mode and manual recovery guidance without modifying live state.
Strip trailing CR consistently; reject unknown records and malformed headers.
Require regular nonsymlink private/public files; bind private bytes by hash and
public identity by fingerprint, and check file modes and the supported key
format. Hash plus public fingerprint proves consistency with the archived
manifest, not that an encrypted private key truly pairs with its public sibling
or that the user remembers the private-key passphrase. This command does not
request that separate secret and does not claim full cryptographic key usability
or successful SSH authentication. Do not obtain a private-key fingerprint by reading a sibling public
file and mistake that for private-byte validation. Archived GitHub records are
historical data, never permission to contact GitHub.

Complete validation and scan every destination and ancestor for conflicts before
writing anything. Existing symlinks, unsafe parents, nonregular destinations or
different bytes are conflicts. Keep the existing refusal of conflicting live
files; never chmod or replace identical preexisting user files. An explicit
ordinary restore is consent to re-establish archived ownership when the live
manifest is absent, including byte-identical archived key files, as RFC-0004
defines. This is not inference from mere file existence: validated artifact
records and the requested restore authorize it. A present live manifest remains
subject to divergence and conflict refusal. Rehearsal never establishes live
ownership. Create
only absent approved files with restrictive creation modes, establish the
manifest last, and explicitly check every mutation. A failed write is reported
as incomplete; clean only files created by this invocation, never user data.
Do not promise filesystem-wide atomicity. A retry must remain safe.

For rehearsal, actually invoke the shared writer into empty private roots;
listing or comparing an archive alone is insufficient. Validate all restored
bytes, fingerprints, modes and ownership records, then invoke the same writer
again and assert no changed contents, modes or created files. Prove the live
roots and published ciphertext remain unchanged throughout.

## Observed implementation gaps and required tightening

Source inspection of `_ssh_restore_impl` shows that its archived parser skips
unknown records and comments without requiring the manifest header. Its member
name loop ignores directory entries, permits a broader `home/`/`config/` set,
and does not reject duplicate members. It also lacks the live-divergence
preflight promised by `docs/conventions.md`. These are observed source gaps,
not claims of an executed exploit. Tighten them through the shared validator
and restore preflight with regression tests before exposing rehearsal as proof
of ordinary restore safety. Retain existing whole-selection conflict refusal.
This proposal must not bless the weaker parser as the recovery contract.

## Validation matrix and delivery order

1. Accept the concrete architecture and hook/skip amendments first. Record
   the proposed archive limits, parser grammar and supported artifact compatibility
   in the acceptance record. Existing bounded RFC-0004 artifacts with healthy
   private-key modes and the strict supported grammar remain readable;
   previously accepted malformed artifacts fail with recovery guidance.
2. Add failing pure-Bash tests under actual runner conditional semantics for
   dispatch, selection, missing hooks, skips, mixed summaries and failure codes.
   Use `tests/test_runner.sh` and `tests/test_cli.sh` for generic dispatch, and
   `tests/test_ssh_backup_verify.sh` for the new hook; place shared restore
   regressions in `tests/test_ssh_restore.sh` (create these narrowly scoped files
   if absent). Include an artifact made by the unchanged production producer,
   with its `./` root and directory entries, as a compatibility fixture.
3. Use disposable generated fixture identities and real encryption to test the
   state table, correct/wrong/empty passphrases with cold isolated caches,
   corrupt/truncated ciphertext, concurrent replacement and changed snapshots.
4. Add regression fixtures for every parser and archive rejection above,
   malformed live manifest versus live divergence, parent symlinks, conflicting
   final destination, identical existing files, missing members, hash/fingerprint
   mismatch and invalid modes. Assert zero destination writes on preflight failure.
5. Test actual shared-writer rehearsal and repeated no-op, failure during each
   write, permission/resource exhaustion, tmpfs override/no-tmpfs rejection,
   interruption and failed cleanup; assert no live/artifact changes and no secret
   leakage under xtrace or process arguments. Check logs and output too.
6. Review correctness, ownership, security, privilege, shell failures, rollback
   and idempotency; run syntax checks, `git diff --check`, module validation,
   targeted tests, secret-discipline checks and the full suite. Record real Fedora
   rehearsal with synthetic fixtures, versions, commands and results. Never
   substitute user keys or mock-only evidence for that validation.
7. Update architecture, module authoring, conventions, CLI help, SSH README and
   RFC index only with the accepted implementation; deliver an engineering report
   distinguishing verified artifact recovery from current-state/off-box coverage.

## Approval questions

Approve the new verb/hook and generic skip convention, artifact-independent
rehearsal despite structurally valid live divergence, strict tmpfs-only rehearsal,
shared restore hardening and explicit destination roots? These are concrete
architecture decisions; until accepted, the recommendation is to review this
proposal and leave runtime behavior unchanged.
