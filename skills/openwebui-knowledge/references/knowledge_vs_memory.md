# Open WebUI Knowledge Bases vs Personalization Memory

It is critical to distinguish between Open WebUI's **Knowledge Bases** and **Personalization Memory**. They serve entirely different architectural purposes, use separate database models, and provide distinct API endpoints.

---

## Comparison Matrix

| Feature | Knowledge Bases (RAG Collections) | Personalization Memory (User Memories) |
| :--- | :--- | :--- |
| **Primary Purpose** | Long-form domain documentation, technical manuals, codebase specs, API schemas, and research papers. | User preferences, personal habits, role descriptions, stylistic instructions, and conversational facts. |
| **Storage Substrate** | File store (`/api/v1/files/`) + Vector Database (Chroma / Pgvector embedding chunks). | Key-Value / JSON relational rows per user ID (`/api/v1/memories/`). |
| **Chunking & Embeddings** | Uploaded documents are split into configurable text chunks and embedded via the configured embedding model. | Stored as individual short natural-language statements (e.g. *"User prefers concise answers in Python"*). |
| **Retrieval Mechanism** | Vector cosine similarity search / Hybrid RAG retrieval (`/api/v1/retrieval/query/collection`). | Injected directly into the system prompt context during conversation initialization. |
| **File Types** | Markdown (`.md`), Plain Text (`.txt`), PDF, DOCX, CSV, JSON, Source Code (`.py`, `.ts`, `.go`). | Plain natural-language text strings only. |
| **Access Model** | Reusable collections sharable across multiple users, models, tools, or chats (`#knowledge-tag`). | Isolated strictly to the individual authenticated user profile. |

---

## When to Use Knowledge Bases

Use **Knowledge Bases** when you want the AI assistant to:
1. Index and reference project documentation, homelab runbooks, or architecture decision records (ADRs).
2. Ground responses in deterministic source documents with exact chunk citations.
3. Ingest large files or whole directories that exceed the model's standard context window.
4. Keep documentation synchronized between local development and Open WebUI chat interfaces.

---

## When NOT to Use Knowledge Bases (Use Personalization Memory Instead)

Do NOT use Knowledge Bases for:
- *"Remember that my name is Alice."*
- *"Always format responses in bullets."*
- Storing temporary scratch notes for a single session.

