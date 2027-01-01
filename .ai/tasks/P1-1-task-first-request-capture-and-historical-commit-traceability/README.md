# Task-first request capture and historical commit traceability

## Original request

"All commits must be tied with appropriate original tasks. Every my request must be written to the task files, you should handle the sub-tasks plan, and only after this you're allowed to perform additional changes. It's important to preserve the tasks history. Ensure this is in your rules and workflows. Change the harness appropriately and make appropriate fix"

## Severity

Substantial

## Priority

P1 - foundational governance gate; it must be established before further implementation work and prevents untracked requests or unverifiable commit ownership.

## Context and constraints

- The task record is the canonical owner of the user's original request, scope, constraints, acceptance criteria, subtask plan and implementation progress.
- Search active and archived task records before assigning ownership. Extend the best existing task when the request fits; create a new task only for a distinct outcome.
- Preserve original task wording and historical subtask labels. A renamed, completed or archived task must not erase the labels that earlier commits used.
- Do not rewrite user-authored commits to repair a task-record mismatch. Corrections must be explicit, auditable and distinguish contemporaneous task state from later historical reconciliation.
- Every implementation commit must resolve to one original task and one exact subtask label.
- The task plan and acceptance criteria must be recorded before implementation changes; the initial task-record commit is the only permitted first commit and must itself identify the original task and the request-capture subtask.
- Keep this change in Harness. Consumer repositories own their own request records; the Harness policy is reusable.

## Acceptance criteria

- Planned repository work is recorded in the owning repository's canonical task file before implementation. An accidental omission is recoverable through a later append-only task commit or exact-SHA mapping; it never requires rewriting existing history or stopping unrelated safe progress.
- The task record contains non-empty original-request text, not only a task title and checklist; legacy `Original task` and `Request` headings remain accepted.
- Existing active and archived task records are searched first; matching work is added to the correct parent task without losing its original request.
- The task plan contains dependencies, acceptance criteria and ordered actionable subtasks before implementation begins.
- Every non-merge authored commit is validated against an exact original task title and exact subtask label; generated merge commits inherit task ownership from their source PR.
- Historical task-label changes remain auditable; commits that used an earlier label continue to resolve without silently rewriting or erasing history.
- CI rejects missing task records, unknown task titles, unknown subtask labels, ambiguous ownership and unrecorded historical aliases.
- PR review checks task ownership and commit-to-subtask mapping, not only commit subject syntax.
- Session and continuation workflows enforce the task-first gate before responding with repository work or taking additional actions.
- Existing consumer PR #39's historical label mismatch receives an explicit, auditable task-history correction without rewriting user-authored commits.

## Dependency order

1. Capture the request and define stable task/history identity before implementation.
2. Enforce the task-first session gate and update canonical instructions/templates.
3. Implement exact commit mapping, SHA-specific historical reconciliation and regression tests.
4. Record the consumer-side PR #39 correction in its owning task without rewriting the user commit.
5. Validate the exact Harness head, complete full CI after readiness, and finish PR review.

## Subtasks

- [x] Record original request and plan | Capture this user request, constraints and acceptance criteria before implementation.
- [x] Define task history contract | Specify immutable original-task identity, exact subtask labels and auditable rename/completion history.
- [x] Enforce task-first session gate | Require task ownership and complete subtask planning before implementation.
- [x] Enforce commit task mapping | Validate exact original task and subtask against current or explicitly preserved historical task records.
- [x] Preserve historical labels | Keep renamed, completed and archived subtask labels resolvable without silently changing prior history.
- [x] Add traceability regression tests | Cover valid mappings, missing tasks, unknown labels, renames, archival and historical reconciliation.
- [x] Update Harness indexes and guidance | Keep AGENTS, session workflow, task/commit workflow and checker contract consistent.
- [x] Reconcile consumer historical mismatch | Correct PR #39's recorded task history without rewriting its user-authored commit.
- [x] Validate exact-head CI | Run task/commit checker tests, Harness fast/full checks and PR-format validation.
- [x] Assign PR allocation | Record the Harness implementation and consumer history-fix PRs.
- [x] Complete PR review | Inspect full diff, resolve all actionable findings and leave the focused PR ready for review.
- [x] Require original request content | Reject empty or placeholder-only task request sections.
- [x] Clarify merge commit identity | Define how generated merge commits inherit source-PR task ownership.
- [x] Record task-state corrections | Preserve an audit trail for premature completion markers.

