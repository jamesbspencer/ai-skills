# PII & Secrets Audit & Remediation Guide

This guide details patterns, detection heuristics, and safe remediation protocols for preventing credential leaks, PII exposure, and infrastructure leakage in git repositories.

---

## 🛡️ Threat Categories & Sensitive Patterns

### 1. Credentials & Private Keys
Never commit cryptographic keys, authentication tokens, or credentials:
- **Private Keys**: `-----BEGIN RSA PRIVATE KEY-----`, `-----BEGIN OPENSSH PRIVATE KEY-----`, `-----BEGIN PRIVATE KEY-----`, `id_rsa`, `id_ed25519`, `*.pem`, `*.key`, `*.pfx`.
- **API Tokens & Secrets**:
  - OpenAI / Anthropic: `sk-proj-...`, `sk-ant-...`
  - GitHub Personal Access Tokens: `ghp_...`, `gho_...`, `github_pat_...`
  - GitLab Tokens: `glpat-...`
  - JSON Web Tokens: `eyJhbGciOi...`
  - Cloud provider credentials: AWS access keys (`AKIA...`), Google service account JSON files.
- **Passwords & Auth Headers**: `password: "..."`, `Authorization: Bearer ...`, Basic auth strings.

### 2. Personal Identifiers (PII)
- **Names & Contact Info**: Personal legal names, home physical addresses, private personal telephone numbers, personal email addresses.
- **Exceptions**: Maintainer names/emails explicitly declared in open-source license notices or standard git commit authorship.

### 3. IP Addresses & Network Ingress
- **Forbidden**: Public WAN IPv4/IPv6 addresses (e.g. residential ISP IPs, public VPS IPs).
- **Permitted**:
  - Loopback: `127.0.0.1`, `::1`
  - Unspecified: `0.0.0.0`
  - RFC 1918 Private Ranges:
    - `10.0.0.0/8`
    - `172.16.0.0/12` (`172.16.0.0` – `172.31.255.255`)
    - `192.168.0.0/16`
  - Carrier-Grade NAT: `100.64.0.0/10` (Tailscale / CGNAT)
  - Documentation blocks: RFC 5737 (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`).

### 4. Domain Names & Internal Hostnames
- **Forbidden**: Real personal registered domains mapped to home networks or dynamic DNS services (e.g. `*.mycustomhomelab.com`, `*.duckdns.org`).
- **Permitted**:
  - Local domain suffixes: `.lan`, `.local`, `.internal`, `.home.arpa`.
  - Standard RFC 2606 test domains: `example.com`, `example.org`, `test.lan`.

### 5. Sensitive Configuration Files
Files that frequently contain credentials and must be listed in `.gitignore`:
- `.env`, `.env.local`, `.env.production`
- `acme.json` (Traefik / Let's Encrypt certificates & private keys)
- `hermes/config.yaml` (live API tokens and endpoints)
- `.agents/mcp_config.json` (MCP server credentials)
- `credentials.json`, `service_account.json`

---

## 🔧 Safe Remediation Protocol

### Step 1: Parameterize Sensitive Literals
Extract secret values into a local environment file and reference via variables:

```bash
# In docker-compose.yaml or code:
- POSTGRES_PASSWORD=${DB_PASSWORD}
- API_KEY=${OPENAI_API_KEY}
```

Provide an `.env.example` template for repository consumers:
```env
# .env.example (Safe to commit)
DB_PASSWORD=<secure-database-password>
OPENAI_API_KEY=<sk-openai-api-key>
```

### Step 2: Untrack Staged or Committed Sensitive Files
If a file containing secrets was accidentally staged or tracked:
```bash
# Remove from git cache without deleting the local file
git rm --cached path/to/sensitive-file.yaml

# Ensure it is ignored
echo "path/to/sensitive-file.yaml" >> .gitignore
git add .gitignore
```

### Step 3: Template Replacement
When committed configuration files require structure demonstration:
1. Rename or copy to `<filename>.example` or `<filename>.sample`.
2. Replace all secret literals with `<PLACEHOLDER>` or `${VARIABLE}`.
3. Ensure the active configuration file is added to `.gitignore`.

---

## 🛑 The Halt & Escalate Protocol

If an agent or developer detects an unfixable leak:
1. **Immediately halt** all staging, commit, and push operations.
2. **Never attempt destructive git history rewrites** (`git push --force`, `git filter-branch`) without explicit user instruction.
3. **Notify the user** with:
   - Specific file path and line number.
   - Detected secret type (with key contents masked, e.g. `sk-proj-...aBcD`).
   - Rationale for requiring human intervention (e.g., live token already pushed upstream requiring key revocation, or architectural ambiguity).
