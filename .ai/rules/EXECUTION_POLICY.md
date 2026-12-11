# Execution policy

## Shell-first operations

- Use shell utilities for repository inspection, text/file operations, Git orchestration and simple deterministic edits.
- Use a language runtime when it materially improves structured parsing, non-trivial transformations, data analysis, algorithms or tests.
- Check the interpreter and version before relying on a runtime. Follow repository dependency instructions; never install packages silently.
- Prefer a maintained script over a large inline command when logic is reusable, complex or needs tests.
- Use parallelism only for independent work with a clear benefit. Bound workers by available CPU and memory, preserve deterministic results and retain a serial path when appropriate.

## CI resource budget

- Treat hosted CI minutes as scarce. Batch coherent changes and use local focused checks during iteration.
- Do not trigger hosted CI for every commit, routine reassurance or checks that can run locally.
- Reuse the exact-head snapshot and reports already present in the session archive. Inspect Actions only when the archive is missing or stale.
- Request one snapshot/fast run only when a fresh exact-head snapshot is genuinely needed. Rerun CI only to diagnose a CI failure or verify a change to the CI pipeline.
- Full validation on non-draft PR events, including the user-requested ready-for-review transition and subsequent non-draft updates, is the deliberate lifecycle exception.

## Task-list discipline

- When work on an active pull request reveals an actionable task outside that PR's scope, add a task record to the repository task list on the same working branch so it is included in that PR.
- Do not defer the record to a separate PR, an untracked note or a later session.
- Record the task's purpose, scope, dependencies/order and acceptance criteria; link related context instead of duplicating implementation details.
- Check the task list first and update an existing matching task rather than creating duplicates.
- Keep the task record separate from the current PR's implementation; do not expand the PR's code scope merely because the follow-up task was recorded.
- If the repository has no canonical task list, establish or identify its canonical location before adding the record.

## Observable execution

- Every executable script logs meaningful operations that can fail: discovery, path resolution, validation, patch selection, preflight, application, staging, checks, commit, push, cleanup and resume-state changes.
- Before a fallback or recovery strategy, explain why the previous strategy failed and identify the next one.
- Print useful diagnostics for failed probes. Do not silently discard errors or use opaque fallback behavior.
- On unexpected failure, report the exit status, script line, operation and affected path or input.
- Preserve recovery data until the operation that makes it safe to remove has succeeded.
- Keep logs concise and actionable. Never report success before the command returns successfully.
