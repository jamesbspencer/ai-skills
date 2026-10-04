# Memlord REST API Reference

When MCP tool invocation is unavailable (e.g. from headless cron jobs, CI pipelines, or bash automation scripts), Memlord exposes a REST API.

---

## 🔐 Authentication

All REST endpoints require a Bearer token in the `Authorization` header:

```http
Authorization: Bearer ${MEMLORD_API_KEY}
```

Never hardcode live API tokens in scripts or source files. Store your key in `.env` (git-ignored) or export it as an environment variable.

---

## 📡 Endpoints

### 1. Hybrid Search
Performs semantic vector + BM25 keyword search.

* **Method**: `GET`
* **Path**: `/api/search`
* **Query Parameters**:
  * `q` *(string, required)*: Search query string.
  * `workspace` *(string, optional)*: Target workspace name.
  * `limit` *(integer, optional, default: 10)*: Maximum results.
  * `memory_type` *(string, optional)*: Filter by type (`fact`, `decision`, etc.).
* **Curl Example**:
  ```bash
  curl -s -H "Authorization: Bearer ${MEMLORD_API_KEY}" \
    "https://${MEMLORD_HOST}/api/search?q=traefik+forwardauth&limit=5"
  ```

---

### 2. Create Memory
Stores a new memory item with near-duplicate validation.

* **Method**: `POST`
* **Path**: `/api/memories`
* **Headers**: `Content-Type: application/json`
* **Payload**:
  ```json
  {
    "name": "gitea-webhook-secret-pattern",
    "memory_type": "decision",
    "content": "Gitea webhook HMAC secrets must be stored in Docker secrets rather than environment files.",
    "tags": ["gitea", "security", "webhooks"],
    "workspace": "__personal_1__"
  }
  ```
* **Curl Example**:
  ```bash
  curl -s -X POST \
    -H "Authorization: Bearer ${MEMLORD_API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{
      "name": "gitea-webhook-secret-pattern",
      "memory_type": "decision",
      "content": "Gitea webhook HMAC secrets must be stored in Docker secrets.",
      "tags": ["gitea", "security"]
    }' \
    "https://${MEMLORD_HOST}/api/memories"
  ```

---

### 3. Get Memory Details
Fetches full body by exact memory name.

* **Method**: `GET`
* **Path**: `/api/memories/{name}`
* **Curl Example**:
  ```bash
  curl -s -H "Authorization: Bearer ${MEMLORD_API_KEY}" \
    "https://${MEMLORD_HOST}/api/memories/gitea-webhook-secret-pattern"
  ```

---

### 4. Update Memory
Modifies fields on an existing memory.

* **Method**: `PATCH` or `PUT`
* **Path**: `/api/memories/{name}`
* **Payload**:
  ```json
  {
    "memory_type": "decision",
    "content": "Updated content with additional rationale.",
    "tags": ["gitea", "security", "production"]
  }
  ```
* **Curl Example**:
  ```bash
  curl -s -X PATCH \
    -H "Authorization: Bearer ${MEMLORD_API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{"memory_type": "decision", "tags": ["gitea", "security", "production"]}' \
    "https://${MEMLORD_HOST}/api/memories/gitea-webhook-secret-pattern"
  ```

---

### 5. Delete Memory
Permanently removes a memory record.

* **Method**: `DELETE`
* **Path**: `/api/memories/{name}`
* **Curl Example**:
  ```bash
  curl -s -X DELETE \
    -H "Authorization: Bearer ${MEMLORD_API_KEY}" \
    "https://${MEMLORD_HOST}/api/memories/obsolete-note"
  ```

---

### 6. List Workspaces
Lists accessible workspaces.

* **Method**: `GET`
* **Path**: `/api/workspaces`
* **Curl Example**:
  ```bash
  curl -s -H "Authorization: Bearer ${MEMLORD_API_KEY}" \
    "https://${MEMLORD_HOST}/api/workspaces"
  ```