## Verification

- Exact-head Harness fast validation [run 51307570293](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51307570293) passed commit-subject and PR-body gates, workflow validation, all 12 fast checks, 22 commit-message checker cases, 11 PR-range scenarios, repetition review, patch-applier contract and exact-head snapshot upload. All authored commits in the PR range passed; generated merge commits were excluded and inherit ownership from their source PR.
- Consumer historical correction PR #41 is ready for review; its exact-head ready-event validation [run 51304222860](https://github.com/Aeomanate/ChatGPT-Resume-Builder/actions/runs/51304222860) passed pin freshness, full target repetition inventory, target validation and Windows build/package inspection.
- Ready-event full validation [run 51308027131](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51308027131) passed full repository checks, commit and PR-body gates, workflow validation, repetition review and the patch-applier contract. Release lifecycle validation [run 51308027264](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51308027264) passed.

## Task-state correction log

| Commit SHA | Task item | Historical state | Correction and evidence |
|---|---|---|---|
| 66b895d4f88f353c5aed4f1638a3b8fdfd2bb7ee | Enforce commit task mapping | Marked complete before the historical mapping fallback existed. | The complete fallback landed in commit a5372a81b99eb1dde6417a8a567f7083f8d703bc; exact-head fast validation passed in run [51303767736](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51303767736). |
| a5372a81b99eb1dde6417a8a567f7083f8d703bc | Add traceability regression tests | Marked complete before the first hosted test run. | The initial archive fixture was rejected because its detail contained reserved wording. Commit 8765630150139ea4847bc51daf2a274e5a78542b corrected the fixture; run [51303767736](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51303767736) passed the PR-range checker self-test. |
| 06dcf957965021e5ed0a7e92e9c1c917ba8e306e | Require original request content | The workflow assertion was added before the parser implementation was included in the commit tree. | Run [51305442673](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51305442673) exposed the mismatch; the parser implementation landed in 84fa5fb53dcace1ea77474cceac3799e01a6d11d and later workflow validation passed in run [51305670657](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51305670657). |
| d74010d152f29a1437726ec2ceb39d2923d1e837 | Require original request content | The commit subject used the descriptive compound `placeholder-only`, which the earlier reserved-word check rejected too broadly. | Commit 907988a1c52c5b13321d2fd123bd4791c2261754 refined the token boundary and added positive/negative tests; exact-head validation passed in run [51307263168](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51307263168). |

## Pull-request allocation

- Harness PR #89 targets `dev` and owns the reusable task-first and historical traceability rules, validators and tests.
- Consumer PR #41 targets `dev` and owns the SHA-specific mapping for PR #39's user-authored commit; it remains a separate target-repository change.
- Harness PR #102 targets `dev` and fixes pre-integration commits whose trees predate `.ai/tasks`, preserving the configured warning and append-only repair policy.


## Follow-up request - flexible task traceability and workflow improvement

Original request (2026-12-23):

> Continue. Make the task check scripts not so strict: you should be able to work fast, just add a new commit with forgotten task. You shouldn't rewrite history each time. Add as a rule: after a lot of work, mistakes or stucks suggest what would be changed in rules or workflows to complete tasks faster and eliminate mistakes - maybe you need a new script for repetitive tasks.

### Scope and constraints

