# Content ownership standards

Every durable fact, decision, requirement and work-state record has one canonical owner.

| Information | Canonical owner | Avoid duplicating in |
|---|---|---|
| User request, scope and constraints | Task record | Status summaries, implementation notes and PR prose |
| Product or system behavior and design decisions | Relevant design/specification document | Task checklists and progress reports |
| External source findings and evidence | Relevant research artefact | Design prose and status summaries |
| Implementation progress and next actions | Active task record | Design/specification documents |
| Verification results | Check report; otherwise the task verification section | PR bodies and progress summaries (summarize status and link to the owner) |
| Reusable operating policy | .ai/standards/ owner | Workflow files and task notes |
| Reusable procedure | .ai/workflows/ owner | Standards and unrelated task records |

## Rules

- Keep workflow-specific instructions with their workflow. Place a standard in `standards/` only when it is genuinely shared across multiple workflows or applies repository-wide.
- Treat the complete shared standards and workflow sets as one mandatory reading set; load all of them before any response or repository action, as defined by the root INDEX.md.
- When a policy is used by only one workflow, move its procedural or task-specific content into that workflow instead of requiring a separate file.
- A dependent document may link to a canonical owner but should not restate its facts in different words.
- Separate design state from implementation state and test evidence.
- Keep detailed verification results in one report or task section; PR bodies and progress summaries may summarize status but link to that owner.
- Do not infer a current state from an old note, screenshot, cache or unverified report.
- If two sources conflict, preserve the conflict and identify what would resolve it. Do not silently choose the convenient value.
- Keep consumer-specific facts and requirements in the consuming repository, not in this reusable harness.
