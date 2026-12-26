# Allow GitHub Actions snapshot commits

## Original request

Add a narrow exemption in PR commit validation for the exact GitHub Actions bot commits that consume the one-shot CI request and carry `[skip ci]`. Do not exempt user-authored commits with the same subject.

## Severity

Fixes

## Priority

P1 — consumer Harness integration is blocked by task validation rejecting its own generated one-shot request-consumption commits.

## Context and constraints

- The current resolver creates a GitHub Actions bot commit with a fixed `[skip ci]` subject to consume one-shot snapshot requests without recursively triggering CI.
- The commit checker currently parses `[skip ci]` as an ordinary task title and rejects the automation commit.
- Exempt only the exact known automation subjects and the GitHub Actions bot author/committer identity.
- Do not weaken validation for user-authored commits, even when they use the same subject.
- Keep the check and test in the PR commit-range validator; do not alter general task ownership rules.

## Acceptance criteria

- Exact GitHub Actions bot-authored one-shot snapshot/release-request consumption commits are recognized and logged as automation.
- A user-authored commit with the same subject remains subject to normal task validation and fails without a task record.
- Self-tests cover both allowed and rejected cases.
- Existing commit validation scenarios continue to pass.

## Subtasks

- [x] Capture task scope | Record the automation exemption boundary and negative case.
- [x] Exempt exact bot-owned one-shot commits | Identify bot author/committer and exact supported subjects before task parsing.
- [x] Test automation ownership boundary | Prove bot commits are skipped and user commits with identical subjects remain enforced.
- [x] Validate Harness CI | Run self-tests and normal Harness validation.
- [x] Record verified completion | Mark the task complete with exact-head test evidence.

## Pull-request allocation

- Implementation and negative-case regression: [PR #146](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/146), merged to `dev`.
- Completion evidence: [PR #156](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/156), task-record reconciliation.

## Verification

- PR #146 merged into `dev`; its source branch was deleted by the close-event merge-deleter.
- Exact PR-head CI passed on push run [51961793034](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51961793034): fast and full adapter suites, including `check_pr_commits.sh --self-test`.
- The commit-range checker self-test reported 15 range/integration scenarios, 2 task-repair hint cases and 2 automation-identity cases passed. Both the bot-authored allowed case and the user-authored identical-subject rejection are covered.
- The exact PR-head `validate` job passed; the later PR body-edit run is not used as full-validation evidence.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 1da601fe60e864a9f041ede36e1dae7c7fbd3ea7 | Allow GitHub Actions snapshot commits | Exempt exact bot-owned one-shot commits | Preserve the existing implementation commit without rewriting history. |
| 79fd7662dfa3bdaaae62bfc03ecefb001686ea75 | Allow GitHub Actions snapshot commits | Test automation ownership boundary | Preserve the negative-case self-test commit without rewriting history. |
