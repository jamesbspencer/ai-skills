# `prototype`

> **Skill definition:** [`skills/prototype/SKILL.md`](../skills/prototype/SKILL.md)  
> **Supporting files:** [`LOGIC.md`](../skills/prototype/LOGIC.md), [`UI.md`](../skills/prototype/UI.md)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`)

---

## What does it do?

`prototype` guides the creation of **throwaway prototypes designed specifically to answer one design question**—before investing in production code, persistence layers, tests, or polish.

It splits cleanly into two branches based on the question being answered:

- **Logic / State Model (`LOGIC.md`):** *"Does this logic or state model feel right?"* — Typically produces a self-contained single HTML file you can double-click and interact with.
- **UI Exploration (`UI.md`):** *"What should this look like?"* — Typically produces toggleable UI variants following the project's existing routing conventions.

Across both branches, it enforces six practical rules:

1. **Throwaway from day one:** Located near where the real code will live for context, but clearly named as a prototype (not production).
2. **Trivial to run:** One command (or double-clicking a single HTML file)—zero setup friction.
3. **No persistence by default:** State stays in memory (or a clearly labeled `"PROTOTYPE, wipe me"` scratch file/DB if persistence is the exact question being tested).
4. **Skip the polish:** No tests, no abstractions, minimal error handling—optimize purely for learning fast.
5. **Surface the state:** After every action (logic) or variant switch (UI), display the full relevant state clearly so changes are obvious.
6. **Capture and clean up:** Fold the validated decision into real code, commit the prototype to a **throwaway branch** (off `main`) as a primary source, and link to that branch and verdict from the issue or commit.

---

## How is it useful?

- **De-risks expensive assumptions in minutes:** Discovering a state machine feels clunky or a UI layout feels cramped takes seconds in a throwaway demo versus days after building migrations and tests.
- **Separates exploration from production quality:** Explicitly forbids polishing throwaway code, so you never get attached to a rough draft or accidentally ship it to `main`.
- **Preserves the learning trail:** Archiving the prototype on a throwaway branch gives future reviewers context on *why* the winning design was chosen without cluttering the main codebase.

---

## When to use it?

Use `prototype` when:

- You want to sanity-check whether a complex state model, workflow, pricing rule, or scheduling algorithm feels right in practice.
- You want to compare 2–3 visual UI layout variants side by side before committing to one.
- Verbal discussion or specs aren't enough—you need to *click through* the behavior to decide.

---

## Usage Scenario

**Situation:** You're designing an approval workflow with draft, review, requested-changes, approved, and archived states, and you're unsure whether "withdraw during review" should return to `draft` or move to a new `withdrawn` state.

1. You ask: *"Build a quick prototype to test our approval workflow state model."*
2. The agent selects the **logic branch** (`LOGIC.md`) and creates a single self-contained HTML file (`orders/PROTOTYPE-approval-flow.html`) with no build step or database.
3. Opening the file gives you clickable action buttons (`Submit`, `Approve`, `Request Changes`, `Withdraw`, `Archive`) and a live state panel printing the current state, full transition history, and available next actions after every click.
4. Clicking through confirms that a separate `withdrawn` state prevents accidental resubmission.
5. You fold that decision into the real spec/code, push the prototype to a throwaway branch (`proto/approval-flow`), and record the verdict on the implementation issue while keeping `main` completely clean.
