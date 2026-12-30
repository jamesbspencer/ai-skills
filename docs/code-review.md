# `code-review`

> **Skill definition:** [`skills/code-review/SKILL.md`](../skills/code-review/SKILL.md)  
> **Supporting files:** [`references/reviewer_personas.md`](../skills/code-review/references/reviewer_personas.md), [`scripts/collect_review_scope.sh`](../skills/code-review/scripts/collect_review_scope.sh)  
> **Origin:** Custom skill incorporating adaptations from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`), [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) (MIT, `c018488`, `v5.4.0`), [`trailofbits/skills`](https://github.com/trailofbits/skills) (`differential-review`, `insecure-defaults`), and methodology concepts from [`JuliusBrussee/caveman`](https://github.com/JuliusBrussee/caveman) and [`bm629/agent-skills`](https://github.com/bm629/agent-skills)

---

## What does it do?

`code-review` orchestrates an **iterative, parallel multi-agent code review** with automated remediation and test verification until convergence (or up to 5 iterations).

1. **Collect Review Scope:** Runs [`collect_review_scope.sh`](../skills/code-review/scripts/collect_review_scope.sh) with an optional single `[base_ref]` (default `HEAD`) to summarize git status, changed files, untracked files, and diff stats against that ref. The review itself can cover uncommitted changes, a commit range (`main..HEAD`), or explicit files/directories. Checks for repo standards (`CODING_STANDARDS.md`, `CONTRIBUTING.md`, `AGENTS.md`, `CLAUDE.md`) and any originating spec or issue.
2. **Spawn Parallel Specialist Reviewers:** Launches three core read-only subagents in parallel (plus an optional fourth when an originating spec/issue exists):
   - **Security & Auth Reviewer:** Authn/authz, RBAC, secrets, cryptography, input validation, injection/XSS/SSRF/CSRF, infra/IAM/container configs, fail-open/insecure defaults, risk-first blast-radius checks, and refuting verification to drop false positives.
   - **Correctness & Concurrency Reviewer:** Business logic, edge cases, race conditions, resource/memory/stream leaks, error propagation, state consistency, and backwards compatibility.
   - **Architecture & Performance Reviewer:** Complexity, memory bounds, API/UI contracts, database/cloud efficiency, repo standards + Fowler code smell baseline, **lean/anti-bloat checks** (`delete`, `reuse`, `stdlib/native`, `yagni`, `merge`, `split`, respecting deliberate `shortcut:` comments), documentation accuracy, and missing tests.
   - **Spec Fidelity Reviewer *(optional)*:** Compares the diff against an originating spec/issue to flag missing/partial requirements, unintended scope creep, or inaccurate implementations.
   - *Token-aware execution:* For trivial single-line or docs-only diffs with no auth, concurrency, schema, public API, security/crypto/validation, CI/infra/config, secrets/sanitization, or agent instruction/guardrail changes, a single focused pass may replace full fan-out (still checking PII/secrets and fail-open behavior). On follow-up iterations (`N > 1`), reused reviewers receive **only the remediation delta, touched files, and verification result** (inspecting outside-delta callers if a shared contract changes; full scope if spawning a fresh reviewer).
3. **Verify & Deduplicate:** The orchestrator waits for all reviewers (synchronization barrier), verifies every finding directly against the source code, discards false positives, merges duplicates, and classifies findings as `CRITICAL`, `HIGH`, `MEDIUM`, `DOC`, or `LOW`/`NIT`.
4. **Auto-Remediate & Re-verify:** Automatically fixes **all** `CRITICAL`, `HIGH`, `MEDIUM`, and **`DOC`** findings, updates/adds tests, runs the test suite, and re-runs the reviewers until zero `CRITICAL`, `HIGH`, `MEDIUM`, or `DOC` issues remain (max 5 iterations).
5. **Final Report:** Outputs a consolidated report summarizing scope, convergence history table, subagent takeaways, remediated findings with line links, remaining low-priority notes, and exact test results.

---

## How is it useful?

- **Eliminates single-lens blind spots:** A single review pass often catches style issues while missing a race condition, auth gap, or stale README. Parallel specialists ensure every major risk axis gets dedicated attention.
- **Closes the feedback loop automatically:** Rather than handing you a checklist of 15 issues to fix manually, it fixes blocking and documentation issues, adds tests, and verifies the fixes don't introduce new regressions.
- **Separates Spec from Standards:** Running `Spec Fidelity` in its own reviewer prevents a clean refactor from masking a missed requirement (or vice versa).
- **Keeps code lean and docs honest:** Enforces anti-bloat discipline without punishing deliberate, documented `shortcut:` comments, and treats every stale doc/comment as mandatory to fix.

---

## When to use it?

Use `code-review` when:

- You are about to open a PR or merge a significant branch and want thorough pre-merge verification.
- You asked an agent to implement a feature or bug fix and want an independent multi-perspective audit before accepting it.
- You need a security, concurrency, architecture, performance, and documentation sweep in one workflow.
- You are reviewing changes against a formal spec or issue ticket.

---

## Usage Scenario

**Situation:** You just finished implementing a new OAuth2 callback handler and webhook retry queue on branch `feat/oauth-webhooks` (referencing spec `docs/specs/oauth.md`).

1. You ask: *"Run a multi-agent code review on `main..HEAD` against `docs/specs/oauth.md`."*
2. `collect_review_scope.sh main` gathers the diff stat and changed file list against `main` (while `git diff main..HEAD` provides the full range diff if needed).
3. Four subagents run in parallel: Security & Auth, Correctness & Concurrency, Architecture & Performance, and Spec Fidelity.
4. **Iteration 1** findings come back:
   - `HIGH` (Security): Missing `state` parameter verification on the OAuth callback.
   - `MEDIUM` (Correctness): Webhook retry loop lacks a bounded backoff and can leak HTTP response bodies.
   - `DOC` (Architecture): `README.md` still documents the legacy API key flow without mentioning the new callback URL.
5. The orchestrator verifies each finding in the files, patches the code, adds unit tests for invalid `state` and response-body closing, updates `README.md`, and runs the test suite.
6. **Iteration 2** re-runs the reviewers with the remediation delta and verification result. Zero `CRITICAL`, `HIGH`, `MEDIUM`, or `DOC` issues remain.
7. You receive the final convergence report with verdict `APPROVE`, exact test commands run, and full traceability of every fix.
