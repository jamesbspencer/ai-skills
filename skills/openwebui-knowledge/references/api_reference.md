# Open WebUI Knowledge Base REST API Reference

All requests require an `Authorization: Bearer <OPENWEBUI_API_KEY>` header and default `Content-Type: application/json`.

Base URL defaults to `http://localhost:3000` (or configured `OPENWEBUI_URL`).

---

## 1. Knowledge Base Collections (`/api/v1/knowledge/`)

### List Knowledge Bases
```bash
curl -s -H "Authorization: Bearer $OPENWEBUI_API_KEY" \
  "$OPENWEBUI_URL/api/v1/knowledge/"
```
**Response (200 OK)**:
```json
[
  {
    "id": "c1f7b820-1234-4567-89ab-cdef01234567",
    "user_id": "usr-123",
    "name": "Homelab Infrastructure",
    "description": "Network layouts and server playbooks",
    "data": {},
    "meta": {},
    "created_at": 1710000000,
    "updated_at": 1710000000
  }
]
```

### Create Knowledge Base
```bash
curl -s -X POST -H "Authorization: Bearer $OPENWEBUI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"name": "Project Alpha", "description": "Architecture & Specs"}' \
  "$OPENWEBUI_URL/api/v1/knowledge/create"
```

### Get Knowledge Base Details (Including Files)
```bash
curl -s -H "Authorization: Bearer $OPENWEBUI_API_KEY" \
  "$OPENWEBUI_URL/api/v1/knowledge/<KNOWLEDGE_ID>"
```
**Response (200 OK)**:
```json
{
  "id": "c1f7b820-...",
  "name": "Project Alpha",
  "description": "Architecture & Specs",
  "files": [
    {
      "id": "file-abc-123",
      "meta": {
        "name": "architecture.md",
        "size": 4210,
        "content_type": "text/markdown"
      }
    }
  ]
}
```

### Update Knowledge Base
```bash
curl -s -X POST -H "Authorization: Bearer $OPENWEBUI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"name": "Project Alpha (Updated)", "description": "New description"}' \
  "$OPENWEBUI_URL/api/v1/knowledge/<KNOWLEDGE_ID>/update"
```

### Delete Knowledge Base
```bash
curl -s -X DELETE -H "Authorization: Bearer $OPENWEBUI_API_KEY" \
  "$OPENWEBUI_URL/api/v1/knowledge/<KNOWLEDGE_ID>/delete"
```

---

## 2. File Ingestion & Linking (`/api/v1/files/` & `/api/v1/knowledge/{id}/file/add`)

Ingesting a document into a knowledge base is a two-step process:

### Step 1: Upload File to File Store
```bash
curl -s -X POST -H "Authorization: Bearer $OPENWEBUI_API_KEY" \
  -F "file=@./docs/architecture.md" \
  "$OPENWEBUI_URL/api/v1/files/"
```
**Response (200 OK)**:
```json
{
  "id": "d049f506-613b-4876-b605-1a8c9b3624f1",
  "filename": "architecture.md",
  "meta": {
    "name": "architecture.md",
    "content_type": "text/markdown",
    "size": 4210
  }
}
```

### Step 2: Attach Uploaded File to Knowledge Base
```bash
curl -s -X POST -H "Authorization: Bearer $OPENWEBUI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"file_id": "d049f506-613b-4876-b605-1a8c9b3624f1"}' \
  "$OPENWEBUI_URL/api/v1/knowledge/<KNOWLEDGE_ID>/file/add"
```

### Detach File from Knowledge Base
```bash
curl -s -X POST -H "Authorization: Bearer $OPENWEBUI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"file_id": "d049f506-613b-4876-b605-1a8c9b3624f1"}' \
  "$OPENWEBUI_URL/api/v1/knowledge/<KNOWLEDGE_ID>/file/remove"
```

---

## 3. Semantic Vector Search & Retrieval (`/api/v1/retrieval/`)

Query the knowledge base collection embeddings to retrieve relevant text chunks:

```bash
curl -s -X POST -H "Authorization: Bearer $OPENWEBUI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"collection_names": ["<KNOWLEDGE_ID>"], "collection_name": "<KNOWLEDGE_ID>", "query": "How is authentication handled?", "k": 5}' \
  "$OPENWEBUI_URL/api/v1/retrieval/query/collection"
```

**Response (200 OK)**:
```json
{
  "documents": [
    [
      "Authentication uses JWT tokens signed with RS256 keys...",
      "Tokens expire every 3600 seconds and can be refreshed..."
    ]
  ],
  "distances": [
    [0.1245, 0.2391]
  ],
  "metadatas": [
    [
      {"source": "architecture.md", "name": "architecture.md"},
      {"source": "architecture.md", "name": "architecture.md"}
    ]
  ]
}
```

