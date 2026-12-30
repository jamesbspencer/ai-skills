# Ticket Templates

Use these structures when publishing approved tickets in Phase 3 of
[`plan`](../SKILL.md). Avoid specific file paths or code snippets unless
encoding a decision from a prototype.

## Local Ticket File (`.scratch/<feature-slug>/issues/<NN>-<slug>.md`)

One file per ticket, numbered from `01` in dependency order (blockers first):

```markdown
# <NN>: <Ticket title>

**What to build:** the end-to-end behaviour this ticket makes work, from the user's perspective, not a layer-by-layer implementation list.

**Blocked by:** the numbers/titles of the tickets that gate this one, or "None (can start immediately)".

**Status:** ready-for-agent

- [ ] Acceptance criterion 1
- [ ] Acceptance criterion 2
```

## Issue Tracker Ticket (GitHub `gh` / Gitea `gt` / Linear / etc.)

```markdown
## Parent (optional)

The parent issue's title followed by its reference on the tracker.

## What to build

The end-to-end behaviour this ticket makes work, from the user's perspective, not layer-by-layer implementation.

## Acceptance criteria

- [ ] Criterion 1
- [ ] Criterion 2

## Blocked by

- A reference to each blocking ticket, or "None (can start immediately)". Omit this section when blockers were set as native edges.
```
