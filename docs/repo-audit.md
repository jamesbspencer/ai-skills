# `repo-audit`

> **Skill definition:** [`skills/repo-audit/SKILL.md`](../skills/repo-audit/SKILL.md)  
> **Supporting references:** [`shortcut-debt.md`](../skills/repo-audit/references/shortcut-debt.md), [`architecture-deepening.md`](../skills/repo-audit/references/architecture-deepening.md), [`HTML-REPORT.md`](../skills/repo-audit/references/HTML-REPORT.md), [`security-audit.md`](../skills/repo-audit/references/security-audit.md)  
> **Origin:** Standard Audit & Shortcut Debt curated from [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) (MIT, `c018488`, `v5.4.0`, `ponytail-audit` & `ponytail-debt`). Architecture Deepening mode curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`, `improve-codebase-architecture`). Security Audit mode adapted from [`trailofbits/skills`](https://github.com/trailofbits/skills) (`differential-review`, `insecure-defaults`, `static-analysis`/`semgrep`).

---

## What does it do?

`repo-audit` is the single whole-repository auditing skill with **four modes**. The scan is read-only and changes no source code: Modes 1, 2, and 4 write a Markdown report (to the agent artifact directory, `<tmpdir>`, or a requested repo path), and Mode 3 writes an HTML report to `<tmpdir>` (plus optional `GLOSSARY.md`/ADR updates during grilling):

| Mode | Trigger | Output |
|---|---|---|
| **Standard Audit** *(default)* | *"audit this codebase"*, *"review the whole repo"*, *"find bloat"*, *"what can I delete?"* | Markdown report (`repo-audit-report.md`): plain-English ranked findings (Bug, Risk, Scale, Missing test, Speed, Lean) |
| **Shortcut Debt Ledger** | *"list the shortcuts"*, *"what did we defer?"*, *"shortcut debt"*, *"ponytail debt"* | Markdown report (`shortcut-debt-report.md`): grouped ledger of `shortcut:` / `ponytail:` comments with `no-trigger` rot flags |
| **Architecture Deepening** *(explicit request only)* | *"architecture review"*, *"deepening opportunities"*, visual HTML report | Self-contained HTML report with before/after diagrams + grilling loop |
| **Security Audit** | *"security audit"*, *"vulnerability hunt"*, *"insecure defaults"*, *"semgrep scan"* | Markdown security report (`security-audit-report.md`): risk-first triage, fail-open checks, optional static analysis, refuting verification |

### Mode 1: Standard Audit *(default)*

`repo-audit` performs a **one-shot quality and bloat audit** (no source code changes) of a folder, package, or entire repository—written like a senior developer who just inherited it and will be paged when it breaks.

It maps the repo first (README, deploy/build configs, dependencies, entry points, tests, and **expected load**), traces main data flows end to end, and inspects six ranked categories:

1. **Bug:** Wrong results, crashes, missed edge cases, mismatched caller expectations, inconsistent rules.
2. **Risk:** Security holes (injection, secrets, weak randomness, missing input validation) and data loss (swallowed errors, bad write ordering, missing transactions).
3. **Scale:** Issues that pass for one user but fail under expected load (races, unbounded memory/lists, N+1 queries, `O(n²)` loops, shared-state bugs).
4. **Missing test:** Risky logic (branches, parsers, money, security, data writes) lacking one test that fails when it breaks.
5. **Speed:** Significant slowdowns and repeated work in hot loops.
6. **Lean:** Code that shouldn't exist or should be smaller (`delete` dead code/flags, `reuse` duplicate helpers, `stdlib/native` over custom code or unneeded deps, `yagni` pass-through wrappers/single-impl interfaces, `merge` near-copies, `split` multi-job functions by job).

Every finding requires a **concrete failure case** (no vague worries or style taste), respects documented `shortcut:` comments unless expected load already crosses them, and is presented in plain English across three groups: **Must fix**, **Should fix**, and **Nice to have** (numbered 1–20, each with *What this is*, *Problem*, *Fix*, and *If we skip it*). It ends with a one-line `Verdict`, estimated `Lean: -N lines, -M dependencies possible`, and `Not checked` coverage notes.

It always writes the full report to a Markdown file (artifact directory `repo-audit-report.md`, `<tmpdir>` fallback, or a requested repo path) and changes **no source code**.

### Mode 2: Shortcut Debt Ledger

Scans tracked files via `git grep` (respecting `.gitignore`) for every deliberate `shortcut:` (and legacy `ponytail:`, or user-specified literal) comment, filters out unrelated prose, groups rows by file with `<file>:<line>, <what was simplified>. ceiling: <limit>. upgrade: <trigger>.`, and flags entries missing an upgrade trigger with `no-trigger`. Optional `git blame` attribution. Always writes the ledger to a Markdown report (artifact directory `shortcut-debt-report.md`, `<tmpdir>` fallback, or a requested repo path such as `SHORTCUT-DEBT.md`) without changing source code.

### Mode 3: Architecture Deepening

Scopes to a named subsystem or recent `git log` hot spots (or top-level modules in non-git/shallow repos), reads `GLOSSARY.md` and `docs/adr/` if present, and dispatches a fresh-context sub-agent to surface shallow-module **deepening opportunities** using [`codebase-design`](./codebase-design.md) vocabulary and the deletion test. Writes a self-contained HTML report via `mktemp` (`architecture-review-XXXXXX.html`) with Tailwind/Mermaid before-and-after diagrams and opens it when requested/supported. After you pick a candidate, it runs a `grilling` ([`references/grilling.md`](../skills/plan/references/grilling.md)) + [`domain-modeling`](./domain-modeling.md) loop to design the deepened module inline.

### Mode 4: Security Audit

Performs a focused, read-only security audit using risk-first triage (auth, crypto, secrets, injection surfaces, IAM/containers, external calls), a fail-open/insecure-defaults sweep, optional user-approved static analysis (Semgrep with `--metrics=off` and local rules for offline scans; note `--config auto` downloads rules online), and refuting verification to drop false positives. Saves `security-audit-report.md` in the agent artifact directory (`<tmpdir>` fallback or requested repo path). See [`references/security-audit.md`](../skills/repo-audit/references/security-audit.md).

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
- Checking deferred shortcuts (*"list the shortcuts"*, *"shortcut debt"*, *"what did we defer?"*).
- Surveying a repo for shallow-module deepening opportunities (*"architecture review"*, *"find deepening opportunities"*).
- Running a focused security audit, fail-open/insecure-defaults sweep, or approved static-analysis scan (*"security audit"*, *"insecure defaults"*).
- Planning a cleanup or stabilization pass before a production launch.

*Do not confuse with [`code-review`](./code-review.md):*
- Use **`repo-audit`** for one-shot whole-repo health, bloat, shortcut-debt, architecture-deepening, or standalone security-audit reports (no source code changes).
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
