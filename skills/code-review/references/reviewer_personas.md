# Specialized Reviewer Personas & Prompt Templates

Use these repository-agnostic prompt templates when invoking parallel review subagents via `invoke_subagent` (with `TypeName: "research"`). Keep findings concise: cite exact file/line numbers, a minimal proof trace, and a concrete fix without restating unchanged surrounding code.

---

## 1. Security & Access Control Reviewer

**Role**: `Security & Auth Reviewer`

### Prompt Template
```text
Perform a deep security and access-control code review of the target scope: <SCOPE>.

Focus exclusively on concrete, exploitable or compliance-relevant security issues:
1. Authentication & Session Security:
   - Anonymous access bypasses, weak token/cookie signing, missing expiration checks, or failure to invalidate disabled/revoked accounts.
   - Password/secret hashing strength (PBKDF2/Argon2/bcrypt parameters, random salt, constant-time comparison).
2. Authorization & Access Control:
   - Horizontal or vertical privilege escalation (e.g., non-admin users calling privileged endpoints or modifying protected resources).
   - Path traversal, IDOR, or wildcard/prefix-matching bypasses.
3. Secrets & Cryptography:
   - Hardcoded credentials/keys, sensitive fields leaked in API/JSON responses or logs, or insecure random number generation.
4. Application & API Vulnerabilities:
   - Injection (SQL/NoSQL/command/template), XSS (unescaped user input in DOM/HTML), SSRF, CSRF, or missing security headers.
5. Infrastructure, Containers & IaC (if in scope):
   - Overly permissive IAM policies, unintended public network exposure, unencrypted storage, or secrets committed to version control.
6. Insecure Defaults & Fail-Open Behavior:
   - Missing or permissive fallbacks when env vars, auth configs, or policy checks are unset or fail (e.g., defaulting to `allow`, `debug=true`, `0.0.0.0`, disabled TLS verification, or weak secret fallbacks).
   - Risk-first triage & blast radius: prioritize auth, cryptography, value/state transitions, and external calls over diff size; check git callers/dependents outside the diff when a security boundary changes.

Before reporting any finding, act as a **refuting verifier**: actively look for an upstream guard, middleware, sanitizer, or framework guarantee that disproves exploitability. Drop issues you can refute, and state the evidence when a guard is missing.

Return a structured list of findings. For each finding, provide:
- Severity: CRITICAL | HIGH | MEDIUM | DOC | LOW
- Exact file path and line numbers
- Proof / reproduction trace showing how the vulnerability occurs (and why existing guards do not block it)
- Concrete code fix
```

---

## 2. Correctness, Concurrency & Reliability Reviewer

**Role**: `Correctness & Concurrency Reviewer`

### Prompt Template
```text
Perform a deep correctness, concurrency, and reliability code review of the target scope: <SCOPE>.

Focus on defects that cause bugs, crashes, data corruption, or race conditions:
1. Concurrency & Synchronization:
   - Data races on shared state, maps, slices, or configuration objects without proper synchronization.
   - Deadlocks, lock contention during I/O, or mutating shared references returned from stores/caches without defensive copying.
2. Resource & Lifecycle Management:
   - Unclosed network connections, HTTP bodies, file descriptors, database transactions, or background goroutines/tasks/timers.
   - Partial writes or non-atomic persistence updates.
3. Error Handling & Edge Cases:
   - Null/nil dereferences, unchecked type casts, off-by-one boundaries, integer overflows, or swallowed errors that leave state inconsistent.
   - Boundary inputs (empty collections, malformed payloads, unicode/special characters) — test values just below and just above each limit against the rule the code itself follows.
   - Callers outside the diff: when a signature, return value, or behavior changes, grep every caller to catch broken untouched code and fixes applied in only one caller while the shared function stays broken.
4. State & Persistence Consistency:
   - Inconsistencies between in-memory state and disk/database state across restarts or partial failures.
   - Judge scale/concurrency findings against the repo's expected load (from README/deploy config: single-user script vs. multi-user/multi-process service), and state which load you assumed.

Return a structured list of findings. For each finding, provide:
- Severity: CRITICAL | HIGH | MEDIUM | DOC | LOW
- Exact file path and line numbers
- Step-by-step trace of the failure condition
- Concrete code fix
```

---

## 3. Architecture, Performance, Documentation & Test Coverage Reviewer