- Keep task capture as the normal first step, but allow implementation to continue when a task/subtask reference was accidentally omitted or a task entry was not yet committed.
- Repair omissions with a later, ordinary append-only commit that adds the missing task/subtask record and an auditable commit-to-task mapping; never rewrite existing history for a routine omission.
- Preserve exact user-authored commits and existing task wording. Do not weaken traceability for ambiguous ownership, fabricated task references or unrelated work.
- Distinguish recoverable bookkeeping omissions from substantive ownership ambiguity; use warnings/reconciliation rather than blocking all work for the former.
- After substantial work, repeated mistakes, failed validation loops or a stall, inspect whether rules, workflows or a small reusable script would prevent recurrence and propose concrete changes.

### Acceptance criteria

- Commit validation accepts a clearly identified recoverable missing-task case and reports the exact append-only repair needed; genuinely ambiguous/unmapped ownership remains blocking at PR readiness/merge.
- A dedicated reconciliation path can add a task/subtask after the fact and associate affected exact commit SHAs without changing those commits.
- Historical mappings remain narrow, explicit and auditable; no broad wildcard exemptions.
- Task-first capture remains preferred and required for planned work, but an accidental omission does not force history rewriting or halt unrelated safe progress.
- Workflow includes a retrospective trigger after substantial effort, repeated errors, stuck work or multiple failed validation cycles.
- Retrospective output proposes specific rule/workflow/script changes, explains the recurring failure it prevents and records accepted follow-up work in the appropriate task.
- Repetitive manual checks are evaluated for a small deterministic helper script with tests and concise logs.

### Ordered subtasks

- [x] Review commit-subject and PR-range validators; classify hard failures versus recoverable bookkeeping omissions.
- [x] Design append-only task reconciliation format and command/API, preserving exact-SHA evidence.
- [x] Update commit and PR-range validators to warn on recoverable omissions while keeping ambiguity blocking at final gates.
- [x] Add focused regression tests for omitted task records, later reconciliation, duplicate/ambiguous ownership and invalid mappings.
- [x] Update task-first, continuation and PR-readiness workflows with the relaxed policy and explicit repair procedure.
- [x] Add a workflow-improvement retrospective rule and reusable-script evaluation checklist.
- [x] Review repeated manual operations in this task and implement a helper only where deterministic repetition justifies it.
- [x] Run focused tests, Harness fast checks and exact-head CI; inspect the full diff and record outcomes.

### Append-only repair entries for this follow-up

- [x] Record flexible task reconciliation and retrospective rule | Preserve this follow-up request and its complete plan.
- [x] Record late task reconciliation | Accept exact task entries appended after an earlier commit.
- [x] Fix late task reconciliation flow | Skip per-SHA lookup when one exact late task entry resolves.
- [x] Test append-only task repair | Cover later task records without SHA aliases.
- [x] Relax task bookkeeping | Permit exact late task capture without rewriting commits.
- [x] Add workflow retrospective | Propose process or script improvements after repeated friction.
- [x] Update agent rules | Document append-only repair for forgotten task metadata.
- [x] Correct late repair checker | Fix shell/AWK escaping and warning output.
- [x] Allow forgotten task metadata | Accept one exact SHA mapping for an untagged commit subject.
- [x] Correct checker test count | Include the added append-only repair scenarios.
- [x] Document forgotten task repair | Prefer exact SHA mapping over history rewriting.
- [x] Clarify recovery rule | Describe SHA mapping for forgotten commit task metadata.
- [x] Update PR review policy | Review current task history and exact-SHA repair records.
- [x] Review final diff | Verify checker behavior, regression tests, documentation consistency and exact-head CI.

- [x] Reconcile late task commits | Add exact missing subtask labels in one follow-up commit.
- [x] Fix SHA repair test | Verify untagged subjects require a matching full commit SHA.
- [x] Test untagged historical commit | Verify PR-range validation rejects incorrect SHA mappings.

- [x] Record test corrections | Preserve the validation fixes and their exact task ownership.

- [x] Automate exact SHA task mapping | Add a tested helper that validates and appends one mapping row safely.
- [x] Test task mapping recorder | Add the helper self-test to fast and full adapter validation.
- [x] Document task mapping helper | Explain the append-only SHA repair command in utility guidance.

