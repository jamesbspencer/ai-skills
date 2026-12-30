# `minimal-mode`

> **Skill definition:** [`skills/minimal-mode/SKILL.md`](../skills/minimal-mode/SKILL.md)  
> **Origin:** Curated from [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) (MIT, `c018488`, `v5.4.0`, renamed from `ponytail`), with output & scope discipline adapted from [`forrestchang/andrej-karpathy-skills`](https://github.com/forrestchang/andrej-karpathy-skills) and [`JuliusBrussee/caveman`](https://github.com/JuliusBrussee/caveman)

---

## What does it do?

`minimal-mode` puts the agent into **"lazy senior developer" mode**: solve the entire problem with the **smallest complete change**, zero speculative bloat, and a concise reply a busy human can grasp in one read.

Once activated, it stays on for the session until you say `"stop minimal mode"`, `"stop ponytail"`, or `"normal mode"`. It walks a strict priority ladder before writing any new code:

1. **Does it need to exist?** Skip unrequested features, options, and flexibility (and name them in one line).
2. **Already in the codebase?** Reuse existing helpers, components, services, or patterns.
3. **Standard library or platform feature?** Use it instead of rolling custom logic.
4. **Already-installed dependency?** Use it; never add a dependency for a few lines.
5. **Readable one-liner?** Use one line.
6. **Otherwise:** Write the minimum code that works.

It also enforces hard guardrails—**never cut** validation at trust boundaries, data-loss error handling, security, accessibility, hardware calibration, or anything the user explicitly asked for. Non-trivial new logic still leaves one small test or assert-based self-check. Any intentional shortcut with a known ceiling gets tagged:

```text
shortcut: <the limit>, <when to upgrade>
```

(which [`repo-audit`](./repo-audit.md)'s Shortcut Debt mode later tracks). Every reply closes with one or two lines stating what was skipped/not checked and any risk the user must know.

It also enforces **output & scope discipline**: state assumptions/ambiguity before editing, keep changes surgical (remove only orphans your own change creates), use terse prose matching the active level while preserving code/commands/paths/errors verbatim, and apply an **auto-clarity escape** (normal prose for security warnings, destructive/irreversible actions, or ambiguity). External runtime tools (e.g., `rtk`, `context-mode`) are intentionally excluded to keep this skill pure Markdown.

It supports three intensity levels:

| Level | Behavior |
|---|---|
| `lite` | Build what was asked; name the smaller option in one line so you can choose. |
| `full` *(default)* | Follow all minimal-mode rules strictly. |
| `ultra` | Also push back on any part of the request itself that the stated need does not justify. |

---

## How is it useful?

- **Dramatically reduces AI over-engineering:** Stops agents from inventing extra abstractions, wrapper layers, config flags, and unnecessary packages for simple tasks.
- **Keeps diffs short and reviewable:** Before editing, it maps every real caller, test, fixture, and export the change touches—so diffs stay minimal *without* being incomplete.
- **Safe laziness:** Explicitly protects security, validation, error handling, and core tests so "minimal" never turns into "sloppy."
- **Tracks deliberate trade-offs:** Standardizing `shortcut:` comments ensures intentional simplifications never quietly rot into invisible tech debt.

---

## When to use it?

Use `minimal-mode` when:

- You want fast, clean, YAGNI-first implementations or bug fixes.
- You say *"minimal mode"*, *"ponytail"*, *"be lazy"*, *"simplest solution"*, *"yagni"*, or notice an agent over-engineering.
- You are evaluating whether a new dependency or abstraction is truly justified.
- You want tight, low-noise responses ending with an honest summary of skipped checks and risks.

---

## Usage Scenario

**Situation:** You ask an agent to add CSV export for a small admin table (a few hundred rows). Without guardrails, an agent might install a heavy export library, create a new `ExportService` interface, add streaming chunking, and build a background job option.

1. You enable `minimal-mode` (default `full`): *"Add CSV export to the admin users table in minimal mode."*
2. The agent checks existing code and Python/JS standard library tools, confirming no new dependency or abstraction is needed.
3. It adds a ~15-line endpoint using the stdlib CSV writer (with proper CSV formula-injection escaping and existing admin auth check intact), adds one small test verifying headers and escaped cells, and skips background streaming.
4. It closes with: *"Skipped async/streaming export and custom column picker (not requested; safe up to ~10k rows — marked with a `shortcut:` comment). Did not test browser download UI directly."*
