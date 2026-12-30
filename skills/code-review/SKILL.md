---
name: code-review
description: >-
  Orchestrates an iterative parallel multi-agent code review using specialized
  read-only subagents (Security & Auth, Correctness & Concurrency, Architecture,
  Standards & Fowler code smells, Performance, Documentation & Test Coverage,
  plus optional Spec Fidelity), automatically remediating Critical, High,
  Medium, and all documentation issues in a loop until convergence or up to 5
  iterations. Use this skill when the user asks for a code review, multi-agent
  code review, deep code review, security/architecture audit, PR review, or
  pre-merge verification across any repository or language.
version: 1.2.0
author: Antigravity
license: MIT
platforms: [linux, macos]
metadata:
  tags: [code-review, multi-agent, security-audit, auto-remediation, code-quality, standards, spec-review]
---

# Code Review Skill (Iterative Multi-Agent Review & Auto-Remediation)

This global skill coordinates a structured, parallel code review across
specialized read-only subagents, synthesizes their findings, automatically fixes
all `CRITICAL`, `HIGH`, and `MEDIUM` issues as well as **all documentation
issues (`DOC`)**, verifies with automated tests, and **repeats the review loop
until convergence (zero remaining Critical/High/Medium/Documentation issues) or
a maximum of 5 iterations**.

---

## Workflow Overview

```mermaid
flowchart TD
    A["1. Collect Review Scope"] --> B["2. Spawn Parallel Specialist Subagents"]
    B --> C["3. Synchronization Barrier & Verify Findings"]
    C --> D{"Issues Found?"}
    D -- "0 Critical, High, Medium, Doc" --> E["5. Publish Final Report"]
    D -- "Issues Exist & Iteration < 5" --> F["4. Auto-Remediate & Run Tests"]
    F --> B
    D -- "Issues Exist & Iteration == 5" --> G["4. Final Remediation Pass"]
    G --> E
```

---

## Step 1: Determine Scope & Gather Context

1. Identify what is being reviewed in the active workspace:
   - **Uncommitted / staged changes** (default if the user says "review my changes")
   - **Branch / commit range** (e.g., `main..HEAD` or a specific commit SHA)
   - **Explicit directories or files** (or the entire repository if requested)
2. Run the scope collection helper script in the target workspace to summarize changed files, git status, and diff statistics:
   - [collect_review_scope.sh](./scripts/collect_review_scope.sh)
   ```bash
   # From repository or skill folder:
   ./skills/code-review/scripts/collect_review_scope.sh [base_ref]

   # Or from global installation:
   ~/.gemini/config/skills/code-review/scripts/collect_review_scope.sh [base_ref]
   ```
3. **Optional Standards & Spec Axes**: Check whether the repo documents coding standards (`CODING_STANDARDS.md`, `CONTRIBUTING.md`, `AGENTS.md`, `CLAUDE.md`) and whether an originating spec/issue exists (from commit messages like `#123`, user-supplied path, or `docs/` / `specs/` / `.scratch/`). Pass those references to the Architecture reviewer (or a dedicated Spec reviewer when reviewing against a formal spec).

---

## Step 2: Invoke Specialized Review Subagents in Parallel (Per Iteration)

Read [reviewer_personas.md](./references/reviewer_personas.md) for the detailed
system prompts and checklists for each specialist role.

For **Iteration `N` (`1 <= N <= 5`)**, launch **all three core specialist
subagents** (plus the optional `Spec Fidelity Reviewer` when an originating
spec/issue exists) **in parallel in a single turn** using `invoke_subagent` (or
`send_message` to reuse existing reviewer subagents per the Iteration delta rule below).

- **Proportional scope gate:** For trivial single-line or docs-only diffs with no auth, concurrency, schema, public API, security/crypto/validation, CI/infra/config, secrets/sanitization, or agent instruction/guardrail changes, a single focused pass may replace full multi-subagent fan-out (still checking PII/secrets and fail-open behavior).
- **Iteration delta rule (`N > 1`):** When reusing reviewer subagents via `send_message`, send **only the remediation delta, touched files, and verification result**—not the full initial diff. Reviewers may still inspect outside-delta callers if a fix changes a shared contract; send full scope when spawning a fresh reviewer.

