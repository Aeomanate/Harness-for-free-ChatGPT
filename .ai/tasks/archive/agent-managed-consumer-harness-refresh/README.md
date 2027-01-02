# Agent-managed consumer Harness refresh

## Original request

"Make an appropriate PR to harness to clarify this"

The request refers to the prior instruction to refresh Harness automatically during consumer-repository work. Clarify that the agent proactively performs the consumer pin-refresh work and prepares the required reviewed PR, while repository-owner review and merge decisions remain user-controlled.

## Severity

Substantial

## Priority

P1 - Stale shared instructions block consumer work; the agent must own proactive refresh execution consistently.

## Context and constraints

- Existing Harness policy defines a dev-first refresh: refresh consumer dev, wait for the resulting stale-feature checks, then refresh affected feature branches and rebuild exact-head work contexts.
- "Manually" describes an explicit reviewed repository update performed by the agent through the GitHub Connector. It does not mean the user must perform the update.
- Consumer CI remains read-only with respect to pins, branches and pull-request creation. No workflow dispatch, mutable pin, bot-authored pin update or CI-generated PR is introduced.
- The agent must inspect current repository state and exact refs, create or update the focused consumer refresh PR, validate its exact head, and continue the prescribed sequence without waiting for a separate user reminder.
- Agent-managed refresh remains subject to the active task's repository scope and explicit cross-repository authorization; a Harness dependency alone does not authorize work in an independent consumer repository.
- The user retains consumer PR review, readiness, approval and merge authority. The agent must stop at those genuine owner-controlled decision boundaries and resume after the relevant state changes.
- Keep the procedure in the canonical session workflow; the integration guide should state the ownership contract and link to that procedure.
- Preserve the dev-first ordering and the rule that feature branches are refreshed only after a post-merge freshness failure is observed.

## Acceptance criteria

- The workflow explicitly defines proactive agent ownership of consumer Harness refresh detection and execution.
- The agent is required to create or update a focused consumer-dev refresh PR when Harness dev advances and the consumer pin is stale.
- The agent updates the submodule gitlink and every reusable-workflow caller to one exact current Harness dev SHA.
- After the consumer-dev refresh merges, the agent observes the fresh dev-push scan before updating feature PR branches.
- For each affected feature PR, the agent performs exact-head refresh, rebuilds and reads the work-context package, reconciles the active task plan and reruns required checks.
- The integration guide clearly distinguishes agent-executed reviewed maintenance from CI automation and user-owned PR decisions.
- No CI permissions or workflow behavior are expanded to mutate pins, branches or PRs.
- Documentation links, consistency, repetition and applicable Harness fast validation pass.

## Subtasks

- [x] Capture request and plan | Record the clarification, constraints, dependencies and acceptance criteria before implementation.
- [x] Clarify agent refresh ownership | Define proactive detection and agent execution in the session workflow.
- [x] Clarify consumer integration contract | Explain agent-managed PR preparation and owner-controlled review and merge.
- [x] Reconcile existing refresh guidance | Remove ambiguity while preserving dev-first sequencing and CI read-only behavior.
- [x] Validate documentation changes | Check links, repetition, workflow consistency and the complete diff.
- [x] Validate exact PR head | Run required fast validation and record evidence in the PR handoff.
- [x] Repair CI validation findings | Map the rejected commit and normalize task-record punctuation.
- [x] Clarify CI boundary | State the agent and CI responsibilities for consumer pin refresh.
- [x] Preserve repository authorization | Limit agent-managed refresh to user-authorized consumer work.

## Pull-request allocation

- Harness PR: [#222](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/222) - merged into dev (merge commit 61fc0690a4cca3d1b34366ba43706731a290d9c9).


## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 88a305c56de047ef6f5186c8937eb7d7b8001151 | Agent-managed consumer Harness refresh | Clarify consumer integration contract | The commit subject uses the legacy label "Clarify consumer refresh contract"; its change clarifies the existing consumer integration ownership contract. |
| ce24af4911fad58a2d089cb3be8fe77496a8575a | Agent-managed consumer Harness refresh | Clarify CI boundary | The commit updates the consumer integration guide to assign pin-refresh PR preparation to the agent while preserving CI read-only behavior. |
| 52265c786d6ccef9da6e7e73e29000111b4a094d | Agent-managed consumer Harness refresh | Preserve repository authorization | The session workflow explicitly limits proactive refresh to consumer work authorized by the user. |
| be59ab4c342a87c1365af71bfc6ac4c360fa69b6 | Agent-managed consumer Harness refresh | Preserve repository authorization | The integration guide applies the same user-authorization boundary to consumer refresh execution. |
