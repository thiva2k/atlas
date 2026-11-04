# docker

**What it does:** Installs Docker CE as a rootful Fedora system service and
records Atlas ownership with a marker.

**Installs / configures:**

- Docker CE Stable repository at `/etc/yum.repos.d/docker-ce.repo`
- `docker-ce`
- `docker-ce-cli`
- `containerd.io`
- `docker-compose-plugin`
- `docker.service` enabled and started through systemd

The Docker RPM signing key is bundled as module data and validated before import;
Atlas does not download repository trust material at runtime.

**Depends on:** nothing.

Atlas owns only the installation boundary: its repository file, marker, package
intent, and service enablement. It does not own Docker workloads or user
configuration.

Atlas never manages:

- images
- containers
- volumes
- networks
- build cache
- registries
- `~/.docker`
- Compose projects
- `/var/lib/docker`
- `/etc/docker/daemon.json`
- Docker systemd drop-ins

Security defaults are deliberate. Atlas does not add the user to the `docker`
group, does not configure a TCP listener, does not write daemon policy, and does
not run workload commands such as `docker run`, `pull`, `build`, or `prune`.

`verify` succeeds when Docker is unmanaged by Atlas, detached from Atlas, or
healthy as an Atlas-managed installation. It fails only for broken
Atlas-managed state.

Repair and re-enrollment after safe detachment allow an active `containerd`
service only when an existing Atlas marker records Docker CE intent,
`containerd.io` is installed, and systemd reports its RPM-owned vendor unit with
no drop-ins or pending daemon reload. Missing or ambiguous provenance is a
conflict. An unmarked installation still refuses active containerd; foreign
`containerd`, CRI-O, and Kubernetes packages or active CRI-O/Kubernetes services
remain conflicts even when Atlas manages Docker.

An Atlas source update does not invalidate an unchanged repository from an
older installation. Verification checks the recorded repository and its approved
Docker source policy. An explicit install can update that owned repository to
the current template. Atlas refuses edited, linked, or unowned repositories and
preserves them for your review; matching template bytes alone do not grant
ownership.

After an interrupted repository update, re-run
`atlasctl install development/docker`. Atlas retains a temporary candidate until
it has recorded successful publication, so it can distinguish its own file from
a different file with identical contents. A missing or changed candidate requires
manual review; Atlas will not guess ownership or discard the conflicting file.
Safe detachment is refused until pending repository work is completed. Older
Atlas versions may refuse the temporary recovery record; finish recovery with
the current version before downgrading. This recovery covers process interruption
and reported command failures, not a guarantee against power loss.

`backup` and `restore` are documented no-ops because Docker workloads and data
are user-owned, large, non-portable, and unsafe for Atlas to restore over a live
workstation.
