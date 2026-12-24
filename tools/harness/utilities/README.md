# Reusable utilities

These tools are optional; use them when their output is relevant to the task.

- [`check_english_only.sh`](check_english_only.sh) — reject selected non-Latin writing systems. It cannot verify that Latin-script prose is English.
- [`check_commit_message.sh`](check_commit_message.sh) — validate one task-linked commit subject against .ai/tasks/ records; range-level date policy is applied by `check_pr_commits.sh`.
- [`check_pr_commits.sh`](check_pr_commits.sh) — validate every authored commit subject in a complete PR base..head range; merge commits are excluded, and a merge-only synchronization range passes explicitly while a genuinely empty range fails. In automatic mode, it reads the target's `.github/harness/ci.json`: violations before `commit_validation.integration_date` warn by default, while commits at or after it remain blocking. Set `pre_integration_mode` to `enforce` to make legacy violations blocking; without a timestamp, all commits are enforced. When task metadata is missing or ambiguous, CI emits a GitHub Actions error annotation with the full commit SHA and a copyable `record_task_mapping.sh` command; unique late task entries remain the preferred repair.
- [`record_task_mapping.sh`](record_task_mapping.sh) — safely append one exact full-SHA task mapping for a commit whose subject omitted task metadata; validates unique task ownership, original request content, subtask label, SHA format and duplicate rows.
- [`check_pr_body.sh`](check_pr_body.sh) — validate the standard Original task / Execution / Handoff section order and severity rows.
- [`repeated_phrases.py`](repeated_phrases.py) — profile repeated prose and table-cell phrases in Markdown; defaults, scope and worker behavior are documented in [DOCUMENTATION_MAINTENANCE.md](../../../.ai/workflows/DOCUMENTATION_MAINTENANCE.md).
- [`check_version_bump.sh`](check_version_bump.sh) — keep the historical `VERSION` baseline marker immutable; current releases are represented by tags, not protected-branch file commits.
- [`publish_version.sh`](publish_version.sh) — derive `1.M.D-dev` pre-releases and `1.M.0` stable releases from first-parent merge counters; require each main-merge source to be reachable from `dev` and allow metadata-only merge commits when dev content matches the latest main source.
- [`test_versioning.sh`](test_versioning.sh) — exercise merge-derived counters, integrated feature sources outside first-parent history, rejection of unintegrated main sources, pre-release/stable channels, sync reset, idempotence, tag integrity and protected-branch immutability.
