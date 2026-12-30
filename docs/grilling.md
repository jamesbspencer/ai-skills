# `grilling`

> **Skill definition:** [`skills/grilling/SKILL.md`](../skills/grilling/SKILL.md)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`)

---

## What does it do?

`grilling` is a reusable **structured interview primitive** that stress-tests a plan, decision, or idea until every branch of the underlying **design tree** is explicitly resolved—leaving nothing silently assumed.

It runs in disciplined **rounds**:

1. **Map the design tree:** Every open decision branches into downstream decisions that depend on it.
2. **Ask the entire frontier in one round:** The **frontier** is every decision whose prerequisites are already settled. Questions are numbered (`Q1`, `Q2`, …), paired with a recommended answer, and worded so a simple `"yes"` accepts the recommendation.
3. **Never ask the user for facts:** If a question depends on a fact in the codebase, filesystem, or environment, the agent dispatches a fresh-context sub-agent to look it up itself. Only genuine *decisions* go to the user.
4. **Recompute and repeat:** Each round of answers pushes the frontier outward and unblocks dependent questions. Questions that depend on an unanswered question wait for a later round.
5. **Explicit exit gate:** The interview finishes only when the frontier is empty and the user confirms shared understanding. The agent does not act before that confirmation.

---

## How is it useful?

- **Surfaces hidden assumptions early:** Exposes edge cases, conflicting requirements, and missing decisions while changes are still cheap to discuss—before a single line of code is written.
- **Saves time with high-leverage rounds:** Grouping all independent frontier questions with sensible defaults lets you approve most items with `"yes, except Q3: ..."`, instead of enduring a slow drip of one question at a time.
- **Respects your attention:** Offloading factual lookups to the codebase keeps you focused solely on product, scope, and architectural trade-offs.
- **Composable building block:** Powers the interview loops in [`plan`](./plan.md) and [`repo-audit`](./repo-audit.md) (Architecture Deepening mode).

---

## When to use it?

Use `grilling` when:

- You want to stress-test a rough idea, architecture, migration plan, or product decision before committing.
- You use trigger phrases like *"grill me"*, *"poke holes in this"*, or *"interview me about this plan"*.
- Requirements feel vague and you want the agent to systematically uncover every open decision rather than guessing.

*For end-to-end feature planning with specs and tickets, use [`plan`](./plan.md) instead (which wraps `grilling` + `domain-modeling`).*

---

## Usage Scenario

**Situation:** You're thinking about adding webhook retries and dead-letter queues to an internal notification service, and want to catch blind spots before designing the schema.

1. You say: *"Grill me on adding webhook retries with a dead-letter queue."*
2. The agent inspects the repo first to verify the current queue library and delivery table (it does *not* ask you what database you use).
3. **Round 1** presents the settled frontier:
   - `Q1` — **Retry schedule:** Exponential backoff (1m, 5m, 30m, 2h, 12h) capped at 5 attempts? ➡️ Yes, 5 attempts with jitter.
   - `Q2` — **Dead-letter retention:** Keep failed deliveries for 30 days with manual replay? ➡️ Yes.
   - `Q3` — **Retryable status codes:** Treat `429` and `5xx` (plus timeouts) as retryable, and all other `4xx` as terminal? ➡️ Yes.
4. You reply: *"Yes to Q1 and Q3; for Q2 keep for 90 days and auto-disable endpoints after 10 consecutive dead-letters."*
5. **Round 2** asks the newly unblocked questions (e.g., how endpoint re-enabling works, whether admins get notified when an endpoint auto-disables).
6. Once the frontier is empty, you confirm shared understanding—ready to move into implementation or [`plan`](./plan.md).
