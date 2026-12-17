# Evidence standards

## Evidence classes

- User decision: an explicit choice or constraint from the user.
- Source claim: a statement made by a publisher, vendor, author or other source.
- Observed fact: directly visible in inspected source, metadata or a reproducible observation.
- Inference: a reasoned conclusion derived from identified evidence.
- Test result: the outcome of a named check under stated conditions.
- Unknown: a question not resolved by available evidence.

## Evidence handling

- Do not promote a source claim or inference into a confirmed fact.
- Do not present a static check as proof of runtime behavior, compatibility, persistence or deployment correctness.
- Never invent identifiers, APIs, versions, capabilities, compatibility claims or test results.
- Preserve source links and enough context for another reviewer to reproduce important findings.
- Follow the step-by-step process in [the research section of WORKFLOW.md](../workflows/WORKFLOW.md#research).

## Scope boundary

Research and design review do not authorize implementation, upstream changes, deployment or destructive experiments. Obtain the user's direction before moving into those phases when the request has not already authorized them.
