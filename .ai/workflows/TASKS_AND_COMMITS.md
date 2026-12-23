# Tasks and commits

This file owns task decomposition, task records, commit identity and cumulative pull-request descriptions.

## Original tasks

- Derive each general task from the user's actual request. Preserve scope and intent; polish wording without adding requirements.
- Keep the original task general: describe the requested outcome, not implementation steps.
- Preserve the user's wording when available. If unavailable, write a task-specific reconstruction grounded in surviving evidence and label it as a reconstruction. Never invent a quotation.
- Use one short, stable task title for its task folder, commits and pull-request description.
- Do not promote an assistant proposal into a user requirement.

## Task ownership gate

Before creating a task:

1. Read the active task record and relevant open pull-request scope.
2. Search active and archived task titles/summaries for likely owners. Read only matching candidates and relevant artefacts; expand the search only when ownership remains ambiguous.
3. Compare the requested outcome against existing owners; identify duplicates, overlapping scope and dependencies.
4. Add implementation as a subtask under the best existing task whenever it fits. Split cross-cutting work among existing tasks rather than creating duplicate parents.
5. Create a new task only for a distinct, independently reviewable, user-requested outcome that no existing task reasonably owns.

## Out-of-scope task capture

When work on an active pull request reveals an actionable task outside that PR's scope:

- Check the canonical task list and update an existing matching task rather than creating a duplicate.
- Add or update the task record on the same working branch so it is included in the active PR; do not defer the record to a separate PR, an untracked note or a later session.
- Record the purpose, scope, dependencies/order and acceptance criteria.
- Keep the task record separate from the current PR's implementation; recording the follow-up does not expand the PR's code scope.
- If the repository has no canonical task list, identify or establish its canonical location before adding the record.
- For a backlog-only request with no active implementation branch, update or create the task record without opening a pull request solely for that record; carry it with the next focused implementation change.

## Severity

Assign exactly one severity to each general original task. Severity describes the kind of change, not urgency, effort, risk or line count.

- Substantial: changes the structure or meaning of an existing item, established contract or ownership boundary. Includes schemas, interfaces, lifecycle/persistence semantics, architecture, authoritative workflows and migrations.
- Additive: adds a distinct capability, content, document, integration, test or tool while leaving existing structure, meaning, ownership and contracts intact.
- Fixes: corrects a defect or makes a minor adjustment within the existing intended structure and meaning, including broken links, stale values, formatting and bug fixes.
- Split genuinely independent outcomes when each can be reviewed separately; otherwise use the highest applicable severity: Substantial > Additive > Fixes.
- The pull-request Original task section uses exactly three severity rows—Substantial, Additive and Fixes—and lists actual user-requested tasks under them.

## Task records

- Active task folders use `.ai/tasks/P<0-4>-N-<task-name>/`. `P0` is highest priority and `P4` lowest. `N` is a non-negative integer subpriority within the selected `P`: lower values come first, and each active task within the same priority has a distinct `N`. The same `N` may be used under different priorities. `N` is an ordering value, not a task identifier; it is not globally unique and is not preserved as an identity.
- Start each priority's ordering at `N=0`; assign increasing values in the intended order. When inserting or reprioritizing a task, manually choose its position and renumber affected siblings within that priority as needed. When a task changes priority, rename its folder and assign an appropriate `N` in the destination priority; update every affected link in the same change.
- Priority is urgency/order, not severity or effort. Assign it from blockers, dependencies, delivery impact and timing; do not infer it from severity. Keep unused priority levels available.
- Priority guidance: `P0` — immediate blocker or critical security/release risk; `P1` — high-impact next work or a prerequisite that unblocks P0; `P2` — important planned work without an immediate blocker; `P3` — deferred, low-urgency improvement; `P4` — housekeeping/backlog to schedule after higher-priority work. Apply these manually, considering dependencies and delivery impact.
- Each active task folder contains README.md with the original request, exactly one severity, one priority with rationale, relevant context/constraints, observable acceptance criteria, PR allocation and actionable subtask checklist; `artefacts/` holds supporting research, evidence, drafts and handoff material.
- Keep acceptance criteria focused on the completed outcome; subtasks track implementation progress and next actions.
- Keep subtasks short and actionable. Check an item only when its stated result is complete.
- When every subtask is complete, move the folder to `.ai/tasks/archive/<task-name>/` and remove both the priority and subpriority prefix.
- Task records track implementation progress; design/specification documents own durable behavior and decisions.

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
- Do not squash, force-push or rewrite history as a routine cleanup. The user grants standing authorization for narrowly correcting history when the assistant itself introduced an erroneous commit or commit metadata: this includes removing an accidental assistant-authored intermediate commit, correcting assistant-authored commit metadata rejected by repository validation, and rebuilding the affected assistant-authored commit chain to preserve the intended final tree. Preserve all user-authored commits, unrelated assistant-authored commits, task scope and intended final content; do not use this authority for broad rebasing, squashing, restructuring or implementation changes. Before updating the branch, verify the complete reconstructed commit chain and final diff, then disclose the correction and its effect. If the repair would require changing user-authored content, changing scope or risking unrelated history, stop and ask.

