# Pull Request Workflow (`gh` & `gt`)

When pushing from a non-default branch (e.g., `feature/<slug>`), detect the host from `git remote -v` (preferring `upstream` over `origin` when both exist) and use `gh` for GitHub or `gt` (`gitea-cli` v2.x; see [`skills/gitea/SKILL.md`](../../gitea/SKILL.md)) for Gitea.

## PR Body Template

Keep prose brief and high-signal, and use `GLOSSARY.md` terms if present. Switch to full, unambiguous prose (auto-clarity) for breaking changes, migrations, security implications, and `Merge Danger` notes. Always pass PR bodies via a single-quoted heredoc (`<<'EOF'`) or `--body-file -` so `$VAR` and backticks are never expanded by the shell:

```markdown
## Summary
<Smallest view that makes the change clear: Mermaid diagram, diff-sketch, call tree, file tree, or pseudocode>

## Evidence
- **Before:** <failing test run, output, or screenshot>
- **After:** <passing test run, output, or screenshot>

## Merge Danger
**Door:** <one-way or two-way>
**Blast Radius:** <one-word scope, e.g. low | isolated | auth | api | schema>
<Optional brief note on rollback safety or ramifications>
```

## GitHub (`gh`)

1. Check for an existing open PR: `gh pr view --json number,title,state,url 2>/dev/null || true`
2. Create a new PR (omit `--base` to use the repo's default branch, or pass `--base <default>`):
   ```bash
   gh pr create --head "$(git branch --show-current)" \
     --title "<type>(<scope>): <concise summary>" \
     --body-file - <<'EOF'
   <PR body using the template above>
   EOF
   ```
3. Update an existing open PR:
   ```bash
   gh pr edit <number> --title "<updated title>" --body-file - <<'EOF'
   <updated PR body using the template above>
   EOF
   ```
   > **Note:** If `gh pr edit` fails with a GraphQL `Projects (classic)` deprecation error, fall back to:
   > ```bash
   > gh api -X PATCH repos/<owner>/<repo>/pulls/<number> \
   >   -f title="<updated title>" \
   >   -F body=@- <<'EOF'
   > <updated PR body using the template above>
   > EOF
   > ```

## Gitea (`gt`)

1. Check for an existing open PR: `gt pr view --json number,title,state,url 2>/dev/null || true`
2. Create a new PR (omit `--base` to use the repo's default branch, or pass `--base <default>`):
   ```bash
   gt pr create --head "$(git branch --show-current)" \
     --title "<type>(<scope>): <concise summary>" \
     --body-file - <<'EOF'
   <PR body using the template above>
   EOF
   ```
3. Update an existing open PR:
   ```bash
   gt pr edit <number> --title "<updated title>" --body-file - <<'EOF'
   <updated PR body using the template above>
   EOF
   ```
