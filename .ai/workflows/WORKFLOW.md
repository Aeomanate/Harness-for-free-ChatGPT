# Session workflow

This file owns session lifecycle, repository synchronization, PR review progression and safe handoff.

## Session start and continuation gate

Run the complete mandatory reading sequence from the root `INDEX.md` at the beginning of every new session **and every continuation** after interruption, context compaction, a generated summary or a handoff from another assistant/model. This is a hard gate before any user-facing answer or repository action, not merely before editing.

- Re-read the current root `INDEX.md`, README, AGENTS, assistant-operations map, every standard in the standards index and every workflow in the workflow index.
- In a consuming repository, also reread its root `INDEX.md`, integration guide, target entry point, every target standard and every target workflow in the exact target-defined order.
- Then reread the active task record and only the artefacts needed to establish its current state.
- A prior-session summary is a navigation hint only. It may be incomplete or stale; it never substitutes for these source reads, authorizes an action, or establishes current branch/PR/CI state.
- Verify current branches, PRs, exact heads and relevant CI evidence from the Connector after reading. Do not infer current state from the summary.
- If the complete reading set cannot be accessed, stop repository work and report the exact missing source; do not silently proceed from memory.

## Resolve repository state

For either a consuming repository or the Harness repository, use the GitHub Connector to resolve the default branch, active branch/head and active pull request. Record the exact head SHA before inspecting or changing files.

## Start in a consuming repository

Follow the [target repository integration guide](../../tools/harness/integration/README.md) for the single canonical procedure covering submodule setup, AI-instruction discovery and reorganization, instruction authority, CI wiring, work-context creation and reading order. Do not duplicate those consumer-specific steps or rules in this workflow.

## Start in the Harness repository itself

1. Read the active task record and only the artefacts needed to establish its current state. Read the root README and `INDEX.md` for repository orientation.
2. Load this workflow and follow the root `INDEX.md` reading order. Read folder-management instructions and navigation indexes only when changing structure or navigation.
3. Prefer the exact-head Actions artifact `repo-snapshot-<head-sha>`. Install it with `tools/harness/core/install_snapshot.sh` and verify that its manifest commit equals the active branch head before broad scans or whole-repository checks.
4. If unavailable, use `tools/harness/core/fetch_repo_snapshot.sh` with GitHub Connector Git Data API responses and unique blob retrieval. Run prepare, ingest, status and materialize, then verify the manifest commit.
5. If neither snapshot path completes, state the limitation and use focused Connector reads/checks only. Never call a partial bundle a full snapshot or use a stale artifact.
6. Find the canonical content owner before reading or editing dependent files.

## PR review progression

A PR review has deliberate stages; do not pretend the first pass is a complete implementation audit.

1. **First review — architecture inventory.** For every changed file, state what it contains or owns, why it belongs in that location, and whether its responsibility is appropriately scoped for extension and reuse in other repositories. Do not imply that runtime behavior, edge cases, security or tests have been fully verified at this stage.
2. **Subsequent reviews — implementation review.** Review every changed file for behavior, contracts, error paths, security, portability, dependency direction, extension points, tests and documentation consistency. Inspect relevant callers and consumers, not only the changed lines. Mark each file as architecturally sound/in the right place, misplaced but reusable, or harmful to extension/reuse; explain the reason.
3. **Pass-to-pass difference.** Put a concise difference line in each file's review comment: new finding, unchanged finding, resolved, regressed, or not rechecked. Link to the earlier pass and compare against its exact reviewed head.
4. **Evidence and disposition.** Separate confirmed defects from risks or suggestions. Give each finding its reproduction/evidence, impact, required change and validation. Recheck trivial blockers and fix them when authorized before reporting a blocker.
5. **Review conclusion.** State the exact PR head, base, CI run and mode, checks executed/skipped, remaining findings and whether the PR is ready. Green CI does not erase defects found by code review; post-merge consumer acceptance must remain clearly separate from pre-merge code review.

The first review is intentionally limited to file descriptions and architectural placement/reuse relevance. Every later review must deepen the assessment rather than repeat the inventory as if it were a fresh review.

