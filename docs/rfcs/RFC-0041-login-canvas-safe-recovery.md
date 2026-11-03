# RFC-0041: Login-canvas system-copy ownership and resumable recovery

Status: Proposed

Date: 2026-11-03

Amends: RFC-0036 §§3–4 (login-canvas deployment and recovery)

Reuses: RFC-0029 (activation lifecycle), RFC-0030 §5.3 (per-key recovery)

## 1. Problem and scope

Login-canvas currently copies its installed user image to
`/usr/share/backgrounds/atlas/atlas-login-canvas.png` before checking active
settings for drift. It neither records creation of that privileged copy nor
checks ownership before overwriting or deleting it. The existing activation
record proves only that Atlas borrowed two configuration keys. It does not
prove that Atlas created a file at the system destination.

Deactivation also restores two keys through separate writes but accepts only
the all-Atlas or all-prior pair on retry. If restoring the plugin succeeds and
restoring the image fails, the next invocation refuses its own partial restore.
RFC-0030 already addresses this case for fonts; RFC-0036's explicit pairwise
rule needs amendment before applying that behavior here.

This proposal changes only desktop/login-canvas. It adds no engine branch,
global ownership service, dependency, platform declaration, authentication
change or live-session operation. Install/update/remove continue to manage
only the user-scope asset under their existing installation marker. Activation
continues to affect the next login screen.

The independent Phase A repair checks reads, representability, config access
and the user asset under the existing contract. It does not depend on accepting
this RFC. Main audit findings 7 and 11 remain open until this proposal is
accepted, implemented and validated.

## 2. Ownership and compatibility rules

1. Existing schema-1 records are configuration escrow only. They never authorize
   overwriting, adopting or deleting any system image, even byte-identical ones.
2. A new system-copy claim requires successful creation at a previously absent
   destination, followed by successful publication of an explicit ownership
   record. Existence, equality with the shipped asset, installed tools, an
   installed marker and an active/activating state are not creation evidence.
3. The new record binds the exact deployed absolute path and content digest.
   Later source releases do not invalidate the parser or change that binding.
   Content checks occur before mutations, not as parser-side release matching.
4. Directory ancestors remain outside ownership. Do not chmod, recursively
   delete or adopt a pre-existing directory. The module may create missing
   directories with the needed traversal permission but retains them afterward.
5. Do not follow system-target or controlled system-directory symlinks. Reject
   inaccessible ancestors, non-directories, non-regular targets and broken
   links before ownership or configuration changes. A privileged failed probe
   is not proof of absence.
6. A file changed away from recorded content or regular-file type is preserved. Report
   the conflict and retain recovery evidence. No automatic import or legacy
   migration can authorize deletion of that file.
   This path-and-digest record does not detect replacement with identical bytes;
   it promises content/type drift detection, not inode identity continuity.
7. The intended workload is one operator running one lifecycle action at a
   time, with no simultaneous administrator replacement of paths. No-clobber
   creation is still required. This is not a race-resistant filesystem
   transaction against concurrent privileged adversaries.

## 3. New activation record

Keep the existing activation-file location and write atomically at mode 600 in
a mode-700 state directory. New activations use:

```text
schema=2
state=activating | active | inactive
prior_plugin=<nonempty single-line prior or __ATLAS_ABSENT__>
prior_image=<nonempty single-line prior or __ATLAS_ABSENT__>
system_path=/usr/share/backgrounds/atlas/atlas-login-canvas.png
copy=unowned | owned
system_sha256=<64 lowercase hexadecimal digits>
```

Allowed combinations:

| State | Required fields | Forbidden fields |
|---|---|---|
| inactive | schema, state | both priors, system_path, copy, system_sha256 |
| activating, copy=unowned | schema, state, both priors, system_path, copy | system_sha256 |
| activating or active, copy=owned | schema, state, both priors, system_path, copy, system_sha256 | none |

