# Git real qualification plan

Date: 2026-10-30. **Planning only. No container, package, test, GUI or network
workload was executed for this report. No tuple is qualified by this plan.**
The implementation is still being finalized and independently reviewed. Freeze
that reviewed source before producing executable qualification scripts.

This plan implements the [approved Git brief](2026-10-30-git-portability-brief.md)
and [design re-review](2026-10-30-git-portability-design-review.md), using the
current module/state helper and README. It also follows the
[qualification scope review](2026-10-29-qualification-scope-review.md), native
query/transaction reports, bootstrap qualification/resolver reports, and the
[incident isolation closeout](2026-10-30-test-crash-isolation-review.md).
For someone switching from Windows, the acceptance question is whether setup,
verification, repetition and recovery preserve their preferences and explain
failures without requiring package-manager knowledge.

## Entry gates and immutable inputs

1. Root closes the isolation gate; current Git implementation review has no
   blocking findings; focused tests, syntax, whitespace, module-contract checks
   and the isolated full suite pass on the final candidate source. Historical
   isolation-suite results do not validate later Git changes.
2. Stage a minimal source allowlist under ignored
   `.local/state/atlas/git-qualification-20261030/`: `atlasctl`, required
   `internal/*.sh`, and `modules/core/git/{module.sh,state.sh,config/gitconfig}`.
   Record every relative path, mode and SHA-256, the worktree revision/diff and
   the final implementation review. Include no `.git`, operator configuration,
   `.local`, `.superpowers`, keys, backups, environment files or other modules.
   This copied source needs no Git clone or bootstrap inside the target.
3. Keep `production/` and `candidate/` copies. The sole candidate source delta
   is this metadata declaration in `modules/core/git/module.sh`:

   ```bash
   MODULE_PLATFORMS=('fedora:44:x86_64:mutable' 'debian:13:x86_64:mutable' 'ubuntu:24.04:x86_64:mutable' 'ubuntu:26.04:x86_64:mutable')
   ```

   Verify the complete recursive diff and all other file hashes, not just a
   grep for that line. Production currently omits this declaration and retains
   legacy Fedora metadata behavior; it is not an empty-array artifact. Do not
   change detection, native helpers, runner hooks or production source for the
   qualification. Record candidate/production manifest hashes after author
   freeze; this plan supplies no guessed future hashes.
4. Prepare and independently review `run-host.sh`, `prepare-inside.sh`,
   `run-inside.sh`, `hook-inside.sh`, fixture files and narrowly scoped fault
   shims. Freeze their hashes and complete command lists. An execution gate
   clears these concrete artifacts, not an unspecified future harness.
5. Revalidate the pins below with local image inspection and `--pull=never`.
   A missing/mismatching image stops preparation; fetching or substituting one
   requires a separately recorded step. No floating tag is an acceptable fallback.

These pins/configuration IDs are transcribed from the
[environment evidence](2026-10-29-portability-environment.md), not newly queried:

| Tuple / short target | Official immutable image | Expected image configuration ID |
| --- | --- | --- |
| `fedora:44:x86_64:mutable` / `fedora44` | `registry.fedoraproject.org/fedora@sha256:351d714a39c16fda7f3d266c0e41b4f34b51e8dfc62f12ae83b8169d7a3c5c64` | `10c7d78e3a353d0b391bfea02b700ab152560d2967253ed3d77b0ecd3cbcc3f0` |
| `debian:13:x86_64:mutable` / `debian13` | `docker.io/library/debian@sha256:e2914ec98e08b24b4cee3cefcb9f90dfb5519f8d215a2ccf0c9a49b10b6e43de` | `e94e0ef014004824e778a450941b2d74896bd1be7ebd5b31f0465134797c38c8` |
| `ubuntu:24.04:x86_64:mutable` / `ubuntu2404` | `docker.io/library/ubuntu@sha256:78d4744ead1f5b19b04d0df558ab182a5300903900755e515b2ca4d10eb2044d` | `d9b8c34d61a9b9a3c44cab883d7d2f2619d674966ab520186f799cf32e3e0377` |
| `ubuntu:26.04:x86_64:mutable` / `ubuntu2604` | `docker.io/library/ubuntu@sha256:157dc3d6e4a3e4f2c68d12df9df9ed6e808b59af6d4c3757b432b4f519916725` | `febc1a2eec1fdaad5db7e542ce1fefaee9656b6e3a177f0c703d616e77b86a62` |

