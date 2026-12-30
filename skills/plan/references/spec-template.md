# Spec Template

Use this structure when drafting a spec in Phase 2 of [`plan`](../SKILL.md).

```markdown
## Problem Statement

The problem that the user is facing, from the user's perspective.

## Solution

The solution to the problem, from the user's perspective.

## User Stories

A numbered list of user stories covering all aspects of the feature:

1. As an <actor>, I want a <feature>, so that <benefit>

## Implementation Decisions

- Modules to be built or modified
- Interfaces of those modules that will change
- Technical clarifications and architectural decisions
- Schema changes, API contracts, and specific interactions

Avoid specific file paths or code snippets — they go stale quickly.
Exception: if a prototype produced a snippet that encodes a decision more
precisely than prose (state machine, reducer, schema, type shape), inline the
decision-rich parts and note it came from a prototype.

## Testing Decisions

- What makes a good test (external behavior only, not implementation details)
- Which modules/seams will be tested
- Prior art (similar tests in the codebase)

## Out of Scope

What is explicitly excluded from this spec.

## Further Notes

Any additional context, constraints, or follow-ups.
```
