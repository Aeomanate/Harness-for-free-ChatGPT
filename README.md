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

## Consuming repositories

Consumer setup, AI-instruction ownership and authority, CI wiring, and work-context creation and reading are defined in the single canonical [integration guide](tools/harness/integration/README.md).

The Harness contains no application implementation or target-specific requirements. Target repositories own their project rules, optional CI overlay and domain checks.