`copy=unowned` preserves the original settings while preparation is incomplete;
it explicitly does not grant file ownership. `state=active,copy=unowned` is
invalid. Reject unknown/duplicate fields, unsupported schemas/states, missing
fields and invalid combinations. No code evaluation or sourcing the record.
Reject control characters in paths and values rather than inventing an encoding.
The recorded path must equal the fixed production target above, byte-for-byte.
Reject every other value, including absolute paths to existing files with a
matching digest. This user-editable record cannot grant privilege over arbitrary
paths such as `/etc/passwd`. Also reject a schema-2 prior image that normalizes
to the fixed target: fresh activation refuses that prior, so the saved combination
is impossible and cannot authorize deleting its own restored image. Schema-1
records keep their existing recognized shape and are loaded as legacy escrow.

Absent keys still use the existing sentinel. A checked confirming read with a
different default distinguishes true absence from a literal sentinel value;
literal sentinel, empty and CR/LF-containing values are refused before mutation.
This does not make existing ambiguous legacy records retrospectively knowable.

Phase B removes the undocumented `ATLAS_LOGIN_CANVAS_SYSTEM_ASSET` environment
override. Production deployment and cleanup always use the fixed target, and
the parser accepts only that path. Tests override a module-local path helper
after sourcing it to keep fixture operations private; production provides no
environment-selected privileged destination. Changing the old environment
variable must have no effect on production behavior. Phase A retains current
behavior because this change belongs to the proposed ownership contract.

## 4. Activation and deployment

### 4.1 Read-only preflight

Require a healthy installed user asset, both KConfig tools and usable privilege.
Check config-file access through the same privileged identity as KConfig.
Capture both values with checked status and lossless line validation. Check
activation state and classify both current settings before any copy or settings
write. Existing borrowed settings must each equal their recorded prior or the
Atlas setting; a third value refuses the complete operation, including under
`state=activating`.

For new/cleanly inactive activation, refuse any existing system target, including
an equal file. Verify target-parent traversal before declaring it absent. Also
refuse activation when the prior image already names the selected system path
(with or without `file://`). Creating an image there would change the prior's
meaning, and deleting it on deactivation would break the restored selection.
The operator must resolve that pre-existing selection deliberately first.

For schema-1 active/activating state, `activate` refuses and points to legacy
configuration recovery (§6). It cannot upgrade missing provenance automatically.

### 4.2 New copy and write-once priors

1. Capture priors only from absent/inactive state. Atomically write schema 2,
   `state=activating,copy=unowned`, both priors and the selected system path.
   Reuse existing schema-2 priors unchanged on retry.
2. Create an exclusive, same-directory privileged temporary regular file. Stage
   the verified user asset into it, verify bytes and apply mode 0644. Do not copy
   directly over the final pathname. Remove only this invocation's temporary
   file on a known ordinary failure; failed cleanup is reported.
3. Publish the staged regular file to the absent destination without overwrite.
   An exclusive hard-link publication followed by removal of the staging name is
   one coreutils implementation; an existing file must make publication fail,
   never silently succeed or replace it. Tests must exercise this conflict.
4. After publication succeeds, atomically write `copy=owned` and the deployed
   digest while retaining state and priors. Only this successfully published
   record authorizes later copy cleanup.
5. Apply the Atlas plugin and recorded image URL, then write `state=active` with
   unchanged priors/path/digest. Check both writes and the marker publication.

If step 3 succeeds and step 4 fails, the already-published file is deliberately
left without an ownership claim. Return failure, retain the unowned escrow and
report its exact path. A retry refuses the existing file, even if its bytes
match. The operator can inspect and move that file aside, then retry. Never tell
the operator that deleting the escrow is necessary to retain their original
settings. This conservative manual orphan recovery avoids claiming that a
pre-publication intent proves later creation.

Before publication, an abrupt interruption may leave a uniquely named temporary
file. It is not discovered or deleted by wildcard cleanup later. Report known
leftovers when possible; cleanup after an abrupt stop is manual. No settings
have been switched before an owned-copy record exists.

### 4.3 Existing owned copy and source releases

