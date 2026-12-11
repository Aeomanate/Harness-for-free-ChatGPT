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

## Severity

Assign exactly one severity to each general original task. Severity describes the kind of change, not urgency, effort, risk or line count.

- Substantial: changes the structure or meaning of an existing item, established contract or ownership boundary. Includes schemas, interfaces, lifecycle/persistence semantics, architecture, authoritative workflows and migrations.
- Additive: adds a distinct capability, content, document, integration, test or tool while leaving existing structure, meaning, ownership and contracts intact.
- Fixes: corrects a defect or makes a minor adjustment within the existing intended structure and meaning, including broken links, stale values, formatting and bug fixes.
- Split genuinely independent outcomes when each can be reviewed separately; otherwise use the highest applicable severity: Substantial > Additive > Fixes.
- The pull-request Original task section uses exactly three severity rows—Substantial, Additive and Fixes—and lists actual user-requested tasks under them.

## Task records

- Active tasks live under .ai/tasks/NN-<task-name>/. Two-digit prefixes define priority and must be unique.
- Each task folder contains README.md (request, context, constraints, PR allocation and subtask checklist) and artefacts/ (supporting research, evidence, drafts and handoff material).
- Keep subtasks short and actionable. Check an item only when its stated result is complete.
- When every subtask is complete, move the folder to .ai/tasks/archive/<task-name>/ and remove the numeric prefix.
- Task records track implementation progress; design/specification documents own durable behavior and decisions.

## Commits

Use this subject format:

[Original task title] Exact task item label: concise detail

- Copy the exact task title and checklist label. Never use a placeholder.
- Task-item labels are at most eight words; detail after the colon is at most fifteen words.
- Reject unresolved placeholders such as TODO, TBD, angle-bracket templates and generic commit subjects.
- In a consuming repository, run `HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/utilities/check_commit_message.sh --message-file <message-file>`; when working inside the Harness repository, use `tools/harness/utilities/check_commit_message.sh` directly.
- Group one coherent implementation unit into one or more commits. Keep subjects distinct; add a body when it provides useful implementation or verification context.
- Do not squash, force-push or rewrite history without explicit user authorization.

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
- In a consuming repository, run `.harness/tools/harness/utilities/check_pr_body.sh --file <body>`; when working inside the Harness repository, use `tools/harness/utilities/check_pr_body.sh` directly.
- Before updating the PR, verify that each task item has one original-task parent, each commit maps to the exact task/item pair, and the body preserves earlier scope and outcomes.