Record actual `/etc/os-release`, native architecture, platform detector output,
shared kernel and Podman version at execution. Point releases previously observed
were Debian 13.7 and Ubuntu 24.04.5/26.04.1; tuple matching uses their defined
release identities, not those display strings.

## Container and evidence boundary

There are **16 planned roles**, executed sequentially, never 16 simultaneous
containers: four metadata/resolver inventories, then root, sudo and failure
roles for each of the four targets. Finish and stop each role before starting
the next. Names are exactly
`atlas-git-20261030-<target>-{inventory,root,sudo,failure}`, with a unique run
label. Record the actual name, full container ID, image ID and creation result
before any exec/copy operation. A preexisting name is a conflict, not permission
to reuse or remove it. Retries get a separately reviewed suffix and ledger entry.

Use ordinary rootless isolation, default seccomp/label confinement, isolated
PID/IPC/UTS/network namespaces and a bounded PID limit (256). Inventory roles
can use no-new-privileges. Transaction roles must allow ordinary setuid sudo
inside their private user namespace; do not add no-new-privileges there and
then weaken some other boundary to make sudo work. No privileged mode, added
capabilities, host networking, published ports, host devices, host PID namespace,
host bind mounts, Podman socket, host HOME, `/run/user`, session sockets or
credential mounts are allowed. Do not turn off SELinux/AppArmor/seccomp.

Use copied allowlisted files, not a repository bind mount. Inspect effective
mounts/configuration before execution: automatic `mounts.conf` entries can add
mounts even without `-v`. Permit only container storage and Podman's generated
runtime files; reject unexpected host-directory/secret mounts. Do not inspect
their contents. Container root is mapped root, not permission to operate on the
host. Install preparation tools only inside the selected role and include them
in the reviewed resolver set.

Native metadata/install stages may use isolated `pasta` networking with no
port forwarding. Package repositories are the only intended network workload;
this is not a claim of a repository-only firewall. Reused sudo roles retain
that network namespace for user-file checks, but those checks perform no network
operations. No Git clone, GitHub access, SSH connection, credential helper or
GUI/session command is needed. A separate no-network role is unnecessary for
the module's config-only operations. Any unexpected network behavior stops the
affected path for review.

Inside every role, use `env -i`, a private HOME and all XDG config/data/state/cache/
runtime directories, explicit PATH, `GIT_CONFIG_GLOBAL` in that HOME,
`GIT_CONFIG_SYSTEM=/dev/null`, `GIT_CONFIG_NOSYSTEM=1`, `GIT_TERMINAL_PROMPT=0`,
`GIT_ALLOW_PROTOCOL=file`, `GIT_SSH_COMMAND=/bin/false`, and a nonexistent
`DBUS_SESSION_BUS_ADDRESS`. Do not inherit display, desktop, agent, askpass,
Git-config-count, proxy or credential variables. Use only synthetic identity
`Atlas Qualification <atlas-qualification@example.invalid>`. Runtime directories
are mode 700. The sudo matrix must run with a real nonzero container UID/GID and
owned home, not root with a different HOME; record the actual UID because Ubuntu
images already contain UID 1000. Do not adopt their preexisting account.

Limit orchestration to one active workload, with resolver download/package/disk
bounds reviewed before transactions and sufficient free storage. **Never apply
`timeout`, a cgroup killing deadline or an automatic stop to a package
transaction.** Poll tool handles without killing the job; record live handles
for root's progress tracker. Stop a keepalive only after all transactions and
workers are terminal. Unexpected resolver expansion or inadequate resources
stops the next transaction before it starts. No broad cleanup/prune command.

