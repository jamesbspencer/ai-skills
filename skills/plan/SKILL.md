---
name: plan
description: >-
  End-to-end planning and intake workflow: triages incoming issues, aligns on
  requirements via grilling (design-tree interview) and domain modeling,
  synthesizes a spec with confirmed test seams, and breaks work into
  tracer-bullet vertical-slice tickets with blocking edges. Use when the user
  wants to triage issues/backlog, grill or stress-test a plan/decision, design
  a change, or break work into tickets.
---

# Plan (Align → Spec → Tickets)

A single end-to-end planning workflow that moves from raw incoming issues or a foggy idea to an agent-ready spec and ordered tickets. It combines an optional intake mode (**Phase 0: Triage**) with three gated phases:

```text
[Phase 0: Triage]  ──►  Phase 1: Align  ──►  Phase 2: Spec  ──►  Phase 3: Tickets
 (references/triage)     (grilling +          (test seams +       (tracer-bullet slices +
                          domain-modeling)     spec template)      blocking edges)
```

> **Pick your entry point:**
> - **Backlog / issue triage:** Read [references/triage.md](./references/triage.md) (checks duplicates, verifies against code, labels/prioritizes with approval before mutating remote issues).
> - **Interview-only / "grill me":** Read [references/grilling.md](./references/grilling.md) (skip `domain-modeling`, Spec, and Tickets).
> - **Decisions already settled:** Jump straight to **Phase 2**.
> - **Spec already exists:** Jump straight to **Phase 3**.

---

## Phase 1: Align (Design-Tree Interview & Domain Model)

Run the **`grilling`** protocol ([references/grilling.md](./references/grilling.md)) and **`domain-modeling`** skill together:

1. Map open decisions as a design tree and ask the whole **frontier** in one
   round, each question numbered with a recommended answer worded so "yes"
   accepts it.
2. **Facts are your job, decisions are the user's.** Inspect the codebase (or
   dispatch a sub-agent) to verify facts before asking.
3. Sharpen fuzzy or overloaded terms inline against `GLOSSARY.md` (creating it
   lazily only when a term resolves). Offer an ADR under `docs/adr/` only when a
   decision is hard to reverse, surprising without context, *and* a real
   trade-off.

**Exit gate:** No open frontier decisions remain, and the user confirms shared
understanding.

---

## Phase 2: Spec (Test Seams & Structured Synthesis)

No new interviewing here — synthesize what Phase 1 (and the codebase) settled.

1. Respect `GLOSSARY.md` vocabulary and any ADRs in the area you're touching.
2. **Confirm test seams first.** Prefer existing seams and use the highest seam
   possible (ideal number: one). Confirm these seams with the user before writing
   the spec.
3. Draft the spec using [references/spec-template.md](./references/spec-template.md):
   - Problem Statement, Solution, User Stories, Implementation Decisions (no
     fragile file paths or code snippets unless encoding a decision from a
     prototype), Testing Decisions, Out of Scope, Further Notes.
4. Publish the spec (if requested or when a tracker is configured):
   - **Local markdown**: `.scratch/<feature-slug>/spec.md`
   - **GitHub (`gh`)**: create an issue labeled `ready-for-agent`
   - **Gitea (`gt`)**: create an issue labeled `ready-for-agent` (see
     [`skills/gitea/SKILL.md`](../gitea/SKILL.md))

**Exit gate:** User approves the spec (or skips straight to Phase 3 if this is a
single-session build where tickets aren't needed).

---

## Phase 3: Tickets (Tracer-Bullet Vertical Slices)

Break the approved spec into **tracer-bullet tickets** sized for one fresh
context window each, declaring explicit **blocking edges**. Link each ticket to
the spec and relevant seams rather than duplicating prose; split a ticket if
executing it requires reading unrelated subsystems.

1. **Slice vertically**: each ticket cuts a narrow, complete path through every
   layer (schema, API, UI, tests) and is demoable/verifiable on its own.
   - Prefactoring tickets go first ("make the change easy, then make the easy
     change").
   - Exception: for **wide refactors** where one edit fans across many call
     sites, use **expand–contract** batches instead of vertical slices.
2. **Quiz the user before publishing**: present each ticket as a numbered list
   with `Title`, `Blocked by`, and `What it delivers`. Confirm granularity,
   blocking edges, and any splits/merges.
3. **Publish approved tickets** using
   [references/ticket-templates.md](./references/ticket-templates.md):
   - **Local markdown** (default when no remote tracker is configured): one file
     per ticket under `.scratch/<feature-slug>/issues/<NN>-<slug>.md`, numbered
     from `01` blockers-first.
   - **GitHub (`gh`) / Gitea (`gt`) / other tracker**: publish in dependency
     order (blockers first) with label `ready-for-agent`, using native blocking
     links where supported or a `Blocked by` section otherwise. Do **not** close
     or modify any parent issue.

**Exit gate:** Approved tickets are written/published, ready to execute
blockers-first (with **`test-driven-dev`** during implementation and **`code-review`** /
**`cpr`** to close out).

---

## Attribution

- Combines and adapts `grill-with-docs`, `grill-me`, `grilling`, `to-spec`, `to-tickets`, and `triage`
  from [`mattpocock/skills`](https://github.com/mattpocock/skills)
  (MIT License, commit `558baad` for vendored/adapted specs). See
  [`THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md).
