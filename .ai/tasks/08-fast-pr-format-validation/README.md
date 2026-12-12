# Fast PR format validation

## Original request

“Add it. Along with other fast format check for pr body too”

## Severity

Substantial

## Context and constraints

- Invalid commit subjects and malformed PR descriptions must fail fast CI, including on draft PR updates.
- Validate the complete PR base-to-head commit range, not only the triggering commit.
- Validate subjects against the current task records and reject duplicates within the PR range or base history.
- Keep the existing PR-body format contract as the single validator; run it on every PR update.
- Do not expand this task into unrelated repository formatting or content checks.

## Acceptance criteria

- Every commit in a PR's base-to-head range is checked against the exact task title and checklist item labels.
- Duplicate commit subjects within the PR range or base history fail validation.
- The range checker does not mistake each commit for a duplicate of itself.
- PR-body format validation runs for draft and non-draft PR events.
- Either format failure makes the CI job fail; non-draft aggregate enforcement includes both outcomes.
- Regression tests cover valid ranges, invalid subjects, duplicate subjects and PR-body format failures.

## Subtasks

- [x] Commit history validation | Check every PR commit subject against task records.
- [x] PR description validation | Run the existing format checker on every PR event.
- [x] CI regression coverage | Test complete ranges, invalid subjects and duplicate subjects.

## Verification

- PR commit-range checker self-test: 4 scenarios passed (valid multi-commit range, duplicate in range, duplicate in base history, invalid subject).
- Existing commit-message checker self-test: 10 cases passed.
- PR-body checker self-test: section order, severity rows and HTML list nesting passed.
- Workflow gate contract: both format steps run on every PR event; full-range invocation and aggregate outcomes are wired.
- Bash syntax checks passed for the modified shell scripts.
- Adapter JSON and workflow YAML syntax parsed locally.
- Hosted draft CI run #49013986553 passed workflow-definition validation, fast adapter checks, PR commit-range validation, PR-body validation, repetition review, patch-applier contract and exact-head snapshot upload; full validation was skipped by draft policy.

## Pull-request allocation

- PR #6; dedicated CI format-validation follow-up, separate from the documentation audit.
