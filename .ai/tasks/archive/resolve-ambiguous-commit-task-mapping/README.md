# Resolve ambiguous historical commit ownership by exact SHA mapping

## Original request

> Continue automatically. Checks, fixes and merges.

## Severity

Substantial

## Priority

P0 - A valid task-prefixed historical commit is rejected when its original commit tree contains duplicate task/subtask rows, even when the current task history has an exact SHA mapping that identifies one canonical owner.

## Problem and evidence

The commit checker emits a repair hint instructing agents to append an exact SHA mapping when task ownership is ambiguous. However, for a commit with a valid task prefix, the checker fails immediately when `BACKLOG_MATCHES > 1` and never consults that mapping.

This blocks PR #161 because an earlier task-record commit accidentally contained duplicate `Record PR allocation` rows. The task history now has one canonical item and an exact SHA mapping, but the checker still rejects the preserved commit. Rewriting history is not permitted.

## Scope and constraints

- Allow a valid exact SHA mapping in current task history to disambiguate duplicate task/subtask matches in the original commit tree.
- Require exactly one mapping for the commit SHA, task title and subtask label.
- Require the mapped task record to contain a non-empty original request and the canonical subtask item.
- Continue rejecting missing, malformed, duplicate or conflicting mappings.
- Preserve the original commit; do not rewrite history.
- Keep all existing subject format, word limits and task ownership checks.

## Acceptance criteria

- An ambiguous task-prefixed commit is accepted only with one exact SHA mapping to an existing canonical task item.
- The same ambiguous commit is rejected without a mapping.
- Duplicate mapping rows, mappings to missing task items and mappings to a different task or label are rejected.
- Existing commit checker self-tests pass.
- The self-tests run in fast and full adapter suites.
- PR #161's existing historical commit is accepted without changing its SHA or subject.

## Subtasks

- [x] Capture checker contradiction | Record the mismatch between the repair hint and prefixed-subject validation.
- [x] Link PR #164 | Record the active draft PR before exact-head validation.
- [x] Resolve ambiguous prefixed ownership | Consult exact SHA mappings before rejecting duplicate task/subtask matches.
- [x] Test ambiguous mapping behavior | Cover valid, absent, duplicate, malformed, mismatched and duplicate-item mappings.
- [x] Test PR #161 historical commit | Preserve and accept the exact original PR-allocation commit through its SHA mapping.
- [x] Pass fast checker self-tests | The exact-head fast repository checks passed after the 45-case checker suite.
- [x] Run checker self-tests in full CI | Full adapter suite passed on Ready for review (run #52075224897).
- [x] Verify PR #161 history | Confirm commit 158e08dcebcb39fa9bfc9ab45722608f50134ea5 passes with an exact mapping; no history rewrite.
- [x] Merge fix to dev | PR #164 merged to `dev` after exact-head full CI passed.

## PR allocation

- Title: `P0 - Resolve ambiguous historical commit ownership by SHA`
- Branch: `P0-3-resolve-ambiguous-commit-task-mapping`
- Base: `dev`
- PR: [#164](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/164)
- Draft until exact-head validation passes.


## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 94d9ee1e9e8b35f7748d65ce2f8be51dff99d9d1 | Resolve ambiguous historical commit ownership by exact SHA mapping | Run checker self-tests in full CI | The verification-evidence commit used a descriptive subject label; preserve its exact SHA and map it to the canonical full-CI validation subtask. |


## Merge completion evidence (2026-12-28)

- PR #164 merged to `dev` on 2026-12-27.
- Exact-head full CI run #52075607896 passed commit/body gates, workflow validation, fast/full repository checks and enforcement; version lifecycle run #52075607895 passed.
- Historical commits and their subjects were preserved; no history rewrite was used.
