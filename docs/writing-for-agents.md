# `writing-for-agents`

> **Skill definition:** [`skills/writing-for-agents/SKILL.md`](../skills/writing-for-agents/SKILL.md)  
> **Supporting files:** [`SKILL-MECHANICS.md`](../skills/writing-for-agents/SKILL-MECHANICS.md), [`references/refactoring-instructions.md`](../skills/writing-for-agents/references/refactoring-instructions.md), [`references/token-efficiency.md`](../skills/writing-for-agents/references/token-efficiency.md)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`), with refactoring & behavioral verification guides adapted from [`humanlayer/skills`](https://github.com/humanlayer/skills) (`improve-claude-md`) and [`obra/superpowers`](https://github.com/obra/superpowers) (`writing-skills`), and token-efficiency concepts from [`bm629/agent-skills`](https://github.com/bm629/agent-skills) (`token-optimization`, concepts only)

---

## What does it do?

`writing-for-agents` is a concise craft reference for writing **any document an AI agent consumes**—a `SKILL.md`, an `AGENTS.md` / `CLAUDE.md`, or a reference doc reached via a pointer. It points to `SKILL-MECHANICS.md` for skill frontmatter/invocation mechanics, `references/refactoring-instructions.md` for refactoring root instruction files and behavioral verification, and `references/token-efficiency.md` for tokens-per-task triage, prompt-cache stability, and tool-output discipline.

It organizes agent-writing around seven high-leverage principles:

1. **Context pointers:** Every always-loaded pointer (skill `description`, `AGENTS.md` line) must front-load the leading word, state what the target is, and list **one trigger per distinct branch**—pruning synonyms and identity already carried in the body.
2. **The two loads:** Balance **context load** (tokens/attention spent every turn on always-loaded text) against **cognitive load** (what the human must remember exists and when to invoke it).
3. **Information hierarchy & progressive disclosure:** Put ordered **steps** at the top, **in-file reference** below them, and push branch-specific detail down into **disclosed reference** files behind pointers. Co-locate each concept's rules and caveats together to prevent sprawl.
4. **Steps and completion criteria:** End steps with clear, checkable, exhaustive bounds to prevent **premature completion** (rushing past thorough work because later steps are visible).
5. **When to split:** Split documents by sequence only when post-completion steps tempt the agent to rush the current step, or by invocation mechanics.
6. **Leading words (and avoiding negation):** Anchor recurring behavior in compact pretrained words (e.g., *tight*, *red*, *relentless*) rather than verbose restatements or `"don't..."` prohibitions (which drag the forbidden behavior into context).
7. **Pruning:** Keep a single source of truth, avoid caching easy one-command environment lookups, clear out stale *sediment*, and delete **no-op** sentences that don't actually change behavior relative to the model's default.

---

## How is it useful?

- **Higher reliability with fewer tokens:** Sharpening context pointers and removing sprawl directly reduces variance—agents take the intended process consistently rather than skipping steps or missing reference files.
- **Keeps `AGENTS.md` and `SKILL.md` lean:** Teaches exactly what deserves to sit in always-loaded context versus behind a progressive-disclosure pointer.
- **Eliminates silent sediment:** Gives concrete tests (the no-op test, the cache test, the branching disclosure test) to strip dead weight from agent instructions.

---

## When to use it?

Use `writing-for-agents` when:

- Creating a new skill or rewriting a `SKILL.md` description that isn't triggering reliably.
- Authoring, trimming, or reorganizing `AGENTS.md` or `CLAUDE.md`.
- Designing pointer-linked reference manuals (`references/`, `docs/`) meant for agent consumption.

---

## Usage Scenario

**Situation:** Your repository's `AGENTS.md` has ballooned to 400 lines over a year, duplicating commands already in `package.json`, restating generic coding advice, and causing agents to miss your one critical deployment gotcha buried on line 280.

1. You invoke `writing-for-agents` and ask to refactor `AGENTS.md`.
2. The agent applies the pruning rules: removes duplicated `package.json` scripts (environment is already the source of truth), deletes no-op sentences (*"write clean, maintainable code"*), and splits long service guides behind crisp, front-loaded **context pointers**.
3. It rewrites vague `"don't..."` rules into positive targets paired with hard guardrails only where needed, and sharpens the deployment gotcha with clear completion criteria.
4. `AGENTS.md` shrinks from 400 lines to ~60 high-signal lines—cutting every-turn **context load** by ~85% while making agents follow the real repo conventions much more reliably.
