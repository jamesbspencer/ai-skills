---
name: cpr
description: >-
  Commit, push, and PR workflow: pre-commit PII/secrets auditing, documentation
  synchronization, structured conventional commit generation, remote push, and
  GitHub (`gh`) or Gitea (`gt`) Pull Request creation or update. Use whenever
  committing, pushing, or opening/updating a PR for code or documentation changes.
version: 2.1.0
author: Antigravity
license: MIT
platforms: [linux, macos]
metadata:
  tags: [git, cpr, pr, pull-request, pre-commit, pii-audit, secrets, conventional-commits, workflow]
---

# CPR: Commit, Push, and PR Workflow

This skill defines the standardized end-to-end procedure for reviewing, sanitizing, documenting, committing, pushing, and opening or updating a Pull Request in a repository.

---

## 📋 Workflow Overview

```mermaid
graph TD
    A["1. Inspect Changes"] --> B["2. PII & Secrets Audit"]
    B --> C{"Leaks Found?"}
    C -- "Yes (Fixable)" --> D["Auto-Sanitize & Parametrize"]
    C -- "Yes (Unfixable)" --> E["🛑 HALT: Notify User & Abort"]
    C -- "No" --> F["3. Documentation Check"]
    D --> F
    F --> G["Update docs/ & Guides if needed"]
    G --> H["4. Stage & Generate Commit Message"]
    H --> I["5. Push to Remote & Verify"]
    I --> J{"Feature Branch?"}
    J -- "Yes" --> K["6. Create / Update Pull Request"]
    J -- "No (main)" --> L["Done"]
    K --> L
```

---

## 🔍 Phase 1: Review Uncommitted Changes for PII & Secrets

Before staging any files, systematically inspect all modified and untracked files.

### 1. Identify Changed and Untracked Files
```bash
git status -s
git status -u
```

### 2. Run the PII Scanner Script
Execute the bundled detection script from either the skill directory or your global installation:
```bash
# From repository or skill folder:
./skills/cpr/scripts/check-pii.sh

# Or from global installation:
~/.gemini/config/skills/cpr/scripts/check-pii.sh
```

### 3. Manual Inspection Checklist
Review git diff output (`git diff -U0` and `git diff --cached -U0`) against the following categories:

| Category | Patterns & Artifacts to Inspect | Action Required |
|---|---|---|
| **Credentials & Secrets** | Passwords, bearer tokens, API keys (`sk-...`, `ghp_...`, JWTs), private keys (`-----BEGIN PRIVATE KEY-----`), certificate keys (`.key`, `.pem`). | Strip or replace with environment variables (`${VAR}`). |
| **Personal Identifiers (PII)** | Real personal names, home addresses, phone numbers, personal email addresses. | Anonymize or use project conventions. |
| **Public IP Addresses** | Public WAN IPs (e.g. personal home IP, server public IP). Standard private subnets (`127.0.0.1`, `10.0.0.0/8`, `192.168.0.0/16`, `172.16.0.0/12`) are permitted if part of standard network configurations. | Replace public IPs with placeholders or variable references. |
| **Personal WAN Domains** | Real personal domain names used for WAN ingress (e.g. `*.mycustomdomain.com`). | Replace with environment variables (`${PUBLIC_DOMAIN}`) or `<domain-placeholder>`. Keep internal `.lan` hostnames intact if standard for the project. |
| **Sensitive Config Files** | `.env`, `.env.*`, `acme.json`, config files containing live tokens (e.g. `hermes/config.yaml`, `.agents/mcp_config.json`). | Ensure added to `.gitignore`. Provide `.example` templates where needed. |

For exhaustive patterns and remediation guides, see [references/pii-remediation.md](references/pii-remediation.md).

---

## 🛡️ Phase 2: Fix PII Leaks & Remediation Protocol

### Safe Remediation Steps
1. **Parameterize Secrets**: Move literals to `.env` (which must be ignored in `.gitignore`) and reference them in code/compose using `${VARIABLE_NAME}`.
2. **Template Sanitization**: If a configuration file with live secrets was tracked (e.g., `config.yaml`):
   - Copy the sanitized version to `config.yaml.example` with `<PLACEHOLDER>` values.
   - Add `config.yaml` to `.gitignore`.
   - Remove the live file from git tracking: `git rm --cached <file>`.
3. **Domain & IP Sanitization**: Replace hardcoded personal domains with `${SERVICE_PUBLIC_DOMAIN}` or sanitized placeholders (e.g., `example.com` or `<service-public-domain>`).

### 🛑 CRITICAL HALT RULE: Unfixable Leaks
If a leak cannot be safely and cleanly remediated without risk of data loss, application breakage, or ambiguity:
- **STOP IMMEDIATELY**.
- **DO NOT commit or push**.
- **Notify the user** immediately with:
  1. The exact file path and line number.
  2. The sensitive pattern or value detected (redacting the middle characters of live keys).
  3. The reason why it cannot be automatically resolved (e.g., configuration format does not support variable interpolation, key origin is unknown, or manual user credential rotation is required).
  4. Prompt the user for instructions on how to proceed.

---

## 📚 Phase 3: Ensure All Documentation is Up to Date

Every functional change must be reflected in the project's documentation before committing.

### 1. Audit Changes Against Documentation
Examine each changed file and identify related documentation:

* **Repository / Catalog**:
  - Were new skills, tools, or runbooks added?
  - Update: [README.md](../../README.md) skill catalog and usage guides.
* **Docker / Services (`docker-compose.yaml`)**:
  - Were ports, networks, or volumes added or modified?
  - Were new environment variables or Traefik routers/middlewares added?
  - Update: Service-specific guides in `docs/` and architecture diagrams.