## Pull-request scope and reviewability

- One pull request should deliver one independently reviewable outcome or a tightly coupled set of changes that cannot be reviewed separately.
- Split independent domains, integrations, migrations and cleanup into separate task records and pull requests. Use dependency branches or sequential merges rather than bundling unrelated work into one oversized PR.
- Prefer small, coherent commits with explicit task ownership. Do not treat a large file count or a long task list as a reason to keep unrelated changes together.
- Before implementation, identify the PR boundary and list any dependent follow-up PRs. A PR that mixes unrelated domains must be split before review.

## Pull-request description

The PR body is the concise review surface; the task artefact preserves detailed history.

- Keep the top-level section order: Original task; Execution / implementation; Handoff.
- Preserve every general original task in the three-row severity table.
- Summarize meaningful outcomes and actual validation. Move detailed chronology and superseded handoffs into the owning task's artefacts/ directory, linked from the PR.
- Never discard completed work or rewrite the original scope from memory.
- Run `check_pr_body.sh --file <body>`.
- Before updating the PR, verify that each task item has one original-task parent, each commit maps to the exact task/item pair, and the body preserves earlier scope and outcomes.


## Development promotion PR header table

A PR promoting Harness `dev` to `main` must place a `### Changes included in this development release` subsection at the start of `## Original task`, before the severity table. Use the exact `PR` and `Change` columns.

- Include every PR merged directly into `dev` after the latest reachable `main` → `dev` synchronization. Exclude the synchronization PR itself, PRs merged into other bases (including stacked task branches), closed unmerged PRs and PRs from earlier release windows.
- Include each source PR's exact number as a link and a 2–12-word `Change` value equal to the source PR title after removing only its leading current `P<0-4> - ` priority prefix or historical `[0-4] ` marker and normalizing whitespace. Do not paraphrase, abbreviate, reorder title terms or substitute wording from the `Original task` section. Preserve merge order; do not duplicate or add unrelated PRs.
- While a promotion PR is open, update its table immediately before merging the next feature PR into `dev`; do not allow another `dev` push between the body update and that merge. The resulting `dev` push compares the prepared table against the GitHub merged-PR list, exact dev ancestry and each source PR body. If the merge is cancelled or reordered, restore the table to the current merged set before any later `dev` push. Each description must exactly match the normalized source PR title.
- The check runs on pushes to `dev` when a promotion PR exists, on body edits to the `dev` → `main` PR and on `ready_for_review`. Initial PR opening does not allocate a validation run. Bootstrap note: the first promotion PR that introduces this checker is based on the pre-checker `main`; its first enforcement is the `dev` push after the checker lands. Prepare that promotion body's table before the checker PR merges. Once the workflow reaches `main`, later promotion PR body edits and ready transitions are checked directly.
- Canonical implementation: `.github/scripts/check-dev-release-table.js`; CI owns invocation and enforcement.
