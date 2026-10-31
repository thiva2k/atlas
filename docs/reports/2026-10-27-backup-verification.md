# SSH backup verification engineering report — 2026-10-27

Recommendation: accept the RFC-0038 implementation. The public recovery rehearsal
and ordinary restore share the reviewed archive validator and writer. Independent
implementation review returned specification PASS and quality PASS, and the root
reviewer independently confirmed the full-suite and Fedora rehearsal results.
This is an agent review, not a separate human approval. Nothing was committed or
pushed. Linux portability qualification is a separate, unfinished track.

## Implemented behavior

`atlasctl backup-verify [module...]` dispatches the optional
`module::backup_verify` hook using normal dependency ordering, selection and
subshell isolation. Missing hooks and successful exact `__SKIP__` responses count
as skipped. A failed hook remains failed even if it prints that token. An
all-skipped run succeeds with zero verified modules; hook failures return exit 4.
Other verbs retain their existing missing-hook behavior.

The SSH hook classifies a present live manifest structurally. Malformed,
unreadable, symlink or nonregular manifests fail; managed key records without an
artifact fail with backup guidance. No state and no artifact, or valid empty
ownership without an artifact, skips. Inaccessible parents fail rather than
masquerading as absent state. Unrelated writable directories or directory
symlinks do not establish ownership or prevent artifact-only recovery.
Structurally valid live divergence does not prevent an isolated rehearsal.

The hook verifies tmpfs using filesystem metadata, creates private mode-700
staging with umask 077 and refuses a disk fallback. It validates the artifact,
opens a descriptor, compares descriptor identity and metadata with the source,
copies at most 32 MiB plus one detection byte and checks the captured size and
descriptor metadata again. All later work consumes that private snapshot.
Observed source changes fail closed. An atomic replacement after capture does
not change the generation being rehearsed.

Decryption and the independent empty-passphrase probe use separate fresh GPG
homes with `--no-options`, `--no-autostart` and `--no-symkey-cache`. The passphrase
comes directly from `env::get_secret` through a descriptor. No passphrase enters
argv, a module variable or a persistent secret file. Synchronous bounded pipelines
wait for their GPG and output-reader children. No agent or dirmngr is started by
the rehearsal, and no user agent is contacted or killed. Unsupported options
fail closed rather than triggering a less isolated fallback.

Decrypted output is capped while streaming, before unlimited plaintext can reach
a file. The empty probe must return the GPG failure status together with machine
records identifying a symmetric passphrase request, missing passphrase and failed
decryption; it must release zero plaintext. An execution failure alone is not
proof of passphrase protection. Probe status output is also capped by a child
file-size limit. Plaintext staging files use mode 600.

The shared validator rejects malformed raw tar headers, extensions, unsafe
members, duplicates, unknown or malformed manifest records, missing required
files, unsafe private-key modes and inconsistent hashes or fingerprints. Its
previously reviewed 32 MiB archive, 256-member, 32-key and per-member bounds remain
in force. Ordinary restore now uses the same validator, live-divergence guard,
whole-selection destination preflight and materializer. It also uses the bounded
descriptor snapshot and isolated decryption helper while preserving its existing
staging selection and explicit disk warning.

The rehearsal invokes the actual shared writer into empty private roots, checks
restored bytes, fingerprints, ownership records and fixed modes, then invokes it
again. Byte and metadata inventories include inode identities and timestamps, so
replacement with identical bytes is not mistaken for an unchanged repeat. The
writer creates the manifest last, preserves identical existing files and removes
only objects created by the failed attempt. Header-only artifacts are valid and
do not invent key state.

Immediate checked cleanup runs on success and failure, with an interruption trap
as a safety net. Cleanup failure makes the hook fail. Success is logged only
after cleanup succeeds. The shared restore wrapper likewise delays its success
message until checked cleanup completes.

## Validation evidence

