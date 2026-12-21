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
- [ ] Expand checker regression tests | Cover missing, empty and placeholder sections while preserving existing checks.
- [x] Update canonical workflow guidance | Make the problem-impact requirement part of PR preparation and review.
- [ ] Update open pull requests | Add evidence-backed Problem and Impact sections without changing original scope.
- [ ] Validate current PR descriptions | Run the checker against every updated open PR body.
- [ ] Validate hosted Harness CI | Confirm exact-head push CI and PR body gate pass.

## Pull-request allocation

- This task is implemented in a dedicated Harness PR stacked on the granular task-priority migration. Existing PRs remain unmerged.