The smallest proposed policy keeps a system copy immutable for one activation.
Check the staged source digest against the recorded deployment digest before
any active/no-op or existing-copy reuse shortcut. A changed release follows the
explicit recovery sequence below even when the old system copy is still healthy.
If the target is present, regular and matches its recorded digest, reuse it.
If absent, recreate it with exclusive publication only when the healthy staged
user asset also matches the recorded digest. Refuse an existing drifted target.

If install/update supplied a new asset release with a different digest,
reactivation refuses before changing settings or files and explains the supported
sequence: deactivate to restore the old selection and remove its owned copy,
then activate the new release. Deactivation validates the old copy against its
recorded digest, not the new source, so this sequence remains available.
This avoids replacement transactions and dual old/new digest state. It is a
deliberate change from the current unconditional stale-copy replacement and
requires the maintainer decision in §9. Ordinary install/update behavior and
source-upgrade-safe installation-marker parsing remain unchanged.

An active valid copy plus both Atlas settings is a no-op. A partial activation
or restore can be driven back toward Atlas using the same saved priors, after
both settings and the copy pass preflight. Never record current Atlas values as
new priors during a retry.

## 5. Per-key deactivation and cleanup

Absent/inactive state remains a no-op. No installed user asset is required for
recovery. Read and validate both current keys before changing either. Classify
each independently, with these ordered rules:

1. Exact raw equality with its recorded prior, including true absence, means
   already restored: skip this key.
2. The Atlas plugin value, or image normalized solely for comparison with the
   recorded Atlas target path, means restore the saved raw prior (or delete a
   key originally absent).
3. Anything else means drift: refuse before writing either key or deleting the
   system copy. Apply this rule to both active and activating records.

Image normalization is only for recognizing Atlas. Do not treat `/prior.png`
and `file:///prior.png` as identical saved settings. If they differ from the raw
prior and neither is Atlas, report drift; do not consume the escrow while
claiming exact restoration.

For an owned-copy record, preflight its current type/content before any config
restoration. An absent owned target is already cleaned; an existing changed or
unverifiable target refuses, preserving settings and evidence. After both keys
are restored, remove only the checked recorded target. Check removal status;
never swallow a failure. Do not remove directories. Only after successful
cleanup or confirmed absence publish clean inactive state and drop the priors.
The already-restored branch goes through the same cleanup path.

If the plugin restore succeeds and the image restore fails, leave both priors
and copy evidence intact. Retry skips the plugin and finishes the image. If
cleanup fails, retry skips both restored keys and retries cleanup. If the final
inactive write fails after cleanup, retry recognizes both priors and the missing
copy, then finalizes. Neither a missing user installation nor a newer release
blocks this old-copy recovery.

An activating unowned record can restore its borrowed settings with the same
per-key classification, but never touches an existing system image. Report any
retained image and finalize only the configuration transition. A new activation
will continue refusing that image until the operator resolves it.

## 6. Legacy recovery and disown

Schema-1 deactivation may restore both saved keys using §5's classification.
Recognize only the historical default system path as Atlas's image target;
the legacy record contains no evidence of an environment-selected custom path.
A custom current path that is not the exact prior is therefore a manual recovery
case, not guessed from the current environment or file contents.

Legacy deactivation never deletes, rewrites or chmods a system image. After
restoring configuration, publish an inactive record and report that the image
was retained because creation ownership was not recorded. Do not claim complete
system-copy cleanup. An existing image must be inspected and moved aside by the
operator before a new activation can acquire that destination.

Deleting the activation record still disowns the transition. It also removes
the only copy-ownership evidence. Any residual system file then remains unowned;
a subsequent activation refuses it, even with identical bytes. Replace the
existing test that expects disown to permit immediate reuse of the leftover
file. Document this consequence before recommending disown; do not suggest it
as the normal answer to partial restoration or a transient write error.

## 7. Validation matrix

All fixtures use private HOME, all XDG roots, GPG/runtime/temp directories and
nonexistent private D-Bus sockets. Privileged/KConfig/package/desktop adapters
are substituted; no actual host system path or desktop session is writable.
Faults are ordinary nonzero exits, never deliberate crash signals. Call hooks
conditionally as the runner does and explicitly check every assertion.