## Work blocks

- Aim for 20–25 minutes of focused work per block. Do not stop after a trivial operation when a coherent next task is ready and time/context allow.
- Finish a coherent unit with its relevant checks before moving to the next unit.
- After each block, report completed/total subtasks with a compact progress bar, the exact current head and the next mini-plan.
- Do not invent progress, validation or completion claims.

## Implementation and validation

- Keep changes within the user's requested scope. Separate unrelated cleanup and proposals.
- Prefer small, reviewable changes with one canonical owner per rule, procedure and executable entry point.
- Run focused checks first, then the relevant repository-wide checks. Record skipped checks and their missing prerequisites explicitly.
- A skipped check is not a pass. Classify each result using [the evidence standards](../standards/evidence-standards.md).

## Git and handoff

- Use the GitHub Connector for repository access and writes. Do not use shell network clients, git clone or curl.
- Prefer direct GitHub Connector file/tree/commit writes for small changes. Use a patch archive only when a large batch was produced in the ChatGPT local working container and one bulk handoff is materially more reliable or efficient than Connector updates for every file.
- For a large batch created in the online ChatGPT session, use the session patch applier described in [its canonical tool README](../../tools/harness/session/README.md). Small edits continue through the GitHub Connector.
- Before invoking the runner, inspect the complete bundle and intended target branches/dependencies; require a clean target checkout, an `origin` remote and configured Git author identity. The runner accepts exactly one patch directory or ZIP argument.
- The session README owns the bundle format, manifest rules, patch ordering, branch dependency records, preparation/publication guarantees and regression-test contract. Do not duplicate those details here.
- Run `bash tools/harness/session/test_apply_patch_bundle.sh` when changing the applier; do not claim a dry-run mode unless one is implemented.
- Work on a task branch. Do not modify the default branch directly.
- Commit coherent units to the active branch. Create blobs/tree/commit and advance the branch ref with an expected-head check; verify the resulting head.
- Use only a base tree SHA returned by a successful create_tree call or verified by the exact-head snapshot/fallback manifest.
- Before advancing the branch ref, compare parent-to-candidate and inspect all changed paths. Abort on unexpected deletions or suspiciously small file sets.
- After updating the branch, verify the branch head and fetch representative files to confirm no unrelated paths disappeared.
- Never merge, force-push or rewrite history unless explicitly authorized. The user reviews and merges.
- Before handoff, state the exact branch/head, completed work, checks and results, skipped checks, unresolved blockers and review action.


## Task and PR management

This file owns task decomposition, task records, commit identity and cumulative pull-request descriptions.

### Original tasks

- Derive each general task from the user's actual request. Preserve scope and intent; polish wording without adding requirements.
- Keep the original task general: describe the requested outcome, not implementation steps.
- Preserve the user's wording when available. If unavailable, write a task-specific reconstruction grounded in surviving evidence and label it as a reconstruction. Never invent a quotation.
- Use one short, stable task title for its task folder, commits and pull-request description.
- Do not promote an assistant proposal into a user requirement.

### Task ownership gate

Before creating a task:

1. Read the active task record and relevant open pull-request scope.
2. Search active and archived task titles/summaries for likely owners. Read only matching candidates and relevant artefacts; expand the search only when ownership remains ambiguous.
3. Compare the requested outcome against existing owners; identify duplicates, overlapping scope and dependencies.
4. Add implementation as a subtask under the best existing task whenever it fits. Split cross-cutting work among existing tasks rather than creating duplicate parents.
5. Create a new task only for a distinct, independently reviewable, user-requested outcome that no existing task reasonably owns.

### Out-of-scope task capture

When work on an active pull request reveals an actionable task outside that PR's scope:

