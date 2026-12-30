# `openwebui-knowledge`

> **Skill definition:** [`skills/openwebui-knowledge/SKILL.md`](../skills/openwebui-knowledge/SKILL.md)  
> **Supporting files:** [`scripts/openwebui_kb.py`](../skills/openwebui-knowledge/scripts/openwebui_kb.py), [`references/api_reference.md`](../skills/openwebui-knowledge/references/api_reference.md), [`references/knowledge_vs_memory.md`](../skills/openwebui-knowledge/references/knowledge_vs_memory.md), [`examples/workflow_examples.md`](../skills/openwebui-knowledge/examples/workflow_examples.md)  
> **Origin:** Custom skill

---

## What does it do?

`openwebui-knowledge` connects AI coding assistants and autonomous agents directly to **Open WebUI's Knowledge Base (RAG)** system using the bundled [`openwebui_kb.py`](../skills/openwebui-knowledge/scripts/openwebui_kb.py) CLI script.

Using environment variables (`OPENWEBUI_URL`, `OPENWEBUI_API_KEY`, optional `OPENWEBUI_TIMEOUT`, auto-loaded from env or `~/.env`), it supports the full collection lifecycle:

- **List & Inspect (`list`, `show`):** Enumerate available knowledge bases and inspect attached files.
- **Semantic Vector Search (`query`):** Query `/api/v1/retrieval` with top-`k` retrieval (`-k 5`) to pull grounded document chunks directly into agent context.
- **Create & Update Collections (`create`, `update`):** Create new knowledge collections or update their name and description.
- **Upload Files (`upload`):** Upload local markdown, text, or source code files via `/api/v1/files/` and attach them to a collection (`/api/v1/knowledge/{id}/file/add`) for automatic embedding and indexing—with a clear reminder never to upload `.env`, keys, or credentials.
- **Ingest Raw Text (`add-text`):** Stream notes, ADRs, or release summaries directly via `--content` or `--stdin` without creating temporary files.
- **Manage & Clean Up (`remove-file`, `delete`):** Detach stale files or delete obsolete collections (guarded by `--confirm`).

It also includes reference docs explaining the architectural difference between **Knowledge Bases** (document collections with vector embeddings and RAG) and **Personalization Memory** (short user preference facts).

---

## How is it useful?

- **Grounded long-term recall:** Lets coding agents retrieve real architecture docs, runbooks, and domain notes from your self-hosted Open WebUI instance instead of hallucinating or re-scanning massive folders.
- **Easy ingestion from agent workflows:** Agents can publish newly written ADRs, postmortems, or documentation straight into shared RAG collections in one command.
- **Safe credential handling:** Encourages `OPENWEBUI_API_KEY` via environment variable rather than `--api-key` CLI flags (which appear in process listings), and reminds users never to ingest secrets.
- **Deterministic CLI wrapper:** Encapsulates Open WebUI's multi-step upload + attach + retrieval API calls into a single tested Python utility with optional `--json` output.

---

## When to use it?

Use `openwebui-knowledge` when:

- Searching or querying stored domain knowledge, runbooks, or specs inside Open WebUI.
- Ingesting new markdown docs, code references, or ADRs into an Open WebUI Knowledge Base.
- Listing, auditing, updating, or cleaning up knowledge collections and attached files.
- Checking whether a task calls for Knowledge Base RAG vs. Open WebUI Personalization Memory.

---

## Usage Scenario

**Situation:** Your team maintains a self-hosted Open WebUI Knowledge Base containing homelab network diagrams, Docker Compose runbooks, and ADRs. You just wrote a new ADR (`docs/adr/0004-oauth-session-store.md`) and also want to verify how Traefik ForwardAuth is configured before editing a service.

1. Set `OPENWEBUI_URL` and `OPENWEBUI_API_KEY` (in your environment or `~/.env`).
2. The agent runs `openwebui_kb.py list` to find the collection ID for `"Infrastructure Docs"`.
3. It runs `openwebui_kb.py query <KNOWLEDGE_ID> "Traefik ForwardAuth middleware configuration" -k 5` and receives the exact grounded runbook excerpts.
4. After you finalize the new ADR, the agent uploads it with `openwebui_kb.py upload <KNOWLEDGE_ID> ./docs/adr/0004-oauth-session-store.md`, making it immediately searchable by both Open WebUI chat users and future agent sessions.