Specialist roles:

1. **`Security & Access Control Reviewer`** (`Role: "Security & Auth Reviewer"`):
   - Audits authentication, session/token handling, authorization/RBAC, secrets management, cryptography, input validation, injection/XSS/SSRF/CSRF, and infrastructure/IAM/container configs.
2. **`Correctness, Concurrency & Reliability Reviewer`** (`Role: "Correctness & Concurrency Reviewer"`):
   - Audits business logic, edge cases, race conditions/synchronization, resource/memory/stream leaks, error propagation, state consistency, and backwards compatibility.
3. **`Architecture, Performance, Documentation & Test Reviewer`** (`Role: "Architecture & Performance Reviewer"`):
   - Audits algorithmic/streaming complexity, memory bounds, API/UI contract consistency, database/cloud efficiency, maintainability, **documented repo standards + Fowler code smell baseline** (judgment calls overridden by repo standards), **lean/anti-bloat checks** (`delete`, `reuse`, `stdlib/native`, `yagni`, `merge`, `split`, respecting deliberate `shortcut:` comments), documentation accuracy/completeness, and missing unit/integration tests.
4. **Optional `Spec Fidelity Reviewer`** (`Role: "Spec Fidelity Reviewer"` — invoke when an originating issue or spec is present):
   - Runs in an isolated read-only context against the diff and originating spec/issue to report missing/partial requirements, unintended scope creep, and requirements implemented inaccurately, citing exact spec lines. Keeps **Spec** fidelity separate from **Standards** compliance so neither masks the other.

> **Important**: After calling `invoke_subagent` or `send_message` for all reviewers, **end your turn immediately without polling**. The system will automatically wake you when the subagents return their findings.
>
> **Synchronization Barrier**: Reviewer subagents finish asynchronously. A message from *any* subagent wakes the orchestrator. You MUST verify that responses from **all invoked roles** (Security, Correctness, Architecture, plus Spec Fidelity if invoked—or the single focused pass when the proportional scope gate applies) have arrived before progressing to Step 3 synthesis or Step 4 code remediation. If any subagents are still running, acknowledge receipt and yield your turn until the remaining responses arrive.

---

## Step 3: Cross-Examine, Verify & Check for Convergence

Once all subagents have reported back for Iteration `N`:

1. **Verify Every Finding Against the Code**:
   - Inspect the exact file and line numbers cited by each subagent using `read_file`.
   - Discard speculative issues, false positives, or stylistic preferences that do not affect correctness, security, performance, maintainability, or documentation accuracy.
2. **Deduplicate Overlapping Issues**:
   - Merge identical underlying defects flagged by multiple subagents into a single finding attributed to all flagging perspectives.
3. **Classify by Severity & Category**:
   - `CRITICAL`: Security vulnerability, auth/permission bypass, data loss/corruption, or crash in production.
   - `HIGH`: Broken feature, race condition, memory/file-descriptor leak, or missing authorization on a sensitive action.
   - `MEDIUM`: Edge-case bug, suboptimal error handling, performance bottleneck, or missing test coverage for critical paths.
   - `DOC`: Any documentation issue (stale README/docs, inaccurate comments/docstrings, mismatched CLI/env flags, outdated architecture diagrams or API docs) regardless of severity.
   - `LOW` / `NIT`: Minor non-documentation code hygiene or non-blocking UX polish.
4. **Evaluate Convergence Condition**:
   - **Converged**: If there are **0 `CRITICAL`, 0 `HIGH`, 0 `MEDIUM`, and 0 `DOC` findings**, exit the loop and proceed directly to **Step 5**.
   - **Max Iterations Reached**: If `N == 5`, apply one final remediation pass (**Step 4**) and proceed to **Step 5**.
   - **Continue Loop (`N < 5`)**: Execute **Step 4** (remediate all `CRITICAL`, `HIGH`, `MEDIUM`, and `DOC` findings and run tests), then immediately start **Iteration `N + 1`** (**Step 2**) so the reviewers verify the fixes and check for any regressions or secondary issues.

