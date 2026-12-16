# Reusable utilities

These tools are optional; use them when their output is relevant to the task.

- [`check_english_only.sh`](check_english_only.sh) — reject selected non-Latin writing systems. It cannot verify that Latin-script prose is English.
- [`check_commit_message.sh`](check_commit_message.sh) — validate task-linked commit subjects against .ai/tasks/ records.
- [`check_pr_commits.sh`](check_pr_commits.sh) — validate every authored commit subject in a complete PR base..head range; merge commits are excluded.
- [`check_pr_body.sh`](check_pr_body.sh) — validate the standard Original task / Execution / Handoff section order and severity rows.
- [`repeated_phrases.py`](repeated_phrases.py) — profile repeated prose and table-cell phrases in Markdown; defaults, scope and worker behavior are documented in [DOCUMENTATION_MAINTENANCE.md](../../../.ai/workflows/DOCUMENTATION_MAINTENANCE.md).
- [`check_version_bump.sh`](check_version_bump.sh) — require each Harness PR to advance `VERSION` by exactly one minor step.
- [`publish_version.sh`](publish_version.sh) — bootstrap the immutable `1.0` tag and publish later version tags only from `main`.
- [`test_versioning.sh`](test_versioning.sh) — exercise version bumps, tag publication, branch gating, idempotence and immutable-tag enforcement.
