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
- Prefer direct GitHub Connector file/tree/commit writes for small changes. Use patch bundles only when the change spans many files and the bundle materially simplifies transport or review; do not create one-off patch scripts for small edits.
- Before applying a patch bundle, verify its declared base commit and target branch. Stop on any mismatch; switch to the intended task branch and exact base rather than bypassing the guard or applying the series to `main`.
- Reuse existing shared snapshot tooling: `fetch_repo_snapshot.sh` retrieves and validates Connector snapshot data, while `install_snapshot.sh` installs a verified snapshot archive. For large ordered patch sets, reuse `tools/harness/core/integrate_patch_bundle.sh`; do not write a new applier for each session. Small changes still go directly through Connector commits.
- Before running the patch applier, check out the intended base branch and verify the bundle's pinned base commit/tree. Run its `--dry-run` first; only repeat without `--dry-run` after reviewing the prepared chain. The script uses `zipinfo`, `unzip` and `sha256sum` for archive validation; no Python runtime is needed.
- Work on a new task branch. Do not modify the default branch directly.
- Commit coherent units to the active branch. Create blobs/tree/commit and advance the branch ref with an expected-head check; verify the resulting head.
- Use only a base tree SHA returned by a successful create_tree call or verified by the exact-head snapshot/fallback manifest.
- Before advancing the branch ref, compare parent-to-candidate and inspect all changed paths. Abort on unexpected deletions or suspiciously small file sets.
- After updating the branch, verify the branch head and fetch representative files to confirm no unrelated paths disappeared.
- Never merge, force-push or rewrite history unless explicitly authorized. The user reviews and merges.
- Before handoff, state the exact branch/head, completed work, checks and results, skipped checks, unresolved blockers and review action.