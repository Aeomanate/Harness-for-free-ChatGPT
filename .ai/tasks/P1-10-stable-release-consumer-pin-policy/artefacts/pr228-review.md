# PR #228 review report

## Review scope

- PR: #228, Stable-release consumer Harness pin policy.
- Feature branch: `P1-10-stable-release-consumer-pin-policy`.
- Review base: current `dev`, refreshed through exact-dev maintenance PR #233.
- Review revision: refreshed feature branch tree.
- Review status: architecture inventory and behavior review completed; final full PR validation remains pending.
- Review comments and inline review threads: none were present at review time.

## Architecture inventory

| File or group | Responsibility | Placement |
|---|---|---|
| `.ai/tasks/P1-10-stable-release-consumer-pin-policy/README.md` | Owns the user request, acceptance criteria, staged rollout follow-up and subtasks. | Task record |
| `.ai/workflows/WORKFLOW.md` | Owns agent behavior for consumer pin freshness, activation and migration. | Shared workflow |
| `.github/workflows/consumer-ci.yml` | Orchestrates baseline resolution, gitlink/caller checks, freshness evidence and optional stale-PR scanning. | Reusable CI workflow |
| `.github/scripts/resolve-stable-harness-release.js` | Resolves the latest stable release, validates the marker and selects the active baseline. | GitHub-specific CI helper |
| `.github/scripts/notify-stale-consumer-prs.js` | Scans open consumer PRs and publishes freshness statuses/comments after activation. | GitHub-specific CI helper |
| `.github/scripts/publish-harness-freshness.js` | Publishes the reusable workflow's freshness status and evidence. | GitHub-specific CI helper |
| `.github/scripts/*.test.js` | Exercises release resolution, baseline selection, stale scanning and status publication. | Colocated behavior tests |
| `tools/harness/core/consumer-pin-policy.json` | Versioned activation marker carried by the first policy-bearing stable release. | Core release contract |
| `tools/harness/utilities/check_harness_freshness.sh` | Checks target-base ownership changes and tested-vs-selected Harness revisions. | Portable utility |
| `tools/harness/utilities/test_stale_pr_scanners.js` | Covers exact synchronization, stale and ordinary PR classifications. | Utility regression test |
| `tools/harness/adapters/standard/ci.json` | Registers the relevant behavior checks in standard adapter validation. | Adapter configuration |
| `README.md`, integration/core/utilities READMEs and `target-ci.yml.example` | Explain stable pin setup, migration, permissions and consumer workflow use. | User-facing documentation |

The ownership boundaries are coherent. GitHub API behavior stays in `.github/scripts`; portable freshness checks stay in `tools/harness/utilities`; the activation marker is versioned with core Harness content; documentation follows the owning workflow and integration surfaces.

## Findings and corrections

### F1 - Major: consumer CI activated stable pin enforcement before the marker

The resolver returned `policyActive`, but `.github/workflows/consumer-ci.yml` selected the stable SHA unconditionally. The latest stable release `1.23.0` does not contain the marker, and its own reusable workflow still compares consumer pins with the moving `dev` head. Consumers using the new development workflow could therefore fail before policy activation.

**Correction:** `resolveConsumerHarnessBaseline` selects current `dev` while the marker is absent and the latest stable release after activation. The workflow records the selected channel and both stable-release metadata and selected-baseline evidence. The stale-consumer scanner remains gated by marker activation.

### F2 - Major: initial setup recommended a pre-policy stable release

The integration example resolved the latest stable release and checked its SHA without validating the marker. That could direct a new consumer to `1.23.0`, whose workflow still expects the legacy dev pin.

**Correction:** the setup instructions and target workflow example verify the marker. They stop with an actionable wait message until a policy-bearing stable release is published. Existing consumers using the development workflow retain their legacy baseline during rollout.

### F3 - Documentation style and rollout clarity

The root README used an explicit contrast construction for the Harness branch/release policy. Several integration paragraphs also described stable enforcement without its activation condition.

**Correction:** the README now describes Harness ownership positively. The workflow and integration guides distinguish the pre-activation dev baseline from the post-activation stable baseline and explain the wait condition for new integrations.

### F4 - Regression assertion after message terminology change

The first implementation commit changed the freshness failure message to refer to the selected baseline, while one publisher test still expected the old stable-release wording.

**Correction:** the assertion and test name were updated. The next fast CI run passed.

### F5 - Content policy caught report typography

The review report initially used em-dash separators in its finding headings. The content-policy auto-fix detected those characters and required a committed correction.

**Correction:** changed the report headings to ASCII hyphen separators. The exact-head fast CI run then passed content policy.

### F6 - PR body format required a shorter summary and explicit overlap field

The first ready-for-review body check rejected a release summary above the 120-character limit and an overlap entry without the required `Reviewed:` field label.

**Correction:** shortened the release summary to 112 characters and added the explicit field label. PR body validation passed in CI run #3929.

## Repetition review

- Reviewed all 30 phrase clusters from the exact-head repetition report.
- The report found no identical files. The main avoidable duplication was the task record's resolution paragraph repeating its acceptance criteria and the review report's validation summary; the resolution paragraph has been consolidated.
- Remaining clusters are historical task-title mappings, shared policy terms and necessary references between the task record and its review artefact.

## Validation evidence

- Exact-dev refresh PR #233 merged into the feature branch after its full validation passed.
- The local merge tree matched GitHub's proposed merge tree; `check_merge_tree_preserves_base.sh` passed.
- The exact-head repo-clone artifact from CI run #3931 was verified by repository identity, commit, tree, archive size and SHA-256. The working Git repository contained 1,895 reachable commits and 121 refs.
- Mandatory preflight on the exact current PR head opened all 19 required sources.
- Resolver, freshness-publisher and stale-scanner tests passed locally (38/38 Node tests); the freshness shell self-test and shell syntax validation passed.
- Content policy checks passed, including ASCII, citation, comment-style and em-dash checks.
- PR body format validation passed on run #3929. Full 31-check adapter validation, workflow validation and exact-head CI run #3931 passed.
