# SSH recovery writer phase — 2026-10-27

The internal shared destination preflight, materializer and live-state guard are implemented in `modules/core/ssh/recovery.sh`. They are not connected to `module::restore` or a CLI command in this phase. The scanner's validated source tree and `_SSH_R_*` arrays are inputs. The writer examines all destination ancestors and conflicts before mutation, refuses symlinks and differing or unsafe-mode files, writes absent files exclusively with the manifest last, and checks rollback against the device and inode of each created path. Existing files are never chmodded. The live guard checks the explicitly supplied roots and runs in a subshell to preserve the recovery arrays.

Test-first evidence: the initialized writer harness initially reported four failures for the missing interfaces (`/tmp/atlas-writer-red.log`). The subsequent focused run reported all ten writer cases passing, including conflicts, repeated restore, missing managed key, symlink parent, mkdir/copy/chmod failure, failed cleanup, replacement identity, and unsafe private mode. Fixtures use disposable synthetic keys under `/dev/shm`; no live SSH keys are accessed.

Commands run:

```bash
bash -n modules/core/ssh/recovery.sh tests/test_ssh_recovery_writer.sh
bash -c 'set -uo pipefail; export ATLAS_ROOT="$PWD" ATLAS_STATE_DIR="$PWD/.local/state/atlas" ATLAS_MODULES_DIR="$PWD/modules"; source tests/lib/assert.sh; total_fail=0; for t in tests/test_ssh_recovery_archive.sh tests/test_ssh_recovery_writer.sh; do ATLAS_TESTS_PASS=0; ATLAS_TESTS_FAIL=0; source "$t"; total_fail=$((total_fail + ATLAS_TESTS_FAIL)); done; exit "$((total_fail > 0))"'
git diff --check
```

All commands passed at this phase. The archive test also passed its producer, parser, raw-header and boundary cases. This is not a complete RFC-0038 implementation or a real Fedora recovery rehearsal. Integration, full failure matrix, independent review and full-suite validation remain outstanding. Filesystem-wide atomicity and protection against a hostile same-UID process racing every operation are not claimed.

Independent review identified directory trust and overly strict public-file modes. Regression tests first failed for a safe existing `600` public file, an unsafe `.ssh` directory, and a writable non-sticky ancestor. The revised writer checks ancestor ownership and permissions, permits trusted sticky shared ancestors, refuses writable module directories even with sticky bit, and accepts safe existing owner-readable non-executable public/config files without changing their mode. Private keys and manifests remain `600`. A late manifest-write failure now tests rollback of created keys while preserving an existing identical known_hosts. The focused archive and writer harness then passed all 15 writer assertions and the archive suite; Bash syntax and `git diff --check` passed again. Re-review remains pending.