Persist scripts, snapshots, raw stdout/stderr, exit receipts, fixtures, assertions,
package receipts and cleanup records in the ignored directory above, with a
manifest. Copy container-only receipts out after each stage. Old `/tmp` native
and bootstrap raw artifacts are no longer available; their reports are historical
context, not new run evidence. Never reconstruct an old raw log or count an old
pass toward this matrix. Only sanitized reports belong in Git.

## Package preparation and trust

The four inventory roles refresh native metadata and resolve `git`, `sudo`
when absent, and their combined default dependency sets, without installing
packages. Fedora additionally resolves `git-core` alone for the explicitly
separate runtime fixture below. Save full name/architecture/version/origin sets,
estimates and native DB before/after receipts. The previous bootstrap bounds (91 Fedora Git packages,
55 Debian, 46 Ubuntu 24.04, 53 Ubuntu 26.04; sudo additions 0/2/2/21) are comparison
points, not authorization for changed current sets. Retain normal recommendations,
signed metadata/package checks and CA verification; add no repository or key,
disable no signature check, force no config replacement, and perform no upgrade
or removal. Stop and report any resolver's proposed upgrade/removal.

`core/git` calls the install-only native API. It does **not** refresh APT indexes.
The original fresh APT images lacked usable indexes. In each fresh APT root
role, first record the cache state and exercise the candidate once with actually
absent Git before fixture refresh. Expected behavior for that known empty-cache
state is an ordinary package failure, no installed ownership/configuration, no
leaked Atlas locks, and useful diagnostics. Save the natural backend failure;
do not conflate it with the controlled post-invoke fault below. If the image
already has usable metadata or the outcome differs, retain the result and
reassess the precondition instead of forcing the expected failure.

After that observation, metadata preparation is explicit: native strict
`apt-get --error-on=any update` on APT; normal native DNF metadata preparation
on Fedora. Establish Git absence again, then run the module's actual install.
This proves installation with prepared metadata, **not a self-sufficient
untouched-image first run**. The end-to-end bootstrap path normally supplies
Git, but this module matrix neither executes nor requalifies bootstrap. Report
the empty-cache limitation and newcomer recovery guidance as a product finding;
do not silently patch the engine or native API to conceal it.

Sudo preparation installs only the independently resolved sudo set when needed,
then proves Git/git-core and `/usr/bin/git` still absent. Retain Ubuntu's actual
sudo-rs default. Before granting the fixture rule, exercise missing sudo where
applicable and denied/no-authentication privilege on all four targets. Then
create a container-only, syntax-validated passwordless rule for exactly the
module's native invocation: `/usr/bin/dnf install -y git` or
`/usr/bin/apt-get install -y git`. Metadata preparation runs separately as
container root; no broad sudo rule or user credential is needed. Distinguish a
no-terminal/password refusal from authenticated policy denial in the report.

For installed Git, record `git --version`, resolved `/usr/bin/git`, file hash,
native owner (`git-core.x86_64` on Fedora; observed `git`/`git:amd64` on dpkg),
runtime/metapackage identities, actual package versions/origins, repository and
signature policy, and actual transaction result. Native owner association alone
does not prove authenticity or Atlas package ownership. DNF signed packages and
APT signed-index/archive-checksum trust are separate receipts. Keep whole package
sets, not just rounded total sizes. Do not claim archive hashes were checked if
only metadata was inspected.

## Bounded execution matrix

Run every common row on all four exact targets. Each user-file subcase receives
a new disposable HOME/state/config tree. Keep package installation roles separate
so an earlier Git install cannot invalidate the next absent-Git precondition.

