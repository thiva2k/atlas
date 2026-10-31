# Bootstrap real qualification — staged plan

Date: 2026-10-29. Preparation only; no bootstrap or package/network refresh stage
has run. The fresh read-only APT evidence is in
[the metadata report](2026-10-29-bootstrap-fresh-apt-metadata.md).

Artifacts are being staged under `/tmp/atlas-bootstrap-qualification-20261029/`.
The synthetic main/dev bare repositories already exist, created locally with
isolated Git configuration and the explicit fake identity
`atlas-qualification@example.invalid`. Their single commit is
`dcfaec9555a58783c914d944120c623125938f3d`. Their executable atlasctl/atlas files
only create an execution sentinel and exit 99: bootstrap must never run them.
No actual Atlas history, user Git identity, credential or remote was used.

The author has supplied a frozen candidate artifact with only four qualification
tuples added to the otherwise empty production table. Root and independent code
review must clear it before qualification execution. Snapshot/checksum receipts
and the exact table-only diff will be checked after author freeze; the worktree
qualification table stays empty until exact artifact evidence is reviewed.

## Execution boundaries for root review

Use the existing official image pins from prior native-API evidence, with new
`atlas-bootstrap-20261029-*` containers, `--pull=never`, ordinary rootless
isolation, no host mounts/home/keys, no host networking or privileged flag.
No old evidence container/database or script is altered. Metadata/installation
networking is a separate future go, using native signed repositories only.
No package transaction will have a killing timeout.

Before installation, obtain and review native Git resolver sets/download sizes
for each target. The current fresh-cache report shows that an install-only APT
path fails; the candidate's supported + Git-missing path will exercise its own
explicit update followed by fixed Git installation. Root Git-present repeats
must skip both package installation and metadata refresh. No source/trust change
or forced config replacement is proposed.

Synthetic Git cloning stays local: isolated `GIT_CONFIG_GLOBAL` maps the canonical
Atlas URL to the copied synthetic bare repository. `GIT_CONFIG_NOSYSTEM=1`,
`GIT_ALLOW_PROTOCOL=file` and `GIT_TERMINAL_PROMPT=0` prevent GitHub/HTTP/SSH or
credential fallback even if rewriting is wrong. Only the two exact known fixture
repositories receive safe.directory entries. The candidate source is executed
unchanged from a file and through stdin; no function override or production
qualification environment bypass is used. Record both artifact hashes/diff.

## Intended fresh-container cases

- An empty-table production artifact, file and stdin: unsupported status 5,
  zero checkout/launcher/marker/package-state change. No network is needed.
- Root-success fresh image with genuinely absent Git: actual candidate installs
  fixed Git and dependencies, clones canonical main, creates only its allowed
  schema-1 marker/launcher, verifies user ownership and modes, never executes
  cloned code. Repeat by stdin and preserve checkout/marker/launcher state.
- Fresh sudo-user image: missing/unauthorized sudo failure first, no clone or
  state adoption; then separately approved sudo preparation without Git,
  a narrow exact native update/Git-install rule, actual Git-absent non-root
  success and stdin repeat. Clone/state remain owned by the invoking user.
- Git-present matrix using temporary fixture homes: preexisting checkout,
  canonical repeat, custom repository, non-main branch, existing/dangling
  marker, existing/dangling launcher, and nonempty-destination clone failure.
  Hash/mode/inode/link checks preserve all fixture conflicts. No automatic
  update, adoption, module execution or credential access.
- APT controlled failed Git transaction: unique container-only post-invoke
  false hook; candidate must stop before clone even if Git was installed,
  clean the hook explicitly, then retry with Git present and no package command.
- Fedora controlled backend failure: reviewed temporary Git exclusion in its
  owned test container, followed by exact config restoration and successful
  retry. No unsigned/scriptlet-failing RPM or changed trust. This is a failed
  resolver/install path, not proof of real DNF post-transaction partial failure.

Fresh roles must remain distinct when installing Git would invalidate the next
case's genuinely-absent precondition. Reuse a successful container only for its
Git-present ownership matrix. Keep any failure unchanged and report it before
repairing scripts or code. Stop each owned keepalive after selected stages and
record API/script exits separately from keepalive stop exits.

The standalone runner/preparation scripts and their exact command lists are
being completed for root inspection; no execution go is implied by this plan.
Container results qualify bootstrap package/clone/ownership behavior only.
Candidate bootstrap/module support tables are not enabled by preparation.


## Frozen execution refinement (local date 2026-10-30)

Root and independent harness review cleared the final frozen scripts after
metadata/resolver review. Exact receipts are in
`/tmp/atlas-bootstrap-qualification-20261029/qualification-scripts.sha256`:
host `5c60ca97…`, inside `ad83cb73…`, user preparation `44381e85…`, artifact
staging `6a806b41…`. Production snapshot `6af027a…` remains an empty table;
private candidate `ed28f135…` adds only the four exact tuples. Both copied
artifacts were rechecked against supplied hashes before publishing the receipt.

The frozen matrix additionally includes: a true missing-local-repository clone
failure distinct from destination refusal; an unsafe existing marker parent
without a marker; explicit absence of package/refresh output on Git-present
repeat and recovery; verified hook/config cleanup on early exit and success;
and copied inside-script digest checks before execution.

A separate public default HTTPS step is authorized per target after Git is
installed. It runs the actual candidate as the unprivileged user in a new HOME,
with no URL rewrite, empty global/system configuration, HTTPS-only Git transport
and no credential prompts. It asserts canonical origin, main branch and managed
checkout; records the actual published commit/source and Git/checkout sizes;
and never executes published checkout code. This validates native HTTPS/TLS/CA
behavior separately from the synthetic local clone/sentinel tests. It downloads
published main, not the unpublished candidate installer being qualified.

Roles and order per target: `gate: create, gate, stop`; `root: create,
root-success, stop`; `sudo: create, create-user, missing-sudo` (APT only),
`install-sudo` (APT only), `denied-sudo, authorize-git, user-success,
public-https, stop`; `failure: create, install-failure, stop`. Fedora already
has sudo and uses the denied check without adding it. The exact sudoers APT
rule quotes its equals sign for parsing while authorizing only actual argv
`apt-get --error-on=any update` and `apt-get install -y git`.

At most two active package/network jobs; no transaction timeout. Unexpected
failures halt only the affected path, retaining source/evidence/container state.
Root has cleared actual execution; outcomes belong in the forthcoming
`docs/reports/2026-10-30-bootstrap-real-qualification.md`. No tuple promotion
is authorized until those results are reviewed.