---

## Step 4: Automatically Remediate & Verify (Per Iteration)

When `CRITICAL`, `HIGH`, `MEDIUM`, or `DOC` issues are found in Iteration `N`:

1. **Mandatory Auto-Fix Scope**:
   - Automatically fix **all `CRITICAL`, `HIGH`, and `MEDIUM` issues**.
   - **Always fix all documentation issues (`DOC`)**, regardless of whether they were classified as Critical, High, Medium, or Low.
   - Preserve existing unrelated comments and docstrings while updating any inaccurate or outdated documentation.
2. **Add/Update Automated Tests**:
   - Add or update unit/integration tests covering the remediated bugs and security fixes.
3. **Run Verification**:
   - Execute the repository's test suite, build, and linters (e.g., `go test -race ./...`, `npm test`, `pytest`, `cargo test`) to confirm all fixes compile and pass without regressions before triggering Iteration `N + 1`.

---

## Step 5: Produce the Consolidated Review & Convergence Report

Present the final review report (either inline for concise reviews or as a
Markdown artifact in `<appDataDir>/brain/<conversation-id>/code_review_report.md`
for extensive audits) using the structure below:

```markdown
# Multi-Agent Code Review & Convergence Report

## 1. Executive Summary
- **Scope Reviewed**: <files / commit range>
- **Iterations Completed**: <N> / 5 (Converged: Yes / No)
- **Final Verdict**: `APPROVE` | `APPROVE WITH COMMENTS` | `REQUEST CHANGES`
- **Total Remediated Across Iterations**: X Critical, Y High, Z Medium, D Documentation

## 2. Convergence History by Iteration
| Iteration | Critical | High | Medium | Doc | Low | Status |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| 1 | ... | ... | ... | ... | ... | Remediated & Verified |
| 2 | 0 | 0 | 0 | 0 | ... | Converged |

## 3. Subagent Perspectives
| Reviewer Agent | Focus Area | Key Takeaway |
| :--- | :--- | :--- |
| Security & Auth Reviewer | Authn/Authz, Secrets, Infra | ... |
| Correctness & Concurrency Reviewer | Logic, Races, Error Handling | ... |
| Architecture & Performance Reviewer | Design, Standards, Smells, Lean, Docs, Tests | ... |
| Spec Fidelity Reviewer (if invoked) | Originating Issue / Spec Alignment | ... |

## 4. Remediated Findings (Critical, High, Medium & Documentation)
### [Iteration N] [CRITICAL | HIGH | MEDIUM | DOC] <Finding Title> — FIXED
- **Location**: [`filename.ext`](file:///absolute/path/to/filename.ext#L10-L25)
- **Flagged By**: <Subagent Role(s)>
- **Impact**: Clear explanation of how this manifested and why it mattered.
- **Applied Fix**: Summary of the code or documentation change applied.

## 5. Remaining Low / Informational Findings (Optional)
- Any `LOW` / `NIT` non-documentation items left for optional follow-up.

## 6. Verification Results
- Exact test/build commands executed and pass/fail summary.
```

---

## Attribution

- The documented repo standards check, Fowler code smell baseline, and optional `Spec Fidelity Reviewer` axis are adapted from [`mattpocock/skills` (`skills/engineering/code-review`)](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/code-review) (MIT License, commit `558baad`). See [`THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md).
- The lean/anti-bloat checklist, outside-diff caller checks, expected-load assumption, and `shortcut:` comment convention are adapted from [`DietrichGebert/ponytail` (`skills/ponytail-review`)](https://github.com/DietrichGebert/ponytail/tree/c018488/skills/ponytail-review) (MIT License, commit `c018488`). See [`THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md).
