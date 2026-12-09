# Reusable utilities

These tools are optional; use them when their output is relevant to the task.

- check_english_only.sh — reject selected non-Latin writing systems. It cannot verify that Latin-script prose is English.
- check_commit_message.sh — validate task-linked commit subjects against .ai/tasks/ records.
- check_pr_body.sh — validate the standard Original task / Execution / Handoff section order and severity rows.
- repeated_phrases.py — profile repeated prose and table-cell phrases in Markdown; output is review evidence, not an automatic deletion list.

The shell tools are invoked through Bash. The repetition profiler requires Python 3 and the standard library only.
