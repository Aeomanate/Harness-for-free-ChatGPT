# Session workflow

This file owns session lifecycle, repository synchronization and safe handoff. Load other owners only when their subject is part of the task.

## Start any session

1. Resolve the active repository's default branch, active branch/head and active pull request through the GitHub Connector. Record the exact HEAD SHA.

## Start in a consuming repository

1. Obtain the target's work-context ZIP. Prefer its CI artifact; otherwise initialize the Harness submodule and run `tools/harness/core/create_work_context.sh` from the target repository.
2. Read the generated package `INDEX.md` and `manifest.json` before opening any other files. Confirm the target commit matches the intended target head and note both the Harness main SHA and the target's pinned submodule SHA.
3. Follow the generated index reading order: Harness overview/instructions/workflow, then target instructions/status, then only relevant rules and documentation. Target-owned policy controls project scope and domain facts; Harness policy controls shared execution procedure.
4. If the package is missing, stale, incomplete or has mismatched revisions, do not treat it as a complete context. Rebuild it or use exact-head focused Connector reads and state the limitation.

## Start in the Harness repository itself

1. Read the active task record and only the artefacts needed to establish its current state. Read the root README and `INDEX.md` for repository orientation.
2. Load this workflow and only the rule/workflow owners relevant to the task. Read folder-management instructions and navigation indexes only when changing structure or navigation.
3. Prefer the exact-head snapshot already supplied in the session archive. Verify its manifest commit against the active branch head before broad scans or whole-repository checks. Inspect Actions only when the archive lacks a matching artifact.
4. If unavailable, use `tools/harness/core/fetch_repo_snapshot.sh` with GitHub Connector Git Data API responses and unique blob retrieval. Run prepare, ingest, status and materialize, then verify the manifest commit.
5. If neither snapshot path completes, state the limitation and use focused Connector reads/checks only. Never call a partial bundle a full snapshot or use a stale artifact.
6. Find the canonical content owner before reading or editing dependent files.

## CI and pull-request lifecycle

Apply the CI resource budget in [Execution policy](../rules/EXECUTION_POLICY.md#ci-resource-budget).

- Keep a draft PR in draft until the user explicitly commands the ready-for-review transition. Never mark a PR ready as an assistant convenience.
- Batch coherent changes. CI generates a changed-file repetition report for each validated PR commit; consumer CI also reports branch pushes that are not duplicates of an open PR. Review the uploaded report as part of commit review. Local profiler runs are optional during iteration, not a substitute for the CI artifact; changed-file scope is not a repository-wide audit.
- The Harness repository's own CI does not run on ordinary pushes. Draft PR updates run workflow-definition validation, changed-file repetition review and exact-head source snapshot creation; they do not run the fast adapter suite, full checks or repository-wide inventory. Full validation runs on non-draft PR `opened`, `reopened`, `synchronize` and `ready_for_review` events. After this workflow exists on the default branch, `workflow_dispatch` provides explicit `fast` and `snapshot` modes.
- If a manually dispatched run lacks its repetition report, do not treat the commit as reviewed. Fix the pipeline and dispatch again against the intended branch head.
- The repository-wide repetition inventory runs with full validation on non-draft PR events. Harness CI inventories the Harness repository; consumer CI additionally inventories the target repository. Full reports contain clustered and raw phrase views, capped at 30 rows per section; fast changed-file reports use clusters capped at 30. Review clusters and repeated sentences, opening raw windows when context is needed. Report generation is automated; deciding whether repetition is harmful and changing text remain manual review. If fixes are warranted, return the PR to draft unless another check already did so, then review the next commit's changed-file artifact. The user owns the ready-for-review decision.
- Full validation must report every independent failure in one run.
- If any required validation step fails on a non-draft PR, the final action in the same job restores draft state. Inspect the complete report and fix surfaced failures in the next 20–25 minute work block. Do not allocate a second runner for restoration or retry full CI while the PR remains draft.
- Do not trigger Harness CI automatically at the end of a session. First reuse the exact-head snapshot and reports in the session archive. For draft PR work, the latest synchronize run supplies the exact-head snapshot; after the workflow is on the default branch, dispatch `snapshot` only when no matching artifact exists. The full inventory belongs to non-draft PR validation.
- Do not poll Actions repeatedly; a successful unchanged head needs no rerun.
- Keep the snapshot, fast-check report, commit-scoped repetition report and any ready-transfer inventory together in the session handoff archive.

## Work blocks

- Aim for 20–25 minutes of focused work per block. Do not stop after a trivial operation when a coherent next task is ready and time/context allow.
- Finish a coherent unit with its relevant checks before moving to the next unit.
- After each block, report completed/total subtasks with a compact progress bar, branch and exact head SHA, and the next mini-plan.
- Do not invent progress, validation or completion claims.

## Implementation and validation

- Keep changes within the user's requested scope. Separate unrelated cleanup and proposals.
- Prefer small, reviewable changes with one canonical owner per rule, procedure and executable entry point.
- Run focused checks first, then the relevant repository-wide checks. Record skipped checks and their missing prerequisites explicitly.
- A skipped check is not a pass. A static check does not prove runtime behavior, compatibility, persistence or deployment correctness.

## Git and handoff

- Use the GitHub Connector for repository access and writes. Do not use shell network clients, git clone or curl.
- Prefer direct GitHub Connector file/tree/commit writes for small changes. Use patch bundles only when the change spans many files and the bundle materially simplifies transport or review; do not create one-off patch scripts for small edits.
- Before applying a patch bundle, verify its declared base commit and target branch. Stop on any mismatch; switch to the intended task branch and exact base rather than bypassing the guard or applying the series to `main`.
- Reuse existing shared snapshot tooling: `fetch_repo_snapshot.sh` retrieves and validates Connector snapshot data, while `install_snapshot.sh` installs a verified snapshot archive. These are not Git patch-series appliers.
- Work on a new task branch. Do not modify the default branch directly.
- Commit coherent units to the active branch. Create blobs/tree/commit and advance the branch ref with an expected-head check; verify the resulting head.
- Use only a base tree SHA returned by a successful create_tree call or verified by the exact-head snapshot/fallback manifest.
- Before advancing the branch ref, compare parent-to-candidate and inspect all changed paths. Abort on unexpected deletions or suspiciously small file sets.
- After updating the branch, verify the branch head and fetch representative files to confirm no unrelated paths disappeared.
- Never merge, force-push or rewrite history unless explicitly authorized. The user reviews and merges.
- Before handoff, state the exact branch/head, completed work, checks and results, skipped checks, unresolved blockers and review action.