The initial integration tests observed **3 passed, 25 failed** before production
integration. They reproduced permissive ordinary-restore handling of missing
headers, unknown records, repeated members, unexpected files/directories and
PAX headers, plus live divergence, unsafe parents and ignored cleanup failure.
Review regressions also demonstrated failing assertions before their fixes for
header-only recovery, probe execution failure, unmanaged parent classification,
hidden artifacts and partial plaintext from an empty probe.

Final coverage includes 44 new rehearsal cases and 13 new restore cases, the
shared archive/writer suites, mixed runner summaries, CLI dispatch, the existing
104-assertion SSH suite and secret-discipline checks. Cases cover corruption,
truncation, absent/wrong credentials, real cold probes, ciphertext and decrypted
tar limits, descriptor capture under atomic replacement, in-place mutation,
writer failures, staging/stat/allocation failures, OS file-size exhaustion,
interruption, failed cleanup, repeat idempotency and secret exposure under xtrace
and process-argument observation. The public CLI is exercised twice against an
artifact made by the unchanged production backup producer.

Observed checks:

| Check | Result |
| --- | --- |
| Changed shell-file `bash -n` checks | Passed |
| `git diff --check` | Passed |
| Module discovery, required metadata/hooks and README contract (`tests/test_modules.sh`) | Passed within the full suite |
| Existing SSH module suite | 104 passed, 0 failed |
| Combined scoped dispatch/recovery/archive/writer/secret run before the final partial-probe case | 124 passed, 0 failed |
| Final partial-probe regression | Failed before its fix; passed afterward |
| `bash tests/run.sh` | **1,345 passed, 0 failed** |
| Independent implementation review | Specification PASS; quality PASS |

Raw local outputs are `/tmp/atlas-full-phase-c-result`,
`/tmp/atlas-ssh-all-scoped-result`, `/tmp/atlas-module-ssh-result` and
`/tmp/atlas-fedora-rehearsal-evidence`. These temporary evidence files may not
survive reboot. The durable outcomes are recorded here.

The old SSH test prelude used `/tmp` for its synthetic home. This managed
environment reports `/tmp` as mode 1777 owned by UID 65534; the reviewed writer
correctly rejects that untrusted ancestor. The prelude now creates its home
under `/dev/shm` and tracks that fixture root for cleanup. Production ancestor
policy was preserved. The older symlink-archive test now removes the live
manifest so its assertion reaches archive validation rather than stopping at
the new live-divergence guard, and recognizes the shared validator's diagnostic.

## Real Fedora rehearsal

The observed system reports Fedora Linux 44, KDE Plasma edition, x86_64. Tool
versions were Bash 5.3.9, GnuPG 2.4.9, OpenSSH 10.2p1 with OpenSSL 3.5.9, and GNU
tar 1.35. `stat -f -c %T /dev/shm` returned `tmpfs`.

A dedicated child shell ran the synthetic prelude from
`tests/lib/ssh_recovery_fixture.sh`, generated a disposable Ed25519 key and
manifest, and invoked the real `module::backup` producer. It then exported the
real module directory and invoked:

```bash
bash "$ATLAS_ROOT/atlasctl" backup-verify core/ssh
bash "$ATLAS_ROOT/atlasctl" backup-verify core/ssh
```

Both public CLI runs used synthetic `HOME`, `ATLAS_CONFIG_HOME`,
`ATLAS_STATE_DIR`, `GNUPGHOME` and `ATLAS_SSH_STAGING_DIR` beneath a unique
`/dev/shm/atlas-recovery-integration.*` root. The CLI processes used the real
runner, logger, module and tools. No actual user key, user GPG home, package
transaction, SSH connection, GitHub operation or upload was used.

Both runs reported `1 ok, 0 skipped, 0 failed` and
`artifact recovery rehearsal passed`, followed by the coverage limitation.
Explicit before/after inventories proved unchanged live bytes, modes, inode
identities and modification times, unchanged published ciphertext and unchanged
fixture GPG-home contents. Normal CLI log appends were excluded from that state
comparison. Staging was empty after both invocations. The dedicated command exited
0 and printed:

