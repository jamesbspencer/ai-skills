# Memlord MCP Tools Reference Manual

This manual provides detailed parameter specifications, schemas, return shapes, and operational examples for all 11 MCP tools provided by the Memlord server.

---

## 🛠️ Tool Catalog Summary

| Tool | Primary Purpose | Return Shape | Token Impact |
|---|---|---|---|
| [`list_workspaces`](#1-list_workspaces) | Enumerate accessible personal and shared workspaces | List of workspace metadata objects | Low |
| [`store_memory`](#2-store_memory) | Save a memory record with automatic deduplication | Stored memory object | Medium |
| [`retrieve_memory`](#3-retrieve_memory) | Hybrid semantic + full-text search fused with RRF | Compact summaries with snippets | Low |
| [`recall_memory`](#4-recall_memory) | Temporal + semantic natural language search | Compact summaries with snippets | Low |
| [`get_memory`](#5-get_memory) | Fetch complete uncompressed memory body by exact name | Full memory object | Medium/High |
| [`list_memories`](#6-list_memories) | Paginated browsing of memories sorted by creation date | Full memory records with pagination | Medium |
| [`search_by_tag`](#7-search_by_tag) | Exact tag intersection (`AND`) or union (`OR`) search | List of matching memory records | Medium |
| [`update_memory`](#8-update_memory) | Update content, rename, adjust expiry, or edit tags | Updated memory object | Medium |
| [`delete_memory`](#9-delete_memory) | Permanently remove a memory record | Confirmation status | Low |
| [`move_memory`](#10-move_memory) | Transfer a memory across workspaces | Updated memory object | Low |
| [`dream_report`](#11-dream_report) | Analyze candidate pairs for consolidation or expiry | List of candidate pairs & metrics | Medium |

---

## 📖 Tool Specifications & Examples

### 1. `list_workspaces`
Lists all workspaces the authenticated user is a member of (personal workspace and shared team workspaces).

* **Arguments**: None (`{}`)
* **Example Output**:
  ```json
  [
    {
      "id": 1,
      "name": "__personal_1__",
      "description": null,
      "role": "owner",
      "member_count": 1,
      "is_personal": true
    },
    {
      "id": 2,
      "name": "team1",
      "description": "homelab shared workspace",
      "role": "owner",
      "member_count": 1,
      "is_personal": false
    }
  ]
  ```

---

### 2. `store_memory`
Saves a new memory into the database. Features built-in near-duplicate detection to prevent clutter.

* **Parameters**:
  * `name` *(string, required)*: Unique, human-readable identifier within the workspace (e.g. `gitea-tea-cli-conventions`).
  * `content` *(string, required)*: Markdown body or description of the knowledge item.
  * `memory_type` *(enum, required)*: `fact`, `preference`, `instruction`, `feedback`, `decision`, `insight`.
  * `workspace` *(string, optional)*: Target workspace name. Omit or set to `null` to save to personal workspace (`__personal_1__`).
  * `tags` *(array of strings, optional)*: Tags for categorization (e.g. `["git", "cli", "gitea"]`).
  * `force` *(boolean, optional, default: false)*: Set to `true` to bypass near-duplicate similarity check and store unconditionally.
  * `expires_at` *(ISO 8601 string, optional)*: UTC timestamp after which the memory is hidden from standard searches.
  * `metadata` *(object, optional)*: Arbitrary key-value metadata.
* **Example Call**:
  ```json
  {
    "name": "homelab-caddy-proxy-pattern",
    "memory_type": "decision",
    "content": "Chose Traefik v3 over Caddy for ingress routing due to native Docker provider label support.",
    "tags": ["homelab", "networking", "traefik"],
    "workspace": "__personal_1__"
  }
  ```

---

### 3. `retrieve_memory`
Performs hybrid semantic vector search + BM25 keyword search fused using Reciprocal Rank Fusion (RRF).

* **Parameters**:
  * `query` *(string, required)*: The search prompt or question.
  * `workspace` *(string, optional)*: Restrict search to a specific workspace.
  * `memory_type` *(enum, optional)*: Filter by memory type (`fact`, `decision`, etc.).
  * `similarity_threshold` *(float, optional, default: 0.7)*: Minimum cosine similarity.
  * `limit` *(integer, optional, default: 10)*: Maximum number of candidate snippets to return.
* **Token Optimization Note**:
  `retrieve_memory` returns names and compact snippets to conserve context tokens. When deep details are needed, follow up with `get_memory(name=...)`.

---

### 4. `recall_memory`
Performs temporal search combining relative or absolute time expressions with semantic matching.

* **Parameters**:
  * `query` *(string, required)*: Time expression + topic (e.g. `"yesterday"`, `"last month about backups"`, `"changes last week"`).
  * `workspace` *(string, optional)*: Workspace filter.
  * `memory_type` *(enum, optional)*: Memory type filter.
  * `n_results` *(integer, optional, default: 5)*: Number of results.

---

### 5. `get_memory`
Retrieves the complete, unabbreviated body and metadata of a memory by its unique name.

* **Parameters**:
  * `name` *(string, required)*: Exact memory name.
  * `workspace` *(string, optional)*: Workspace name (needed if the same name exists in multiple workspaces).
* **Behavior**:
  Unlike search tools, `get_memory` will return expired memories (`expires_at` in the past), allowing agents to inspect and revitalize them via `update_memory`.

---

### 6. `list_memories`
Chronological pagination of memories (newest first).

* **Parameters**:
  * `page` *(integer, optional, default: 1)*: Page number.
  * `page_size` *(integer, optional, default: 10, max: 100)*: Items per page.
  * `tag` *(string, optional)*: Filter by exact tag (case-insensitive).
  * `memory_type` *(enum, optional)*: Filter by memory type.

---

### 7. `search_by_tag`
High-precision tag queries without semantic ambiguity.

* **Parameters**:
  * `tags` *(array of strings, required)*: List of tag strings.
  * `operation` *(enum, optional, default: "AND")*:
    * `"AND"`: Memory must contain **all** listed tags.
    * `"OR"`: Memory must contain **at least one** listed tag.

---

### 8. `update_memory`
Edits an existing memory record in place. Only specified fields are updated.

* **Parameters**:
  * `name` *(string, required)*: Existing memory name.
  * `memory_type` *(enum, required)*: Type of the memory.
  * `new_name` *(string, optional)*: Rename the memory.
  * `content` *(string, optional)*: Replacement content.
  * `tags` *(array of strings, optional)*: Updated tag list.
  * `expires_at` *(ISO 8601 string, optional)*: New expiration timestamp.
  * `metadata` *(object, optional)*: Updated metadata dictionary.
  * `workspace` *(string, optional)*: Disambiguate workspace.

---

### 9. `delete_memory`
Permanently deletes a memory from the database.

* **Parameters**:
  * `name` *(string, required)*: Name of memory to delete.
  * `workspace` *(string, optional)*: Workspace name.

---

### 10. `move_memory`
Transfers a memory item from one workspace into another.

* **Parameters**:
  * `name` *(string, required)*: Name of memory to move.
  * `to_workspace` *(string, required)*: Destination workspace name.
  * `from_workspace` *(string, optional)*: Source workspace name if disambiguation needed.

---

### 11. `dream_report`
Consolidation pass that identifies redundant memories, high-similarity pairs, and expiring records.

* **Parameters**:
  * `similarity_threshold` *(float, optional, default: 0.6)*: Cosine similarity cutoff for reporting candidate pairs.
  * `max_pairs` *(integer, optional, default: 20)*: Maximum candidate pairs to return.
  * `workspace` *(string, optional)*: Limit analysis to a single workspace.
* **Usage**:
  Read-only analytical report. The agent or user reviews candidates, then uses `update_memory` to merge or `delete_memory` to purge superseded records.
