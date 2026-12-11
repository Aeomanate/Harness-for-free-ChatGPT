# PR #1–#2 content and automation audit

Scope: the combined PR #1 + PR #2 tree. This table records verified behavior and the cleanup applied in this task.

| Document / instruction | Verified behavior and evidence | Classification | Action |
|---|---|---|---|
| `.ai/workflows/WORKFLOW.md`: changed-file repetition review | Harness CI runs the profiler on PR events and uploads its report. Consumer CI runs it for routed target events; branch pushes owned by an open PR are skipped. Evidence: `.github/workflows/ci.yml`, `.github/workflows/consumer-ci.yml`. | Automated report; manual review | Corrected the local-only guidance; CI artifact review is canonical. |
| `.ai/workflows/WORKFLOW.md`: full repetition inventory | Harness CI runs its inventory; consumer CI adds target-root coverage. | Automated report; manual triage | Documented both report scopes; lifecycle triggers are recorded separately. |
| `.ai/workflows/DOCUMENTATION_MAINTENANCE.md`: `--changed-from` | Profiler calls `git diff --name-only --diff-filter=ACMR BASE..HEAD`; it does not calculate a merge-base three-dot range. `--head` is optional and defaults to `HEAD`. Evidence: `tools/harness/utilities/repeated_phrases.py`. | Incorrect CLI description | Corrected to the two-commit tree diff and included file statuses. |
| Repetition report views and limits | CLI supports `clusters` (default), `raw` and `both`; `--top` defaults to 200 rows per section, and 0 is unlimited. Fast CI uses clusters/top 30; full inventory uses both/top 30. | Automated generation; manual decision | Documented report scope and retained human review. |
| `tools/harness/core/README.md` and standard `ci.json`: `snapshot_report` | Runner accepts only `fast`, `full` and `pr`; no workflow invokes a report mode. | Dead configuration / unsupported claim | Removed the unused `snapshot_report` array and report-mode wording. |
| `tools/harness/ARCHITECTURE.md`: target inventory trigger | Consumer CI skips the full target inventory for draft PRs. | Stale lifecycle claim | Corrected and linked to the session workflow. |
| `tools/harness/integration/README.md`: `pr` overlay mode | Runner supports `pr`, but reusable consumer CI selects only `fast` or `full`. | Supported but not wired into CI | Clarified that `pr` requires an explicit runner invocation. |
| Integration root options | English-only, Markdown-link and commit-message utilities expose the documented root selection; snapshot/context tools use the documented workspace-root environment. | Verified | Kept the examples. |
| Startup snapshot guidance | The session workflow prefers an exact-head CI artifact and rebuilds only when it is missing or stale. | Stale startup instruction | Updated the root README to prefer the matching artifact. |
| CI budget policy | The full-validation trigger includes `synchronize`, not just the ready transition. | Incomplete lifecycle wording | Updated the policy to include subsequent PR updates. |
| Draft restoration wording | The consumer job restores draft after the aggregated required validation result fails, not only a narrowly defined full-check step. | Overly narrow task wording | Corrected the task record and canonical session workflow to match the aggregator. |
| Consumer workflow path guard | ShellCheck reported SC1003 for the single-quoted backslash pattern in the Harness path guard. | Workflow validation failure | Replaced the ambiguous quoting with a direct escaped-backslash pattern; hosted validation passed. |
| Draft PR snapshot behavior | The draft-safe path checks out the PR head in a detached worktree and packages its committed files. | Automated lightweight validation | Added a draft-only snapshot path without enabling full checks. |


