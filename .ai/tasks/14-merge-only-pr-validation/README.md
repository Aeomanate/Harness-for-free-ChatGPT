# Merge-only PR commit validation

## Original request

Fix PR commit-range validation so a legitimate main-to-dev synchronization containing only merge commits can pass, without allowing an actually empty PR range.

## Severity

Fixes

## Acceptance criteria

- A non-empty range containing only merge commits passes with an explicit diagnostic.
- A genuinely empty range remains blocking.
- Ranges containing authored commits continue through the existing subject and task-link validation.
- The self-test covers merge-only and empty ranges.
- The utility documentation describes the behavior.

## Pull requests

- Dedicated fix PR targeting `main`; do not merge without owner approval.

## Subtasks

- [x] Correctly distinguish empty and merge-only ranges | Preserve authored-commit validation.
- [x] Add regression fixtures | Cover merge-only synchronization and empty ranges.
- [x] Update utility documentation | Describe the new range behavior.
- [ ] Run the utility self-test and CI | Verify the regression and integration.
