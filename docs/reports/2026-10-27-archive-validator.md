# RFC-0038 bounded archive validator increment

Recommendation: review and integrate this private input boundary before adding
the materializer or public hook. This increment does not implement recovery
rehearsal, CLI dispatch, ciphertext snapshots, decryption or live restore.

## Contract and ownership

`modules/core/ssh/recovery.sh` is source-only and changes no existing hooks.
It relies on the SSH module's `_ssh_hash_of`, `_ssh_fp_of_pub` and `log::error`.
`_ssh_archive_validate <tar> <extract-root>` requires an immutable regular input
archive and a nonexistent extraction path underneath caller-owned private
staging. The caller must ensure trusted, nonsymlink ancestors, restrictive
staging, tmpfs policy, immutable input and checked removal on every return path.
The helper never accesses real HOME or configuration roots. Rejection can leave
the extracted manifest or already checked staging files; callers must clean up.

`_ssh_manifest_parse <manifest> <source-home>` performs complete syntax checks;
an empty source-home requests syntax only, while a nonempty explicit home also
checks key files. Checked outputs, usable only after a zero return, are parallel
module-local arrays `_SSH_R_ORIGIN`, `_SSH_R_PATH`, `_SSH_R_FP`, `_SSH_R_HASH`,
`_SSH_R_MODE`, and historical fingerprint array `_SSH_R_GH`. They never establish
live ownership and do not overwrite `_SSH_K_*` live manifest arrays.

## Implementation

The scanner reads numeric bytes using GNU od, checks every raw 512-byte header,
unsigned octal checksum and bounded offsets before extracting anything. It
permits ordinary GNU and ustar regular/directory headers only. It rejects PAX,
GNU longname/longlink, sparse and other extension types, links/devices/FIFOs,
nonzero GNU extension fields, unsupported ustar prefixes, linkname fields,
aliases, duplicates and unexpected directories. It accepts the production
producer's leading `./`, root `./` and directory trailing slashes. Two zero end
blocks and entirely zero remaining padding are required. The tail is checked
in one bounded stream instead of spawning a utility per padding block.

After the complete structural scan, bounded byte-offset dd copies only the
manifest, then its parsed records derive the exact complete file allowlist.
Only after extra/missing checks are keys copied. This deliberately does not use
GNU tar extraction: its handling of metadata extensions cannot reinterpret the
already checked names. Files use exclusive creation in private staging.

Limits: archive 32 MiB; 256 raw members; 32 key records; private key 1 MiB;
public key 64 KiB; manifest/known_hosts 1 MiB. Public/private roles derive from
manifest membership, allowing a legitimate private basename ending `.pub`.
Archived private mode must be 600. Other archive modes do not instruct restore;
staged private/manifest files are 600 and public/known_hosts files 644.

The parser requires the recognized header, exact fields, origins, canonical
SHA256 base64 fingerprints, 64 lowercase hex hash digits, mode 600, direct
`.ssh` paths and unique noncolliding key/companion names. It rejects unknown
records, duplicate headers, NUL, controls, oversized lines and orphan/duplicate
GitHub references. References resolve after all keys, so append-oriented
GitHub-before-key records work. CRLF manifests work.

Content checking binds private bytes by hash and public identity by fingerprint.
It accepts recognized OpenSSH, RSA/EC/DSA PEM and standard PKCS8 private armor,
checks matching footer, opaque base64 body and traditional PEM encryption
headers. It never decrypts private keys or captures their bodies in Bash
variables. Armor validation and recorded bindings are not proof that a private
key is decryptable, pairs with its public sibling, or can authenticate.

## Test-first evidence

Before implementation, the new test failed with `_ssh_archive_validate: command
not found` and `FAIL producer archive` (exit 1). After implementation, the
targeted test passed under `bash -u -o pipefail`, with every validator call in an
if/conditional context matching runner errexit suppression.

The synthetic compatibility fixture uses the unchanged production tar command:
`tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --dereference`.
No real user keys or filesystem roots are read. Disposable keys and extracted
plaintext live in `/dev/shm` and are removed by the fixture's exit trap.

Passing cases cover producer layout/bytes, GitHub-before-key, CRLF, exact 32 MiB
archive bound, 32 versus 33 keys, private `.pub` basename with its `.pub.pub`
companion, and a real disposable encrypted RSA PEM key. The fixture passphrase
is the public constant `synthetic-fixture-only`; it is not a user secret.
Rejections cover PAX and GNU longname hidden metadata, duplicates, symlink,
unexpected member, interior-dot alias, missing public member, unsafe private
mode, checksum corruption, truncation, trailing garbage, archive/member limits,
private hash mismatch, missing/duplicate header, invalid origin/hash/mode,
orphan/duplicate GitHub, malformed fields, companion collision, unknown record
and NUL. The 256-member cap is defensive: the strict 32-key allowlist admits
fewer distinct valid members.
An additional malformed private envelope with matching archived hash and canary
first/last lines is rejected under xtrace without leaking its canary.

Commands: `bash -n modules/core/ssh/recovery.sh tests/test_ssh_recovery_archive.sh`,
`git diff --check`, and the isolated test via `tests/lib/assert.sh`: all passed.
Executed on real Fedora Linux 44 (KDE), kernel 7.2.11-200.fc44.x86_64, using
GNU tar 1.35, Bash 5.3.9, coreutils 9.10, and OpenSSH 10.2p1. This is
real utility validation with synthetic inputs, not a completed public Fedora
recovery rehearsal. No full-suite-green claim is made: unrelated pending
CLI/runner dispatch tests from the preceding increment remain outside this
bounded task. The orchestrator owns integration review and broader validation.

## Independent review correction

The reviewer identified that an existing empty optional `known_hosts` file is
valid producer output. Added the unchanged-producer fixture first: the targeted
test returned exit 1 with `FAIL empty known_hosts producer archive`. Changed the
size check to permit zero bytes only for `config/ssh/known_hosts`; empty manifest,
private and public files remain invalid. The fixture now passes and cmp confirms
the empty file is preserved exactly.

Added a 512-byte-aligned archive with a nonzero byte at offset 10239, inside its
zero-padding tail. This rejection exercises raw zero-tail scanning, unlike the
earlier one-byte append which fails archive-size divisibility first.

Re-ran `ATLAS_ROOT=$PWD bash -u -o pipefail -c 'source tests/lib/assert.sh;
ATLAS_TESTS_PASS=0 ATLAS_TESTS_FAIL=0; source tests/test_ssh_recovery_archive.sh;
test "$ATLAS_TESTS_FAIL" = 0'`: exit 0, including both new scenarios and all
previous cases. Re-ran Bash syntax validation on both shell files and
`git diff --check`: exit 0. This correction is ready for independent re-review;
it does not claim full-suite or public-hook completion.
