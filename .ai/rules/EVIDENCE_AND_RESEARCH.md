# Evidence and research

## Evidence classes

- User decision: an explicit choice or constraint from the user.
- Source claim: a statement made by a publisher, vendor, author or other source.
- Observed fact: directly visible in inspected source, metadata or a reproducible observation.
- Inference: a reasoned conclusion derived from identified evidence.
- Test result: the outcome of a named check under stated conditions.
- Unknown: a question not resolved by available evidence.

Do not promote a source claim or inference into a confirmed fact. Do not present a static check as proof of runtime behavior, compatibility, persistence or deployment correctness.

## Research procedure

1. State the question and the decision it may affect.
2. Identify primary sources before relying on summaries or secondary catalogues.
3. Record the source, revision/version when relevant, observation and limitations.
4. Compare alternatives against the same capability and constraint set.
5. Separate confirmed findings, reports, inferences and unresolved questions.
6. State what evidence would change the conclusion.

Never invent identifiers, APIs, versions, capabilities, compatibility claims or test results. Preserve links and enough context for another reviewer to reproduce important findings.

## Scope boundary

Research and design review do not authorize implementation, upstream changes, deployment or destructive experiments. Obtain the user's direction before moving into those phases when the request has not already authorized them.