- [x] Fix task subject parser | Restore literal bracket matching for standard task-linked subjects.

- [x] Relax commit subject checks | Treat duplicate subjects as warnings when exact task ownership still validates.
- [x] Relax PR duplicate subject gate | Continue task validation after warning about repeated subjects.

- [x] Relax PR duplicate subject tests | Confirm repeated subjects warn while exact task validation still runs.

### Final validation

- Exact PR head `0a09de864511cc171cf55eb0a8140cb5f5fbbb9b` passed commit-message validation, PR body validation, workflow-definition validation, fast and full repository checks, repetition review, patch-applier contract, report uploads and exact-head snapshot build in CI run [51377975981](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51377975981).


## Follow-up request - CI task-mapping repair hint

Original request (2026-12-24):

> Make task mapping helper and include it as a hint error in ci if some commits missing in the description.

### Scope and constraints

- Reuse the existing `tools/harness/utilities/record_task_mapping.sh`; do not create a duplicate helper.
- When a PR commit fails task ownership validation because task metadata is missing or ambiguous, CI must print a concise, actionable repair hint with the exact helper path, required arguments and the full affected SHA.
- Distinguish the preferred append-only late task entry (when one unique task/subtask applies) from the explicit full-SHA mapping helper (when the subject is missing or ownership is ambiguous).
- Do not weaken final readiness validation, permit wildcard mappings, rewrite commits or hide the original validation error.
- Keep logs concise and show the exact failing commit SHA.

### Acceptance criteria

- CI error output names the failing commit and explains the append-only repair path.
- The error includes a copyable helper command template with `--task`, `--subtask`, `--commit`, `--reason` and `--root`.
- The hint is shown only for task-metadata/ownership failures; unrelated subject-format errors retain their relevant diagnostics.
- The helper's existing uniqueness, exact-SHA, original-request and subtask checks remain enforced.
- Self-tests verify the diagnostic contains the correct SHA and helper command for missing and ambiguous mappings.
- Fast and full CI use the same tested implementation; no duplicate checker or helper is introduced.

### Ordered subtasks

- [x] Record CI repair-hint request | Capture this request and its acceptance criteria before implementation.
- [x] Inspect helper and checker contracts | Confirm existing helper behavior, CI call path and failure classifications.
- [x] Add actionable missing-mapping diagnostics | Print exact SHA and copyable append-only repair command.
- [x] Add focused checker tests | Verify missing metadata, ambiguity, unrelated failures and command formatting.
- [x] Run helper self-test and Harness fast checks | Confirm existing helper behavior remains intact.
- [x] Run exact-head CI and review | PR #99 exact-head full CI and version validation passed.

- [x] Fix repair-hint self-test setup | Initialize the failing fixture SHA before checking the CI hint.
- [x] Add CI task-mapping repair hint | Preserve the exact task label used by the initial task-record commit and implementation.

### Local validation

- `bash tools/harness/utilities/check_pr_commits.sh --self-test` passed: 12 range/integration scenarios plus 2 task-repair hint cases.
- `bash tools/harness/utilities/check_commit_message.sh --self-test` passed: 30 cases.
- `bash tools/harness/utilities/record_task_mapping.sh --self-test` passed: 4 scenarios.
- CI uses the existing standard adapter entries for the PR-range checker and mapping helper; no duplicate helper was added.

### Hosted CI correction

- Initial push CI [run 51529876313](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51529876313) exposed a self-test fixture defect: `invalid_sha` was referenced before assignment. The production diagnostic path and other checks completed; the PR-range checker contract failed at that fixture.
- Added explicit SHA capture before validating the missing-metadata error output. The focused local self-test passes after the correction.

### CI correction

- CI run [51530348521](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51530348521) exposed two issues: the first task-record commit used a subtask label that had not yet been added to its task file, and the generated helper command escaped shell parameter expansions literally.
- Added the exact task label append-only and corrected the command template to expand the parsed task title/subtask. No existing commit was amended or rewritten.