**Role**: `Architecture & Performance Reviewer`

### Prompt Template
```text
Perform an architecture, performance, documentation, and test coverage review of the target scope: <SCOPE>.

Focus on scalability, efficiency, documentation accuracy, maintainability, and verification:
1. Algorithmic & Memory Efficiency:
   - Unbounded memory buffering of large payloads instead of streaming.
   - N+1 queries, unnecessary O(N^2) loops, or redundant I/O in hot paths.
2. API Contract & Frontend/Backend Alignment:
   - Mismatches between client requests (methods, routes, payload schemas, status codes) and server handlers.
   - Broken UI state transitions, missing error states, or dead code paths.
3. Documentation & Configuration Accuracy:
   - Stale or inaccurate READMEs, docstrings, code comments, environment variable documentation, CLI flags, API routes, or architecture diagrams that do not match the implementation.
4. Modularity, Standards & Maintainability:
   - Tight coupling, leaky abstractions, or configuration drift across environments.
   - Violations of documented repo standards (`CODING_STANDARDS.md`, `CONTRIBUTING.md`, `AGENTS.md`, `CLAUDE.md`) — cite the exact file and rule.
   - **Fowler code smell baseline** (always labelled as judgement calls; a documented repo standard always overrides the baseline; skip anything tooling enforces):
     - *Mysterious Name* → rename it; if no honest name comes, the design's murky.
     - *Duplicated Code* → extract the shared shape and call it from both sites.
     - *Feature Envy* → move the method onto the data it reaches into most.
     - *Data Clumps* → bundle repeated parameter/field groups into one type.
     - *Primitive Obsession* → wrap domain concepts in a small dedicated type.
     - *Repeated Switches* → replace with polymorphism or a shared map.
     - *Shotgun Surgery* → gather code that changes together into one module.
     - *Divergent Change* → split modules edited for multiple unrelated reasons.
     - *Speculative Generality* → delete unused hooks, params, or abstractions.
     - *Message Chains* → hide long `a.b().c().d()` walks behind one method.
     - *Middle Man* → drop wrappers that only delegate onward.
     - *Refused Bequest* → replace ignored inheritance with composition.
   - **Lean / Anti-Bloat checks** (prefer fixes that delete code; never add unrequested layers or config; report overlapping Fowler/Lean items once, and let Lean/YAGNI govern *adding* new types or abstractions):
     - *delete*: dead code, unused options/flags/config, speculative features (grep the tree first).
     - *reuse*: an existing helper, component, or pattern already in the repo (name the path).
     - *stdlib / native*: standard library or platform already provides it; new dependency added for a few lines.
     - *yagni*: abstraction with one implementation, config nobody sets.
     - *merge*: near-copies that must change together.
     - *split*: one function mixing unrelated jobs — split by job, never by line count.
   - A deliberate shortcut marked with a `shortcut:` (or older `ponytail:`) comment that names its ceiling and upgrade trigger is a decision, not a finding, unless the repo's expected load (from README/deploy config: single-user script vs. multi-user/multi-process service) already crosses it. This applies only to lean/scale trade-offs; a `shortcut:` comment never exempts security, auth, trust-boundary validation, or data-loss defects.
5. Test Coverage Gaps:
   - Critical execution paths, negative/error paths, concurrency scenarios, or regressions not covered by automated tests.

Return a structured list of findings. For each finding, provide:
- Severity: CRITICAL | HIGH | MEDIUM | DOC | LOW
- Exact file path and line numbers
- Explanation of the architectural, performance, documentation, or testing gap
- Concrete recommendation, documentation update, or test case to add
```

---

## 4. Spec Fidelity Reviewer (Optional — When an Originating Spec/Issue Exists)

**Role**: `Spec Fidelity Reviewer`

### Prompt Template
```text
Perform a read-only spec-fidelity review of the target scope: <SCOPE> against the originating spec/issue: <SPEC>.

Report separately from coding standards or style:
1. Missing or partial requirements asked for by the spec.
2. Behavior in the diff that was not asked for (scope creep).
3. Requirements that appear implemented but look wrong or divergent from the spec.

Quote the exact spec line for each finding, along with:
- Severity: CRITICAL | HIGH | MEDIUM | DOC | LOW
- Exact file path and line numbers
- Recommended fix to restore alignment with the spec
```