* **Reverse Proxy (`traefik/`)**:
  - Were routers, middlewares, or entrypoints changed in `traefik.yml` or `dynamic.yml`?
  - Update: Proxy documentation and routing tables.
* **Identity & Access (`authentik/`)**:
  - Were ForwardAuth rules, proxy providers, or SSO applications modified?
  - Update: Authentication guides and application mappings.
* **Automation & Scripts (Hermes / Cron / Python scripts)**:
  - Were new maintenance scripts, background jobs, or MCP integrations created?
  - Update: Automation runbooks, cron schedules, and environment requirements.

### 2. Documentation Standards
- Keep tables, code blocks, and diagrams (Mermaid) synchronized with actual code.
- Ensure all relative file links and symbols use valid markdown links.
- Retain existing formatting, headers, and section conventions.

---

## ✍️ Phase 4: Generate a Detailed Commit Message

### 1. Stage Changes Selectively
Never run a blind `git add .` without checking untracked files. Stage specific files or tracked updates:
```bash
git add <file1> <file2> ...
# or for tracked modifications after review:
git add -u
```
Verify the staged index:
```bash
git status
git diff --cached --stat
```

### 2. Conventional Commit Format
Structure commit messages according to the Conventional Commits specification:
```text
<type>(<optional scope>): <imperative summary in present tense>

<Detailed body explaining WHY this change was made, WHAT was changed, and HOW it impacts the system>

- Key change 1: detail and architectural rationale
- Key change 2: detail and security/config rationale
- Documentation: list of updated guides and references
- Verification: tests or validation steps conducted
```

For full details on commit types, scopes, and breaking changes, see [references/conventional-commits.md](references/conventional-commits.md).

### 3. Commit Execution
```bash
git commit -m "$(cat <<'EOF'
<type>(<scope>): <summary>

<Detailed explanation>

- <bullet points>
EOF
)"
```

---

## 🚀 Phase 5: Push the Changes

### 1. Verify Remote & Upstream
Confirm the target branch and remote:
```bash
git branch --show-current
git remote -v
```

### 2. Push to Remote
```bash
# Standard push
git push

# If upstream branch is not yet tracked:
git push -u origin <branch-name>
```

### 3. Post-Push Verification
- Check the output of `git push` to ensure all refs were accepted.
- Run `git status` to verify working tree is clean:
  ```bash
  git status
  ```
- Output a clear summary of the committed and pushed changes to the user.

---

## 🔀 Phase 6: Create or Update Pull Request (PR)

When pushing from a non-default branch (e.g., `feature/<slug>`), detect the host from `git remote -v` (preferring `upstream` over `origin` when both exist) and use `gh` for GitHub or `gt` (`gitea-cli` v2.x; see [`skills/gitea/SKILL.md`](../gitea/SKILL.md)) for Gitea.

### PR Body Template

Keep prose brief and use `GLOSSARY.md` terms if present. Always pass PR bodies via a single-quoted heredoc (`<<'EOF'`) or `--body-file -` so `$VAR` and backticks are never expanded by the shell:

```markdown
## Summary
<Smallest view that makes the change clear: Mermaid diagram, diff-sketch, call tree, file tree, or pseudocode>

## Evidence
- **Before:** <failing test run, output, or screenshot>
- **After:** <passing test run, output, or screenshot>

## Merge Danger
**Door:** <one-way or two-way>
**Blast Radius:** <one-word scope, e.g. low | isolated | auth | api | schema>
<Optional brief note on rollback safety or ramifications>
```

### GitHub (`gh`)

1. Check for an existing open PR: `gh pr view --json number,title,state,url 2>/dev/null || true`
2. Create a new PR (omit `--base` to use the repo's default branch, or pass `--base <default>`):
   ```bash
   gh pr create --head "$(git branch --show-current)" \
     --title "<type>(<scope>): <concise summary>" \
     --body-file - <<'EOF'
   <PR body using the template above>
   EOF
   ```
3. Update an existing open PR:
   ```bash
   gh pr edit <number> --title "<updated title>" --body-file - <<'EOF'
   <updated PR body using the template above>
   EOF
   ```
   > **Note:** If `gh pr edit` fails with a GraphQL `Projects (classic)` deprecation error, fall back to:
   > `gh api -X PATCH repos/<owner>/<repo>/pulls/<number> -f title="..." -f body="..."`

### Gitea (`gt`)

1. Check for an existing open PR: `gt pr view --json number,title,state,url 2>/dev/null || true`
2. Create a new PR (omit `--base` to use the repo's default branch, or pass `--base <default>`):
   ```bash
   gt pr create --head "$(git branch --show-current)" \
     --title "<type>(<scope>): <concise summary>" \
     --body-file - <<'EOF'
   <PR body using the template above>
   EOF
   ```
3. Update an existing open PR:
   ```bash
   gt pr edit <number> --title "<updated title>" --body-file - <<'EOF'
   <updated PR body using the template above>
   EOF
   ```

### Skip When Pushing Directly to Default Branch
If committing directly to `main`/`master` (where branch protection is not enabled and no feature branch was requested), skip Phase 6 and report the commit SHA and status.

### Final Output
Include the commit SHA, pushed branch, PII audit result, and clickable PR URL in the final response.

---

## Attribution

- The Phase 6 PR body template (`Summary`, `Evidence`, `Merge Danger`) is adapted from [`mattpocock/skills` (`skills/engineering/pr`)](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/pr) (MIT License, commit `558baad`), originally inspired by Dex Horthy / Humanlayer [`show-me`](https://github.com/humanlayer/skills/blob/main/plugins/show-me/skills/show-me/SKILL.md). See [`THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md).
