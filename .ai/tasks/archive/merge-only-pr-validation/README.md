# Merge-only PR commit validation

## Original request

Fix PR commit-range validation so a legitimate main-to-dev synchronization containing only merge commits can pass, without allowing an actually empty PR range.

## Task number

14

## Severity

Fixes

## Acceptance criteria

- A non-empty range containing only merge commits passes with an explicit diagnostic.
- A genuinely empty range remains blocking.
- Ranges containing authored commits continue through the existing subject and task-link validation.
- The self-test covers merge-only and empty ranges.
- The utility documentation describes the behavior.

## Pull requests

- Dedicated fix PR targeting `main`; no merge without owner approval.
- Full CI passed, including the PR-range checker self-test and full repository checks: [run 549](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50495466711).

## Subtasks

- [x] Distinguish empty and merge-only ranges | Preserve authored-commit validation.
- [x] Document merge-only range behavior | Explain the accepted synchronization shape.
