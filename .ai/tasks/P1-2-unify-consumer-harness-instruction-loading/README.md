# Unify consumer and Harness instruction loading

## Original request

"Ensure you'll read all harness's required docs before starting the work. Ensure te harness integration instructions are obvious and agent instructions from consumer repos are appropriately mixed with harness at the first place. Make prs to harness if you see any instructions issues"

## Severity

Substantial

## Priority

P1 - Mandatory instruction composition governs every consumer session and must be unambiguous before further integrations.

## Context and constraints

- Harness owns reusable standards, workflows, tooling and the integration contract.
- Each consuming repository owns its domain standards, project workflows, task history and tool-specific instructions.
- Both instruction roots must be loaded before task-specific work; neither root may silently replace the other.
- Preserve consumer instructions and existing reading-order semantics. Do not copy consumer rules into Harness or duplicate shared rules in consumers.
- The generated work-context index is the first operational guide for agents receiving a packaged target plus Harness snapshot.
- Keep Harness branch and release policy separate from consumer branch policy.
- Follow the complete mandatory Harness reading set and task-first commit policy.

## Acceptance criteria

- The generated work-context index makes the combined Harness + target instruction load obvious before task analysis or implementation.
- Consumer root entry points and indexes are read at the beginning alongside Harness entry points; each index retains authority over its own mandatory reading order.
- Nested consumer agent/tool instructions are discovered and loaded before acting in their documented scope.
- Harness and consumer authority, precedence and conflict handling are explicit and consistent across root index, integration guide, session workflow and generated package index.
- A regression test verifies the generated reading order and ensures neither instruction root is omitted or deferred until after task work.
- Integration guidance has one canonical owner; dependent documents link to it instead of paraphrasing.
- Focused integration tests, link validation, workflow checks and Harness fast validation pass.

## Subtasks

- [x] Capture request and plan | Record this request, constraints, acceptance criteria and ordered plan before implementation.
- [x] Audit instruction entrypoints | Trace root indexes, agent files, integration guide, work-context generator and tests.
- [x] Define combined reading order | Require both repository entrypoint sets before task-specific work without weakening either index.
- [x] Update canonical instruction loading | Combine target and Harness entrypoints before task work.
- [x] Update canonical integration contract | Clarify consumer/Harness instruction loading, nesting and authority.
- [x] Update generated package index | Put target and Harness instruction entrypoints at the start of the same mandatory load.
- [x] Add reading-order regression tests | Assert both roots, nested agent files and canonical authority are covered.
- [x] Fix paired entrypoint test | Handle targets that omit a root agent entrypoint.
- [x] Preserve executable generator mode | Keep the work-context builder executable after the source update.
- [x] Fix generated index regression phrase | Preserve the existing nested-agent discovery assertion.
- [x] Fix no-index fallback assertion | Match the clarified target-index fallback wording.
- [x] Map consumer submodule paths in packages | Resolve target `.harness/...` links against the packaged `harness/...` root.
- [x] Require integration guide in every package | Load the canonical authority and path-mapping contract before every consumer task.
- [x] Fix integration guide order assertion | Match the generated guide link and final task gate exactly.
- [x] Validate documentation consistency | Check links, repetition, indexes and all mandatory docs.
- [x] Validate exact PR head | Run focused tests and Harness CI; inspect the full diff and resolve findings.
- [x] Prepare PR for review | Record evidence and leave the focused PR ready for review.
- [x] Normalize changed Markdown punctuation | Restore the historical punctuation cleanup after branch refresh.
- [x] Extend summary source-input gate | Require continuation summaries to direct target-required source verification through the target workflow and stop dependent work when an input is missing, inaccessible or stale.

## Pull-request allocation

- Harness PR: #105

## Validation evidence

- Implementation head `97f147ec5465e8c49aae13d1a92d1273b286a51c`: CI run #1425 passed full repository checks, paired instruction loading, mandatory integration-guide ordering, package path-mapping/fallback tests, workflow validation, commit/PR-body checks, repetition review, patch-applier contract and exact-head snapshot generation.
- Harness version validation run #557 passed.
- Final exact-head full CI passed: [run 51604483970](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51604483970). Harness version validation [run #557] passed. PR #105 remains ready for review and unmerged.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| ce999a8597488103dae99bf741e5e1c2c68b5eab | Unify consumer and Harness instruction loading | Extend summary source-input gate | The commit adds the target-workflow source-input verification and missing-source recovery obligation to the session-summary continuation contract. |
| 0c814579a0f2d516567688e2044b9308c8dec340 | Unify consumer and Harness instruction loading | Normalize changed Markdown punctuation | The original commit normalized punctuation in this task record, but a later branch refresh restored the pre-normalized text. Preserve the exact task ownership and reapply the normalization without rewriting history. |