- Check the canonical task list and update an existing matching task rather than creating a duplicate.
- Add or update the task record on the same working branch so it is included in the active PR; do not defer the record to a separate PR, an untracked note or a later session.
- Record the purpose, scope, dependencies/order and acceptance criteria.
- Keep the task record separate from the current PR's implementation; recording the follow-up does not expand the PR's code scope.
- Never create a standalone PR whose only purpose is adding or updating a backlog task record. If an active PR owns the discovery, include the task record in that same PR; otherwise keep the record on the current task/work branch without opening a PR solely for backlog capture. The implementation receives its own focused PR when the task is actually taken up.
- Keep the record in the owning repository's canonical `.ai/tasks/` tree, using its normal task numbering/template. Do not move consumer backlog into the Harness repository or create a separate backlog repository.
- If the repository has no canonical task list, identify or establish its canonical location before adding the record.

### Severity

Assign exactly one severity to each general original task. Severity describes the kind of change, not urgency, effort, risk or line count.

- Substantial: changes the structure or meaning of an existing item, established contract or ownership boundary. Includes schemas, interfaces, lifecycle/persistence semantics, architecture, authoritative workflows and migrations.
- Additive: adds a distinct capability, content, document, integration, test or tool while leaving existing structure, meaning, ownership and contracts intact.
- Fixes: corrects a defect or makes a minor adjustment within the existing intended structure and meaning, including broken links, stale values, formatting and bug fixes.
- Split genuinely independent outcomes when each can be reviewed separately; otherwise use the highest applicable severity: Substantial > Additive > Fixes.
- The pull-request Original task section uses exactly three severity rows—Substantial, Additive and Fixes—and lists actual user-requested tasks under them.

### Task records

- Active tasks live under .ai/tasks/NN-<task-name>/. Two-digit prefixes define priority and must be unique.
- Each active task folder contains README.md with the original request, exactly one severity, relevant context/constraints, observable acceptance criteria, PR allocation and actionable subtask checklist; artefacts/ holds supporting research, evidence, drafts and handoff material.
- Keep acceptance criteria focused on the completed outcome; subtasks track implementation progress and next actions.
- Keep subtasks short and actionable. Check an item only when its stated result is complete.
- When every subtask is complete, move the folder to .ai/tasks/archive/<task-name>/ and remove the numeric prefix.
- Task records track implementation progress; design/specification documents own durable behavior and decisions.

### Validation command roots

- In a consuming repository, invoke shared utilities through `.harness/tools/harness/utilities/` with `HARNESS_WORKSPACE_ROOT="$PWD"`.
- When working inside the Harness repository, invoke them through `tools/harness/utilities/`.

### Commits

Use this subject format:

[Original task title] Exact task item label: concise detail

- Copy the exact task title and checklist label. Never use a placeholder.
- Task-item labels are at most eight words; detail after the colon is at most fifteen words.
- Reject unresolved placeholders such as TODO, TBD, angle-bracket templates and generic commit subjects.
- Run `check_commit_message.sh --message-file <message-file>`.
- Group one coherent implementation unit into one or more commits. Keep subjects distinct; add a body when it provides useful implementation or verification context.
- Do not squash, force-push or rewrite history without explicit user authorization.

### Pull-request scope and reviewability

- One pull request should deliver one independently reviewable outcome or a tightly coupled set of changes that cannot be reviewed separately.
- Split independent domains, integrations, migrations and cleanup into separate task records and pull requests. Use dependency branches or sequential merges rather than bundling unrelated work into one oversized PR.
- Prefer small, coherent commits with explicit task ownership. Do not treat a large file count or a long task list as a reason to keep unrelated changes together.
- Before implementation, identify the PR boundary and list any dependent follow-up PRs. A PR that mixes unrelated domains must be split before review.

### Pull-request description

The PR body is the concise review surface; the task artefact preserves detailed history.

- Keep the top-level section order: Original task; Execution / implementation; Handoff.
- Preserve every general original task in the three-row severity table.
- Summarize meaningful outcomes and actual validation. Move detailed chronology and superseded handoffs into the owning task's artefacts/ directory, linked from the PR.
- Never discard completed work or rewrite the original scope from memory.
- Run `check_pr_body.sh --file <body>`.
- Before updating the PR, verify that each task item has one original-task parent, each commit maps to the exact task/item pair, and the body preserves earlier scope and outcomes.


## Documentation maintenance

Use this workflow for repository-wide Markdown reviews and documentation changes.

### Review workflow

