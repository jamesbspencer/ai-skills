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
├── THIRD_PARTY_NOTICES.md    # Attribution & MIT license for vendored/adapted skills
├── docs/                     # Detailed human-readable guides for each skill
├── install.sh                # Installer script (symlink/copy, backups, broken-link cleanup)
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

### Custom & Enhanced Skills

| Skill Name | Description | Docs | Status |
|---|---|---|---|
| [`gitea`](./skills/gitea/SKILL.md) | Manage Gitea repositories, issues, PRs, releases, and Actions via `gt` CLI (`gitea-cli`) | [Guide](./docs/gitea.md) | Active |
| [`cpr`](./skills/cpr/SKILL.md) | Commit, push, and PR workflow: pre-commit PII auditing, documentation sync, verification-before-completion gate, conventional commits, push, branch-disposition menu, and GitHub (`gh`) / Gitea (`gt`) PR creation/update with visual Summary, Evidence, and Merge Danger template | [Guide](./docs/cpr.md) | Active |
| [`code-review`](./skills/code-review/SKILL.md) | Iterative parallel multi-agent code review (Security w/ risk-first triage, fail-open checks & refuting verification, Correctness, Architecture/Standards/Fowler smells/Lean anti-bloat, Docs, Tests, optional Spec Fidelity) with automated remediation loop | [Guide](./docs/code-review.md) | Active |
| [`plan`](./skills/plan/SKILL.md) | End-to-end intake & planning workflow: optional Phase 0 issue triage (`gh`/`gt`/local), align (`grilling` + `domain-modeling` or interview-only), spec synthesis with confirmed test seams, and tracer-bullet tickets with blocking edges | [Guide](./docs/plan.md) | Active |
| [`git-worktrees`](./skills/git-worktrees/SKILL.md) | Create, verify ignore safety, run baseline checks, and safely clean up isolated Git worktrees for parallel feature or subagent work | [Guide](./docs/git-worktrees.md) | Active |
| [`init-repo`](./skills/init-repo/SKILL.md) | Bootstrap a new repository with `git init`, baseline secret-exclusion `.gitignore`, `AGENTS.md`, `CLAUDE.md`, and `README.md` (atomic, symlink-safe, non-destructive by default) | [Guide](./docs/init-repo.md) | Active |
| [`openwebui-knowledge`](./skills/openwebui-knowledge/SKILL.md) | Open WebUI Knowledge Base (RAG) integration to query, search, create, and ingest documents and knowledge collections | [Guide](./docs/openwebui-knowledge.md) | Active |
| [`archify`](./skills/archify/SKILL.md) | Thin wrapper for external [`tt-a1i/archify`](https://github.com/tt-a1i/archify) (`v3.5.0`, Node >= 18): 10 interactive HTML/SVG diagram types, Story decks, and Explainers (`offer` default) | [Guide](./docs/archify.md) | Active (opt-in) |

### Curated Upstream Skills (from [`mattpocock/skills`](https://github.com/mattpocock/skills) @ `558baad`, MIT)

> **Note:** Upstream `code-review`, `pr`, `improve-codebase-architecture`, and `grill-with-docs` / `grill-me` / `grilling` / `to-spec` / `to-tickets` (pinned at `558baad`) plus `triage` (unpinned upstream inspiration) are merged into [`code-review`](./skills/code-review/SKILL.md), [`cpr`](./skills/cpr/SKILL.md), [`repo-audit`](./skills/repo-audit/SKILL.md) (Architecture Deepening mode), and [`plan`](./skills/plan/SKILL.md) rather than duplicated. See [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md) for exact upstream paths and the full MIT license text.

#### Core Engineering Loop

| Skill Name | Description | Docs |
|---|---|---|
| [`test-driven-dev`](./skills/test-driven-dev/SKILL.md) | Test-driven development with a red → green loop (refactoring deferred to `code-review`), building features or fixes one vertical slice at a time | [Guide](./docs/test-driven-dev.md) |
| [`diagnosing-bugs`](./skills/diagnosing-bugs/SKILL.md) | Disciplined diagnosis loop for hard bugs and regressions: red feedback loop → minimise → hypothesise → instrument → fix → regression test | [Guide](./docs/diagnosing-bugs.md) |
| [`codebase-design`](./skills/codebase-design/SKILL.md) | Deep-module design vocabulary (module, interface, depth, seam, adapter, leverage, locality) | [Guide](./docs/codebase-design.md) |
| [`domain-modeling`](./skills/domain-modeling/SKILL.md) | Sharpen project terminology, stress-test edge cases, and maintain `GLOSSARY.md` and ADRs inline | [Guide](./docs/domain-modeling.md) |

#### Standalone Utilities

| Skill Name | Description | Docs |
|---|---|---|
| [`research`](./skills/research/SKILL.md) | Delegate primary-source research to a background agent and save cited findings in Markdown | [Guide](./docs/research.md) |
| [`prototype`](./skills/prototype/SKILL.md) | Build a throwaway prototype (logic HTML file or toggleable UI variants) to answer a design question | [Guide](./docs/prototype.md) |
| [`setup-wizard`](./skills/setup-wizard/SKILL.md) | Generate an interactive bash wizard for steps only a human can perform (credentials, dashboards, cutovers) | [Guide](./docs/setup-wizard.md) |
| [`handoff`](./skills/handoff/SKILL.md) | Compact the current conversation into a portable handoff document for another agent or directory | [Guide](./docs/handoff.md) |
| [`writing-for-agents`](./skills/writing-for-agents/SKILL.md) | Guidance for writing skills, refactoring `AGENTS.md`/`CLAUDE.md` with `<important if>` blocks, behavioral skill verification, token-efficiency triage (`references/token-efficiency.md`), and pointer-linked agent documentation | [Guide](./docs/writing-for-agents.md) |

### Curated Upstream Skills (from [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) @ `c018488`, MIT)

> **Note:** Upstream `ponytail-review` is folded into [`code-review`](./skills/code-review/SKILL.md) (Lean/anti-bloat, outside-diff caller, and `shortcut:` checks). Upstream `ponytail-debt` (`shortcut-debt`) and `mattpocock/skills` `improve-codebase-architecture` (`architecture-review`) are folded into [`repo-audit`](./skills/repo-audit/SKILL.md) as disclosed reference modes. Upstream `ponytail-task-to-pr`, `ponytail-gain`, `ponytail-help`, and all plugin hooks/host adapters are intentionally excluded. See [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md) for the exact mapping and MIT license text.

| Skill Name | Description | Docs |
|---|---|---|
| [`minimal-mode`](./skills/minimal-mode/SKILL.md) | Lazy senior dev mode (`lite`/`full`/`ultra`): smallest complete change, surgical edits, and terse output with auto-clarity without cutting validation, security, or tests *(renamed from `ponytail`)* | [Guide](./docs/minimal-mode.md) |
| [`repo-audit`](./skills/repo-audit/SKILL.md) | One-shot repo auditing (no source code changes) across 4 modes: standard quality & bloat audit (`ponytail-audit`, Markdown report), `shortcut:` debt ledger (`ponytail-debt`, Markdown report), visual HTML architecture deepening report (`improve-codebase-architecture`), and focused security audit (`references/security-audit.md`) | [Guide](./docs/repo-audit.md) |

> *Tip: Keep this catalog updated as you migrate, vendor, or create new skills.*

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
# Link all skills globally into ~/.gemini/config/skills (Default; excludes optional archify)
./install.sh

# Link specific skills only (including optional archify)
./install.sh code-review cpr
./install.sh archify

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

# Also clone the external tt-a1i/archify runtime (v3.5.0) if missing
# (destination defaults to ~/.local/share/archify; override with ARCHIFY_INSTALL_DIR)
./install.sh --with-archify archify
./install.sh --with-archify          # All skills including archify + runtime
```

> **Broken-link cleanup:** Broken symlinks at destination for requested skills are replaced automatically (without `--force`). Dangling symlinks in the target directory that point directly into this repository's `skills/` directory are automatically pruned (even when installing specific skill names); unrelated broken symlinks are preserved. Use `--dry-run` to preview both actions.

---

## ✍️ Authoring Guidelines & Best Practices

1. **Be Specific in Descriptions**:
   - Write concise third-person trigger descriptions (*"Use when..."*) with **one trigger per distinct branch**.
   - Avoid generic phrases like *"Helps with code"*. Specify exact actions, file types, or commands that should activate the skill.
2. **Embrace Progressive Disclosure**:
   - Keep `SKILL.md` concise (≤ 200 lines).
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

## 📄 License & Attribution

- Custom skills in this repository: Internal / Personal Use (unless specified otherwise in the skill's frontmatter).
- Vendored and adapted skills from [`mattpocock/skills`](https://github.com/mattpocock/skills) (pinned at `558baad`): MIT License.
- Vendored and adapted skills from [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) (pinned at `c018488`, `v5.4.0`): MIT License.
- Thin wrapper for external [`tt-a1i/archify`](https://github.com/tt-a1i/archify) (pinned reference `e34325a`, `v3.5.0`): Apache-2.0 (not vendored; pre-transition MIT history noted upstream).
- Additional methodology adaptations (original rewrites, not vendored verbatim) informed by [`obra/superpowers`](https://github.com/obra/superpowers) (MIT), [`humanlayer/skills`](https://github.com/humanlayer/skills) (MIT), and [`trailofbits/skills`](https://github.com/trailofbits/skills) (upstream repo terms).
- Full mapping and copyright notices in [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md).
