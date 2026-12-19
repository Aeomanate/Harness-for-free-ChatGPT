# Reusable utilities

These tools are optional; use them when their output is relevant to the task.

- [`check_english_only.sh`](check_english_only.sh) — reject selected non-Latin writing systems. It cannot verify that Latin-script prose is English.
- [`check_commit_message.sh`](check_commit_message.sh) — validate one task-linked commit subject against .ai/tasks/ records; range-level date policy is applied by `check_pr_commits.sh`.
- [`check_pr_commits.sh`](check_pr_commits.sh) — validate every authored commit subject in a complete PR base..head range; merge commits are excluded, and a merge-only synchronization range passes explicitly while a genuinely empty range fails. In automatic mode, it reads the target's `.github/harness/ci.json`: violations before `commit_validation.integration_date` warn by default, while commits at or after it remain blocking. Set `pre_integration_mode` to `enforce` to make legacy violations blocking; without a timestamp, all commits are enforced.
- [`check_pr_body.sh`](check_pr_body.sh) — validate the standard Original task / Execution / Handoff section order and severity rows.
- [`repeated_phrases.py`](repeated_phrases.py) — profile repeated prose and table-cell phrases in Markdown; defaults, scope and worker behavior are documented in [DOCUMENTATION_MAINTENANCE.md](../../../.ai/workflows/DOCUMENTATION_MAINTENANCE.md).
- [`check_version_bump.sh`](check_version_bump.sh) — keep the historical `VERSION` baseline marker immutable; current releases are represented by tags, not protected-branch file commits.
- [`publish_version.sh`](publish_version.sh) — derive `1.M.D-dev` pre-releases and `1.M.0` stable releases from first-parent merge history; publish immutable tag refs and GitHub Releases without pushing commits to `main` or `dev`.
- [`test_versioning.sh`](test_versioning.sh) — exercise merge-derived counters, pre-release/stable channels, main-to-dev reset, baseline-tag timing, idempotence, tag integrity and protected-branch immutability.
