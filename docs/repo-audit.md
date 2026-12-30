# `repo-audit`

> **Skill definition:** [`skills/repo-audit/SKILL.md`](../skills/repo-audit/SKILL.md)  
> **Origin:** Curated from [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) (MIT, `c018488`, `v5.4.0`, renamed from `ponytail-audit`)

---

## What does it do?

`repo-audit` performs a **one-shot, read-only quality and bloat audit** of a folder, package, or entire repository—written like a senior developer who just inherited it and will be paged when it breaks.

It maps the repo first (README, deploy/build configs, dependencies, entry points, tests, and **expected load**), traces main data flows end to end, and inspects six ranked categories:

1. **Bug:** Wrong results, crashes, missed edge cases, mismatched caller expectations, inconsistent rules.
2. **Risk:** Security holes (injection, secrets, weak randomness, missing input validation) and data loss (swallowed errors, bad write ordering, missing transactions).
3. **Scale:** Issues that pass for one user but fail under expected load (races, unbounded memory/lists, N+1 queries, `O(n²)` loops, shared-state bugs).
4. **Missing test:** Risky logic (branches, parsers, money, security, data writes) lacking one test that fails when it breaks.
5. **Speed:** Significant slowdowns and repeated work in hot loops.
6. **Lean:** Code that shouldn't exist or should be smaller (`delete` dead code/flags, `reuse` duplicate helpers, `stdlib/native` over custom code or unneeded deps, `yagni` pass-through wrappers/single-impl interfaces, `merge` near-copies, `split` multi-job functions by job).

Every finding requires a **concrete failure case** (no vague worries or style taste), respects documented `shortcut:` comments unless expected load already crosses them, and is presented in plain English across three groups: **Must fix**, **Should fix**, and **Nice to have** (numbered 1–20, each with *What this is*, *Problem*, *Fix*, and *If we skip it*). It ends with a one-line `Verdict`, estimated `Lean: -N lines, -M dependencies possible`, and `Not checked` coverage notes.

It changes **no code**.

---

## How is it useful?

- **Prioritized triage in plain English:** Turns an unfamiliar or sprawling repo into a ranked list of up to 20 concrete, actionable issues you can respond to with *"fix 2 and 5."*
- **Concrete, noise-free findings:** Requiring a specific input/situation and grepping the whole tree before calling code unused eliminates false-positive "dead code" claims and subjective style nitpicks.
- **Explicit bloat accounting:** Surfaces exact removable lines and dependencies alongside correctness and security risks.
- **Respects real-world load:** Evaluates scale against actual usage (e.g., one-person CLI vs. multi-user web app) rather than inventing enterprise-scale problems where none exist.

---

## When to use it?

Use `repo-audit` when:

- Inheriting or reviewing an entire repository or major subsystem for the first time.
- Asking *"audit this codebase"*, *"review the whole repo"*, *"find bloat"*, or *"what can I delete?"*
- Planning a cleanup or stabilization pass before a production launch.

*Do not confuse with [`architecture-review`](./architecture-review.md) or [`code-review`](./code-review.md):*
- Use **`repo-audit`** for a one-shot, read-only whole-repo health & bloat report.
- Use **`architecture-review`** for visual HTML deep-module refactoring proposals plus a design grilling loop.
- Use **`code-review`** for iterative parallel multi-agent review & auto-remediation of diffs/PRs.

---

## Usage Scenario

**Situation:** You just took over a 12,000-line Python billing and reporting repo with sporadic outages and want to know what to fix first and what dead weight you can drop.

1. You ask: *"Run `repo-audit` on this repo."*
2. The agent reads `README.md`, `pyproject.toml`, Docker/CI configs, entry points, and tests, establishing the assumed load (a small SaaS with ~500 daily users and nightly cron jobs).
3. It outputs a concise, plain-English report:
   - **Must fix:** `#1` Midnight billing job uses UTC instead of shop timezone (orders placed at 00:30 Berlin land on the wrong day). `#2` Webhook handler swallows DB write errors and returns `200 OK`.
   - **Should fix:** `#3` CSV parser has zero tests covering quoted commas. `#4` Unused `legacy_export.py` (340 lines, zero callers anywhere in tree or configs).
   - **Nice to have:** `#5` Custom retry loop can be replaced with the already-installed `tenacity` library.
4. Footer: `Verdict: Fix #1 and #2 before next billing cycle.` · `Lean: -410 lines, -1 dependency possible.` · `Not checked: frontend/ static assets.`
5. You reply: *"Fix #1, #2, and #3."*
