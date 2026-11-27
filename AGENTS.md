# Atlas Autonomous Engineering Pipeline

## Product purpose

Atlas exists to make switching from Windows to Linux easier. Cross-distribution
compatibility serves that purpose: help newcomers establish a useful, reliable
Linux workstation without requiring them to understand distro-specific package
managers or become shell experts first.

Use this purpose when prioritizing and reviewing work:

- Make the first-run path clear, with useful defaults and plain-language guidance.
- Explain what an operation changes, prerequisites, failures and recovery steps.
- Preserve user files, settings, credentials and ownership; never assume consent
  to migrate Windows data, repartition disks or replace an operating system.
- Qualify support on actual distro releases and report unsupported capabilities
  honestly. Package-manager detection alone is not compatibility.
- Evaluate the milestone as a newcomer journey, from a fresh Linux installation
  through setup, verification, repeat runs and recovery, as well as code tests.
- Keep the existing lifecycle architecture and security boundaries. This product
  purpose does not make Atlas an automatic Windows-data migration tool.

## Herdr collaboration

The user communicates with the orchestrator. Delegate coding and writing to
visible workers, including Claude Code and Gemini through `agy`; independently
review their results before acceptance. Launch Claude with the explicit
`claude-opus-5-5` model and the user's normal installed skills, plugins and
settings enabled; do not use `--restricted` or `--disable-slash-commands` by
default. Apply task-specific ownership and validation limits in each assignment. Give each worker explicit file ownership
and prevent overlapping edits. Workers must not delegate further unless assigned.
Keep Herdr's standard `main` layout: the orchestrator on the left, with the other
agents stacked on the right. Preserve the user's approved pane sizes; do not
replace the layout. Close the panes you opened once their task and handoff are
finished; leave all other panes alone. All architecture, validation, review and publication rules
below still apply. AgentTrail is advisory; `plan.md` and `progress.md` remain the
canonical goal records.

## Durable goal tracking

Keep `plan.md` and `progress.md` current throughout the active goal. Update them
after meaningful implementation, review, validation, scope changes or blockers,
and before handing work off. Record completed evidence separately from planned
work, the next concrete action, and any live process handles needed to resume.
Do not claim distro support or goal completion from plans or mock tests alone.

Make local commits at meaningful, reviewed checkpoints, including the related
code and tests. Do not create commits just to record activity or maintain a
streak. Use the verified `thiva2k` Git identity; preserve unrelated changes and
exclude credentials, backups and private validation artifacts. Publication of
the current cross-distro milestone remains pending the user's milestone review.

Use relevant gstack workflows regularly for planning, debugging, review and
user-journey QA, alongside Ponytail's smallest-complete-change approach. State
the actual scope completed; a scoped checklist is not the full release review.
Complete the requested Cloudflare security audit at the final milestone stage.
Apply `karpathy-guidelines` throughout implementation and review: state material
assumptions, prefer the simplest complete solution, make surgical changes, and
define observable success criteria before adding code. Avoid speculative scope.
Every code change must receive `ponytail-review` over its connected code and
tests. Use `ponytail-audit` across the repository for the milestone, recording
coverage and concrete findings. Prior review does not cover new changes. These
skills produce reports; review findings before making separately scoped fixes.

This repository is governed by the Atlas architecture and module contract.
Before changing code, read and treat these documents as normative:

- `docs/architecture.md`
- `docs/conventions.md`
- `docs/module-authoring.md`
- `docs/rfcs/`
- `CONTRIBUTING.md`

The Atlas architecture is frozen unless changed through an approved RFC. If an
implementation requires an engine or architecture change, stop and explain why
instead of implementing around it.

## Module workflow

Work on one module at a time. Complete these phases in order:

1. Architecture — create an RFC if none exists.
2. Architecture review — resolve ownership, lifecycle, dependency, security,
   idempotency, and maintenance concerns before implementation.
3. Test design — define the validation matrix before code.
4. Test-driven development — add failing tests before implementation.
5. Implementation review — audit correctness, security, shell robustness,
   ownership, rollback, privilege, and idempotency.
6. Repository audit — fix only related architectural inconsistencies that
   preserve the current architecture.
7. Validation — run syntax checks, `git diff --check`, module validation, the
   full suite, and real Fedora validation when applicable.
8. Deliverable — produce an engineering report with recommendation.

## Validation safety

Tests must use private HOME, XDG configuration, state and runtime directories,
with no access to the operator's desktop session or session bus. Substitute
desktop and package commands unless running an explicitly isolated integration
check; real integration checks must keep host configuration and credentials
outside writable mounts. Fault fixtures must fail with ordinary nonzero exits,
not intentional crash signals. Stop and repair isolation if validation produces
desktop crash notifications; never disable host notifications or crash reporting
to make a test pass. Record the isolation boundary and actual validation scope.

## Standing principles

- Atlas owns only what Atlas creates.
- Atlas never assumes ownership from tool or package existence alone.
- Ownership is determined by Atlas-managed state.
- Atlas never silently overwrites user configuration.
- Atlas never weakens Fedora security defaults.
- Atlas never deletes user data without explicit ownership.
- A fresh Fedora installation is always valid state.
- `verify` succeeds for healthy managed state and for never-installed state.
- `verify` fails only when Atlas owns the installation and managed state is broken.
- Every production bug receives a regression test.
- Favor deterministic, maintainable, minimal solutions over cleverness.

## Current module sequence

After `development/python`, the intended follow-on modules are:

1. `development/uv` — depends on Python.
2. Node.js and pnpm.
3. Claude Code.
4. Codex.
