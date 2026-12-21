# Fast PR format validation

## Original request

“Add it. Along with other fast format check for pr body too”

## Task number

08

## Severity

Substantial

## Context and constraints

- Invalid commit subjects and malformed PR descriptions must fail fast CI, including on draft PR updates.
- Validate authored commits in the complete PR base-to-head range, not only the triggering commit.
- Validate subjects against the current task records and reject duplicates within the PR range or base history.
- Exclude generated merge commits; their source commits remain subject to validation.
- Keep the existing PR-body format contract as the single validator; run it on every PR update.
- Do not expand this task into unrelated repository formatting or content checks.

## Acceptance criteria

- Every authored commit in a PR's base-to-head range is checked against the exact task title and checklist item labels by default.
- Consumers can record the exact Harness integration timestamp in `.github/harness/ci.json`; commits authored before it warn by default, while commits at or after it remain blocking.
- Consumers can switch pre-integration commits from warning-only to blocking without weakening checks for post-integration commits.
- Consumers can select enforce, warning-only or ignore mode for commit-subject validation without weakening any other Harness or target CI check.
- Generated merge commits are excluded without excluding their non-merge source commits.
- Duplicate authored commit subjects within the PR range or base history fail validation.
- The range checker does not mistake each commit for a duplicate of itself.
- PR-body format validation runs for draft and non-draft PR events.
- Either format failure makes the CI job fail; non-draft aggregate enforcement includes both outcomes.
- Regression tests cover valid ranges, invalid subjects, duplicate subjects, merge commits and PR-body format failures.

## Subtasks

- [x] Commit history validation | Check authored PR commit subjects against task records; skip generated merge commits.
- [x] PR description validation | Run the existing format checker on every PR event.
- [x] CI regression coverage | Test valid ranges, invalid subjects, duplicates and generated merge commits.
- [x] Legacy commit policy modes | Add enforce, warning-only and ignore options to reusable consumer CI.
- [x] Apply integration-date policy | Classify pre-integration commits as warnings by default.

## Verification

- PR commit-range checker self-test: 5 scenarios passed (valid multi-commit range, generated merge commit, duplicate in range, duplicate in base history, invalid subject).
- Existing commit-message checker self-test: 10 cases passed.
- PR-body checker self-test: section order, severity rows and HTML list nesting passed.
- Workflow gate contract: both format steps run on every PR event; full-range invocation and aggregate outcomes are wired.
- Bash syntax checks passed for the modified shell scripts.
- Adapter JSON and workflow YAML syntax parsed locally.
- Hosted draft CI run #49013986553 passed workflow-definition validation, fast adapter checks, PR commit-range validation, PR-body validation, repetition review, patch-applier contract and exact-head snapshot upload; full validation was skipped by draft policy.

## Verification

- Harness PR #12 head `af51a0485aebdaa353690599d667bafbf2656eea`: CI run `49836705175` passed workflow validation, actionlint, fast adapter checks, repetition review, patch-applier contract and exact-head snapshot upload.
- Version validation run `49836705274` passed the exact `1.1` to `1.2` increment and release lifecycle tests.
- Full consumer runtime validation of warning/ignore modes is tracked in the consuming repository; the reusable workflow defaults to enforce.

## Pull-request allocation

- PR #6 implemented the format gates; PR #4 carries the generated-merge regression fix discovered while synchronizing the stacked branch.


## Integration-date validation

- [x] Pre-integration violations warn by default; changing `pre_integration_mode` to `enforce` makes them blocking.
- [x] Commits exactly at the integration timestamp remain blocking; commits without a configured timestamp remain fully enforced.
- [x] Hosted Harness PR #15 CI run [50050865077](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50050865077) passed the full Harness checks; commit-range self-tests and workflow-definition validation passed.
