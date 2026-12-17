# Single agent workflow entry point

## Original request

“The consumer must use one workflow as well as the harness. It speed up the overall time.”

## Severity

Substantial

## Context and constraints

- Harness must expose one canonical agent workflow, matching the consumer's one-entry-point design.
- `.ai/workflows/WORKFLOW.md` owns the complete Harness procedure: session lifecycle, repository synchronization, task and commit handling, PR review, documentation maintenance, research, validation and handoff.
- Shared policies remain in `.ai/standards/`; templates and task records remain in their existing owners.
- Do not retain secondary workflow files, compatibility copies or duplicate procedures.
- GitHub Actions workflows have distinct execution responsibilities and are not the same thing as agent workflow documents. Keep their event and release boundaries intact.
- Consumer CI continues to call the reusable Harness consumer workflow. Harness selects fast checks for pushes and draft PRs, and full checks for non-draft PRs; target adapters use the same mode.
- Optional target artifact upload lets a consumer preserve generated outputs from its full checks without running a second build workflow.

## Acceptance criteria

- `.ai/workflows/WORKFLOW.md` is the only file listed by `.ai/workflows/README.md`.
- All procedures from the former task/commit, documentation-maintenance and research workflow files are incorporated without losing requirements.
- Root and assistant indexes, templates, standards, task records and tool documentation link to the canonical workflow and correct anchors.
- The former workflow files are deleted and no active navigation link points to them.
- Shared standards remain separate and are not copied into the workflow.
- The reusable consumer CI accepts optional target artifact paths and uploads them after full non-draft PR checks.
- Existing Harness and consumer GitHub Actions responsibilities remain distinct; this change does not collapse reusable CI, release publication or version validation into one Actions file.

## Subtasks

- [x] Inventory workflow ownership | Identify the four current Harness workflow documents and all active references.
- [x] Consolidate procedures | Move task/PR, documentation and research procedures into WORKFLOW.md.
- [x] Update navigation | Point all active indexes and references to the single workflow.
- [x] Remove secondary workflow files | Delete the three superseded workflow documents.
- [x] Add target artifact handoff | Let consumer CI upload artifacts produced by full target checks.
- [x] Validate content and links | Confirm procedure coverage, anchors, Markdown links and workflow indexes.

## Validation evidence

- Exact-head source: Harness CI snapshot at PR #14 head `7d7a7b82dece6dfcf0f27b6556f927279b045ea8`; current `main` is included as the second parent of the work-branch merge commit.
- Markdown links and anchors: 0 missing, 0 undefined references on the source snapshot.
- English-script scan passed.
- Repetition inventory reviewed; retained only intentional task/evidence overlap.
- Local workflow-definition validation could not install actionlint because the local environment could not resolve the Go module proxy; the PR runner must validate it.
- Target artifact upload is checked by the reusable workflow's combined validation result and is required when the optional input is supplied on a full PR run.

## Pull-request allocation

- PR #15: targets `main`; carries the continuation gate and backlog-capture policy from PR #14 alongside the consolidated workflow.
