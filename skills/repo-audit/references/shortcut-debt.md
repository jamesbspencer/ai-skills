# Shortcut Debt Ledger Mode

Every deliberate shortcut is marked with a `shortcut:` comment naming its ceiling and upgrade path (older code may say `ponytail:`). This collects them into one ledger so a deferral can't quietly become permanent.

## Scan

Grep the repo for comment markers, skipping `.git` and everything the `.gitignore` files ignore (dependencies, build output, caches, in any stack):

```bash
git grep -nE -e '(#|//|/[*])[[:space:]]*(shortcut|ponytail):'
```

Add other comment prefixes if your stack uses them; exit status `1` means zero matches. For untracked files or non-git directories, add `--no-index --exclude-standard` only after confirming a `.gitignore` actually exists and excludes secrets and dependencies; otherwise add explicit exclusions (e.g. `':!.env*'`, `':!node_modules'`).

If the user names their own marker word (e.g., `"list TODO shortcuts"`), treat it as a fixed literal (pass via `-F -e` or escape metacharacters; never interpolate raw user input into a shell command).

Each hit is one ledger row. The comment prefix keeps prose that merely mentions the convention out of the ledger. Skip hits that are not a deferral, like a note about a keyboard shortcut.

## Output

One row per marker, grouped by file:

`<file>:<line>, <what was simplified>. ceiling: <the limit named>. upgrade: <the trigger to revisit>.`

The convention is `shortcut: <ceiling>, <upgrade path>`, so pull the ceiling and the trigger straight from the comment. Want an owner per row too? Add `git blame -L"<line>,<line>" -- "<file>"` (git repos only; tracked files only).

Flag the rot risk: any marker comment that names no upgrade path or trigger gets a `no-trigger` tag, those are the ones that silently rot.

End with `<N> markers, <M> with no trigger.` Nothing found: `No shortcut debt. Clean ledger.`

## Boundaries

Reads source code only and changes no repository files unless asked. Always write the ledger as a Markdown report (e.g. `shortcut-debt-report.md` in the agent artifact directory, `<tmpdir>/shortcut-debt-report.md` if no artifact directory exists, or a repo path such as `SHORTCUT-DEBT.md` when the user asks to save it in the repository), then reply with the link and summary counts. One-shot.
