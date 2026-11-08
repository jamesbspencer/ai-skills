# Open WebUI Knowledge Base Workflow Examples

### Example 1: Creating a Knowledge Base and Uploading Repository Docs

```bash
# 1. Create a new collection for the project
KB_ID=$(./skills/openwebui-knowledge/scripts/openwebui_kb.py create \
  --name "AI Skills Repo Documentation" \
  --description "Playbooks, skills definitions, and installation guidelines" --json | jq -r .id)

echo "Created Knowledge Base: $KB_ID"

# 2. Upload README and Architecture documents
./skills/openwebui-knowledge/scripts/openwebui_kb.py upload "$KB_ID" ./README.md
./skills/openwebui-knowledge/scripts/openwebui_kb.py upload "$KB_ID" ./skills/code-review/SKILL.md

# 3. View the attached files
./skills/openwebui-knowledge/scripts/openwebui_kb.py show "$KB_ID"
```

---

### Example 2: Ingesting Dynamic Text or Session Insights Directly

You can ingest structured summaries or agent insights directly without creating temporary disk files:

```bash
cat <<EOF | ./skills/openwebui-knowledge/scripts/openwebui_kb.py add-text "$KB_ID" --title "ADR-004-Installer-Architecture.md" --stdin
# ADR 004: Universal Installer Architecture

## Status
Accepted

## Context
AI skills must install cleanly across Antigravity (~/.gemini), Open WebUI, and universal agent directories (~/.agents).

## Decision
We implemented a self-contained POSIX shell installer with automatic symlink support and backup creation.
EOF
```

---

### Example 3: Searching and Querying Knowledge Bases

Retrieve grounded context during a coding or research session:

```bash
# Semantic similarity query
./skills/openwebui-knowledge/scripts/openwebui_kb.py query "$KB_ID" "How are reviewer personas configured?" -k 3
```