### Successful exact-head validation

- CI [run 51531174217](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51531174217) passed the commit-message gate, PR-body gate, workflow validation, fast repository checks, repetition review, patch-applier contract and exact-head snapshot.
- The run validates the repaired task label and expanded shell variables in the helper command. Full checks were skipped because the PR was still draft; run the ready-for-review gate before merge.


## Follow-up - pre-integration commits without task trees

**Trigger:** While preparing the consumer's preservation-only branch archive, exact-head CI rejected a pre-integration commit whose tree predates `.ai/tasks`, despite the consumer explicitly configuring pre-integration validation as warning-only.

### Problem

The PR-range validator computes the legacy warning policy but unconditionally runs `git archive <commit> .ai/tasks`. A historical commit created before task records existed therefore fails before the warning-only path can apply. This blocks safe preservation of complete branch history even when later task records and exact-SHA repair evidence are available.

### Scope and constraints

- Preserve the existing integration-date boundary and `pre_integration_mode` semantics.
- For a commit without `.ai/tasks`, first attempt ownership resolution against the exact current PR-head task history; accept only one exact late task/subtask or valid full-SHA mapping.
- If ownership remains unresolved and the commit is warning-only under the configured legacy policy, emit a concise warning and continue.
- If the commit is enforced, unresolved task ownership remains blocking and must print the existing append-only repair hint.
- Do not weaken validation for post-integration commits, ambiguous ownership, malformed mappings or invalid exact-SHA rows.
- Do not rewrite or amend historical commits.

### Acceptance criteria

- A pre-integration commit with no task tree does not fail at archive extraction before the configured warning-only policy is applied.
- Exact current-head late task entries and exact-SHA mappings can resolve a commit whose own tree has no task directory.
- Unresolved pre-integration commits are warning-only only when the configured policy says `warn`.
- The same unresolved commit fails when policy is `enforce`, with the full SHA and append-only repair guidance.
- Regression tests cover missing task tree under warning and enforce modes, plus successful late SHA reconciliation.
- Existing helper, commit-message, PR-range and full Harness checks remain green.

### Ordered subtasks

- [x] Record missing legacy task-tree case | Capture the CI failure, scope and compatibility criteria before implementation.
- [x] Resolve task ownership without a commit task tree | Check current PR-head task history before applying legacy warning behavior.
- [x] Add missing-task-tree regression cases | Cover warning, enforce and exact-SHA late repair.
- [x] Validate Harness checks and exact-head CI | Confirm no post-integration or ambiguity checks were weakened.

- [x] Record missing legacy task-tree handling | Preserve the exact request-capture label used by the first task commit.
- [x] Add late task label | Keep the initial request-capture commit mapped without rewriting its subject.


### Missing-task-tree validation

- Local PR-range checker self-test passed 15 range/integration scenarios and 2 task-repair hint cases.
- Local commit-message checker passed 30 cases; task-mapping helper passed 4 scenarios; all 13 standard Harness fast checks passed.
- Ready-for-review CI [run 51595079549](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51595079549) passed PR commit validation, PR body validation, workflow checks, full repository checks and patch-applier contract.
- Harness version validation [run 51595068532](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51595068532) passed.
- The checker resolves missing-tree commits against current PR-head task history, warns on late resolution, accepts unresolved pre-integration commits only under warning policy, and keeps enforced unresolved ownership blocking with the full-SHA repair hint.


## Follow-up finding - promotion-discovered historical task subject mapping

**Finding (2026-12-26):** The first `dev` → `main` promotion validation found an older task-status commit whose subject omitted the required detail separator. The current task history contains one exact task/subtask owner, but the subject parser requires an explicit full-SHA mapping for this malformed historical subject.

### Scope and constraints