| Cases | Role and exact coverage | Required result/evidence |
| --- | --- | --- |
| G1 | Each root role, production copy on Debian/Ubuntu: public install/update preflight; inspect unchanged Fedora legacy metadata separately | Unsupported exit 5 before hooks/package/config writes on the three unqualified non-Fedora tuples. Do not execute production Fedora install as an unsupported test. |
| L1–L3 | Each root and sudo role: unmanaged verify/doctor/status; Git-absent public install; verify → doctor → status → second install | Verify/doctor succeed unmanaged; status reports not installed with exit 0. Fresh install produces native ready state and healthy defaults; supplied identity in root roles, absent optional identity in sudo roles. Repeat skips and preserves bytes, modes, inodes where unchanged, package records and transaction histories. |
| L4 | Each sudo role, new HOME after native Git exists: native reuse install and repeat | No package refresh/install, no ownership adopted from binary alone; fresh state created only by install. Fedora's additional git-core-only reuse is in its failure role as specified below. |
| L5 | Each sudo role: update twice, public backup/restore, hook remove twice, final verify/doctor/status | Defaults regenerated, identity/global overrides retained; update never changes packages. Backup/restore are successful no-ops. Remove preserves Git, identity and unrelated settings; second remove succeeds and unmanaged verification succeeds. |
| U1–U3 | Each sudo role: user override + foreign relative include/includeIf/comment/no-final-newline fixtures; mode-preserving symlink to safe global target; paths with ordinary spaces | Include first exactly once; effective user values win; unrelated bytes, target mode, link and included files preserved. Check an ordinary real `git init` in a disposable directory uses the effective requested default branch without credentials or commits. |
| U4–U6 | Each sudo role: existing identity, explicit empty identity, relative included identity; missing identity; provided unset identity | Present values remain authoritative, included files unchanged; absent optional inputs warn/succeed; supplied unset values appear only in the global candidate's published result. Record actual Git query exit behavior on each installed version. |
| U7–U9 | Each sudo role: populated/empty/missing global file with preexisting lock; invalid global syntax; unowned fragment/markerless remnants | Refusals preserve user bytes/modes/links, marker, fragment and package state; no lock theft. Healthy markerless legacy read-only behavior is distinguished from forbidden mutation/adoption. |
| U10–U12 | Each sudo role: malformed/unknown/foreign-tuple/bound-path marker; unsafe marker/fragment symlink or foreign-owned file; managed missing/empty/malformed fragment and missing include | Conflicts fail unchanged; managed broken verify/doctor fail, status still exits 0 and reports not installed. Allowed update repairs owned damage; healthy customized ready fragment remains owned and explicit update can regenerate it. |
| S1–S3 | Each sudo role: external Git, changed selected executable/source, broken external executable | Put a byte-checked copy of the target's actual Git executable at a private external path; configuration-only install records external/none and no package transaction. Its provenance is explicitly a fixture copy, not qualification of arbitrary Git vendors. Switching path/source refuses; ordinary exit-1 broken executable refuses. Restore recorded source and recover. |
| F1–F3 | Each failure role: Git-absent native failure, cleanup, recovery | APT unique `DPkg::Post-Invoke { "/bin/false"; };` gives an actual nonzero backend transaction after packages may have installed. Module must fail before config/state publication; remove the exact hook, confirm removal, retry against fresh native state. Fedora uses reviewed temporary `excludepkgs=git*`, exact config restoration, explicit git-core fixture preparation and candidate retry; this proves resolver failure and reuse after manual prerequisite repair, not real DNF post-transaction partial failure or candidate-driven recovery installation. |
| R1–R4 | Each sudo role: installing/updating pending fixture with fragment at recorded before and after; changed-template retry; divergent third content; removing pending and install/update refusal | Same operation resumes only a compatible transition; template rebinding accepts only old authorized bytes; divergence remains unchanged. Read-only verbs never finalize pending state. Record synthetic provenance for these materialized states. |
| R5–R7 | Each sudo role: controlled publication failures described below; pending cancellation by remove; removal after include/fragment already absent | Actual unmodified hooks propagate ordinary failures, preserve recoverable records and finish on retry. Cleanup preserves another process's lock and removes only the operation's own temporaries. |
| E1–E3 | Fedora sudo role only: genuine empty legacy marker with missing/empty/malformed owned fragment; bottom/inline legacy include migration; read-only inspection before mutation | Empty marker grants configuration repair authority without new native provenance or retroactive mode requirements. Read-only leaves bytes unchanged; update produces ready v1 and preserves overrides. Empty legacy marker on each Debian/Ubuntu role must refuse unchanged. |

