# Repository security: 2026-10-27

Scope: 19 active, enabled, non-fork repositories owned by the `thiva2k`
personal account, including the public
[thiva2k/atlas](https://github.com/thiva2k/atlas) repository. Organization
repositories are outside scope. Repository-specific details for the broader
audit are kept outside this public repository.

## Confirmed Atlas settings

- `main` is protected: changes require a pull request, the current `Bash
  validation and test suite` GitHub Actions check must pass on an up-to-date
  branch, and review conversations must be resolved. Administrators are subject
  to these rules; force pushes and branch deletion are disabled. The check is
  bound to the GitHub Actions app (ID 15368).
- Required approving reviews are set to zero because the sole maintainer,
  `thiva2k`, cannot approve their own pull request. This permits the maintainer
  to merge their own pull request after the required checks pass, but does not
  provide independent review. Revisit this setting if another reviewer joins.
- Secret scanning and push protection are enabled. Vulnerability alerts are
  enabled, and automated security fixes are enabled and not paused. These
  settings do not enable automatic merging.
- Private vulnerability reporting is enabled. Reports can be submitted through
  the [private reporting form](https://github.com/thiva2k/atlas/security/advisories/new).
- GitHub Actions retains read-only default token permissions and cannot approve
  pull requests. Automatic deletion of merged branches remains disabled.

Settings were independently read back after the changes. See the repository's
[branch settings](https://github.com/thiva2k/atlas/settings/branches) and
[security settings](https://github.com/thiva2k/atlas/settings/security_analysis).
Secret findings were not inspected.

## Local changes awaiting publication

The local `.github/dependabot.yml` schedules weekly GitHub Actions version
updates, `.github/PULL_REQUEST_TEMPLATE.md` asks contributors to document
validation, ownership, and security implications, and `SECURITY.md` directs
reporters to the private reporting form. These files take effect only after they
reach the default branch through a pull request. No direct push to `main` is
needed.

The local CI correction passed the full suite of 1,265 tests. It and the
repository configuration files remain local until published through a pull
request.

## Personal account audit

An independent readback verified all 19 repositories: default branches have
pull-request protection enforced for administrators, no required approvals,
resolved conversations, and no force pushes or deletion. Existing rulesets
were preserved. Four repositories have confirmed pull-request checks required;
the remaining 15 have no verified suitable required CI check and therefore
retain a coverage gap. Zero required approvals supports a sole maintainer but
does not provide independent review.

Vulnerability alerts and automated security fixes are enabled across all 19
repositories. Secret scanning, push protection, and private vulnerability
reporting are enabled across the 10 public repositories. The 9 private
repositories were not enrolled in paid secret-scanning features. GitHub's
[security documentation](https://docs.github.com/en/code-security/getting-started/quickstart-for-securing-your-repository)
describes private-repository Secret Protection availability for eligible
organizations; individual private repository eligibility was not established.
No paid feature was purchased.

One public repository initially returned a private-reporting readback that had
not yet updated after the enable request. A subsequent readback and the final
independent verification both confirmed it enabled.

Recommendation: retain these protections, review Dependabot pull requests and
security alerts, and establish independent review when another maintainer becomes
available.
