# Reusable Work Harness

A repository-neutral set of assistant workflows, shell tools and CI building blocks for structured software and documentation work. It is designed to be consumed by target repositories as a Git submodule.

## Start here

1. Read `INDEX.md` for the Harness repository map.
2. Read `.ai/workflows/WORKFLOW.md` for session startup, staged PR review, execution and handoff.
3. Load only the rules and workflows relevant to the current task.
4. In a consuming repository, read the generated work-context package `INDEX.md` and `manifest.json` before any project files.

## Contents

- `.ai/` — shared operating rules, workflows and templates.
- `tools/harness/core/` — repository-neutral snapshots, adapter execution, validation and work-context packaging.
- `tools/harness/utilities/` — optional repository-maintenance utilities.
- `tools/harness/adapters/` — standard adapter configuration.
- `tools/harness/integration/` — submodule contract, package builder and CI example.
- `tools/harness/session/` — ChatGPT-session-only bulk patch delivery for large assistant-generated local change sets; not a consumer dependency.
- `.github/` — CI wiring for validating this Harness repository.

## Consuming repositories

Add this repository as a submodule, conventionally at `.harness/`. At session start, build a work-context ZIP containing the target repository's exact committed snapshot and the exact Harness `main` SHA refreshed and validated by that CI run; manual invocation without an explicit SHA fetches `origin/main`. The package includes a revision manifest and an explicit ownership/file index; see `tools/harness/integration/README.md`.

The session patch applier is used only to transfer large change sets from an online ChatGPT local container to the user's local checkout; small changes continue through the GitHub Connector. It is not part of the portable core or consumer CI.

The Harness contains no application implementation or target-specific requirements. Target repositories own their project rules, adapter configuration and domain checks.