- Preserve the existing commit and all authored history; do not amend or rewrite it.
- Use the existing `record_task_mapping.sh` contract; store each mapping in the README whose H1 matches its `Original task` field.
- Map the exact task title and subtask label already recorded in the current task history.
- Do not place a mapping in a different task's README; the checker resolves SHA mappings within their owning task record.
- Do not weaken commit-subject validation or add warning-only exceptions.

### Acceptance criteria

- Each malformed historical status commit resolves to the original `Task and CI evidence` task and `Refresh exact-head validation record` subtask.
- The PR-range checker accepts each affected commit through its own exact mapping stored in the original task's README.
- The mapping repair passes the exact PR commit gate without rewriting the historical commit.

### Subtasks

- [x] Record historical mapping repair | Preserve the promotion finding, exact owner and append-only repair criteria.
- [x] Add exact historical SHA mapping | Resolve the existing task-status commit without changing its subject.
- [x] Correct mapping ownership | Place the SHA mapping in the README named by its original task title.
- [x] Add remaining status mappings | Preserve each additional historical status commit with its own exact SHA mapping.

## Follow-up finding - descriptive placeholder wording in commit subjects

**Finding (2026-12-26):** The commit-subject validator rejects the ordinary descriptive word `placeholder` anywhere in a subject. A valid, task-mapped commit that describes a historical placeholder subject is rejected even though it contains no unresolved template or missing value. The affected user-authored commit must remain unchanged.

### Scope and constraints

- Preserve the existing commit and its exact SHA; do not rewrite user-authored history.
- Keep rejecting unresolved placeholders, including standalone `placeholder`, `TODO`, `TBD`, angle-bracket templates and generic task/detail templates.
- Allow descriptive prose that uses the word `placeholder` in a meaningful sentence, such as “Map the preserved historical placeholder subject”.
- Keep the fix narrow; do not weaken task-title, subtask-label, separator or word-count validation.
- Add positive and negative regression cases to the existing checker self-test.

### Acceptance criteria

- The affected historical descriptive subject passes the existing commit-message validator without changing its commit.
- A subject whose detail is only `placeholder` remains rejected.
- TODO/TBD and angle-bracket placeholders remain rejected.
- Existing valid descriptive compounds such as `placeholder-only` remain valid.
- The existing commit-message checker self-test and Harness CI pass.

### Subtasks

- [x] Record false-positive finding | Preserve exact evidence and the no-rewrite constraint.
- [x] Narrow placeholder detection | Reject unresolved placeholder values without rejecting descriptive prose.
- [x] Add regression coverage | Test the historical descriptive subject and existing negative cases.
- [x] Validate exact PR head | PR #143 exact-head full CI and version validation passed.


## Follow-up validation reconciliation (2026-12-28)

- The CI task-mapping repair-hint follow-up merged as PR #99; exact-head full CI run #51532063231 and version validation run #51532063268 passed.
- The descriptive-placeholder follow-up merged as PR #143; exact-head full CI run #51958998602 and version validation run #51958998603 passed.
- Both changes preserve historical commits and use append-only task mapping; no authored history was rewritten.


## Follow-up request - make backlog discovery and task execution reliable

Original request (2026-12-28):

> Ok. Find the reason why you didn't answer me about current backlog. Provide another plan for fixing these instructions. You must know how to tackle the backlog and tasks.

Follow-up authorization:

> Ok. Proceed with changes.

### Finding

The existing rules require task-first capture, active/archive task searches and PR-overlap checks. The agent failed because it did not execute a complete repository inventory before answering a current-backlog question. The workflow also lacked a dedicated procedure for deriving task state from task records and live GitHub state, presenting a complete backlog, and selecting the next task.

### Scope and constraints