| ID | Case | Observable result |
|---|---|---|
| S1 | Unowned equal/different file, symlink/dangling link, directory/special file; inaccessible parent | No config, copy or escrow mutation |
| S2 | Fresh activation, repeat activation, ordinary deactivation | Creation recorded only after exclusive publication; repeat no-op; exact prior restoration and owned cleanup |
| S3 | Failure before publication, publication conflict, failure after publication before ownership record | Priors retained; conflict never overwritten; uncertain published orphan refused on retry |
| S4 | Either write fails during activation | Priors unchanged; valid owned copy retained; retry or deactivate recovers |
| S5 | Either key at prior, other at Atlas; independent absent keys; prior also equals Atlas | Skip exact priors, restore remaining keys, preserve absence |
| S6 | Actual first restore succeeds/second fails, then retry | Recovery finishes without misclassifying own mixed state |
| S7 | Third value in either key under active or activating | All settings/copy preserved before any mutation |
| S8 | Saved prior URL vs current equivalent different raw spelling | No false already-restored finalization |
| S9 | Already-restored keys; copy cleanup or final marker publication fails | Checked failure retains priors; retry finishes the outstanding step |
| S10 | Copy drift/type change; altered old environment override; record path `/etc/passwd` with matching known digest | No redirected or unowned delete/replace; reject non-fixed record paths; old environment knob has no production effect |
| S11 | Source update during an activation | Old parser/provenance valid; explicit deactivate/activate installs new release; no blind replacement |
| S12 | Missing owned copy with same/changed staged release | Same recorded bytes may be recreated exclusively; different bytes require explicit recovery sequence |
| S13 | Legacy schema-1 present/missing/equal/different image; custom legacy path | No ownership inference or automatic cleanup; documented config-only recovery/manual case |
| S14 | Disown with leftover image, then activation | Existing image remains unowned and conflicts |
| S15 | Prior already references intended target | Fresh activation refuses before mutation; legacy restore retains the image |
| S16 | Invalid/duplicate fields and impossible schema-2 combinations | Strict parser refuses before any privileged mutation |

Root performs tests-first RED, scoped syntax/module validation, full isolated
suite GREEN, fresh Ponytail review over connected code/tests and a scoped audit
delta. Real Fedora validation must separately demonstrate greeter readability,
native KConfig capture/restoration and both failure/retry journeys in an
isolated environment. Mocks do not qualify a distro or prove visual rendering.

## 8. Alternatives and limits

Recording only a hash is insufficient without an affirmative creation record.
Treating a legacy active marker as that record would adopt arbitrary existing
files. Recording intent before publication and treating any matching future
file as owned has the same problem. Automatically deleting a post-publication
orphan would guess across an interrupted record write. These approaches are
rejected.

A root-global ownership registry, automatically adopted system directory,
cross-module transaction manager or general encoded state format is unnecessary
for one module. Versioned per-activation image directories would also change
the public asset path and cleanup model; this proposal keeps the existing path.

The immutable-copy policy trades one explicit deactivate/activate sequence on
asset upgrades for a much smaller recovery state. If seamless replacement is
required, amend this proposal with a reviewed replacement transaction and its
interruption matrix before implementation; do not add it opportunistically.

## 9. Decisions requiring maintainer acceptance

1. Approve schema-2 per-module provenance and no automatic schema-1 ownership
   migration, including manual handling of a publication-before-record orphan.
2. Replace RFC-0036's pairwise active-state rejection with per-key recovery for
   active and activating state, using exact raw priors and both-key preflight.
3. Approve checked copy cleanup before escrow consumption; retain unowned legacy
   images and reject fresh activation when its prior names the system target.
4. Approve the minimal immutable-copy upgrade policy and required explicit
   deactivate/activate sequence when the installed release changes.
5. Approve the narrowed disown behavior: deleting provenance does not authorize
   reusing or removing the residual system image.

This document is a proposal, not acceptance or implementation evidence.
Accepted RFC-0036 is unchanged.
