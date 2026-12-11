# Reusable Work Harness

A repository-neutral set of assistant workflows, shell tools and CI building blocks for structured software and documentation work. It is designed to be consumed by target repositories as a Git submodule.

## Start here

1. Read the [repository index](INDEX.md) for the Harness map.
2. Read the [session workflow](.ai/workflows/WORKFLOW.md) for startup, staged PR review, execution and handoff.
3. Load only the rules and workflows relevant to the current task.
4. In a consuming repository, read the generated work-context package `INDEX.md` and `manifest.json` before any project files.

## Contents

- [`.ai/`](.ai/README.md) — shared operating rules, workflows and templates.
- [`tools/harness/core/`](tools/harness/core/README.md) — repository-neutral snapshots, adapter execution, validation and work-context packaging.
- [`tools/harness/utilities/`](tools/harness/utilities/README.md) — optional reusable maintenance tools.
- [`tools/harness/adapters/standard/`](tools/harness/adapters/standard/README.md) — shared baseline validation used by Harness CI.
- [`tools/harness/integration/`](tools/harness/integration/README.md) — consumer setup guide and examples.
- [`tools/harness/session/`](tools/harness/session/README.md) — ChatGPT-session-only bulk patch delivery for large assistant-generated local change sets; not a consumer dependency.
- `.github/` — CI wiring for validating this Harness repository and the reusable consumer workflow.

## Consuming repositories

Add this repository as a submodule, conventionally at `.harness/`. Target repositories keep project-specific checks in an optional overlay outside the submodule; the reusable workflow detects and composes it with the Harness baseline. Targets do not replace or copy Harness checks.

At session start, obtain the work-context ZIP for the exact target head, preferring the matching CI artifact. If it is unavailable or stale, build one containing the target's exact committed snapshot and the exact Harness workflow SHA resolved by GitHub for that CI run. A caller using `@main` resolves the main commit at run start. The package includes a revision manifest and an explicit ownership/file index; see the [integration guide](tools/harness/integration/README.md).

The session patch applier is used only to transfer large change sets from an online ChatGPT local container to the user's local checkout; small changes continue through the GitHub Connector. It is not part of the portable core or consumer CI.

The Harness contains no application implementation or target-specific requirements. Target repositories own their project rules, optional CI overlay and domain checks.