- Make `TASKS_AND_COMMITS.md` the canonical owner of backlog discovery, task selection, task-state interpretation and task execution order.
- Make `WORKFLOW.md` require backlog discovery before answering backlog questions, resuming work or selecting a task.
- Preserve the existing task folder format, priority/subpriority ordering, append-only history, task-first commit gate and no-standalone-PR rule for backlog-only capture.
- Use task records as the source of original requests, scope, dependencies, acceptance criteria and progress.
- Derive current execution state from task checklists, dependencies, active branches, open PRs, merged PRs and exact current repository state.
- Inspect all active task records for a complete backlog answer. Search archived records when establishing ownership, recovering prior decisions or checking whether a request was already completed.
- Compare open PRs, unmerged task branches and merged PRs in the current development release window before selecting or opening work.
- Keep semantic task ownership and state classification under agent/reviewer judgment. Add automation only when it can deterministically reduce repeated mechanical work.
- Keep Harness repository work within this repository and preserve user review, readiness and merge authority.

### Acceptance criteria

- A current-backlog question triggers a complete active-task inventory and a live PR/branch/release-window reconciliation before the answer.
- A task continuation triggers current task-record, branch, PR and dependency verification before implementation resumes.
- The workflow defines consistent derived states: Ready, In progress, Blocked, Deferred, Awaiting review and Complete, with evidence required for each.
- Backlog reports include task link, priority/subpriority, derived state, remaining work, dependencies and current PR/branch or required owner action.
- Task selection always checks existing active and archived owners, current PRs, unmerged branches and merged work in the current release window.
- Existing matching tasks receive follow-up scope while preserving their original request and historical subtask labels.
- New task creation requires a distinct independently reviewable user-requested outcome with no suitable existing owner.
- The session workflow has one consistent preflight order: mandatory shared reading set, live repository state, task discovery/current-state reconciliation, then task-specific work.
- Implementation order is explicit: task plan commit, ordered subtasks, validation, overlap review, handoff and archive after verified completion.
- Documentation links, task/commit checks, workflow validation and applicable Harness fast checks pass.

### Pull-request allocation

- Harness PR #218 targets `dev` and owns the backlog inventory, task-state and task-execution workflow update.

### Backlog audit finding

The complete active-task inventory and archived-task ownership search found the previously discussed complex-shell-to-Python migration absent from current task records. It is captured as `.ai/tasks/P2-4-migrate-complex-harness-scripts-to-python/README.md`. The user-approved scheduling condition (Harness PR #1 and PR #2 merged) is satisfied; implementation remains pending. The existing P1-0 session patch-applier distribution task retains its separate stable-channel and independent-consumer acceptance work.

### Ordered subtasks

- [x] Capture backlog-discovery failure | Record this request and its complete implementation plan.
- [x] Define task-state interpretation | Derive state from task records, dependencies and GitHub evidence.
- [x] Define complete backlog inventory | Require active-task, PR, branch and release-window reconciliation.
- [x] Define task selection and resumption | Extend existing owners and resume work using verified state.
- [x] Unify session startup order | Resolve the full preflight before task-specific discovery.
- [x] Define backlog reporting contract | Show remaining work, dependencies and owner actions with evidence.
- [x] Validate workflow consistency | Check links, task rules, workflow structure and relevant tests.
- [ ] Review final diff and handoff | Confirm scope, overlap, exact-head checks and owner review state.
- [x] Correct severity guidance punctuation | Restore clear grammar after Markdown punctuation normalization.
- [x] Define backlog discovery | Add canonical inventory, state derivation and selection workflow.
- [x] Unify session task discovery | Align startup order and require live backlog reconciliation.
- [x] Require backlog reconciliation | Link the backlog procedure from root agent instructions.
- [x] Record backlog PR allocation | Link the focused implementation to PR #218.
- [x] Reconcile backlog subtasks | Record implementation progress and exact commit ownership.
- [x] Capture deferred script migration | Restore the missing deferred modernization outcome as task P2-4.

- [x] Normalize changed Markdown punctuation | Apply the current content policy to the changed task records and workflow documentation.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 6f46f41035bebe5dc8c3790ec30c134babb42234 | Task-first request capture and historical commit traceability | Normalize changed Markdown punctuation | Preserve the punctuation-normalization commit without rewriting its history. |
