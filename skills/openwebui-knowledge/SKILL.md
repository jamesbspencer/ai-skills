---
name: openwebui-knowledge
description: >-
  Connect to Open WebUI's Knowledge Base (RAG) system to query, search, create,
  upload, and manage persistent documents and knowledge collections. Use this
  skill when the user wants to search Open WebUI knowledge bases, ingest documentation
  or code into Open WebUI, list knowledge collections, or query stored domain knowledge
  (distinct from Open WebUI personalization memory).
version: 1.0.0
author: Antigravity
license: MIT
platforms: [linux, macos]
metadata:
  tags: [open-webui, rag, knowledge-base, vector-search, document-ingestion]
---

# Open WebUI Knowledge Base Integration

This skill enables coding assistants and autonomous agents to connect directly with [Open WebUI's](https://github.com/open-webui/open-webui) **Knowledge Base** system. Agents can query existing knowledge collections using semantic vector retrieval (RAG) or ingest code, documentation, and technical notes into Open WebUI for long-term reference.

> **Note**: Knowledge Bases are document collections with vector embeddings and RAG search. This is **separate from Open WebUI Personalization Memory** (user preference facts). See [Knowledge vs Memory](./references/knowledge_vs_memory.md) for architectural differences.

---

## 📋 Architecture & Workflow

```mermaid
flowchart TD
    A["Agent Task / Query"] --> B{"Operation Type"}
    B -- "Search / Query" --> C["Semantic Vector Search (/api/v1/retrieval)"]
    C --> D["Return Grounded Document Chunks"]
    B -- "Ingest / Upload" --> E["Upload File (/api/v1/files/)"]
    E --> F["Attach File to Knowledge Base (/api/v1/knowledge/{id}/file/add)"]
    F --> G["Automatic Embedding & Indexing"]
    B -- "Manage / Audit" --> H["List & Inspect Collections (/api/v1/knowledge/)"]
```

---

## ⚙️ Configuration & Prerequisites

Open WebUI authentication requires two settings:

1. **`OPENWEBUI_URL`**: Base URL of your Open WebUI instance (Default: `http://localhost:3000`).
2. **`OPENWEBUI_API_KEY`**: Bearer API token generated in Open WebUI:
   - Navigate to: **Settings > Account > API Keys > Create New Key**.

3. **`OPENWEBUI_TIMEOUT`**: Optional request timeout in seconds (Default: `60`).

The CLI helper script automatically loads these from environment variables, `~/.env`, or CLI flags (`--url`, `--timeout`, `--json`, and `--api-key`). Prefer `OPENWEBUI_API_KEY` over `--api-key`, since CLI arguments are visible in process listings.

```bash
export OPENWEBUI_URL="http://localhost:3000"
export OPENWEBUI_API_KEY="sk-..."
```

---

## 🛠️ Step-by-Step Operations

Use the bundled helper script [`openwebui_kb.py`](./scripts/openwebui_kb.py):

```bash
# Repo-local execution:
./skills/openwebui-knowledge/scripts/openwebui_kb.py <command>

# Or global installation:
~/.gemini/config/skills/openwebui-knowledge/scripts/openwebui_kb.py <command>
```

### 1. List & Inspect Knowledge Bases
```bash
# List all available knowledge bases
./skills/openwebui-knowledge/scripts/openwebui_kb.py list

# Inspect a specific knowledge base and its attached files
./skills/openwebui-knowledge/scripts/openwebui_kb.py show <KNOWLEDGE_ID>
```

### 2. Query Knowledge Bases (Semantic Vector Search)
Retrieve grounded document excerpts using Open WebUI's vector RAG pipeline:
```bash
./skills/openwebui-knowledge/scripts/openwebui_kb.py query <KNOWLEDGE_ID> "search query text" -k 5
```

### 3. Create or Update a Knowledge Base Collection
```bash
# Create a new collection
./skills/openwebui-knowledge/scripts/openwebui_kb.py create \
  --name "Project Documentation" \
  --description "Architecture records and operational runbooks"

# Update collection metadata
./skills/openwebui-knowledge/scripts/openwebui_kb.py update <KNOWLEDGE_ID> \
  --name "Updated Documentation Name" \
  --description "Updated runbooks"
```

### 4. Upload Files & Documents
Upload local markdown, text, or source code files directly into a knowledge base (never upload `.env` files, private keys, or credentials):
```bash
# Upload a local file (uploads to /api/v1/files/ and links to knowledge collection)
./skills/openwebui-knowledge/scripts/openwebui_kb.py upload <KNOWLEDGE_ID> ./README.md
```

### 5. Ingest Raw Text / Notes Directly
Stream or pass text directly without creating temporary files on disk:
```bash
# Pass content string:
./skills/openwebui-knowledge/scripts/openwebui_kb.py add-text <KNOWLEDGE_ID> \
  --title "ADR-001.md" \
  --content "# ADR 001: Architecture Decision..."

# Or via stdin:
cat ./notes.txt | ./skills/openwebui-knowledge/scripts/openwebui_kb.py add-text <KNOWLEDGE_ID> \
  --title "release-notes.md" --stdin
```

### 6. Detach Files or Delete Knowledge Bases
```bash
# Remove a file from a knowledge base
./skills/openwebui-knowledge/scripts/openwebui_kb.py remove-file <KNOWLEDGE_ID> <FILE_ID>

# Delete a knowledge base collection
./skills/openwebui-knowledge/scripts/openwebui_kb.py delete <KNOWLEDGE_ID> --confirm
```

---

## 📚 References & Resources

- [Knowledge Bases vs Personalization Memory](./references/knowledge_vs_memory.md)
- [Open WebUI REST API Reference](./references/api_reference.md)
- [Workflow Examples](./examples/workflow_examples.md)

