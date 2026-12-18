# Reusable utilities

These tools are optional; use them when their output is relevant to the task.

- [`check_english_only.sh`](check_english_only.sh) — reject selected non-Latin writing systems. It cannot verify that Latin-script prose is English.
- [`check_commit_message.sh`](check_commit_message.sh) — validate one task-linked commit subject against .ai/tasks/ records; range-level date policy is applied by `check_pr_commits.sh`.
- [`check_pr_commits.sh`](check_pr_commits.sh) — validate every authored commit subject in a complete PR base..head range; merge commits are excluded. In automatic mode, it reads the target's `.github/harness/ci.json`: violations before `commit_validation.integration_date` warn by default, while commits at or after it remain blocking. Set `pre_integration_mode` to `enforce` to make legacy violations blocking; without a timestamp, all commits are enforced.
- [`check_pr_body.sh`](check_pr_body.sh) — validate the standard Original task / Execution / Handoff section order and severity rows.
- [`repeated_phrases.py`](repeated_phrases.py) — profile repeated prose and table-cell phrases in Markdown; defaults, scope and worker behavior are documented in [DOCUMENTATION_MAINTENANCE.md](../../../.ai/workflows/DOCUMENTATION_MAINTENANCE.md).
- [`check_version_bump.sh`](check_version_bump.sh) — reject Harness PRs that change `VERSION`, except a main-to-dev synchronization PR; release advancement belongs to merge automation.
- [`publish_version.sh`](publish_version.sh) — process merge commits on Harness `dev` and `main`, advance `VERSION` as `1.M.D`, synchronize `main` back into `dev`, and publish immutable tags. Direct pushes and non-merge commits do not increment versions.
- [`test_versioning.sh`](test_versioning.sh) — exercise dev increments, main increments/reset, main-to-dev synchronization, PR version immutability, tag publication, idempotence and immutable-tag enforcement.
