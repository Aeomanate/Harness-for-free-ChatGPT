# PR #1–#2 content and automation audit

Scope: the combined PR #1 + PR #2 tree. This table records verified behavior and the cleanup applied in this task.

| Document / instruction | Verified behavior and evidence | Classification | Action |
|---|---|---|---|
| `.ai/workflows/WORKFLOW.md`: changed-file repetition review | Harness CI runs the profiler on PR events and uploads its report. Consumer CI runs it for routed target events; branch pushes owned by an open PR are skipped. Evidence: `.github/workflows/ci.yml`, `.github/workflows/consumer-ci.yml`. | Automated report; manual review | Corrected the local-only guidance; CI artifact review is canonical. |
| `.ai/workflows/WORKFLOW.md`: full repetition inventory | Harness CI inventories the Harness repository; consumer CI adds the target repository's inventory. | Automated report; manual triage | Documented both report scopes; lifecycle triggers are recorded separately. |
| `.ai/workflows/DOCUMENTATION_MAINTENANCE.md`: `--changed-from` | Profiler calls `git diff --name-only --diff-filter=ACMR BASE..HEAD`; it does not calculate a merge-base three-dot range. `--head` is optional and defaults to `HEAD`. Evidence: `tools/harness/utilities/repeated_phrases.py`. | Incorrect CLI description | Corrected to the two-commit tree diff and included file statuses. |
| Repetition report views and limits | CLI supports `clusters` (default), `raw` and `both`; `--top` defaults to 200 rows per section, and 0 is unlimited. Fast CI uses clusters/top 30; full inventory uses both/top 30. | Automated generation; manual decision | Documented report scope and retained human review. |
| `tools/harness/core/README.md` and standard `ci.json`: `snapshot_report` | Runner accepts only `fast`, `full` and `pr`; no workflow invokes a report mode. | Dead configuration / unsupported claim | Removed the unused `snapshot_report` array and report-mode wording. |
| `tools/harness/ARCHITECTURE.md`: target inventory trigger | Consumer CI skips the full target inventory for draft PRs. | Stale lifecycle claim | Corrected and linked to the session workflow. |
| `tools/harness/integration/README.md`: `pr` overlay mode | Runner supports `pr`, but reusable consumer CI selects only `fast` or `full`. | Supported but not wired into CI | Clarified that `pr` requires an explicit runner invocation. |
| Integration root options | English-only, Markdown-link and commit-message utilities expose the documented root selection; snapshot/context tools use the documented workspace-root environment. | Verified | Kept the examples. |
| Startup snapshot guidance | The session workflow prefers an exact-head CI artifact and rebuilds only when it is missing or stale. | Stale startup instruction | Updated the root README to prefer the matching artifact. |
| CI budget policy | Full validation runs on each non-draft PR update, including `synchronize`. | Incomplete lifecycle wording | Updated the policy to include subsequent non-draft updates. |
| Draft restoration wording | The consumer job restores draft after the aggregated required validation result fails, not only a narrowly defined full-check step. | Overly narrow task wording | Corrected the task record and canonical session workflow to match the aggregator. |
| Consumer workflow path guard | ShellCheck reported SC1003 for the single-quoted backslash pattern in the Harness path guard. | Workflow validation failure | Replaced the ambiguous quoting with a direct escaped-backslash pattern; hosted validation passed. |
| Draft PR snapshot behavior | Draft PR updates run workflow-definition validation, changed-file repetition review and exact-head source snapshot creation; full checks and repository-wide inventory remain gated. | Automated lightweight validation | Added a draft-safe job path and built the snapshot from the PR head worktree. |

## Repetition implementation facts

- Git-backed inventory uses `git ls-files -z`; recursive filesystem discovery is the fallback when Git enumeration fails.
- Markdown files supply prose segments; identical-content grouping covers all discovered files.
- Changed-file scope includes added, copied, modified and renamed existing files; deleted paths are excluded.
- Report generation is automated. Deciding whether repetition is harmful and editing it remain manual review work.

## Validation state

A draft-PR run built an exact-head source snapshot and uploaded the changed-file repetition report. Workflow definition validation passed after the ShellCheck path-guard fix. All 10 standard fast adapter checks passed; additional shell syntax, syntax-checker, adapter-runner, Markdown-link and work-context integration checks passed. The full Markdown link scan found no missing targets or undefined references. The changed-file report exposed a repeated lifecycle phrase in this audit table; wording was tightened and the subsequent report contained no repeated sentences or phrase clusters. Full repository inventory remains gated to non-draft PR validation.
