# `domain-modeling`

> **Skill definition:** [`skills/domain-modeling/SKILL.md`](../skills/domain-modeling/SKILL.md)  
> **Supporting files:** [`GLOSSARY-FORMAT.md`](../skills/domain-modeling/GLOSSARY-FORMAT.md), [`ADR-FORMAT.md`](../skills/domain-modeling/ADR-FORMAT.md)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`)

---

## What does it do?

`domain-modeling` is the active discipline of **building, challenging, and recording a project's domain language and architectural decisions** as design conversations happen.

Instead of merely reading a glossary passively, it actively:

- **Challenges against `GLOSSARY.md`:** Flags immediately when a term in conversation conflicts with its established definition.
- **Sharpens fuzzy language:** Replaces vague or overloaded words (like "account" or "item") with precise canonical terms (like "Customer" vs. "User").
- **Qualifies generic nouns:** Within a single bounded context, distinguishes overloaded nouns (e.g., **Message Action** instead of bare **Action**).
- **Stress-tests with concrete scenarios:** Invents edge-case scenarios to force precision about boundaries between concepts.
- **Cross-references with code:** Checks whether existing code actually matches the domain rule being described and surfaces contradictions immediately.
- **Updates `GLOSSARY.md` inline:** Writes resolved terms immediately using `GLOSSARY-FORMAT.md`, keeping it strictly free of implementation details, specs, or scratch notes. Supports multi-context repositories via `GLOSSARY-MAP.md`.
- **Offers ADRs sparingly:** Creates files in `docs/adr/` (using `ADR-FORMAT.md`) *only* when a decision is **all three** of: (1) hard to reverse, (2) surprising without context, and (3) the result of a real trade-off.

All files are created lazily—only when the first real term or ADR needs to be written.

---

## How is it useful?

- **Prevents silent concept drift:** Catches mismatches between what teammates mean, what docs say, and what the code actually enforces *before* bugs get baked into APIs and database schemas.
- **Improves AI agent accuracy:** A crisp, implementation-free `GLOSSARY.md` gives every future agent session exact domain names for modules, tests, PR descriptions, and tickets.
- **Keeps ADR folders lean and valuable:** By refusing to log trivial or reversible choices, `docs/adr/` remains high-signal documentation that people actually read.
- **Composes cleanly with planning and review:** Used directly inside [`plan`](./plan.md) and [`repo-audit`](./repo-audit.md) (Architecture Deepening mode) whenever new concepts emerge or trade-offs are settled.

---

## When to use it?

Use `domain-modeling` when:

- Designing a new feature or bounded context where words are getting overloaded or fuzzy.
- Writing or editing `GLOSSARY.md`, `GLOSSARY-MAP.md`, or Architecture Decision Records in `docs/adr/`.
- Auditing whether code behavior matches the business rules people assume.
- You want to capture settled terminology and hard-to-reverse decisions inline during a design session.

---

## Usage Scenario

**Situation:** You are adding partial refunds and subscription pauses to an e-commerce backend where everyone loosely says "cancel the account."

1. You invoke `domain-modeling` (or it triggers automatically inside [`plan`](./plan.md)).
2. The agent checks `GLOSSARY.md` and challenges: *"You said 'cancel the account'—do you mean terminating the **Customer**, revoking a **User** login, or ending a **Subscription**? Those are three distinct concepts."*
3. You clarify that a **Subscription** can be paused or ended, while the **Customer** record stays intact.
4. The agent cross-references the codebase and surfaces a contradiction: *"Your code currently deletes all pending Orders on cancellation, which conflicts with the partial-refund rule you just described. Which is authoritative?"*
5. As each term crystallizes, it updates `GLOSSARY.md` immediately with pure domain definitions (no table names or class references).
6. When you decide to use an immutable append-only ledger instead of mutating order totals—a choice that is hard to reverse, surprising without context, and a genuine trade-off—the agent offers to record `docs/adr/0003-append-only-refund-ledger.md`.