```text
FEDORA_REHEARSAL_PASS: two public CLI runs; unchanged live bytes/modes/inodes/mtimes, published artifact, and fixture GPG home; staging empty
```

This is a real rehearsal on the available Fedora system under its managed
execution restrictions. The unchanged backup producer reported encryption exit
2 while its stronger read-back validation passed, matching the restricted-agent
case documented in RFC-0004. The new rehearsal's agent-free decryption succeeded.
This evidence does not represent a clean-install Fedora image or qualification
of another distribution. The repeatable public-CLI case is included in
`tests/test_ssh_backup_verify.sh`; it is sourced through the initialized harness.

## Ownership, security and remaining limits

The runner remains module-agnostic. No live adoption occurs during rehearsal.
Ordinary explicit restore can re-establish validated archived ownership only
within RFC-0004/RFC-0038 conflict and divergence rules. Preflight failure writes
no destination files; late write failure is reported and rollback is limited to
objects this attempt created. Filesystem-wide atomicity is not promised.

The operation proves recovery of the captured artifact, not current-state
coverage, off-box availability, private/public cryptographic pairing, the user's
private-key passphrase or successful SSH authentication. The private-key bytes
are checked against their recorded hash, the public identity against its
fingerprint, and supported container format and permissions are validated.

Plaintext archives and restored synthetic or user key files temporarily exist
inside private staging. Tmpfs may be swapped; no swap or security defaults are
changed. SIGKILL or system failure may prevent cleanup. The implementation does
not defend against a malicious same-UID process able to modify staging or race
every check. Oversized or unsupported artifacts fail with manual-recovery
guidance. Existing ordinary restore may still stage on disk when tmpfs is
unavailable or explicitly overridden, with its established warning.

No actual tmpfs-capacity exhaustion, power-loss or SIGKILL recovery was claimed;
bounded oversized streams, allocation failures and an OS file-size limit cover
the automated resource failure paths. Linux portability and clean-system
qualification remain separate work.

GPG option and machine-status behavior was checked with Context7 and the primary
[GnuPG option documentation](https://www.gnupg.org/documentation/manuals/gnupg/GPG-Esoteric-Options.html)
and [GnuPG status interface specification](https://github.com/gpg/gnupg/blob/master/doc/DETAILS).

## Subsequent bounded CI correction

After the SSH gate above, a separate authorized fix tightened the recursive Bash
syntax step in `.github/workflows/test.yml`. Its original `find -exec bash -n {}
\;` command could return success when an invoked syntax check failed: the
command's failure changed the find expression's result rather than the overall
find exit status. The existing entrypoint path correction was preserved.

The workflow now uses batched `-exec ... {} +` with a Bash loop that checks every
filename separately and exits on a failed `bash -n`. Find propagates a failed
batch. Filenames are passed as arguments and quoted, including spaces. No YAML
parser or runtime dependency was introduced.

`tests/test_ci.sh` extracts and executes the actual workflow step's literal run
block with CI's Bash error/pipe settings. The regression run observed **4 passed,
2 failed** against the old command: invalid nested and space-containing shell
files incorrectly succeeded. After the workflow correction, the scoped test
reported **6 passed, 0 failed**, covering existing entrypoints, a missing target,
the real repository, an invalid nested script, a valid filename with spaces and
an invalid filename with spaces. `bash -n tests/test_ci.sh` and
`git diff --check` passed. The **1,345/0** full-suite result above predates this CI
correction. Root subsequently ran the combined suite after the CI and platform
changes: `bash tests/run.sh > /tmp/atlas-final-combined-suite.log 2>&1` exited 0
with **1,391 passed, 0 failed**. Independent CI specification and quality review
passed with the six focused cases above; the platform detector also passed its
independent reviews and remains candidate-only without enabled tuples.
