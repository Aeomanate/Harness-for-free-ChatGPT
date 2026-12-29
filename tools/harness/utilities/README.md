# Reusable utilities

These tools are optional unless a canonical workflow explicitly requires one. The preflight receipt utility is mandatory whenever the continuation workflow's receipt gate applies.

- [`check_english_only.sh`](check_english_only.sh) - reject selected non-Latin writing systems. It cannot verify that Latin-script prose is English.
- [`check_content_policy.js`](check_content_policy.js) - enforce ASCII in tracked non-Markdown text, prohibit numeric source-line locators in tracked text/PR descriptions/commit messages, scan added code comments for mechanical style rules and check changed text files for em dashes. Use `--fix-em-dashes --diff-range BASE..HEAD` to normalize changed text files, review and commit the diff, then re-run CI.
- [`validate_role_workflow_docs.js`](validate_role_workflow_docs.js) - validate every indexed role definition and workflow document. Role discovery comes from `.ai/roles/README.md`; workflow discovery comes from `.ai/workflows/README.md`, so new roles and workflows enter validation through their indexes. Missing sections, broken links and bare filename labels block validation; history narration and inline-command heuristics appear as advisory warnings.
- [`check_commit_message.sh`](check_commit_message.sh) - validate one task-linked commit subject against .ai/tasks/ records; range-level date policy is applied by `check_pr_commits.sh`.
- [`check_pr_commits.sh`](check_pr_commits.sh) - validate every authored commit subject in a complete PR base..head range; merge commits are excluded, and a merge-only synchronization range passes explicitly while a genuinely empty range fails. In automatic mode, it reads the target's `.github/harness/ci.json`: violations before `commit_validation.integration_date` warn by default, while commits at or after it remain blocking. Set `pre_integration_mode` to `enforce` to make legacy violations blocking; without a timestamp, all commits are enforced. When task metadata is missing or ambiguous, CI emits a GitHub Actions error annotation with the full commit SHA and a copyable `record_task_mapping.sh` command; unique late task entries remain the preferred repair.
- [`record_task_mapping.sh`](record_task_mapping.sh) - safely append one exact full-SHA task mapping for a commit whose subject omitted task metadata; validates unique task ownership, original request content, subtask label, SHA format and duplicate rows.
- [`check_pr_body.sh`](check_pr_body.sh) - validate the standard Original task / Execution / Handoff section order and severity rows.
- [`record_preflight_receipt.sh`](record_preflight_receipt.sh) - validate a revision-bound manifest of required repository and materialized external sources; emit a metadata-only receipt with source hashes and completeness status. Read status is an explicit agent attestation.
- [`test_preflight_receipt.sh`](test_preflight_receipt.sh) - exercise complete, optional-missing, missing, inaccessible, stale, partial and external-source receipt cases.
- [`repeated_phrases.py`](repeated_phrases.py) - profile repeated prose and table-cell phrases in Markdown; defaults, scope and worker behavior are documented in [DOCUMENTATION_MAINTENANCE.md](../../../.ai/workflows/DOCUMENTATION_MAINTENANCE.md).
- [`check_harness_freshness.sh`](check_harness_freshness.sh) - require the tested Harness revision to equal current Harness dev; exact same-repository synchronization PRs skip only target-base path comparison. Includes regression fixtures.
- [`check_version_bump.sh`](check_version_bump.sh) - keep the historical `VERSION` baseline marker immutable; current releases are represented by tags, not protected-branch file commits.
- [`publish_version.sh`](publish_version.sh) - derive `1.M.D-dev` pre-releases and `1.M.0` stable releases from first-parent merge counters; render PR/problem/change/author tables from the dev promotion inventory, use an interim summary until a dev PR is promoted, and backfill existing release descriptions once from immutable tags and merged PR metadata without changing tags or release metadata. It requires each main-merge source to be reachable from `dev` and allows metadata-only merge commits when dev content matches the latest main source.
- [`test_versioning.sh`](test_versioning.sh) - exercise merge-derived counters, integrated feature sources outside first-parent history, rejection of unintegrated main sources, pre-release/stable channels, sync reset, idempotence, tag integrity and protected-branch immutability. Release-note composition and missing-PR behavior are covered by `.github/scripts/build-release-notes.test.js`.


## Synchronization freshness

The exact current configured same-repository synchronization PR skips only target-base path comparison after its head/base refs and SHAs match current remote refs. The tested Harness revision is still compared with current Harness dev. `check_sync_pr_exemption.sh` owns exact-ref classification; `check_harness_freshness.sh --synchronization-pr` is called only after that classifier passes. `test_stale_pr_scanners.js` covers exact, stale and ordinary PRs in both scheduled scanners.


## Manual consumer Harness refresh

Consumers pin the exact current Harness dev commit in both the submodule gitlink and every reusable-workflow caller. CI fails on mismatch and never creates pin-update PRs or advances a mutable channel. After the freshness failure, manually update consumer dev and every open PR based on it, rebuild each exact-head work context, reread changed instructions/scripts and apply the new rules before resuming.
