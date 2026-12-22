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
- All currently open PRs in the Harness and Resume Builder repositories have evidence-backed Problem and Impact content.
- PR descriptions retain their existing implementation and handoff information.
- Legacy Harness PRs that must be reviewed before the strict validator reaches `dev` may temporarily retain Problem and Impact as subsections under Original task; convert them to top-level sections once the validator is available in their base branch.

## Subtasks

- [x] Define problem and impact contract | Specify distinct evidence-based meanings and exact PR section order.
- [x] Extend PR body checker | Require non-empty non-placeholder Problem and Impact sections.
- [x] Expand checker regression tests | Cover missing, empty and placeholder sections while preserving existing checks.
- [x] Update canonical workflow guidance | Make the problem-impact requirement part of PR preparation and review.
- [x] Update open pull requests | Add evidence-backed Problem and Impact sections without changing original scope.
- [x] Validate current PR descriptions | Check section content, severity rows and compatibility with each PR's current validator.
- [x] Validate hosted Harness CI | Confirm exact-head push CI and PR body gate pass.
- [ ] Complete top-level body rollout | Convert legacy-compatible Problem/Impact subsections to top-level headings after PR #53 reaches `dev`.

## Pull-request allocation

- PR #55 targets current `dev` and reapplies this task on the integration head. PR #53's merge commit is not reachable from current `dev`; its changes were merged into a stale stacked base and are not part of the stable release batch.

## Verification

- Exact-head push CI [run 50853028442](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50853028442) passed both PR format gates, workflow validation, all 12 fast checks, repetition review, patch-applier contract and exact-head snapshot upload. Full checks were skipped because PR #53 was draft at that time.
- PR-description edit CI [run 50853218818](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50853218818) passed the body gate, workflow validation and fast checks.
- Ready-state exact-head full CI [run 50858157777](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50858157777) passed commit validation, PR-body validation, workflow validation, all 12 full checks, repetition review and patch-applier contract.
- Follow-up body-edit CI [run 50858409879](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50858409879) passed commit validation, PR-body validation, workflow validation and fast repetition review; full checks were skipped because the event changed only the PR description.
- All eight open PR descriptions (#45, #47, #49, #51, #52, #53, Resume Builder #33 and #38) have evidence-backed Problem and Impact content and retain their severity rows and implementation/handoff information.
- Harness PRs #45, #47, #49 and #51 are ready in a temporary legacy-compatible format: Problem and Impact are `###` subsections inside `## Original task`, so their existing three-heading checker still accepts them. Their exact-head full checks passed before this body-only migration; PR #47's run [50857529621](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50857529621) passed full repository checks but rejected the earlier five-top-level-heading body. The current bodies have the exact three required H2 headings, all severity rows and both Problem/Impact subsections.
- PR #52 remains draft because commit-range validation rejects assistant-authored commit `caa62c8c46db9eafe83129d7df19353158f9025d`; all other full checks passed in [run 50850750296](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50850750296). Correcting it requires an authorized history rewrite. Its body is now legacy-compatible.
- PR #53's exact-head validation passed on its stale stacked base, but its merge commit is not in current `dev`. PR #55 carries the implementation onto current `dev`; its hosted validation is pending.
- The initial draft event correctly rejected the legacy three-section body after the new validator entered the PR merge ref. Updated PR #55 to the required five-section format. Exact-head fast validation [run 51181294040](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51181294040) passed commit subjects, PR body format, workflow definitions, all 12 fast checks, changed-file repetition review, patch-applier contract and exact-head snapshot upload. Full checks were skipped because the PR remains draft.
- No release PR was merged.
