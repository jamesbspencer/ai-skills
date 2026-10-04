# Memlord Memory Taxonomy & Lifecycle Playbook

A structured guide for classifying, naming, tagging, and consolidating knowledge records in Memlord.

---

## 🏷️ Memory Types (`memory_type`)

Memlord enforces a strict 6-type taxonomy. Selecting the correct type improves search accuracy and enables targeted filtering:

| Type | Definition | Best Used For | Example |
|---|---|---|---|
| `fact` | Established ground-truth facts about the environment, infrastructure, tools, or dependencies. | Server hostnames, port allocations, installed packages, CLI versions. | `docker-subnet-ranges` |
| `preference` | User preferences, habits, workflow styling, and working patterns. | Preferred formatting, git commit message style, editor themes. | `user-commit-style-preference` |
| `instruction` | Persistent rules and operational constraints the assistant must always respect. | Rules for secret sanitization, forbidden commands, mandatory review steps. | `rule-no-direct-main-pushes` |
| `feedback` | Explicit user critiques, corrections, and evaluations of prior output. | Corrected file paths, rectified commands, misunderstood requirements. | `feedback-traefik-syntax-v3` |
| `decision` | Architectural or engineering decisions with explicit rationale ("chose X over Y because Z"). | Database schema decisions, proxy choice, library selection. | `decision-sqlite-vs-postgres` |
| `insight` | Distilled conclusions, root-cause analyses, or wisdom synthesized across multiple memories. | Homelab network latency patterns, recurring Docker build quirks. | `insight-dns-resolution-tailscale` |

---

## 📛 Naming Conventions

* **Format**: Lowercase, hyphen-separated (`kebab-case`).
* **Prefixes**: Lead with the subject, system, or project name:
  * `<project>-<topic>-<detail>`
  * Examples:
    * `gitea-tea-cli-conventions`
    * `traefik-forwardauth-authentik`
    * `authentik-sso-redis-cache`
* **Uniqueness**: Names must be unique within a single workspace. If updating existing information, use `update_memory` rather than inventing suffixed names (`-v2`, `-final`).

---

## 🏷️ Tagging Best Practices

Tags enable fast, exact filtering through `search_by_tag` and metadata aggregation:

1. **Hierarchy**: Use 3 to 6 tags per memory spanning broad category to specific tool:
   * System / Layer: `homelab`, `backend`, `ci-cd`, `devops`
   * Tool / Service: `docker`, `traefik`, `gitea`, `authentik`
   * Purpose / Role: `sop`, `security`, `networking`, `troubleshooting`
2. **Standardization**:
   * Always lowercase (e.g. `postgresql`, not `PostgreSQL` or `postgres_db`).
   * Avoid overly generic single tags like `good`, `new`, `temp`.

---

## 🗂️ Workspace Isolation

* **Personal Workspace (`__personal_1__`)**:
  * Default for personal preferences, individual notes, scratch memories.
  * Omit the `workspace` parameter or set to `null` to use your personal workspace.
* **Shared Workspaces (e.g. `team1`, `homelab`)**:
  * For shared team runbooks, service architectures, and operational playbooks.
  * All members with appropriate permissions can search and retrieve records.

---

## 🌙 Consolidation & Maintenance: The Dream Routine

Over time, redundant, overlapping, or outdated memories accumulate. The Dream Routine maintains high memory hygiene:

```mermaid
graph TD
    A["Run dream_report"] --> B{"Candidates Found?"}
    B -- "Similar Pairs" --> C["Review Content Overlap"]
    C --> D["Merge into canonical record via update_memory"]
    D --> E["Delete superseded record via delete_memory"]
    B -- "Expired Memories" --> F{"Still Relevant?"}
    F -- "Yes" --> G["Extend expires_at via update_memory"]
    F -- "No" --> H["Purge via delete_memory"]
    B -- "None" --> I["✅ Hygiene Score 100%"]
```

1. **Candidate Discovery**: Call `dream_report(similarity_threshold=0.6)`.
2. **Consolidation**:
   - Compare two records with high cosine similarity (>0.85).
   - Merge valuable context into the primary record using `update_memory`.
   - Remove the redundant record with `delete_memory(name=redundant_name)`.
3. **Retention Management**:
   - For temporary sprint notes, set an ISO 8601 UTC timestamp on `expires_at`.
   - Expired records are automatically hidden from search results, but remain inspectable via `get_memory`.
