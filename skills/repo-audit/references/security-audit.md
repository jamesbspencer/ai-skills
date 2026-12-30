# Security Audit Mode

Focused, read-only security audit mode for [`repo-audit`](../SKILL.md). For diff-scoped multi-axis PR review (correctness, architecture, lean bloat, docs), use [`code-review`](../../code-review/SKILL.md) instead.

## 1. Define Scope & Triage Risk

1. Confirm target scope: diff/commit range (`<base>..HEAD`), specific directories, or full repository.
2. Rank files **risk-first** (ignore diff size as a proxy for risk):
   - **Critical surface:** auth/sessions, authorization/RBAC, cryptography, secrets/tokens, deserialization, command/SQL/template execution, outbound HTTP (SSRF), file paths, billing/value transitions.
   - **Configuration surface:** IAM/RBAC manifests, reverse proxy configs, Docker/Kubernetes specs, env loaders, CI workflows.
3. For diff-scoped audits, inspect callers/dependents outside the diff and relevant `git log -n 5 -- <file>` history when a security boundary changes.

## 2. Insecure Defaults & Fail-Open Sweep

Map candidate files (config loaders, middleware, env parsing, policy checks, startup scripts) and inspect each for:
- **Fail-open auth/policy:** missing header/claim/config allows access or bypasses validation.
- **Dangerous fallbacks:** `DEBUG=true`, bind `0.0.0.0` with no auth, disabled TLS verification, wildcard CORS with credentials, empty/hardcoded secret fallbacks (`|| "dev-secret"`).
- **Weak crypto/randomness:** MD5/SHA-1 for passwords/tokens, `Math.random()`/`random` for security tokens, non-constant-time secret comparison.
- **Exposure:** sensitive data in logs, error responses, API payloads, or tracked dotfiles.

## 3. Optional Static Analysis (Approval Gate)

Only run external scanners when installed **and** explicitly approved by the user after showing the exact scan plan:

- **Semgrep (when available):** Pass `--metrics=off` with a **local** ruleset for offline scanning:
  ```bash
  semgrep scan --metrics=off --config <local-rules-path> <target-path>
  ```
  Note: `--config auto` is **not** offline—it contacts `semgrep.dev` to download rulesets and may require `--metrics=on` depending on Semgrep CLI version. Ask before using any networked config.
- **CodeQL / language scanners** (e.g., `gosec`, `bandit`, `npm audit`, `pip-audit`): Run offline/read-only modes where supported and note any network requirements before running.
- If no scanner is installed, proceed cleanly with manual/grep-assisted analysis and note that static analysis was skipped.

## 4. Refuting Verification (Drop False Positives)

For every candidate finding (manual or scanner-reported):
1. Actively search for an **upstream guard** that refutes exploitability (middleware, framework escaping, parameterized query, strict schema validator, network isolation, unreachable code path).
2. Read the surrounding code and callers directly—never report from regex or scanner output alone.
3. **Refuted** candidates are dropped (or briefly listed in a "Ruled Out" section if non-obvious).
4. **Confirmed** candidates must include a concrete reachability trace showing why existing guards do not block the issue.

## 5. Report Format

Produce a concise, prioritized Markdown report (never modify source code unless the user asks to remediate). Save it as `security-audit-report.md` in the agent artifact directory (falling back to `<tmpdir>/security-audit-report.md` via `mktemp`, or a user-specified repo path when requested), and link to the saved report in your reply:

- **Scope & Surface Summary:** target ref/paths, scanners run (or skipped), highest-risk components inspected.
- **Confirmed Findings** (grouped `CRITICAL` → `HIGH` → `MEDIUM` → `LOW`):
  - Exact file path and line numbers
  - Vulnerability class (e.g., CWE / OWASP category when clear)
  - Reachability / proof trace (including missing guard)
  - Minimal concrete fix
- **Ruled Out / False Positives** (brief one-line reason per refuted high-severity candidate).
- **Recommended Verification:** regression test or scanner command to validate fixes.

## Attribution

Methodology adapted from [`trailofbits/skills`](https://github.com/trailofbits/skills) (`differential-review`, `insecure-defaults`, `static-analysis`/`semgrep`). See [`THIRD_PARTY_NOTICES.md`](../../../THIRD_PARTY_NOTICES.md).
