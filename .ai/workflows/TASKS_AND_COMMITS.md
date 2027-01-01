# Tasks and commits

This file owns task decomposition, task records, commit identity and cumulative pull-request descriptions.

## Original tasks

- Derive each general task from the user's actual request. Preserve scope and intent; polish wording without adding requirements.
- Keep the original task general: describe the requested outcome, not implementation steps.
- Preserve the user's wording when available. If unavailable, write a task-specific reconstruction grounded in surviving evidence and label it as a reconstruction. Never invent a quotation.
- Use one short, stable task title for its task folder, commits and pull-request description.
- Do not promote an assistant proposal into a user requirement.
- Every planned repository-work request must be captured in the owning repository's canonical task file before implementation, cleanup or PR mutation. Read-only discovery needed to identify the correct owner is allowed. If an omission is discovered after work begins, use a later append-only task entry or exact-SHA mapping; never rewrite existing commits for routine bookkeeping.
- Preserve the user's original request verbatim when available. Add scope, constraints, dependencies, acceptance criteria and the complete actionable subtask plan before implementation begins.
- The task README must contain non-empty, actual user-request text under `## Original request`. Existing records using `## Original task` or `## Request` remain valid; empty sections, template placeholders, TODO and TBD text do not count.
- Commit the task-record update first for planned work, with a subject mapped to the exact original task title and request-capture subtask.
- If an omission is discovered after implementation has begun, continue safe work and repair it with a new ordinary commit; never rewrite existing commits for routine task bookkeeping. The PR-range checker accepts the repair when the current PR-head task history contains exactly one task with the exact original title, exact subtask label and non-empty original request.
- Late repairs emit a warning. Duplicate/ambiguous ownership, mismatched labels and missing current task records remain blocking at PR readiness.
- Use SHA-specific Historical commit mappings when task identity changed, when the exact task/subtask cannot otherwise be represented by one current task entry, or when a subjectless commit has multiple possible late task owners. A single exact SHA row is sufficient to disambiguate the commit; do not amend or rewrite it.
- A SHA-specific mapping is authoritative for that exact commit. Its task title and subtask label must resolve to one current task record with a non-empty original request and an existing checklist item, but they may differ from legacy commit-subject wording. This is a narrow historical repair, not a bypass for unmapped commits.
- When a commit subject omitted task metadata, first accept one uniquely appended task/subtask pair in the current PR-head task history and emit a warning; do not require a per-SHA row for that unambiguous repair. If multiple late entries could own the commit, use `tools/harness/utilities/record_task_mapping.sh` with the exact task, subtask, full SHA and reason. Keep ambiguous ownership blocking, but never rewrite the commit.

## Workflow improvement retrospective

After a substantial work session, repeated validation failures, avoidable mistakes, or a blocker that required multiple attempts:

- Briefly identify the concrete source of friction and the time/steps it caused; do not make speculative process changes.
- Suggest specific changes to rules, workflow order, CI gates or reusable scripts that would prevent the same issue or shorten the next run.
- Check whether an existing script or connector action already covers the repetitive step before proposing another tool. Prefer extending a tested helper over creating a parallel path.
- Automate deterministic repeated work when the script can provide clear short logs, fail safely and include regression tests.
- Batch related implementation-file edits for one task/subtask into one commit where practical; keep task capture as its own first commit, then avoid one-file commits that each retrigger full CI. When using GitHub APIs, prefer one Git tree/commit/ref update for a related file set.
- Record accepted improvements as subtasks in the owning task before implementation. Keep unrelated improvements in the backlog and do not silently expand the active PR.
- Include the most useful improvement suggestions in the handoff/status report; omit this section when no meaningful friction occurred.

## Backlog discovery and task-state reconciliation

This section owns the complete inventory used to answer backlog questions, resume work and select the next task.

### When a complete inventory is required

Run this procedure before:
- answering what remains in the current backlog or asking for the next task;
- resuming, continuing or reprioritizing work after an interruption or handoff;
- selecting an owner for a newly requested outcome;
- opening or continuing an implementation PR.

A narrow question about one known task may use a focused inventory after verifying that task's owner, current branch, PR and dependencies. Expand the scan whenever ownership, duplication or current state is uncertain.

### Inventory sources and read depth

