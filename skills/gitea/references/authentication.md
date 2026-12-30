# `gt` CLI Authentication & Environment

`gt` (`gitea-cli`) stores instance accounts in `hosts.yml` and tokens either in the system keyring (`gitea-cli:HOST[/PATH]`) or in a private file (`--credential-store file`). Run `gt config path` to inspect configuration file locations.

## Login Methods

### Personal Access Token (recommended for automation)

```bash
printf '%s\n' "$GITEA_TOKEN" | gt auth login --host https://git.example.com --with-token
```

For self-signed TLS certificates (prefer trusting a custom CA in production; `--insecure` disables TLS verification and exposes tokens to MITM attacks):

```bash
printf '%s\n' "$GITEA_TOKEN" | gt auth login --host https://git.example.com --insecure --with-token
```

To store tokens in a private file instead of the system keyring (useful in headless containers):

```bash
printf '%s\n' "$GITEA_TOKEN" | gt auth login --host https://git.example.com --credential-store file --with-token
```

### OAuth (interactive browser)

```bash
gt auth login --host https://git.example.com --oauth
gt auth login --host https://git.example.com --oauth --scopes "read:repository,write:issue"
```

### SSH Key / Agent Signing

```bash
gt auth login --host https://git.example.com --ssh-key ~/.ssh/id_ed25519
gt auth login --host https://git.example.com --ssh-agent-key <fingerprint>
```

## Configure Git Credential Helper

Configure Git to use `gt` for HTTPS clone/fetch/push authentication:

```bash
gt auth setup-git
```

## Managing Accounts & Instances

```bash
gt auth status                              # inspect configured accounts & validity
gt auth switch --host https://git.example.com --user <username>
gt auth refresh --host https://git.example.com
gt auth token --host https://git.example.com   # prints raw token; avoid in logged agent output
gt auth logout --host https://git.example.com --user <username>
```

## Environment Variables

| Variable | Purpose |
|---|---|
| `GITEA_TOKEN` | Access token used instead of stored credentials for the selected host |
| `GITEA_CLI_HOST` / `GITEA_INSTANCE_URL` | Target Gitea instance URL (overrides `default_host`) |
| `GITEA_INSTANCE_INSECURE` | Skip TLS verification when `true` (with `GITEA_TOKEN`) |
| `GITEA_INSTANCE_SSH_HOST` | SSH host identifying the instance's remotes (with `GITEA_TOKEN`) |
| `GITEA_CLI_USER` | Account name on the selected instance (like `--user`) |
| `GITEA_CLI_REPO` | Repository as `OWNER/REPO`, `HOST/OWNER/REPO`, or URL (like `-R/--repo`) |
| `GITEA_CLI_CONFIG_DIR` | Configuration directory override |
| `GITEA_CLI_DATA_DIR` | Data directory override (extensions, etc.) |
| `GITEA_CLI_ERROR_FORMAT` | Error output format on stderr: `text` or `json` |

## Diagnostics

```bash
gt doctor
gt doctor -R owner/repo
gt doctor --jq '.checks[] | select(.status == "failed")'
```
