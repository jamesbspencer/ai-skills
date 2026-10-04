---
name: memlord
description: >-
  Structured workspace memory and procedural knowledge store. Use to store,
  retrieve, search, and manage project memories, architectural decisions, coding patterns,
  and cross-session homelab knowledge via Memlord MCP tools and REST API.
version: 1.1.0
author: Antigravity
license: MIT
platforms: [linux, macos]
metadata:
  tags: [memory, mcp, procedural-knowledge, rag, pgvector, bm25, persistence]
---

# Memlord MCP & Procedural Memory Integration

Memlord is a self-hosted Model Context Protocol (MCP) memory server engineered for persistent, structured agent memory with hybrid BM25 full-text + pgvector KNN semantic search fused via Reciprocal Rank Fusion (RRF).

---

## 📋 Architecture & Capabilities

```mermaid
graph TD
    A["Agent Context / Query"] --> B{"Execution Context"}
    B -- "Interactive Session" --> C["MCP Tools (11 Tools)"]
    B -- "Automated Shell / Cron" --> D["REST API (curl)"]
    C --> E["Memlord Core Server"]
    D --> E
    E --> F["PostgreSQL + pgvector (Semantic)"]
    E --> G["BM25 Index (Lexical)"]
    F --> H["Reciprocal Rank Fusion (RRF)"]
    G --> H
    H --> I["Ranked Memory Results"]
```

---

## 🔌 Connection & Verification

### 1. Configuration Files
Memlord MCP configuration is declared in either:
* **Global**: `~/.gemini/config/mcp_config.json`
* **Workspace**: `.agents/mcp_config.json`

### 2. Pre-Flight Verification
Run the bundled connectivity and health validation script before memory operations:

```bash
# From repository or skill directory:
./skills/memlord/scripts/check-memlord.sh

# Or from global installation:
~/.gemini/config/skills/memlord/scripts/check-memlord.sh
```

---

## 🛠️ MCP Tool Catalog (11 Tools)

When Memlord MCP tools are bound to the agent session:

| Tool | Parameters | Purpose | Token Strategy |
|---|---|---|---|
| `list_workspaces` | *None* | List available personal and shared workspaces. | Low cost; call during setup |
| `store_memory` | `name`, `content`, `memory_type`, `workspace`, `tags`, `force`, `expires_at`, `metadata` | Save a new memory with automatic deduplication. | Stores structured context |
| `retrieve_memory` | `query`, `workspace`, `memory_type`, `similarity_threshold`, `limit` | Hybrid semantic vector + BM25 keyword search fused with RRF. | Returns compact snippets |
| `recall_memory` | `query`, `workspace`, `memory_type`, `n_results` | Natural language temporal search (e.g. "yesterday", "last week"). | Returns compact snippets |
| `get_memory` | `name`, `workspace` | Retrieve complete, unabbreviated body of a single memory. | Use only for targeted detail |
| `list_memories` | `page`, `page_size`, `tag`, `memory_type` | Paginated chronological enumeration of memories. | Detailed audit |
| `search_by_tag` | `tags`, `operation` (`AND`/`OR`) | Precise tag filtering without semantic fuzziness. | High precision |
| `update_memory` | `name`, `memory_type`, `new_name`, `content`, `tags`, `expires_at`, `metadata`, `workspace` | In-place modification of fields or content. | Targeted edits |
| `delete_memory` | `name`, `workspace` | Permanently remove an obsolete memory. | Destructive removal |
| `move_memory` | `name`, `to_workspace`, `from_workspace` | Transfer a memory between workspaces. | Workspace reorganization |
| `dream_report` | `similarity_threshold`, `max_pairs`, `workspace` | Consolidation analysis of near-duplicates and expired records. | Read-only analysis |

For complete parameter types, default values, and schema payloads, see [references/mcp-tools.md](references/mcp-tools.md).

---

## 🚀 Common Workflows & Operational Patterns

### 1. Session Context Hydration
At the beginning of a complex task, query Memlord to surface past decisions and established patterns:
```json
// Semantic query for topic context
retrieve_memory({
  "query": "Traefik router middleware configuration and auth setup",
  "limit": 5
})

// Or query recent past changes
recall_memory({
  "query": "changes made yesterday regarding docker networks"
})
```
*Note*: `retrieve_memory` and `recall_memory` return compact summaries. When you need the complete runbook or configuration snippet, call `get_memory(name=...)`.

### 2. Storing New Knowledge & Decisions
When establishing a pattern, fixing an intricate bug, or making an architectural choice, persist it for future sessions:
```json
store_memory({
  "name": "hermes-gitea-tea-cli-standards",
  "memory_type": "decision",
  "content": "All Gitea automation must use tea CLI via hermes terminal with --insecure for self-signed certificates.",
  "tags": ["gitea", "tea", "hermes", "devops"],
  "workspace": "__personal_1__"
})
```

### 3. Memory Types Taxonomy
Memlord requires one of six explicit memory types:
* `fact`: Ground-truth facts about infrastructure, hosts, ports, versions.
* `preference`: User preferences, styling habits, tool selections.
* `instruction`: Rules and constraints the agent must follow.
* `feedback`: User corrections and evaluations of past output.
* `decision`: Architecture or design decisions with rationale.
* `insight`: High-level conclusions distilled across observations.

For naming conventions, tag taxonomies, and lifecycle guidelines, see [references/memory-taxonomy.md](references/memory-taxonomy.md).

### 4. Memory Hygiene & Consolidation (The Dream Routine)
To prevent memory bloat and resolve conflicting instructions:
1. Run `dream_report(similarity_threshold=0.6)`.
2. Inspect candidate duplicate pairs.
3. Merge overlapping records into a canonical memory using `update_memory`.
4. Delete the redundant record with `delete_memory(name=redundant_name)`.

---

## 🌐 Fallback REST API

If MCP tools are unavailable (e.g. standalone scripts or pipeline hooks), query Memlord via REST:

```bash
# Hybrid Search
curl -s -H "Authorization: Bearer ${MEMLORD_API_KEY}" \
  "https://${MEMLORD_HOST}/api/search?q=gitea+tea+cli"

# Store Memory
curl -s -X POST -H "Authorization: Bearer ${MEMLORD_API_KEY}" \
  -H "Content-Type: application/json" \
  -d '{"name": "example-note", "memory_type": "fact", "content": "Important context", "tags": ["sop"]}' \
  "https://${MEMLORD_HOST}/api/memories"
```

For complete endpoint documentation and JSON payloads, see [references/rest-api.md](references/rest-api.md).