| Session patch applier ownership | The bulk patch applier is used only to transfer large assistant-generated batches from a ChatGPT online-session container to the user's local checkout. It is not a consumer dependency. | Session-only tooling | Moved it to tools/harness/session/; Harness CI runs its local bare-remote regression fixture. |
| Work-context revision race and symlink inventory | The builder accepts the exact tested Harness SHA, rejects tracked symlinks rather than omitting them, and refuses output inside the target worktree. | Confirmed packaging-integrity risk | Added --harness-commit, manifest verification in consumer CI and adversarial fixture coverage. |
| Patch-bundle transaction behavior | A later branch failure previously left local refs partially committed; bundles also needed complete manifest coverage and ordinary ZIP directory-entry support. | Confirmed delivery-tool defect | Replaced the portable-core entry point with a session-only detached-worktree runner, exact manifest validation and one atomic push; fixture verifies rollback and stacked branches. |
| Shared workflow command paths | Consumer procedures must invoke tools through the configured Harness submodule path and set the target root where required. | Consumer portability defect | Updated the canonical workflow and task/documentation procedures to use .harness/ examples. |
| Integration guide duplication | Caller YAML must have one canonical example; broad recursive submodule initialization would initialize unrelated target submodules. | Documentation and integration defect | Linked the README to workflows/target-ci.yml.example and scoped initialization to .harness. |


| Draft PR Harness checks | The draft PR event selected neither fast nor full adapter checks in the Harness CI workflow; only repetition and snapshot work ran. | Confirmed CI condition defect | Add an explicit draft-PR condition to the fast adapter step; retain full checks for non-draft PRs. |

| Harness-root syntax scan | The syntax checker used the target's GITHUB_WORKSPACE/HARNESS_WORKSPACE_ROOT when invoked through a Harness submodule, so it could inspect the wrong tree. | Confirmed consumer-portability defect | The canonical root-resolution implementation and its regression coverage are recorded in the [portability task](../../portability-and-snapshot-integrity/README.md). |

| GitHub Actions runtime | PR1's checkout, github-script and artifact actions still used Node 20 releases after GitHub's Node 20 runner removal. | Confirmed workflow runtime compatibility defect | Pin checkout v7.0.1, github-script v9.0.0 and upload-artifact v7.0.2; their action metadata declares Node 24. PR2 workflows already use Node 24 releases. |

| Runtime dependency documentation | The adapter runner resolves canonical paths with realpath, but the integration guide did not list it. | Documentation gap | Runtime dependency documentation is tracked in the [portability task](../../portability-and-snapshot-integrity/README.md). |

| Draft fast report artifact | Draft PRs ran fast adapter checks but the fast-log upload was gated only on workflow_dispatch inputs. | Confirmed reporting defect | Include draft pull_request events in the fast report upload condition; keep fast repetition upload on all PR events. |

| Reusable workflow revision provenance | Consumer CI fetched origin/main after GitHub had already resolved the reusable workflow, so the workflow implementation and Harness tools could come from different commits. | Confirmed revision-integrity defect | Use job.workflow_repository, job.workflow_ref and job.workflow_sha; fetch/checkout that exact SHA, record it in revisions.json and package the same commit. |

## Repetition implementation facts

- Git-backed inventory uses `git ls-files -z`; recursive filesystem discovery is the fallback when Git enumeration fails.
- Markdown files supply prose segments; identical-content grouping covers all discovered files.
- Changed-file scope includes added, copied, modified and renamed existing files; deleted paths are excluded.
- The profiler emits evidence; maintainers decide which passages need edits. Git enumeration failures are logged before the filesystem fallback, and the profiler's Python minimum is 3.10+.

## Validation state

PR2 code head 5cbc3d5c7f62610e7d273d945fea17a01dbdeb69 passed draft CI run #48823274615: actionlint validated 3 workflow definitions, all 10 standard fast checks passed with 0 skipped, changed-file repetition passed, patch-applier fixture evidence is recorded in the [portability task](../../portability-and-snapshot-integrity/README.md), and the fast adapter log and repetition report were uploaded, and an exact-head source snapshot was uploaded. The work-context integration fixture verified the exact Harness SHA, target-root syntax behavior and output safety. Full hosted checks and whole-repository repetition inventory remain deferred while the PR is draft; the local full adapter suite passed 10 checks with 0 skipped.
