# Session workflow

This file owns session lifecycle, repository synchronization and safe handoff. Load other owners only when their subject is part of the task.

## Start in a consuming repository

1. Resolve the target repository's default branch, active branch/head and active pull request through the GitHub Connector. Record the exact target head SHA.
2. Obtain the target's work-context ZIP. Prefer its CI artifact; otherwise initialize the Harness submodule and run `tools/harness/core/create_work_context.sh` from the target repository.
3. Read the generated package `INDEX.md` and `manifest.json` before opening any other files. Confirm the target commit matches the intended target head and note both the Harness main SHA and the target's pinned submodule SHA.
4. Follow the generated index reading order: Harness overview/instructions/workflow, then target instructions/status, then only relevant rules and documentation. Target-owned policy controls project scope and domain facts; Harness policy controls shared execution procedure.
5. If the package is missing, stale, incomplete or has mismatched revisions, do not treat it as a complete context. Rebuild it or use exact-head focused Connector reads and state the limitation.

## Start in the Harness repository itself

1. Resolve the default branch, active branch/head and active pull request through the GitHub Connector. Record the exact head SHA.
2. Read the active task record and only the artefacts needed to establish its current state. Read the root README and `INDEX.md` for repository orientation.
3. Load this workflow and only the rule/workflow owners relevant to the task. Read folder-management instructions and navigation indexes only when changing structure or navigation.
4. Prefer the exact-head Actions artifact `repo-snapshot-<head-sha>`. Install it with `tools/harness/core/install_snapshot.sh` and verify that its manifest commit equals the active branch head before broad scans or whole-repository checks.
5. If unavailable, use `tools/harness/core/fetch_repo_snapshot.sh` with GitHub Connector Git Data API responses and unique blob retrieval. Run prepare, ingest, status and materialize, then verify the manifest commit.
6. If neither snapshot path completes, state the limitation and use focused Connector reads/checks only. Never call a partial bundle a full snapshot or use a stale artifact.
7. Find the canonical content owner before reading or editing dependent files.

## CI and pull-request lifecycle

- Keep a draft PR in draft until the user explicitly commands the ready-for-review transition. Never mark a PR ready as an assistant convenience.
- Every pushed commit runs fast checks plus a repetition report scoped to that commit's changed files. Review the report's up-to-30 longest clusters after each run; classify intentional repetition and fix accidental duplication before continuing. The fast report is not a repository-wide audit.
- If the fast repetition step fails or its artifact is missing, do not treat the commit as reviewed. Fix the pipeline, then request a snapshot with `request.change_sha` set to the original commit SHA; this reruns the changed-file report for that commit while snapshotting the current branch head.
- The repository-wide repetition inventory runs only on the user-triggered ready-for-review transition. Review its up-to-30 longest clusters and repeated sentences against the latest commit. If fixes are warranted, return the PR to draft unless another check already did so, fix the issues, and review the next commit's fast report. If no fixes are warranted, leave the PR ready.
- Draft pushes and ordinary commit updates run fast checks. The ready-for-review transition triggers full validation and the repository-wide repetition inventory. Full checks must report every independent failure in one run.
- If full validation fails after the user transitions a PR to ready, restore draft state automatically, inspect the complete report, and fix surfaced failures in the next 20–25 minute work block. Do not retry full CI while the PR remains draft.
- At the end of a work session, request only an exact-head snapshot and fast validation, including the commit-scoped repetition report. Do not request full repository repetition inventory until the user explicitly makes the PR ready.
- Before triggering snapshot CI, inspect the latest Actions run/artifact for the exact current head. Reuse a matching snapshot; do not trigger another run when a fresh exact-head snapshot is already available.
- Keep the snapshot, fast-check report, commit-scoped repetition report and any ready-transfer inventory together in the session handoff archive.

## Work blocks

- Aim for 20–25 minutes of focused work per block. Do not stop after a trivial operation when a coherent next task is ready and time/context allow.
- Finish a coherent unit with its relevant checks before moving to the next unit.
- After each block, report completed/total subtasks with a compact progress bar, the exact current head and the next mini-plan.
- Do not invent progress, validation or completion claims.

## Implementation and validation

- Keep changes within the user's requested scope. Separate unrelated cleanup and proposals.
- Prefer small, reviewable changes with one canonical owner per rule, procedure and executable entry point.
- Run focused checks first, then the relevant repository-wide checks. Record skipped checks and their missing prerequisites explicitly.
- A skipped check is not a pass. A static check does not prove runtime behavior, compatibility, persistence or deployment correctness.

## Git and handoff

- Use the GitHub Connector for repository access and writes. Do not use shell network clients, git clone or curl.
- Work on a new task branch. Do not modify the default branch directly.
- Commit coherent units to the active branch. Create blobs/tree/commit and advance the branch ref with an expected-head check; verify the resulting head.
- Use only a base tree SHA returned by a successful create_tree call or verified by the exact-head snapshot/fallback manifest.
- Before advancing the branch ref, compare parent-to-candidate and inspect all changed paths. Abort on unexpected deletions or suspiciously small file sets.
- After updating the branch, verify the branch head and fetch representative files to confirm no unrelated paths disappeared.
- Never merge, force-push or rewrite history unless explicitly authorized. The user reviews and merges.
- Before handoff, state the exact branch/head, completed work, checks and results, skipped checks, unresolved blockers and review action.