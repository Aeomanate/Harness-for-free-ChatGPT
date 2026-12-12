# Reusable utilities

These tools are optional; use them when their output is relevant to the task.

- [`check_english_only.sh`](check_english_only.sh) — reject selected non-Latin writing systems. It cannot verify that Latin-script prose is English.
- [`check_commit_message.sh`](check_commit_message.sh) — validate one task-linked commit subject against .ai/tasks/ records.
- [`check_pr_commits.sh`](check_pr_commits.sh) — validate every task-linked commit subject across a PR range and reject duplicates.
- [`check_pr_body.sh`](check_pr_body.sh) — validate the standard Original task / Execution / Handoff section order and severity rows.
- [`repeated_phrases.py`](repeated_phrases.py) — profile repeated prose and table-cell phrases in Markdown; defaults, scope and worker behavior are documented in [DOCUMENTATION_MAINTENANCE.md](../../../.ai/workflows/DOCUMENTATION_MAINTENANCE.md).

The shell tools are invoked through Bash. The repetition profiler requires Python 3.10+ and the standard library only. If Git file enumeration is unavailable or fails, it logs a warning and falls back to a filesystem scan.
