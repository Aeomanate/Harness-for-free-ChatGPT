# Repository instructions

- Before any response or repository action, read the root `INDEX.md`, then load every file in `.ai/standards/README.md` and `.ai/workflows/README.md`. This complete shared reading set is mandatory; do not filter it by relevance.
- For planned repository work, first find the owning task or create one in the owning repository. Preserve the request wording, record scope and constraints, define dependencies, acceptance criteria and the complete actionable subtask plan, and commit that task-record update before implementation. If an omission is discovered after work has begun, repair it in a new append-only task commit or exact-SHA mapping; never rewrite existing commits or stop safe progress for routine bookkeeping.
- Search active and archived tasks before creating a new parent; extend the correct existing task when possible. Never treat a prior summary or an untracked note as task capture.
- For planned work, the only repository mutation allowed before the task-record commit is creating the dedicated feature branch needed to carry that first task-record commit. If implementation has already begun before an omission is noticed, continue safe work and repair the task mapping with a later append-only commit; do not rewrite existing commits.
- Every authored commit must resolve to one exact original task title and subtask label. Prefer the commit's own task tree; if a task item was added later, accept one exact matching entry in the current PR-head task history. If the commit subject omitted task metadata, first accept one uniquely appended task/subtask pair in current PR-head history and emit a warning; require an exact full-SHA mapping only when multiple late entries could own the commit. Both are append-only repairs: preserve old labels and commits; never rewrite history for routine bookkeeping. Keep genuinely ambiguous ownership blocking.
- Read the active task record.
- Keep project-specific facts, code, tests and domain policy in the consuming repository; this repository owns only reusable workflow and tooling patterns.
- Keep one authoritative owner for each standard, workflow and executable entry point. Update navigation indexes when files move.
- Use English for repository-authored content.
- Do not modify main directly. Work on a task branch and leave review/merge to the user unless explicitly authorized.
