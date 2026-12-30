# `architecture-review`

> **Skill definition:** [`skills/architecture-review/SKILL.md`](../skills/architecture-review/SKILL.md)  
> **Supporting files:** [`HTML-REPORT.md`](../skills/architecture-review/HTML-REPORT.md)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`, renamed from `improve-codebase-architecture`)  
> **Model auto-invocation:** Disabled (`disable-model-invocation: true`) — invoke explicitly when you want an architectural survey.

---

## What does it do?

`architecture-review` scans a codebase for **deepening opportunities**—refactors that consolidate shallow, fragmented modules into deeper modules with smaller interfaces and better locality.

It runs in three phases:

1. **Explore (scoped by YAGNI):** Focuses on either a direction you name or the repository's recent change hot spots (`git log --oneline`). Reads `GLOSSARY.md` and relevant ADRs under `docs/adr/`, then dispatches a fresh-context sub-agent to spot places where understanding one concept requires jumping across many small modules, interfaces are as complex as implementations, pure functions were extracted at the cost of locality, or modules leak across seams. Every candidate is checked against the **deletion test** (would deleting it concentrate complexity or just move it?).
2. **Visual HTML Report:** Writes a self-contained HTML report (Tailwind + Mermaid via CDN) to your OS temp directory (`<tmpdir>/architecture-review-<timestamp>.html`) so nothing pollutes the repository, and opens it for you. Each candidate card includes involved files, the friction problem, a plain-English solution, benefits framed in terms of locality/leverage/testability, a custom **before/after diagram**, and a recommendation strength badge (`Strong`, `Worth exploring`, or `Speculative`).
3. **Interactive Grilling Loop:** Once you pick a candidate, the skill pairs [`grilling`](./grilling.md) and [`domain-modeling`](./domain-modeling.md) to walk through constraints, seams, and surviving tests—updating `GLOSSARY.md` inline and offering ADRs only when a rejected candidate carries a load-bearing, hard-to-reverse trade-off.

It strictly uses the [`codebase-design`](./codebase-design.md) vocabulary (**module**, **interface**, **depth**, **seam**, **adapter**, **leverage**, **locality**) rather than generic terms like "service" or "component."

---

## How is it useful?

- **Visual, scannable trade-offs:** Before/after diagrams make it immediately clear why a module is shallow and what deepening it accomplishes, instead of burying proposals in walls of text.
- **Change-driven focus:** Weighting `git log` hot spots ensures you invest refactoring energy where future changes will actually happen, rather than polishing dormant code.
- **Shared language enforcement:** Pairing `codebase-design` with `GLOSSARY.md` keeps architectural recommendations aligned with the real domain and avoids re-litigating settled ADRs.
- **Better testability and AI-navigability:** Deeper modules reduce the number of files an engineer or AI agent must hold in context to understand or modify a single behavior, and turn the interface itself into the test surface.

---

## When to use it?

Use `architecture-review` when:

- Adding a feature feels like touching five small files just to make one logical change.
- You want a visual survey of structural friction before committing to a refactor.
- Tests are brittle because pure helpers were split out without preserving locality, or callers are tightly coupled across seams.
- You want to identify high-leverage deepening candidates and interactively design one before writing code.

*Do not confuse with [`repo-audit`](./repo-audit.md):* use `repo-audit` for a one-shot, plain-English report of bugs, security risks, scale issues, missing tests, and dead-code bloat. Use `architecture-review` specifically for module-depth refactoring proposals with visual diagrams and a follow-up design interview.

---

## Usage Scenario

**Situation:** Your order-processing backend has grown organically over the past six months. Every change to checkout or refund rules requires edits across `OrderValidator`, `OrderNormalizer`, `OrderPricingHelper`, `OrderDiscountAdapter`, and `OrderController`.

1. You explicitly invoke `architecture-review` and point it at the `orders/` subsystem (or let it discover hot spots from git history).
2. A fresh-context sub-agent reads `GLOSSARY.md`, existing ADRs, and the `orders/` code, noting that `OrderNormalizer` and `OrderPricingHelper` fail the deletion test and leak invariants to callers.
3. The agent writes `/tmp/architecture-review-20261230-164500.html` and opens it in your browser, showing 4 candidate cards with Mermaid and SVG before/after diagrams and a **Top recommendation** to deepen the `Order` intake module.
4. You reply: *"Let's explore candidate #1."*
5. The agent launches the grilling loop with `domain-modeling`: it checks what sits behind the seam, confirms what existing tests survive, adds any newly crystallized terms to `GLOSSARY.md`, and—if you reject merging one sub-module for a durable regulatory reason—offers to record an ADR so future reviews won't suggest it again.