1. Read every active task README under `.ai/tasks/P<priority>-N-*/`. Capture its original request, priority, acceptance criteria, dependencies, unchecked subtasks, PR allocation and explicit deferral/blocker notes.
2. Search archived task titles and summaries for related prior requests, completed outcomes, renamed owners and historical decisions. Read matching archive records and artefacts before deciding that work is new.
3. Fetch the live repository branch inventory. For every branch other than retained `main` and `dev`, determine whether its head contains commits not reachable from current `dev`, regardless of branch name. Inspect each such branch's exact commit range, task record and PR references. Record unowned work as a reconciliation finding; do not infer ownership from branch names alone.
4. Fetch every open PR, including its base, head, draft/ready state, exact head, changed paths, task allocation and latest validation evidence. Read full bodies and diffs for candidates that may own or overlap the requested work.
5. Identify the latest reachable `main` → `dev` synchronization. Inventory every PR merged directly into `dev` after that synchronization and reconcile the outcomes against active task records.
6. Compare task records with branches, PRs and merged outcomes. Record contradictions, missing allocations, unmerged completed implementation and stale progress markers for reconciliation.

For a complete backlog answer, inspect every active task README and reconcile all open PRs plus every non-`main`/`dev` branch with commits not reachable from current `dev`. Archive search is broad enough to identify prior ownership; read the matching archived records in full. Use the current exact branch/PR state from GitHub. Prior summaries, task notes and old CI reports are navigation evidence only.

### Derived task states

Derive a task's current state from its record and live repository evidence. Do not add a state field to every task record solely to duplicate this derived information.

| State | Evidence required |
|---|---|
| **Ready** | Incomplete acceptance/subtasks, dependencies satisfied, and no active implementation branch or PR currently owns the work. |
| **In progress** | A current task branch or PR contains unfinished implementation or validation work. |
| **Blocked** | A specific unmet dependency, user decision, permission or external action prevents the next subtask. Name the exact dependency and owner action. |
| **Deferred** | The user or task record explicitly postpones the work or defines a later scheduling condition. State that condition. |
| **Awaiting review** | Implementation and required validation are complete, with an open PR awaiting owner review, readiness or merge. Report the actual PR state. |
| **Complete** | Acceptance criteria and required subtasks are satisfied, implementation is integrated, and no required owner action remains. Archive the task according to the task-record rules. |
| **Needs reconciliation** | The task record conflicts with live branch/PR/merge evidence, or evidence is insufficient to support another state. Describe the mismatch and the next verification. |

A checked checklist alone does not establish completion. An open PR with finished implementation is Awaiting review. A closed or merged PR does not establish completion until the task's acceptance criteria and remaining subtasks are verified. A task with explicit deferral remains Deferred until its scheduling condition is met.

### Selecting and resuming work

1. Resolve the user's requested outcome and whether they named a task, asked to continue current work, or asked for the next backlog item.
2. Find candidate owners in all active tasks; search archives for earlier ownership and completed equivalents.
3. Reconcile candidate tasks with open PRs, unmerged task branches and merged work in the current development release window.
4. Compare original requests, root problems, expected behavior, acceptance criteria and actual diffs. Titles and paths are discovery clues; semantic ownership requires evidence.
5. Extend the best existing task when its scope owns the outcome. Preserve its original request and every subtask label already used by commits. Add a follow-up section and new subtasks for new scope.
6. Create a new task only for a distinct, independently reviewable, user-requested outcome with no suitable existing owner.
7. Resolve dependencies before priority ordering. Among eligible Ready tasks, use the established P0-to-P4 priority and ascending N subpriority. Resume a task already in progress when the user asks to continue that work.
8. If multiple owners remain plausible, preserve the ambiguity and ask the smallest question that resolves ownership. Do not guess or create a duplicate task.

### Task execution lifecycle

1. Complete the mandatory repository preflight and verify the live branch, PR and exact head.
2. Read the owning task and the artefacts needed to establish its current state.
3. Update the canonical task record with the user's request, scope, constraints, dependencies, acceptance criteria and complete ordered subtask plan.
4. Commit the task-record update first, using the exact original task title and request-capture subtask label.
5. Implement one coherent ordered subtask at a time. Before each commit, update progress and validate the exact task/subtask mapping.
6. Run focused checks, inspect the full diff and perform the required semantic overlap review. Resolve actionable in-scope findings before handoff.
7. Reconcile the task record with exact-head CI and PR state. Keep transient CI results in workflow runs and PR links.
8. After every merge into `dev`, rescan all open dev PRs and unmerged task branches against the newly merged outcome and current release window.
9. Archive only after acceptance, implementation integration and required subtasks are complete.

