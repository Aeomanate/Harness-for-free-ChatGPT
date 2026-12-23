# Single agent workflow entry point

## Original request

“The consumer must use one workflow as well as the harness. It speed up the overall time.”


## Severity

Substantial

## Status

Superseded by the user's explicit clarification on 2026-12-17. “One workflow” refers to the CI entrypoint, not agent workflow documents. The earlier consolidation of Harness agent workflows was incorrect and is being reversed. The corrected CI-only task is [single CI workflow entry point](../single-ci-workflow-entrypoint/README.md).

## Historical implementation

PR #17 introduced a single combined agent workflow and deleted three separate workflow documents. That design is being reverted while preserving the independent Harness reusable-CI artifact handoff and session-continuation/backlog-capture work.

## Disposition

- Keep this record to preserve the original interpretation and existing commit ownership.
- Do not use this task as authority to consolidate agent workflows.
- single CI workflow entry point owns the corrected CI-only requirement.
