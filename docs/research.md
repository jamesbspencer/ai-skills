# `research`

> **Skill definition:** [`skills/research/SKILL.md`](../skills/research/SKILL.md)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`)

---

## What does it do?

`research` delegates deep, source-backed investigation to a **fresh-context background agent** so you can keep working while it reads.

The background agent follows four rules:

1. **Primary sources only:** Investigates against official documentation, actual source code, formal specifications, and first-party APIs—never secondary blog posts or hearsay. Every claim is traced back to the source that owns it.
2. **Cited Markdown output:** Writes all findings into a single structured Markdown file with explicit source citations for every claim.
3. **Follows repository conventions:** Saves the report wherever the repo already stores research notes (or picks a sensible location and explicitly tells you where).
4. **Keeps parent context lean:** Returns only a concise cited summary and saved file path to the parent agent.

---

## How is it useful?

- **Keeps your main context clean and unblocked:** Heavy documentation reading and cross-referencing happen in a separate background context window instead of filling your active chat.
- **High trust, low hallucination:** Requiring primary sources and per-claim citations means you can verify every API detail, version constraint, or behavioral edge case directly.
- **Creates reusable repo knowledge:** Persisting findings as Markdown makes the research searchable for both teammates and future agent sessions (and easily ingestible via [`openwebui-knowledge`](./openwebui-knowledge.md)).

---

## When to use it?

Use `research` when:

- You need exact API behavior, protocol specs, library trade-offs, or upstream source facts gathered before designing a feature.
- You want to delegate substantial reading legwork to a background agent while continuing other work.
- You want a durable, cited Markdown reference saved in the repository rather than an ephemeral chat answer.

---

## Usage Scenario

**Situation:** Before migrating your self-hosted CI runners from GitHub Actions to Gitea Actions, you want to verify exact compatibility differences in caching, reusable workflows, and OIDC token support.

1. You ask: *"Research Gitea Actions compatibility vs. GitHub Actions for caching, reusable workflows, and OIDC—save findings in the repo."*
2. The agent spawns a fresh-context background agent with `research` instructions while you continue working on Docker configs in the main conversation.
3. The background agent checks Gitea's official docs and runner source code directly (citing exact doc URLs and version numbers) rather than forum posts.
4. When finished, it wakes you with the path to `docs/research/gitea-actions-compatibility.md`, complete with a cited compatibility matrix and links to every primary source.
