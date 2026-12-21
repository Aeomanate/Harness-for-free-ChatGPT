# Require explicit PR problem and impact sections

## Original request

Require every pull request description to explain the problem being solved and the impact of leaving it unsolved, and enforce that structure through the existing PR body format check.

## Severity

Substantial

## Priority

P4 — a process-quality improvement that should land after the active higher-priority Harness CI and integration work; it does not block current delivery.

## Context and constraints

- Extend the existing canonical PR body validator; do not create a parallel validation path.
- Preserve the current Original task, Execution / implementation and Handoff sections.
- Problem must describe an observable defect, limitation, missing capability or unmet requirement.
- Impact must explain the consequence for users, maintainers, reliability, security, correctness or workflow.
- Keep problem and impact distinct from the proposed solution.
- The checker can enforce section presence and non-placeholder content, but semantic accuracy remains a review responsibility.
- Update every currently open PR body in Harness and the active consuming repository set with evidence-backed statements.
- Do not claim unsupported behavior or rewrite the original task scope.

## Acceptance criteria

- PR bodies contain top-level sections in this exact order: Problem, Impact, Original task, Execution / implementation, Handoff.
- Problem and Impact each contain meaningful non-placeholder content; empty and obvious placeholder sections fail.
- Existing severity table, section ordering and HTML list nesting checks remain intact.
- Self-tests cover valid bodies, missing sections, empty sections, placeholder-only content, malformed severity rows and malformed list markup.
- CI invokes the extended existing checker on every PR event as before.
- All currently open PRs in the Harness and Resume Builder repositories have evidence-backed Problem and Impact sections.
- PR descriptions retain their existing implementation and handoff information.

## Subtasks

- [x] Define problem and impact contract | Specify distinct evidence-based meanings and exact PR section order.
- [x] Extend PR body checker | Require non-empty non-placeholder Problem and Impact sections.
- [x] Expand checker regression tests | Cover missing, empty and placeholder sections while preserving existing checks.
- [x] Update canonical workflow guidance | Make the problem-impact requirement part of PR preparation and review.
- [x] Update open pull requests | Add evidence-backed Problem and Impact sections without changing original scope.
- [x] Validate current PR descriptions | Run the checker against every updated open PR body.
- [x] Validate hosted Harness CI | Confirm exact-head push CI and PR body gate pass.

## Pull-request allocation

- This task is implemented in a dedicated Harness PR stacked on the granular task-priority migration. Existing PRs remain unmerged.

## Verification

- Exact-head push CI [run 50853028442](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50853028442) passed both PR format gates, workflow validation, all 12 fast checks, repetition review, patch-applier contract and exact-head snapshot upload. Full checks were skipped because PR #53 was draft at that time.
- PR-description edit CI [run 50853218818](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50853218818) passed the body gate, workflow validation and fast checks.
- Ready-state exact-head full CI [run 50857584394](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50857584394) passed commit validation, PR-body validation, workflow validation, all 12 full checks, repetition review and patch-applier contract.
- All eight open PR descriptions (#45, #47, #49, #51, #52, #53, Resume Builder #33 and #38) have evidence-backed Problem and Impact sections and retain their severity rows and implementation/handoff content.
- The legacy checker on Harness PR branches #45, #47, #49, #51 and #52 still requires exactly the three original top-level sections. PR #47's ready-state run [50857529621](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50857529621) demonstrated this compatibility boundary: full repository checks passed, but its body gate rejected the five-section format. Those PRs remain draft until the updated validator reaches their base branch.
- The updated checker passed on PR #53, which is ready for review and remains stacked on PR #52. PR #52 has a separate commit-history validation blocker. Resume Builder PRs #33 and #38 retain successful full consumer validation.
- No PR was merged.
