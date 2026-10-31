# Git qualification harness r3: comparison prerequisite repair

Date: 2026-10-30. **Prepared for independent review; r3 runtime has not begun.**
The r2 Fedora inventory stage completed metadata/resolver work, then returned 1
because its final unchanged-package assertion invoked unavailable `cmp`. The
fresh official Fedora image lacks diffutils, a limitation already noted in the
earlier native evidence. This is a harness prerequisite defect, not a product
failure or permission to install an extra package into a fresh fixture.

The failed stage remains failed. Its raw metadata, resolver, assertion and
package/history receipts remain in
`.local/state/atlas/git-qualification-20261030-r2/roles/fedora44-inventory/`.
Actual Git absence was recorded, and the before/after package sets are identical;
no package was installed. Root separately stopped exact container
`03889e755a0f7b62791dc0698d53de9b7e421a3ef314806d18fc06e9f4be82b7` after proving the
worker terminal. Stop exit 0 and final exited inspection are preserved. This
revision author performed no container cleanup or other runtime workload.

The fix replaces all **32 harness-only `cmp -s` calls** with `qual_bytes_equal`
from `bundle/bytes-equal.sh`. The small function compares checked SHA-256 outputs
from stdin, avoiding filename escaping and preserving binary and trailing-newline
differences. It returns 0 for equal digests, 1 for mismatch and 2 for argument,
read or checksum errors. Explicit error handling works even when the caller
disables errexit through an `if`/assertion context.

The host loads only this pure function file; it does not source common.sh or
inherit its environment changes. Inside workers load the same helper. No system
command is shadowed, no diffutils package is installed, and production/candidate
files and native package invocations remain unchanged.

The authorized synthetic regression completed **12 checks, zero failures, exit
0**, with a private HOME/XDG environment and PATH containing only the real
coreutils sha256sum. The extracted old assertion reproduces `cmp: command not
found`. The new helper handles identical, empty, binary and no-final-newline files;
detects changed bytes and a final newline; handles spaces/backslashes/newlines in
filenames; and fails on missing left/right/both inputs and a directory. These
file-only checks are recorded under `bytes-regression/`; they are not real distro
qualification. No package, container, network, GUI or service action ran by this
revision author.

The separate retry directory is
`.local/state/atlas/git-qualification-20261030-r3/`, using
`atlas-git-20261030-r3-<target>-<role>` names and an r3 label. Before creating any
role, its controller requires both exact earlier failed-attempt CIDs to be
exited, then checks its own sequential ledger. No execution gate or role ledger
was inherited. Both original harnesses and all old attempt evidence remain
untouched; the new preservation records bind their frozen hashes and named
failed-stage/cleanup receipts.

| Frozen artifact | SHA-256 |
| --- | --- |
| Preserved r2 62-file harness manifest | `98de00c5b52275471b72c9e31279926daf2e3633593ab8f107ddaed4dfbfdd07` |
| r3 82-file harness manifest | `1e0ff8aa278007bc86fe450a958234d36f4a4e379f3b102be2f1cd94b084cf25` |
| r3 inside bundle manifest | `6b4d7e28fe2948ca785a68101e542563eab2448618ad5c71d1052294c5212cb9` |
| Candidate Git module, unchanged | `ffe9edba5e3ca1de2bf6eeaef36489768f6d5125072e72147b203b2954c75fc2` |

Syntax checks passed. The 11 runtime files remain bound to accepted full-git-r2,
and the candidate still differs only in four exact tuple entries. Resource,
trust, privilege, transaction and terminality boundaries are unchanged. Final r3
independent review and root acceptance are required before a retry. Root owns
plan.md, progress.md, execution and support promotion; no tuple is qualified by
this repair or by the prior failed inventory stage.
