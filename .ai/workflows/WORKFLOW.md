# Session workflow

This file owns session lifecycle, repository synchronization, PR review progression and safe handoff. Load other owners only when their subject is part of the task.

## Start in a consuming repository

1. Resolve the target repository's default branch, active branch/head and active pull request through the GitHub Connector. Record the exact target head SHA.
2. Obtain the target's work-context ZIP. Prefer its CI artifact; otherwise initialize only the Harness submodule with `git submodule update --init -- .harness`, then run `HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/create_work_context.sh --harness-dir .harness --output /tmp/work-context.zip`. If CI has already resolved the exact tested Harness SHA, also pass `--harness-commit "$HARNESS_SHA"`.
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

## PR review progression

A PR review has deliberate stages; do not pretend the first pass is a complete implementation audit.

1. **First review — architecture inventory.** For every changed file, state what it contains or owns, why it belongs in that location, and whether its responsibility is appropriately scoped for extension and reuse in other repositories. Do not imply that runtime behavior, edge cases, security or tests have been fully verified at this stage.
2. **Subsequent reviews — implementation review.** Review every changed file for behavior, contracts, error paths, security, portability, dependency direction, extension points, tests and documentation consistency. Inspect relevant callers and consumers, not only the changed lines. Mark each file as architecturally sound/in the right place, misplaced but reusable, or harmful to extension/reuse; explain the reason.
3. **Pass-to-pass difference.** Put a concise difference line in each file's review comment: new finding, unchanged finding, resolved, regressed, or not rechecked. Link to the previous pass and compare against its exact reviewed head.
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
- A skipped check is not a pass. A static check does not prove runtime behavior, compatibility, persistence or deployment correctness.

## Git and handoff

- Use the GitHub Connector for repository access and writes. Do not use shell network clients, git clone or curl.
- Prefer direct GitHub Connector file/tree/commit writes for small changes. Use a patch archive only when a large batch was produced in the ChatGPT local working container and one bulk handoff is materially more reliable or efficient than Connector updates for every file.
- The patch applier is ChatGPT-session delivery tooling, not a Harness consumer feature. It lives at `tools/harness/session/apply_patch_bundle.sh`; do not install it in target repositories or invoke it from reusable consumer CI. Small edits continue through the GitHub Connector.
- A patch bundle contains only `patches.conf`, `MANIFEST.sha256` and ordered patch files. The manifest must cover every payload file exactly once. Never put the runner or helper scripts in the bundle.
- Invoke the runner with exactly one argument: a patch folder or ZIP archive. It fetches current remote branch tips, prepares changes in detached temporary worktrees, and publishes all target branches in one atomic push only after every series succeeds. It does not switch the user's checkout or update local branch refs; it restores `FETCH_HEAD` after use.
- Use `branch<TAB>target-branch<TAB>series-path` records for each branch. Use `depends<TAB>child-branch<TAB>parent-branch` when a later branch must include the prepared parent candidate, as with stacked PRs. List parent branches before dependent branches.
- Bundles are content-based and do not pin a base commit/tree SHA. A patch that does not apply, or that produces no change, is an error; already-applied patches are not silently skipped. If a remote branch changes before publication, atomic push must reject the batch rather than overwrite the newer branch.
- Before running the patch applier, inspect the config, manifest and complete ordered patch series. Confirm every target branch and dependency is intended and the working tree is clean. Run `bash tools/harness/session/test_apply_patch_bundle.sh` when changing the applier; do not claim a dry-run mode unless one is implemented.
- Work on a task branch. Do not modify the default branch directly.
- Commit coherent units to the active branch. Create blobs/tree/commit and advance the branch ref with an expected-head check; verify the resulting head.
- Use only a base tree SHA returned by a successful create_tree call or verified by the exact-head snapshot/fallback manifest.
- Before advancing the branch ref, compare parent-to-candidate and inspect all changed paths. Abort on unexpected deletions or suspiciously small file sets.
- After updating the branch, verify the branch head and fetch representative files to confirm no unrelated paths disappeared.
- Never merge, force-push or rewrite history unless explicitly authorized. The user reviews and merges.
- Before handoff, state the exact branch/head, completed work, checks and results, skipped checks, unresolved blockers and review action.
