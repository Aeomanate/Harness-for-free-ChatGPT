# Portable pull request review workflow

## Original request

Reconstruction from the user's request: create a general pull-request review workflow that applies to the Harness repository and to repositories that consume the Harness.

## Severity

Additive

## Context and constraints

- Keep the review procedure in a separate pull request from those fixes.
- Use reusable workflow and documentation principles from [Aeomanate/ClaudeTooling](https://github.com/Aeomanate/ClaudeTooling), especially its [workflow](https://github.com/Aeomanate/ClaudeTooling/blob/main/claude/skills/orchestrator/shared/rules/workflow.md), [agent](https://github.com/Aeomanate/ClaudeTooling/blob/main/claude/skills/orchestrator/shared/rules/agents.md), [documentation](https://github.com/Aeomanate/ClaudeTooling/blob/main/claude/skills/orchestrator/shared/rules/documentation.md) and [style](https://github.com/Aeomanate/ClaudeTooling/blob/main/claude/skills/orchestrator/shared/rules/style.md) rules, [plan rules](https://github.com/Aeomanate/ClaudeTooling/blob/main/claude/skills/orchestrator/rules/plan.md), and independently loadable role workflows.
- Store reusable roles and workflows as independently loadable components; load only the roles and procedures relevant to the current task.
- Include a dedicated `PR reviewer` role with explicit review responsibilities, evidence standards and boundaries.
- After the workflow is implemented, use it to review the corrected pull requests again and compare its findings with the earlier review.
- Keep the procedure independent of Claude-specific tools, GitLab conventions, personal machine setup and project-specific naming.
- Do not include commit identifiers, temporary paths, session artifacts or internal prompt text.
- Separate review findings from implementation, approval and merge decisions.
- Require the implementation owner to fix safely actionable findings and repeat review/validation before user handoff; stop only at a genuine decision boundary and explain the decision path.
- Surface every dirty workaround to the user and compare it with the root-cause correction and strongest credible advanced/reliable alternative in a decision table. Explain reliability, failure modes, complexity, maintenance, compatibility, cost, delivery risk and residual debt; label any interim workaround with owner and removal trigger.

## Acceptance criteria

- The roles and workflows are modular, independently loadable and portable across the Harness and consuming repositories.
- The dedicated PR reviewer role defines scope, evidence classes, severity, actionable reporting and decision boundaries.
- Reviews verify automated claims against their actual triggers, implementation and results.
- Corrected PRs are reviewed again and findings are compared across passes.
- The workflow is validated against the Harness and a consuming-repository example and does not assume authority to implement, approve or merge.
- The implementation workflow continues through in-scope fixes and rechecks until no actionable defect remains before handing a PR to the user as ready for review.

## Execution order

1. Confirm PR #1 and PR #2 are merged through the user's review process (satisfied).
2. Complete Task 04's real-consumer runtime acceptance.
3. Design and implement the reusable, optionally-loaded role and workflow structure in a separate pull request.
4. Add and validate the `PR reviewer` role and its supporting review procedures.
5. Re-review the corrected pull requests with the new workflow; record coverage, findings and differences from the earlier review.

## Subtasks

- [x] Define modular role structure | Specify discovery, loading, ownership and composition of reusable roles and workflows.
- [x] Define the PR reviewer role | Set review scope, evidence standards, severity, reporting and decision boundaries.
- [x] Keep revision references readable | Identify exact reviewed revisions through stable links without raw IDs in narrative reports.
- [x] Define portable review scope | Specify how to identify the intended base, proposed changes and complete review range.
- [x] Classify review evidence | Distinguish confirmed defects, risks, assumptions and behavior that appears correct.
- [x] Define implementation correction loop | Require in-scope fixes, exact-head re-review and user-visible decision paths before ready handoff.
- [x] Define dirty-fix decision disclosure | Require alternatives table, reliability/maintenance trade-offs and explicit interim-workaround removal conditions.
- [x] Review ownership and contracts | Check architecture, security, compatibility, documentation and consumer boundaries.
- [x] Verify automated claims | Trace each claimed check to its actual trigger, implementation and result.
- [x] Consolidate review findings | Produce one actionable review report with evidence, impact and acceptance conditions.
- [ ] Re-review corrections | Verify fixes against the original findings and check for regressions after Task 04 consumer acceptance.
- [ ] Compare review effectiveness | Record additional, missed, changed and correctly dismissed findings across review passes.
- [ ] Validate consumer portability | Exercise the procedure against both the Harness and a consuming-repository example.
- [x] Keep review independent | Define review as separate from implementation, approval and merge authority.
- [x] Integrate navigation | Add the workflow and role entry points to canonical indexes and repository navigation.

## Pull-request allocation

## Review status

- PR #47: exact-head push CI [run 50677896476](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50677896476) passed both PR format gates, workflow validation, all 12 fast checks, repetition review, patch-applier contract and exact-head snapshot upload. Full validation was skipped under draft policy.
- PR #45: implementation review found a missing dependency-preflight regression case; the later pass also corrected early-failure fixture cleanup and its newline diagnostic. Exact-head fast CI [run 50760682118](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50760682118) passed. Separate-consumer acceptance and stable publication remain open.
- PR #49: task moves, archive paths and ownership were reviewed; no actionable defect found. Exact-head fast CI [run 50650765715](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50650765715) passed.
- PR #51: implementation review added workflow assertions for container hardening; a later pass added `GITHUB_STEP_SUMMARY` to the probe and regression loop. One test invocation typo was exposed by CI and corrected. Exact-head fast CI [run 50761169770](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50761169770) passed. Task 04's real-consumer acceptance remains pending.
- Consumer PR #38 in `Aeomanate/ChatGPT-Resume-Builder`: found a major compatibility issue. Its full adapter installs LibreOffice at runtime with `sudo apt-get`, invokes fontconfig and expects Nunito Sans; the isolated default container is non-root, read-only and network-off. The existing consumer caller supplies no custom image. The consumer owner must choose a compatible dependency-image strategy before real-consumer acceptance.

**Sequencing deviation:** Task 05's planned order required Task 04 real-consumer acceptance before design. The review workflow was implemented before that external gate completed. This does not waive Task 04; end-to-end consumer portability and final correction re-review remain blocked on it.

## Pull-request allocation\n\n- PR #47 — modular PR reviewer role and portable review workflow; implementation review and current cross-repository findings are recorded above; Task 04 consumer acceptance and final portability re-review remain pending.
