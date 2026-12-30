# `codebase-design`

> **Skill definition:** [`skills/codebase-design/SKILL.md`](../skills/codebase-design/SKILL.md)  
> **Supporting files:** [`DEEPENING.md`](../skills/codebase-design/DEEPENING.md), [`DESIGN-IT-TWICE.md`](../skills/codebase-design/DESIGN-IT-TWICE.md)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`)

---

## What does it do?

`codebase-design` provides a **shared, precise vocabulary and set of principles for designing deep modules**—modules that hide substantial behavior behind a small, clean interface at a well-chosen seam.

It defines eight exact terms (and explicitly discourages drifting into vague substitutes like "component," "service," "API," or "boundary"):

- **Module:** Anything with an interface and an implementation (function, class, package, or slice).
- **Interface:** Everything a caller must know to use the module correctly (signatures, invariants, ordering constraints, error modes, config, performance characteristics).
- **Implementation:** The code inside the module.
- **Depth:** Leverage at the interface—how much behavior a caller or test exercises per unit of interface learned.
- **Seam:** Where you can alter behavior without editing in that place; the location of a module's interface.
- **Adapter:** A concrete thing that satisfies an interface at a seam.
- **Leverage:** What callers gain from depth (one implementation pays back across many call sites and tests).
- **Locality:** What maintainers gain from depth (change, bugs, knowledge, and verification concentrate in one place).

It also establishes core principles:
- **The deletion test:** If deleting a module concentrates complexity across callers, it earns its keep; if complexity vanishes, it was a pass-through.
- **The interface is the test surface:** Callers and tests cross the same seam.
- **One adapter = hypothetical seam; two adapters = real seam.**
- **Design for testability:** Accept dependencies instead of creating them, return results instead of mutating side effects, and keep the surface area small.

Two companion references extend it: `DEEPENING.md` (how to deepen a cluster given its dependencies) and `DESIGN-IT-TWICE.md` (spinning up parallel sub-agents to explore radically different interface designs and compare them).

---

## How is it useful?

- **Removes ambiguity in design conversations:** Both humans and AI agents agree on what "shallow," "deep," "seam," and "interface" mean, instead of talking past each other with overloaded words.
- **Prevents over-abstraction:** The deletion test and the "two adapters = real seam" rule push back against needless pass-through wrappers and speculative interfaces.
- **Improves testability naturally:** Designing modules around small interfaces with injected dependencies eliminates fragile, implementation-coupled mocks.
- **Acts as a foundational reference:** Other skills—[`repo-audit`](./repo-audit.md) (Architecture Deepening mode) and [`test-driven-dev`](./test-driven-dev.md)—directly consult `codebase-design` for its terminology and design-it-twice pattern.

---

## When to use it?

Use `codebase-design` when:

- Designing a new module's interface from scratch and you want to compare multiple shapes before writing code.
- Deciding where a seam should live so code is testable without mocking internals.
- Refactoring a cluster of tiny, pass-through helpers into a single deep module.
- Running [`repo-audit`](./repo-audit.md) (Architecture Deepening mode) or confirming test seams in [`plan`](./plan.md) / [`test-driven-dev`](./test-driven-dev.md).

---

## Usage Scenario

**Situation:** You are designing a notification module that currently exposes 6 public functions (`buildEmailTemplate`, `resolveRecipientPrefs`, `formatPlainText`, `enqueueEmail`, `sendSmtp`, `logDelivery`) that every caller must invoke in a strict order.

1. You invoke `codebase-design` and ask to redesign the module's interface and explore alternatives using the **design-it-twice** approach.
2. The agent compares two or three candidate interfaces side by side in terms of **depth**, **leverage**, **locality**, and **seam** placement.
3. It identifies that the caller only needs to provide a `Notification` and an injected `Transport` adapter at a single external **seam**, while template rendering, preference resolution, and retry formatting become private internals.
4. Applying the deletion test confirms the old 6-function surface was shallow (leaking ordering constraints to every call site). The resulting single-method interface becomes both the production call site and the test surface.
