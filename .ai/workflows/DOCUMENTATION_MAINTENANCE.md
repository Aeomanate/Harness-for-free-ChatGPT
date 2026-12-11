# Documentation maintenance

Use this workflow for repository-wide Markdown reviews and documentation changes. Load the complete shared standards and workflow sets before any response or repository action, as defined by the root INDEX.md.

## Review workflow

1. **Set scope**
   - Read repository instructions, status and relevant policies/workflows.
   - Inventory every maintained Markdown file; record the exact base and head SHAs.
   - Check the task template and active task list.
   - Define scope, dependencies, acceptance criteria and progress before editing.

2. **Map ownership**
   - For each file, record purpose, owner, audience and content boundaries.
   - Classify content: invariant, policy, workflow, domain guidance, template, task record, reference or audit evidence.
   - Check whether rules and workflows are a natural reading pair; keep workflow-specific instructions together and reserve `standards/` for genuinely shared policy.
   - Identify the canonical owner for every shared fact or procedure.

3. **Review content**
   - Check placement, completeness, accuracy, duplication, stale claims, conflicts and unexplained fields.
   - Check task scope, dependencies, acceptance criteria, progress and PR allocation.
   - Preserve uncertainty and conflicting evidence; do not infer missing facts.

4. **Make corrections**
   - Find the canonical owner; update it first.
   - Update dependents only when meaning or navigation changes.
   - Remove duplicate copies; link to the owner instead of paraphrasing.
   - Keep unrelated domains separate.
   - Record newly discovered out-of-scope work in the canonical task list on the same branch/PR.

5. **Validate**
   - Re-inventory maintained Markdown files.
   - Check local links, anchors and references; check external links separately.
   - Run repetition review and inspect every meaningful cluster.
   - Run applicable repository checks.
   - Re-read changed files in context and verify navigation and task/status claims.
   - Verify the reading set: each workflow owns its procedure; only cross-workflow or repository-wide policies remain in `standards/`; indexes point to the canonical owners.
   - Repeat validation after the final edit.

6. **Report and hand off**
   - Keep the task README concise: scope, acceptance, progress and PR allocation.
   - Put file-by-file findings, evidence, dispositions and command results in task artefacts.
   - Record exact validated SHA, inventory, checks, results and limitations.
   - Verify the final PR head, CI state and requested draft/ready status.
   - Do not merge without explicit authorization.

## Change discipline

- Find the canonical owner.
- Update the owner first.
- Change dependents only when meaning or navigation changes.
- Remove duplicated copies; do not replace them with paraphrases.
- Keep unrelated domains separate.
- Preserve uncertainty and conflicting evidence.
- Validate links, references, repeated facts and unexplained fields.

This is a maintenance procedure, not a repository invariant.

## Repetition review

Run from the repository root:

```sh
# Harness repository
python3 tools/harness/utilities/repeated_phrases.py --view clusters --top 30

# Consuming repository
python3 .harness/tools/harness/utilities/repeated_phrases.py --view clusters --top 30
```

- Use `--view raw` for phrase windows; `--view both` for clusters and raw windows.
- Use `--top 0` for exhaustive output.
- Use `--changed-from BASE_SHA` for an explicit `BASE..HEAD` file diff.
- Use `--exclude PATH` for additional exclusions; `--output FILE` to save a report.
- Requires Python 3.10+.
- The profiler scans tracked files when Git is available; otherwise it warns and scans the filesystem.
- Only Markdown contributes prose; identical-content checks cover all discovered files.
- Treat output as evidence, not an auto-delete list. Keep repeated terms, required labels, independent constraints and intentional summaries.

## Link validation

Run after moving or editing Markdown:

```sh
# Harness repository
HARNESS_WORKSPACE_ROOT="$PWD" bash tools/harness/core/check_markdown_links.sh

# Consuming repository
HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/check_markdown_links.sh
```

The checker validates local targets; verify external URLs separately.
