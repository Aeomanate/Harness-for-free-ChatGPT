# Session workflow

This file owns session lifecycle, repository synchronization and safe handoff.

## Session start and continuation gate

Run the complete mandatory reading sequence from the root `INDEX.md` at the beginning of every new session **and every continuation** after interruption, context compaction, a generated summary or a handoff from another assistant/model. This is a hard gate before any user-facing answer or repository action, not merely before editing.

- Re-read the current root `INDEX.md`, README, AGENTS, assistant-operations map, every standard in the standards index and every workflow in the workflow index.
- In a consuming repository, also reread its root `INDEX.md`, integration guide, target entry point, every target standard and every target workflow in the exact target-defined order.
- Then reread the active task record and only the artefacts needed to establish its current state.
- Before any additional repository action or implementation for a new user request, resolve its task owner and record the user's request, scope, constraints, dependencies, acceptance criteria and complete subtask plan in that repository's canonical task file. Creating the dedicated feature branch needed to host the first task-record commit is the sole allowed pre-commit repository mutation. Commit the task-record change first using its exact task title and request-capture subtask. Only then begin implementation or other additional repository changes.
- Search active and archived task records before creating a new task. Extend the best matching parent when the request fits; create a new task only for a distinct user-requested outcome. A prior summary is never a substitute for task capture.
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

## PR review

Follow the independently loadable [PR review workflow](PR_REVIEW.md) and load the [PR reviewer role](../roles/PR_REVIEWER.md) for review assignments. This file owns session lifecycle and handoff, not review methodology.

## Work blocks

- Aim for 20–25 minutes of focused work per block. Do not stop after a trivial operation when a coherent next task is ready and time/context allow.
- Finish a coherent unit with its relevant checks before moving to the next unit.
- After each block, report completed/total subtasks with a compact progress bar, the exact current head and the next mini-plan.
- Do not invent progress, validation or completion claims.

## Implementation and validation

- Keep changes within the user's requested scope. Separate unrelated cleanup and proposals.
- Enforce the task-first gate from [Tasks and commits](TASKS_AND_COMMITS.md): no implementation, cleanup, PR mutation or non-task branch change begins until the request is captured in the correct task file and its complete subtask plan is recorded and committed. Read-only discovery needed to identify the correct task owner is allowed.
- Before each commit, update the owning task record's progress and verify the exact task title/subtask label. Preserve task history; never silently rename or remove a label already used by a commit.
- Prefer small, reviewable changes with one canonical owner per rule, procedure and executable entry point.
- For every PR, complete the requested implementation and acceptance criteria, then perform a basic self-review before handoff.
- When self-review or CI finds a defect, record its evidence, impact, smallest correction and acceptance condition; fix it when it is in scope and authorized. Do not stop at reporting an issue that can be safely corrected.
- After each fix, inspect the updated full diff, rerun relevant checks and repeat review. Continue until no actionable in-scope defect remains.
- Stop only for a genuine decision boundary: user intent/approval, external repository or owner action, missing permission/infrastructure, or a risk that cannot be resolved safely. Explain the issue, evidence, recommended solution and why it needs that decision; continue independent work.
- After a substantial work block, repeated mistakes, two or more failed validation/fix cycles, a prolonged stall or an unexpected manual recovery, perform a short workflow-improvement retrospective before handoff.
- Identify the recurring friction and its evidence; propose the smallest useful change to a rule, workflow, template or deterministic helper script. Prefer a tested script for repetitive mechanical work over adding more prose or manual checklist steps.
- State the proposed change, expected time/error reduction, risks and validation needed. Add accepted improvements to the owning task/backlog; do not silently expand the current PR with unrelated tooling.
- If no useful improvement is justified, record that conclusion briefly. Do not manufacture a process change.
- Present the user with issues found and the correction/decision path, not merely a claim that work is complete.
- Do not hide dirty fixes or present them as clean solutions. Follow the canonical comparison and disclosure procedure in [PR_REVIEW.md](PR_REVIEW.md#dirty-fixes-and-solution-selection).
- Move a PR to Ready for review only after scope completion, the fix-and-recheck loop and required validation. The user owns review, approval and merge; never infer permission to merge.
- Run focused checks first, then relevant repository-wide checks. Record skipped checks and missing prerequisites explicitly.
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