In the Fedora failure role, after the exclusion refusal and exact configuration
restoration, container root installs the independently reviewed `git-core`-only
set as **fixture preparation**. Confirm the `git` metapackage remains absent,
the real runtime owner/path/version is valid, and no Atlas configuration was
created by preparation. Create a real unprivileged fixture user and retry the
candidate against that source: it must reuse Git without another package call,
then pass verify/repeat/update/remove preservation checks. This is manual
prerequisite repair followed by configuration recovery, not the candidate
installing its own runtime. Root and sudo roles separately cover candidate-driven
Git-absent installation of the full `git` request. No package removal or extra
container is needed. If resolving `git-core` alone unexpectedly selects the
metapackage, stop and report the unmet fixture precondition before installation.

For no-transaction assertions compare installed name/version/status sets and
native history/log receipts as well as CLI output. A package-database hash alone
cannot prove that a redundant package-manager invocation never happened. Avoid
package-manager PATH substitutes in normal/source/native lifecycle cases.

## Recovery fixtures without crashing processes

Use no SIGABRT/SIGXFSZ, deliberate process crash, tiny file-size limit or package
termination. Namespace isolation does not prevent host crash collection. All
faults return an ordinary nonzero exit; any desktop crash notification immediately
halts further validation for root's isolation investigation, with no change to
host notifications or crash reporting.

The finite file-publication fault matrix is: (a) first pending-marker rename,
(b) fragment rename after pending publication, (c) global-config rename after
fragment publication, (d) ready-marker rename, (e) removal's global rename,
(f) fragment unlink after include removal, (g) final marker unlink. Add requested
identity candidate-write failure and a competing writer while the live config
lock exists. Run each in a fresh unprivileged fixture on each target.

Use reviewed private PATH shims only for these controlled syscall-command
failures: match the exact tool/argument/destination and, where necessary, the
second marker rename; fail once with ordinary exit 73; delegate all other calls
to the recorded real `/usr/bin/mv` or `/usr/bin/rm`. Never override Atlas functions,
native package helpers or platform detection. Identity fault cases may use a
clearly labeled external Git wrapper delegating to actual Git except for the
single requested candidate write/query; this is injected failure evidence, not
normal native-Git evidence. Capture shim receipts and remove the shim from PATH
before recovery. Freeze and review matching against final source before running.

The competing-writer fixture uses a bounded synchronization handshake at candidate
construction, then actual `/usr/bin/git config` attempts the live target write;
the existing real lock must reject it. Do not use a timing-only race or indefinite
wait. Preserve the unit-regression receipt for lock-replacement cleanup as well
as an explicit integration case if the final shim can exercise it deterministically.

Separately materialized v1 pending records test recovery from before/after states
that the qualification did not actually interrupt. Generate them from observed
paths/source/tuple and fixture hashes; never source/eval marker contents. For
template-change recovery, the pending fixture records an older synthetic target
hash while the actual candidate template stays unchanged. Distinguish these
fixtures, injected command failures, natural empty-cache failure and real backend
partial failure in every result table. None proves physical disk exhaustion or
power-loss atomicity.

## Harness commands and exit gates

The frozen controller will use this command shape after boundary review; these
are future commands, not an execution receipt:

