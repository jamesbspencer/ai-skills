# AI Skills Repository

A curated, modular library of custom **AI Agent Skills**, procedural runbooks, and workflow specifications designed for AI coding assistants and autonomous agents (such as Google Antigravity, Gemini CLI, Claude Code, and compatible agentic platforms).

---

## 🌟 Overview

AI Skills provide agents with specialized domain knowledge, operational playbooks, and tool execution patterns on demand. Rather than cluttering the agent's persistent system prompt or context window, skills use **progressive disclosure**:
- The agent only loads skill summaries (`name` and `description`) during initialization.
- Full instructions, helper scripts, and deep reference manuals are read dynamically when a task specifically calls for them.

This repository serves as the central source of truth for custom skills across your development environments, projects, and homelab workflows.

---

## 📂 Repository Structure

Skills follow a standardized directory layout for maximum compatibility:

```text
ai-skills/
├── AGENTS.md                 # Repository guidance for AI coding agents
├── README.md                 # Repository documentation & catalog
├── install.sh                # Installer script (symlink/copy, backups)
├── skills/                   # Skill definitions
│   ├── <skill-name>/
│   │   ├── SKILL.md          # Primary entrypoint (frontmatter + procedure)
│   │   ├── scripts/          # Optional: Executable automation and helper scripts
│   │   ├── references/       # Optional: In-depth manuals and reference docs
│   │   └── examples/         # Optional: Sample workflows and usage examples
│   └── ...
└── tests/                    # Automated test suites (run_tests.sh)
```

---

## 📑 Skill Catalog

| Skill Name | Description | Status |
|---|---|---|
| [`gitea`](./skills/gitea/SKILL.md) | Manage Gitea repositories, issues, PRs, releases, and Actions via `gt` CLI (`gitea-cli`) | Active |
| [`cpr`](./skills/cpr/SKILL.md) | Commit, push, and PR workflow: pre-commit PII auditing, documentation sync, conventional commits, push, and PR creation/update | Active |
| [`code-review`](./skills/code-review/SKILL.md) | Iterative parallel multi-agent code review with automated remediation of security, reliability, architecture, and documentation issues | Active |
| [`openwebui-knowledge`](./skills/openwebui-knowledge/SKILL.md) | Open WebUI Knowledge Base (RAG) integration to query, search, create, and ingest documents and knowledge collections | Active |

> *Tip: Keep this catalog updated as you migrate or create new skills.*

---

## 🛠️ Anatomy of a Skill

Every skill resides in its own folder under `skills/` and requires a `SKILL.md` file with YAML frontmatter.

### `SKILL.md` Specification

```markdown
---
name: my-custom-skill
description: >-
  Actionable description defining WHAT this skill does and WHEN the agent
  must invoke it. Written in third-person (e.g. "Use this skill when...").
---

# Skill Title

Brief introduction explaining the goal and high-level strategy.

## Workflow / Steps

1. Step 1: Verification or pre-flight checks.
2. Step 2: Execution ([helper script](./scripts/run.sh) or commands).
3. Step 3: Validation and results inspection.

## Reference Material

- For detailed specifications, refer to [Reference Guide](./references/guide.md).
```

### Key Components

- **YAML Frontmatter (`name`, `description`)**:
  - `name`: Lowercase, hyphen-delimited identifier (e.g., `cpr`, `db-migrate`).
  - `description`: The most critical field. Evaluated by the model during prompt routing. Clearly articulate trigger conditions and target tasks.
- **`scripts/`**: Shell scripts, Python utilities, or CLIs for deterministic operations.
- **`references/`**: Heavy documentation, API specs, and cheat sheets loaded only when needed to conserve tokens.
- **`examples/`**: Concrete input/output examples to guide the model.

---

## 🚀 Installation & Deployment

Use the bundled [`install.sh`](./install.sh) script to quickly symlink or copy skills into your agent environments.

### Quick Start

```bash
# Link all skills globally into ~/.gemini/config/skills (Default)
./install.sh

# Link specific skills only
./install.sh code-review cpr

# Preview actions before applying
./install.sh --dry-run
```

### Supported Installation Targets

```bash
# 1. Antigravity / Gemini CLI (~/.gemini/config/skills) - Default
./install.sh --gemini

# 2. Universal Agents directory (~/.agents/skills)
./install.sh --agents

# 3. Workspace / Project-specific directory (./.agents/skills)
./install.sh --workspace

# 4. Custom destination path
./install.sh --target /path/to/skills
```

### Advanced Options

```bash
# Copy files directly instead of symlinking
./install.sh --copy

# Force overwrite existing links/directories (automatically backs up existing directories)
./install.sh --force

# List all available skills in this repository
./install.sh --list
```

---

## ✍️ Authoring Guidelines & Best Practices

1. **Be Specific in Descriptions**:
   - Write trigger descriptions in the third person: *"Use this skill when the user asks to..."*
   - Avoid generic phrases like *"Helps with code"*. Specify exact actions, file types, or commands that should activate the skill.
2. **Embrace Progressive Disclosure**:
   - Keep `SKILL.md` concise (~100–200 lines).
   - Move exhaustive API references, long logs, or data tables into `references/`.
3. **Deterministic Scripts Over Hallucinated Commands**:
   - Encapsulate complex or sensitive multi-step shell commands inside executable scripts in `scripts/`.
   - Make scripts idempotent and include parameter checks.
4. **Sanitize Secrets and PII**:
   - Never commit API tokens, passwords, private SSH keys, personal phone numbers, or real home IP addresses.
   - Use environment variables or placeholders (e.g., `${API_KEY}`, `<domain>`).
5. **Include Verification Steps**:
   - Every procedure should conclude with explicit checks (e.g., test commands, log inspection, HTTP status checks) so the agent can self-evaluate success.

---

## 📄 License

Internal / Personal Use (unless specified otherwise per skill).
