# Portable pull request review workflow

## Original request

Create a general pull-request review workflow that applies to the Harness repository and to repositories that consume the Harness.

## Context and constraints

- Keep the review procedure in a separate pull request from the consumer CI and snapshot fixes.
- Use the reusable workflow and documentation principles identified in the ClaudeTooling reference repository.
- Keep the procedure independent of Claude-specific tools, GitLab conventions, personal machine setup and project-specific naming.
- Do not include commit identifiers, temporary paths, session artifacts or internal prompt text.
- Separate review findings from implementation, approval and merge decisions.

## Subtasks

- [ ] Define portable review scope | Specify how to identify the intended base, proposed changes and complete review range.
- [ ] Classify review evidence | Distinguish confirmed defects, risks, assumptions and behavior that appears correct.
- [ ] Review ownership and contracts | Check architecture, security, compatibility, documentation and consumer boundaries.
- [ ] Verify automated claims | Trace each claimed check to its actual trigger, implementation and result.
- [ ] Consolidate review findings | Produce one actionable review report with evidence, impact and acceptance conditions.
- [ ] Re-review corrections | Verify fixes against the original findings and check for regressions.
- [ ] Keep review independent | Define review as separate from implementation, approval and merge authority.
- [ ] Validate consumer portability | Exercise the procedure against both the Harness and a consuming-repository example.
- [ ] Integrate navigation | Add the workflow to the canonical workflow index and repository navigation.

## Pull-request allocation

- Unassigned