```bash
podman run -d --pull=never --name "$role_name" \
  --label atlas.qualification=git-20261030 --network=pasta \
  --pids-limit=256 --unsetenv-all "$image_pin" /bin/sleep infinity
podman inspect "$role_id"
podman cp "$staged_bundle/." "$role_id:/qualification"
podman exec --user "$fixture_uid:$fixture_gid" "$role_id" \
  /usr/bin/env -i PATH=/usr/bin:/bin \
  /bin/bash /qualification/run-inside.sh "$case_id"
podman cp "$role_id:/qualification-results/." "$local_role_results/"
```

The worker constructs the full private environment above and invokes the copied
public CLI for every supported verb, always with `core/git` explicitly selected:

```bash
/qualification/candidate/atlasctl install core/git
/qualification/candidate/atlasctl verify core/git
/qualification/candidate/atlasctl doctor core/git
/qualification/candidate/atlasctl status core/git
/qualification/candidate/atlasctl install core/git
/qualification/candidate/atlasctl update core/git
/qualification/candidate/atlasctl backup core/git
/qualification/candidate/atlasctl restore core/git
```

Only remove uses the small separate hook loader, which sources the same standard
internal dependencies and unchanged module, sets `ATLAS_ROOT`, then invokes
`module::remove` conditionally like the runner. It defines no production helper
overrides. There is no invented `atlasctl remove` command. Record public exits
(module failure 4, unsupported 5, status 0 even when unsatisfied) separately from
direct-hook failure 1 and shim/backend statuses. Expected failures must be checked
explicitly rather than hidden by `|| true` or confused with harness failure.

The host controller checks mount/image/UID/source/worker hashes before each stage,
records stage start/end and terminal exit, and copies receipts even on failure.
Unexpected failures preserve the exact source, failed log and fixture/container
identity; stop the affected path and review before a versioned retry. Always
restore the container-only fault hook/config and record exact before/after
digests, including on early worker exits. Do not stop a live package transaction
to obtain cleanup. Stop only recorded owned container IDs after terminal receipts;
report keepalive stop status separately. Do not remove evidence containers until
receipts are complete and root decides their retention.

Exit gates: all applicable rows have checked outcomes or explicit unresolved
findings; no unexpected failures or skipped required scenarios; trusted origins
and security defaults documented; all fault configuration restored; no live
workloads; complete local manifest/logs and sanitized engineering report; an
independent reviewer reproduces assertion counts and checks exact candidate/diff,
scope and cleanup. Only then consider promoting that precise four-tuple
declaration. Any source change after the freeze requires impact review and
relevant reruns; do not transfer old hashes to new code.

## Headless limits and remaining workstation validation

These official userspaces share the host kernel. They can establish the executed
native package, Git CLI and unprivileged user-file behavior. They cannot certify
the target's active SELinux/AppArmor policy, default home labels, login
provisioning, graphical credential integration or a complete newcomer desktop.
Git's current hooks manage no daemon or desktop session, so invent no Git
systemd/service test. Credentials and signing remain user-owned and outside this
module's configuration contract.

For each exact target, review the actual package/file paths and record whether
native policy/default-label behavior is applicable. Applicable untested security
checks remain open: validate them on a booted installation of that release with
its native policy enabled, checking created-file labels, allowed Git/config
operations and relevant denials without disabling policy. A graphical session
is necessary for later desktop/newcomer integration claims. POSIX mode checks
and container-host confinement are not substitutes for those target-policy
checks. Unresolved applicable checks keep support approval open under the scope
review; do not mark them N/A merely because the container cannot measure them.

**Recommendation:** complete the source review and freeze, then build/review this
bounded harness before any actual workload. Root retains `plan.md`/`progress.md`
and the execution/promotion decision. This task changes only this planning report.
Podman option semantics were checked through Context7 against the official
[run/create documentation](https://docs.podman.io/en/latest/markdown/podman-create.1.html)
and [configuration reference](https://docs.podman.io/en/latest/markdown/podman.1.html);
effective runtime settings still require the local inspection gate.
