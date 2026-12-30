# `gt` Multi-Step Workflows & `gt api` Patterns

Common operational workflows using `gt` (`gitea-cli`).

## 1. Create a Bug Issue and Assign It

```bash
gt issue create \
  --title "Bug: login timeout on slow connections" \
  --body "Steps to reproduce..." \
  --label bug \
  --assignee alice
```

## 2. Create, Review, and Squash-Merge a PR

```bash
git checkout -b feat/example
# ... commit and push ...
git push -u origin feat/example

gt pr create --title "feat: example change" --body "Summary of changes" --base main --head feat/example
gt pr checks
gt pr view --json number,title,state,mergeable
gt pr review --approve
gt pr merge --squash --delete-branch
```

## 3. Fork Contribution Workflow

```bash
gt repo fork owner/repo
gt repo clone youruser/repo
cd repo
git checkout -b fix-typo
# ... commit and push ...
git push -u origin fix-typo
gt pr create -R owner/repo --title "Fix typo" --base main --head youruser:fix-typo
```

## 4. Tag and Publish a Release

```bash
gt release create v1.2.0 --title "v1.2.0" --notes-file CHANGELOG.md --target main --asset ./dist/app.tar.gz
```

## 5. `gt api` Patterns

`gt api` targets `/api/v1` and substitutes `{owner}`, `{repo}`, and `{branch}` automatically:

```bash
# GET with query parameter (-f on GET/HEAD sends query params)
gt api repos/{owner}/{repo}/issues -f state=open -f limit=50

# Paginate and combine all pages into a single JSON array
gt api --paginate --slurp repos/{owner}/{repo}/issues

# Filter directly with built-in jq
gt api repos/{owner}/{repo}/issues --jq '.[].title'

# POST JSON body (-f = string, -F = typed JSON)
gt api -X POST repos/{owner}/{repo}/issues/42/comments -f body="Verified on staging"
gt api -X POST repos/{owner}/{repo}/labels -f name="priority:high" -f color="#d73a4a"

# Preview write request without sending
gt api --dry-run -X DELETE repos/{owner}/{repo}/topics/old-topic

# Save full response to a file
gt api repos/{owner}/{repo} --output-file repo-info.json
```

## 6. Diagnostics & Machine-Readable Errors

```bash
gt doctor
GITEA_CLI_ERROR_FORMAT=json gt pr list --json number,title
```