### Backlog answer contract

A current-backlog answer must be grounded in the completed inventory. Include every unfinished active task and every in-progress or awaiting-review task; group completed/archived work separately when it explains a dependency or prior decision.

Use a compact table with:
- task link and priority/subpriority;
- derived state and the evidence supporting it;
- remaining actionable subtasks;
- dependencies or explicit deferral conditions;
- current PR/branch and exact owner action.

List any open PR or unmerged branch that lacks a clear task owner as a reconciliation finding. Distinguish confirmed repository state, inference and unknowns. State the inventory scope and current branch head. Never present a partial search as the complete backlog.

## Task ownership gate

Before creating a task, complete the [backlog discovery and task-state reconciliation procedure](#backlog-discovery-and-task-state-reconciliation). Use its verified inventory as the ownership and overlap baseline.

Then apply these creation-specific decisions:

1. Extend the best existing task when its original request, intended outcome and acceptance criteria own the new work. Add a follow-up section and ordered subtasks; preserve the original request and every historical subtask label.
2. Split cross-cutting work among existing task owners when each part has a distinct reviewable outcome. Keep one owning PR for each root problem under the one-root-problem/one-PR rule.
3. Create a new task only for a distinct, independently reviewable, user-requested outcome that no existing task reasonably owns.
4. Before implementation, record the user's request, scope, constraints, dependencies, acceptance criteria and complete ordered subtask plan in the canonical task record.
5. Commit that task-record update first. Its commit subject must use the exact task title and exact request-capture subtask label from the task record.
6. For planned work, make no implementation or additional repository changes until the task record and plan are committed. If work has already begun before an omission is noticed, continue safe progress and repair it append-only; read-only owner discovery and task-record planning are always allowed.


## One root problem, one PR

A development release must not contain multiple PRs that independently fix the same root problem or deliver the same requested outcome.

Before creating a PR, and before continuing implementation in a new PR, inventory and compare:

- all open PRs targeting \`dev\`;
- all active task branches with commits not reachable from current \`dev\`;
- all PRs merged into \`dev\` since the latest \`main\` → \`dev\` synchronization;
- the owning task records and their original requests.

Compare the actual root problem, requested outcome, expected behavior, acceptance criteria and implementation diff. Similar titles or changed paths are only clues; neither proves duplication or independence.

When two PRs address the same root problem or requested outcome, keep one owning PR: move the new changes into the most general coherent related PR, expand that PR when appropriate, and close the duplicate only after preserving its useful work. Do not keep a narrow “current new PR” merely because implementation has already started there.

Keep separate PRs only when each has an independently reviewable outcome and either can be merged without the other. Record the concrete distinction in the PR Handoff overlap review. If the earlier work is already merged, do not repeat its fix; verify the merged behavior and create at most one corrective PR only for a demonstrably distinct missing behavior or regression.

After every merge into \`dev\`, repeat the inventory against the newly merged outcome and every remaining open dev PR/task branch. Consolidate repeated work before marking any remaining PR ready. The agent/reviewer owns semantic judgment; CI validates the required review record but must not claim that text similarity or path overlap proves semantic uniqueness.

## Out-of-scope task capture

When work on an active pull request reveals an actionable task outside that PR's scope:

- Check the canonical task list and update an existing matching task rather than creating a duplicate.
- Add or update the task record on the same working branch so it is included in the active PR; do not defer the record to a separate PR, an untracked note or a later session.
- Record the purpose, scope, dependencies/order and acceptance criteria.
- Keep the task record separate from the current PR's implementation; recording the follow-up does not expand the PR's code scope.
- If the repository has no canonical task list, identify or establish its canonical location before adding the record.
- For a backlog-only request with no active implementation branch, update or create the task record without opening a pull request solely for that record; carry it with the next focused implementation change.

## Severity

Assign severity from the actual requested outcome and the behavior or structure changed by the implementation. Severity describes the nature of the requested change. Urgency, effort, risk, line count, system importance and surrounding context belong in priority and impact analysis.

- **Substantial**: the requested change itself alters the structure, meaning, compatibility, lifecycle or ownership of an established item or contract. Examples include a changed schema or interface, changed persistence/lifecycle semantics, an architectural or ownership-boundary change, a changed authoritative workflow/merge/release contract, or a migration required by one of those changes.
- **Additive**: the requested change adds a distinct capability, integration, document, test suite or tool while leaving existing behavior, structure, meaning, compatibility, ownership and contracts intact. A new fallback or optional path is additive when it supplements the existing contract rather than replacing or redefining it.
- **Fixes**: the requested change repairs incorrect, missing, unreliable or incomplete implementation of an existing intended behavior or contract, or makes a minor adjustment within that behavior. This includes bug fixes, permission/error handling, missing data bindings, validation corrections, robustness fixes, stale values, broken links and formatting.
- **Classify the delta, not the subject matter**: working on a critical workflow, security boundary, release process or established contract does not by itself make a change Substantial. Repairing code that incorrectly implements an unchanged contract is Fixes. Adding a separate capability around an unchanged contract is Additive. Only changing the contract itself is Substantial.
- **Do not inflate severity with context**: preservation requirements, compatibility constraints, tests, acceptance criteria, implementation safeguards, impact statements and statements that an existing contract must remain unchanged are not separate Substantial tasks. Do not place them in a higher-severity row unless the user explicitly requested a change to that contract and the implementation actually changes it.
- **Use evidence**: compare the original request and before/after behavior or structure. The task record should state the concrete contract/structure changed for Substantial, the new independent capability for Additive, or the defect repaired for Fixes. If no existing contract or structure is demonstrably changed, do not classify the task as Substantial.
- Split genuinely independent outcomes when each can be reviewed separately. For one cohesive PR containing multiple inseparable requested outcomes, classify each actual original task in its appropriate row; the PR's generated release severity is the highest severity among those actual tasks: Substantial > Additive > Fixes.
- The pull-request Original task section uses exactly three severity rows: Substantial, Additive and Fixes. Put only actual user-requested outcomes in those rows. Render an empty row with `&mdash;`. Keep preservation context and implementation details out of severity rows.
- The release-note generator reads this explicit source classification and selects the highest non-empty row. It does not infer semantic severity from PR titles, labels, file paths, diff size or wording. Reviewers/agents must classify the actual requested change using this policy; CI validates the metadata shape and completeness, not subjective correctness.

## Task records

- Active task folders use `.ai/tasks/P<0-4>-N-<task-name>/`. `P0` is highest priority and `P4` lowest. `N` is a non-negative integer subpriority within the selected `P`: lower values come first, and each active task within the same priority has a distinct `N`. The same `N` may be used under different priorities. `N` is an ordering value, not a task identifier; it is not globally unique and is not preserved as an identity.
- Start each priority's ordering at `N=0`; assign increasing values in the intended order. When inserting or reprioritizing a task, manually choose its position and renumber affected siblings within that priority as needed. When a task changes priority, rename its folder and assign an appropriate `N` in the destination priority; update every affected link in the same change.
- Priority is urgency/order, not severity or effort. Assign it from blockers, dependencies, delivery impact and timing; do not infer it from severity. Keep unused priority levels available.
- Priority guidance: `P0` - immediate blocker or critical security/release risk; `P1` - high-impact next work or a prerequisite that unblocks P0; `P2` - important planned work without an immediate blocker; `P3` - deferred, low-urgency improvement; `P4` - housekeeping/backlog to schedule after higher-priority work. Apply these manually, considering dependencies and delivery impact.
- Each active task folder contains README.md with the original request, exactly one severity, one priority with rationale, relevant context/constraints, observable acceptance criteria, PR allocation and actionable subtask checklist; `artefacts/` holds supporting research, evidence, drafts and handoff material.
- Keep acceptance criteria focused on the completed outcome; subtasks track implementation progress and next actions.
- Keep subtasks short and actionable. Check an item only when its stated result is complete.
- Treat the H1 original task title as stable identity. Do not silently rewrite it after commits reference it.
- Treat every subtask label used by a commit as immutable history. Do not rename or delete it when wording or scope changes; mark it complete when appropriate and add a new subtask with the corrected wording.
- Preserve task records and exact labels when moving folders or archiving. Archive completed tasks without deleting their original requests, subtasks or supporting evidence.
- If a task/subtask reference is absent from an earlier commit's own tree, first check whether the current PR-head task record contains one exact matching task title and subtask label with a non-empty original request. If so, accept it as a late append-only repair and emit a warning; no per-SHA row or history rewrite is required.
- Keep Historical commit mappings for commits whose subject omitted task metadata, genuine historical identity changes or cases where the exact task/subtask cannot be represented by one current task record. Such rows must contain the exact full commit SHA, exact original task title, exact subtask label and a concise evidence-based reason. One exact row repairs the omission; routine history rewriting is prohibited.
- The PR-range validator must reject duplicate/ambiguous task ownership, malformed mappings, mismatched labels and commits with no exact current or historical task resolution. At PR readiness, all authored commits must resolve; a warning about a late repair is informational, not an ownership exemption.
- When the target branch advances while a PR is open, validate only commits reachable from the PR head but not from the current target-branch ref. Do not revalidate commits already present in the updated base, even when the PR's original base SHA predates that integration.
- When every subtask is complete, move the folder to `.ai/tasks/archive/<task-name>/` and remove both the priority and subpriority prefix.
- Task records track implementation progress; design/specification documents own durable behavior and decisions.
- Task records own durable scope, decisions, acceptance criteria and implementation progress; they are not per-run CI logs.
- Keep CI run results in the immutable workflow run and its uploaded report/artifact. Link the latest relevant run from the PR body or the owning task's artefacts when durable evidence is needed; do not copy transient run IDs/statuses into task README files after validation.
- Never create a commit solely to append the result of the CI run that tested the preceding commit. That changes the tested head, makes the recorded result stale and can create a self-invalidating validation loop. After CI completes, update the PR body with the run link; a PR-body update is not a source commit.
- When a validation failure requires a code or task change, make that change under the owning task's exact subtask label, then validate the new head. Update task progress in the task-scoped implementation commit where practical; do not create a generic evidence-only maintenance commit.
- A final task-status change belongs in the same task-scoped commit that completes the work, or in a later substantive task commit with its own exact original-task/subtask mapping. Never weaken subject enforcement or invent a generic task label to record CI evidence.

## Validation command roots

- In a consuming repository, invoke shared utilities through `.harness/tools/harness/utilities/` with `HARNESS_WORKSPACE_ROOT="$PWD"`.
- When working inside the Harness repository, invoke them through `tools/harness/utilities/`.

## Commits

Use this subject format:

[Original task title] Exact task item label: concise detail

- Copy the exact task title and checklist label. Never use a placeholder.
- Task-item labels are at most eight words; detail after the colon is at most fifteen words.
- Reject unresolved placeholders such as TODO, TBD, angle-bracket templates and generic commit subjects.
- Before creating each commit, finish and stage the intended task-record state. Require `git diff --exit-code -- .ai/tasks` and `test -z "$(git ls-files --others --exclude-standard -- .ai/tasks)"` to pass; this prevents the checker reading task records that the commit would omit.
- Write the proposed subject as the first line of a temporary message file. Before `git commit`, run `bash <checker-path> --message-file <message-file> --root "$PWD"`, where `<checker-path>` is `.harness/tools/harness/utilities/check_commit_message.sh` in a consumer or `tools/harness/utilities/check_commit_message.sh` in Harness. Correct any mismatch; never rely on CI to discover it after push.
- Group one coherent implementation unit into one or more commits. Keep subjects distinct; add a body when it provides useful implementation or verification context.
- Git-generated merge commits are integration records, not authored implementation commits, so they do not use the task-subject format. Their ownership is inherited from the merged PR, whose Original task and complete authored commit range must be validated. A merge-only synchronization PR may contain no authored implementation commits; do not treat it as an unvalidated authored change.
- Do not squash, force-push or rewrite history as a routine cleanup. The user grants standing authorization for narrowly correcting history when the assistant itself introduced an erroneous commit or commit metadata: this includes removing an accidental assistant-authored intermediate commit, correcting assistant-authored commit metadata rejected by repository validation, and rebuilding the affected assistant-authored commit chain to preserve the intended final tree. Preserve all user-authored commits, unrelated assistant-authored commits, task scope and intended final content; do not use this authority for broad rebasing, squashing, restructuring or implementation changes. Before updating the branch, verify the complete reconstructed commit chain and final diff, then disclose the correction and its effect. If the repair would require changing user-authored content, changing scope or risking unrelated history, stop and ask.

## Pull-request scope and reviewability

- One pull request should deliver one independently reviewable outcome or a tightly coupled set of changes that cannot be reviewed separately.
- Split independent domains, integrations, migrations and cleanup into separate task records and pull requests. Use dependency branches or sequential merges rather than bundling unrelated work into one oversized PR.
- Prefer small, coherent commits with explicit task ownership. Do not treat a large file count or a long task list as a reason to keep unrelated changes together.
- Before implementation, identify the PR boundary and list any dependent follow-up PRs. A PR that mixes unrelated domains must be split before review.

## Pull-request description

The PR body is the concise review surface; the task artefact preserves detailed history.

- Keep the top-level section order: Problem; Impact; Original task; Release summary; Execution log; Handoff.
- Problem states the observable defect, limitation, missing capability or unmet requirement that this PR addresses; describe the current state.
- Impact states the concrete consequence of leaving the problem unresolved for users, maintainers, correctness, security, reliability or workflow.
- Release summary is one concise, editorial sentence of at most 120 characters describing the delivered capability or behavior in language useful to release readers. It is the source for interim development-release Change text until an authoritative promotion row exists.
- Execution log records PR-specific implementation activity, chronology and validation evidence. Begin it with: “This execution log records the implementation and validation work performed for this PR.” Keep the log in the PR and its linked task artefacts; release descriptions never extract its content.
- The promotion inventory remains authoritative for stable-release Problem/Change wording and replaces the interim source-PR summary for a promoted batch.
- Ground Problem and Impact in task records, reproduced behavior, repository evidence or explicitly labelled uncertainty. Do not invent a failure mode or impact to fill the template.
- Keep each section concise but substantive; placeholders, empty sections and generic claims such as “improve quality” are invalid. The checker validates section order, Release summary length and Execution log lead; reviewers remain responsible for semantic accuracy.
- Preserve every general original task in the three-row severity table.
- Summarize meaningful outcomes and actual validation in the Execution log. Move detailed chronology and superseded handoffs into the owning task's artefacts/ directory, linked from the PR.
- Never discard completed work or rewrite the original scope from memory.
- Run `check_pr_body.sh --file <body>`.
- Before updating the PR, verify that each task item has one original-task parent, each commit maps to the exact task/item pair in its own tree, current PR-head task history, or an exact SHA-specific historical mapping, and the body preserves earlier scope and outcomes.

## Development promotion PR header table

A PR promoting Harness `dev` to `main` must place a `### Changes included in this development release` subsection at the start of `## Original task`, before the severity table. Use the exact `PR` and `Change` columns.

- Include every PR merged directly into `dev` after the latest reachable `main` → `dev` synchronization. Exclude the synchronization PR itself, PRs merged into other bases (including stacked task branches), closed unmerged PRs and PRs from earlier release windows.
- Include each source PR's exact number as a link and a non-empty editorial `Change` summary of at most 120 characters. Do not require source-title equality, a fixed word count or placeholder-vocabulary checks; do not fetch or inspect source PR titles, bodies, `Original task` sections or severity tables. Preserve merge order; do not duplicate or add unrelated PRs.
- While a promotion PR is open, update its table immediately before merging the next feature PR into `dev`; do not allow another `dev` push between the body update and that merge. The resulting `dev` push compares the prepared table against merged-PR metadata, exact dev ancestry and release-window membership only. If the merge is cancelled or reordered, restore the table to the current merged set before any later `dev` push.
- The check runs on pushes to `dev` when a promotion PR exists, on body edits to the `dev` → `main` PR and on `ready_for_review`. Initial PR opening does not allocate a validation run. Bootstrap note: the first promotion PR that introduces this checker is based on the pre-checker `main`; its first enforcement is the `dev` push after the checker lands. Prepare that promotion body's table before the checker PR merges. Once the workflow reaches `main`, later promotion PR body edits and ready transitions are checked directly.
- Canonical implementation: `.github/scripts/check-dev-release-table.js`; CI owns invocation and enforcement.
