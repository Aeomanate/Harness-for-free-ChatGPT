# Reusable Work Harness

A repository-neutral set of assistant workflows, shell tools and CI building blocks for structured software and documentation work. It is designed to be consumed by target repositories as a Git submodule.

## Start here

1. Follow the [repository index](INDEX.md) for the Harness map and mandatory reading order.
2. Read the [session workflow](.ai/workflows/WORKFLOW.md) for the operating procedure.
3. For consumer setup and work-context handling, follow the canonical [integration guide](tools/harness/integration/README.md).

## Contents

- [`.ai/`](.ai/README.md) — shared standards, workflows and templates.
- [`tools/harness/core/`](tools/harness/core/README.md) — repository-neutral snapshots, adapter execution, validation and work-context packaging.
- [`tools/harness/utilities/`](tools/harness/utilities/README.md) — optional reusable maintenance tools.
- [`tools/harness/adapters/standard/`](tools/harness/adapters/standard/README.md) — shared baseline validation used by Harness CI.
- [`tools/harness/integration/`](tools/harness/integration/README.md) — canonical consumer setup, AI-instruction composition, CI and work-context guide.
- [`tools/harness/session/`](tools/harness/session/README.md) — session patch-tool contract and invocation.
- `.github/` — CI wiring for validating this Harness repository and the reusable consumer workflow.

## Harness release flow

Harness development uses `main <- dev <- feature/*`. Merge feature PRs into `dev`; periodically merge `dev` into `main` for a release, then merge `main` back into `dev` before the next feature integration. Use merge commits on both long-lived branches.

Release versions are derived from merge history and immutable tags; `VERSION` remains the historical `1.4` baseline marker and is never rewritten. Each counted dev merge publishes a `1.M.D-dev` tag and GitHub pre-release. Each counted merge into `main` whose source commit is already reachable from `dev` publishes a stable `1.M.0` tag and GitHub Release; `M` increments, then the required `main` → `dev` synchronization resets `D` before development resumes. A `main` → `dev` synchronization resets the dev counter without creating a tag. If dev workflow-file changes are not yet on default `main`, the `-dev` tag is published first and its GitHub pre-release is backfilled by a later main-side run. The publisher writes tag refs only, never commits to protected branches.

This is the Harness repository's own workflow, not a consumer requirement. Consumers choose their own branches, release process, workflow count and Harness ref.

## Consuming repositories

The Harness contains no application implementation or target-specific requirements. Target repositories own their project rules, optional CI overlay and domain checks.
