# Content ownership

Every durable fact, decision, requirement and work-state record has one canonical owner.

| Information | Canonical owner | Avoid duplicating in |
|---|---|---|
| User request, scope and constraints | Task record | Status summaries, implementation notes and PR prose |
| Product or system behavior and design decisions | Relevant design/specification document | Task checklists and progress reports |
| External source findings and evidence | Relevant research artefact | Design prose and status summaries |
| Implementation progress and next actions | Active task record | Design/specification documents |
| Verification results | Check report, test output or task verification section | Claims about untested behavior |
| Reusable operating policy | .ai/rules/ owner | Workflow files and task notes |
| Reusable procedure | .ai/workflows/ owner | Rules and unrelated task records |

## Rules

- A dependent document may link to a canonical owner but should not restate its facts in different words.
- Separate design state from implementation state and test evidence.
- Do not infer a current state from an old note, screenshot, cache or unverified report.
- If two sources conflict, preserve the conflict and identify what would resolve it. Do not silently choose the convenient value.
- Keep consumer-specific facts and requirements in the consuming repository, not in this reusable harness.
