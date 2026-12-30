# Conventional Commits Specification & Playbook

A structured guide for formatting commit messages according to the Conventional Commits specification.

---

## 📐 Anatomy of a Commit Message

```text
<type>[optional scope]: <description>

[optional body]

[optional footer(s)]
```

### Commit Types

| Type | Intent | Example Subject |
|---|---|---|
| `feat` | A new feature, service, or substantial capability | `feat(api): add endpoint for skill registration` |
| `fix` | A bug fix or error correction | `fix(scanner): ignore deleted files in status porcelain check` |
| `docs` | Documentation additions or updates only | `docs(readme): add cpr to skill catalog` |
| `chore` | Maintenance tasks, tooling changes, dependency bumps | `chore(gitignore): ignore local environment override files` |
| `refactor` | Code restructuring without feature addition or bug fix | `refactor(auth): extract token parser into standalone helper` |
| `perf` | Code changes that improve runtime performance | `perf(diff): cache git diff output across audit steps` |
| `test` | Adding missing tests or correcting existing tests | `test(scanner): add unit test cases for IPv4 subnet matching` |
| `style` | Formatting, whitespace, semicolon corrections (no code logic change) | `style(scripts): format bash script indentation and linting` |
| `ci` | Changes to CI/CD configurations or build scripts | `ci(github): add workflow to test skills on pull request` |

---

## 🎯 Best Practices for Descriptions & Bodies

### 1. Subject Line Rules
- Use the **imperative, present tense**: *"add"*, not *"added"* or *"adds"*.
- Do **not capitalize** the first letter of the description.
- Do **not place a period (`.`)** at the end of the description.
- Keep the subject line under **72 characters** whenever possible.

### 2. Body Structure
Provide context answering **why** the change was made, **what** changed, and **how** it was validated:
- Lead with a 1–2 sentence contextual summary; drop narration and use tight, imperative bullets stating *why* and *impact*.
- Use bullet points for distinct modifications.
- Group related file changes.
- Mention verification steps or automated test results.
- Use full, unambiguous prose (auto-clarity) for breaking changes, migrations, or security impacts.

### 3. Breaking Changes
Denote breaking changes using either:
1. An exclamation mark `!` before the colon in the header:
   ```text
   feat(api)!: migrate authentication header from Bearer to X-API-Token
   ```
2. A `BREAKING CHANGE:` footer:
   ```text
   feat: redesign configuration schema

   BREAKING CHANGE: The `database_url` key has been replaced with separate `db_host` and `db_port` fields.
   ```

---

## 📝 Commit Templates & Examples

### Standard Feature Commit
```text
feat(docker): introduce authentik identity provider service

Deploy Authentik server and worker containers to manage single sign-on
across homelab web services.

- Configuration: add authentik-server and authentik-worker to docker-compose.yaml
- Networking: attach to proxy and backend networks with isolated Redis cache
- Routing: configure Traefik Host(`auth.lan`) ingress with TLS termination
- Documentation: add deployment guide in docs/authentik.md and update architecture map
- Verification: confirmed health endpoints return HTTP 200 after database migration
```

### Bug Fix Commit
```text
fix(scanner): correct CIDR boundary check for RFC 1918 addresses

Prevent false-positive alerts on internal subnet addresses (10.x and 192.168.x)
when scanning multi-line git diff additions.

- Regex: refine IPv4 matching pattern to strictly match dot-decimal notation
- Filtering: ignore RFC 1918 subnets before triggering alert exit code
- Verification: tested against git diff containing 10.0.0.15 and <public-ip>
```

### Chore / Documentation Commit
```text
docs(catalog): register cpr workflow skill

Update repository catalog and documentation to include the new pre-commit
audit and publishing skill.

- Catalog: add cpr entry to README.md
- Specification: add SKILL.md and automated PII scanner script
- References: add conventional commits and PII remediation guides
```
