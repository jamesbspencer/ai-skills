# `plan`

> **Skill definition:** [`skills/plan/SKILL.md`](../skills/plan/SKILL.md)  
> **Supporting files:** [`references/triage.md`](../skills/plan/references/triage.md), [`references/grilling.md`](../skills/plan/references/grilling.md), [`references/spec-template.md`](../skills/plan/references/spec-template.md), [`references/ticket-templates.md`](../skills/plan/references/ticket-templates.md)  
> **Origin:** Custom composite workflow adapting `grill-with-docs`, `grill-me`, `grilling`, `to-spec`, and `to-tickets` from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`), plus Phase 0 issue triage inspired by `mattpocock/skills` (`skills/engineering/triage`, unpinned upstream reference)

---

## What does it do?

`plan` is an **end-to-end intake and planning workflow** (`[Triage] → Align → Spec → Tickets`) that turns raw incoming issues or a foggy idea into a structured, agent-ready specification and ordered, executable tickets—gated at each phase so you stay in control.

```text
[Phase 0: Triage]  ──►  Phase 1: Align  ──►  Phase 2: Spec  ──►  Phase 3: Tickets
 (references/triage)     (grilling +          (test seams +       (tracer-bullet slices +
                          domain-modeling)     spec template)      blocking edges)
```

0. **Phase 0 — Triage *(optional intake)*:** Uses [`references/triage.md`](../skills/plan/references/triage.md) to check duplicates, verify reports against the codebase, recommend priority/disposition (`ready-for-agent`, `Needs planning`, `Needs info`, `Duplicate`, `Won't fix`), and get user approval before mutating remote GitHub (`gh`) or Gitea (`gt`) issues.
1. **Phase 1 — Align:** Runs `grilling` ([`references/grilling.md`](../skills/plan/references/grilling.md)) and [`domain-modeling`](./domain-modeling.md) together. Maps open decisions as a design tree, asks each settled frontier round with recommended answers, looks up facts in the repo itself, updates `GLOSSARY.md` inline as terms crystallize, and offers ADRs only for hard-to-reverse, surprising, real trade-offs.
   - *Exit gate:* No open frontier decisions remain; user confirms shared understanding.
2. **Phase 2 — Spec:** Synthesizes what Phase 1 settled with no new interviewing. Confirms **test seams** first (preferring existing, highest-level seams—ideally one). Drafts the spec using `spec-template.md` (Problem Statement, Solution, User Stories, Implementation Decisions, Testing Decisions, Out of Scope, Further Notes) and optionally publishes it to `.scratch/<feature-slug>/spec.md`, GitHub (`gh`), or Gitea (`gt`, labeled `ready-for-agent`).
   - *Exit gate:* User approves the spec.
3. **Phase 3 — Tickets:** Breaks the approved spec into **tracer-bullet vertical slices** sized for one fresh agent context window each (linking to the spec/seams instead of duplicating prose, and splitting if execution requires reading unrelated subsystems; prefactoring first, or expand–contract batches for wide refactors). Quizzes you on titles, blocking edges, and granularity before publishing to `.scratch/<feature-slug>/issues/<NN>-<slug>.md` or as `ready-for-agent` issues in dependency order on GitHub/Gitea.

You can skip straight into **Phase 2** (if decisions are already settled) or **Phase 3** (if a spec already exists).

---

## How is it useful?

- **Prevents half-baked implementations:** Forces alignment, terminology clarity, and test-seam confirmation *before* generating tickets or writing code.
- **Produces truly agent-ready tickets:** Vertical slices with explicit `Blocked by` edges mean each ticket is independently verifiable and fits cleanly inside one fresh context window.
- **Flexible output targets:** Works locally in `.scratch/` when you don't want remote issues, or integrates directly with GitHub (`gh`) and Gitea (`gt`).
- **Connects seamlessly to execution:** Tickets lead straight into [`test-driven-dev`](./test-driven-dev.md) for implementation, [`code-review`](./code-review.md) for verification, and [`cpr`](./cpr.md) for shipping.

---

## When to use it?

Use `plan` when:

- Triaging incoming bugs, issues, or backlog items across GitHub (`gh`), Gitea (`gt`), or local Markdown.
- Starting a non-trivial feature, refactor, or system change that spans multiple steps or PRs.
- Turning a rough idea into a clean spec plus ordered tickets.
- You already have a spec and want to break it into vertical-slice tickets with blocking dependencies.
- You want a repeatable pipeline from idea → spec → backlog on local markdown, GitHub, or Gitea.

---

## Usage Scenario

**Situation:** You want to add team API-key scoping (read-only vs. write vs. admin keys) to a SaaS backend hosted on GitHub.

1. You say: *"Use `plan` to design and ticket team API-key scoping."*
2. **Phase 1 (Align):** The agent inspects existing auth middleware, runs two concise rounds of `grilling` questions (key expiration, revocation behavior, key prefix format), and adds canonical terms (**API Key**, **Scope**, **Key Prefix**) to `GLOSSARY.md`.
3. **Phase 2 (Spec):** It proposes one primary test seam (the HTTP auth middleware + key management endpoints), gets your approval, and drafts `.scratch/api-key-scoping/spec.md` with clear In/Out of Scope boundaries.
4. **Phase 3 (Tickets):** It presents 4 vertical-slice tickets (e.g., `01` schema + key issuance endpoint, `02` scope enforcement middleware, `03` revocation + audit log, `04` UI key manager) with explicit `Blocked by` edges.
5. After you tweak one split, it publishes the 4 issues to GitHub labeled `ready-for-agent`, blockers first—ready to build one ticket per session with [`test-driven-dev`](./test-driven-dev.md).
