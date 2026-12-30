# AGENTS.md

Repository guidance for AI coding agents working in `ai-skills`.

## Verification

Run before committing changes:

```bash
./tests/run_tests.sh                  # Full suite (install, review scope, pii, gt, archify, templates, openwebui_kb)
./skills/cpr/scripts/check-pii.sh     # Pre-commit PII and secrets audit
```

## Skill Authoring Contract

- Each skill lives in `skills/<name>/SKILL.md` with lowercase hyphenated `name` and third-person trigger `description` in YAML frontmatter.
- Use progressive disclosure: keep `SKILL.md` concise (~100–200 lines) and push deep docs, API specs, and examples into `references/` or `examples/`.
- Put deterministic, repeatable logic in executable scripts under `scripts/`.
- Keep `README.md` (skill catalog and examples), `docs/<name>.md` (human-readable skill guides), `install.sh` (usage examples), and `tests/test_install.sh` synchronized whenever a skill is added, renamed, or removed.

## Gotchas

- **Bash `set -e` counters**: Use pre-increment (`((++VAR))`) rather than post-increment (`((VAR++))`) in bash scripts under `set -euo pipefail`; incrementing from `0` with post-increment exits with status `1`.
- **Gitea CLI**: The `gitea` skill targets `gt` (`gitea-cli` v2.x), not legacy `tea`. See [skills/gitea/SKILL.md](./skills/gitea/SKILL.md) and run `gt <cmd> --help` for exact flags.
- **Sanitization**: Parameterize tokens, credentials, private keys, personal domains, and public IPs with `${VAR_NAME}` or placeholders (`example.com`).

## Context Pointers

- **Catalog & installation flags**: [README.md](./README.md) — read when adding/renaming skills or changing deployment docs.
- **Commit, push, and PR workflow**: [skills/cpr/SKILL.md](./skills/cpr/SKILL.md) — follow when committing, pushing, or opening/updating a PR (supports `gh` and `gt`).
- **Multi-agent code review**: [skills/code-review/SKILL.md](./skills/code-review/SKILL.md) — follow when reviewing or auditing changes (includes Standards/Fowler smells, Lean/anti-bloat, `shortcut:` respect, and optional Spec Fidelity).
- **Gitea operations (`gt`)**: [skills/gitea/SKILL.md](./skills/gitea/SKILL.md) — follow when managing Gitea repos, issues, PRs, releases, or Actions.
- **Open WebUI Knowledge Base (RAG)**: [skills/openwebui-knowledge/SKILL.md](./skills/openwebui-knowledge/SKILL.md) — follow when querying or ingesting documents in Open WebUI.
- **Archify diagram wrapper**: [skills/archify/SKILL.md](./skills/archify/SKILL.md) — opt-in thin wrapper (excluded from bare `./install.sh`; pass `archify` or `--with-archify`) delegating to an external `tt-a1i/archify` (`v3.5.0`, Node >= 18) install; Explainer default is `offer`.
- **Upstream vendored skills**: Curated subsets from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, pinned at `558baad`) and [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) (MIT, pinned at `c018488`). See [README.md](./README.md) and [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md) for the full list and licenses.