1. **Set scope**
   - Read repository instructions, status and relevant policies/workflows.
   - Inventory every maintained Markdown file; record the exact base and head SHAs.
   - Check the task template and active task list.
   - Define scope, dependencies, acceptance criteria and progress before editing.

2. **Map ownership**
   - For each file, record purpose, owner, audience and content boundaries.
   - Classify content: invariant, policy, workflow, domain guidance, template, task record, reference or audit evidence.
   - Check whether rules and workflows are a natural reading pair; keep workflow-specific instructions together and reserve `standards/` for genuinely shared policy.
   - Identify the canonical owner for every shared fact or procedure.

3. **Review content**
   - Check placement, completeness, accuracy, duplication, stale claims, conflicts and unexplained fields.
   - Check task scope, dependencies, acceptance criteria, progress and PR allocation.
   - Preserve uncertainty and conflicting evidence; do not infer missing facts.

4. **Make corrections**
   - Find the canonical owner; update it first.
   - Update dependents only when meaning or navigation changes.
   - Remove duplicate copies; link to the owner instead of paraphrasing.
   - Keep unrelated domains separate.
   - Record newly discovered out-of-scope work in the canonical task list on the same branch/PR.

5. **Validate**
   - Re-inventory maintained Markdown files.
   - Check local links, anchors and references; check external links separately.
   - Run repetition review and inspect every meaningful cluster.
   - Run applicable repository checks.
   - Re-read changed files in context and verify navigation and task/status claims.
   - Verify the reading set: each workflow owns its procedure; only cross-workflow or repository-wide policies remain in `standards/`; indexes point to the canonical owners.
   - Repeat validation after the final edit.

6. **Report and hand off**
   - Keep the task README concise: scope, acceptance, progress and PR allocation.
   - Put file-by-file findings, evidence, dispositions and command results in task artefacts.
   - Record exact validated SHA, inventory, checks, results and limitations.
   - Verify the final PR head, CI state and requested draft/ready status.
   - Do not merge without explicit authorization.

### Change discipline

- Find the canonical owner.
- Update the owner first.
- Change dependents only when meaning or navigation changes.
- Remove duplicated copies; do not replace them with paraphrases.
- Keep unrelated domains separate.
- Preserve uncertainty and conflicting evidence.
- Validate links, references, repeated facts and unexplained fields.

This is a maintenance procedure, not a repository invariant.

### Repetition review

Invoke at the repository root:

```sh
# Harness repository
python3 tools/harness/utilities/repeated_phrases.py --view clusters --top 30

# Consuming repository
python3 .harness/tools/harness/utilities/repeated_phrases.py --view clusters --top 30
```

- Use `--view raw` for phrase windows; `--view both` for clusters and raw windows.
- Use `--top 0` for exhaustive output.
- Use `--changed-from BASE_SHA` for an explicit `BASE..HEAD` file diff.
- Use `--exclude PATH` for additional exclusions; `--output FILE` to save a report.
- Requires Python 3.10+.
- The profiler scans tracked files when Git is available; otherwise it warns and scans the filesystem.
- Only Markdown contributes prose; identical-content checks cover all discovered files.
- Treat output as evidence, not an auto-delete list. Keep repeated terms, required labels, independent constraints and intentional summaries.

### Link validation

Run after moving or editing Markdown:

```sh
# Harness repository
HARNESS_WORKSPACE_ROOT="$PWD" bash tools/harness/core/check_markdown_links.sh

# Consuming repository
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/check_markdown_links.sh
```

The checker validates local targets; verify external URLs separately.


## Research

1. State the question, decision affected and scope boundary.
2. Identify primary sources and the exact version/revision relevant to the question.
3. Inspect the source directly where possible. Use secondary summaries only with their limitations recorded.
4. Compare candidates against the same capability, constraints and failure conditions.
5. Record each finding as a source claim, observed fact, inference, test result or unknown.
6. Keep research findings in the artefact owned by the active task. Move durable decisions into their canonical design/specification owner.
7. Separate source inspection, static checks, integration checks and runtime tests. Do not imply that one establishes another.
8. State unresolved questions and the next evidence or test needed to resolve them.
