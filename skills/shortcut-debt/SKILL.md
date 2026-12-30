---
name: shortcut-debt
description: >-
  Lists every `shortcut:` comment (and legacy `ponytail:` comments) across a
  repository as a tracked debt ledger, flagging entries that lack an upgrade
  trigger. One-shot read-only report. Use when the user asks to "list the
  shortcuts", "what did we defer", "shortcut debt", "ponytail debt", or
  invokes shortcut-debt.
license: MIT
---

# Shortcut Debt

Every deliberate shortcut is marked with a `shortcut:` comment naming its ceiling and upgrade path (older code may say `ponytail:`). This collects them into one ledger so a deferral can't quietly become permanent.

## Scan

Grep the repo for comment markers, skipping `.git` and everything the `.gitignore` files ignore (dependencies, build output, caches, in any stack):

`git grep -nE -e '(#|//|/[*])[[:space:]]*(shortcut|ponytail):'` (add other comment prefixes if your stack uses them; exit status `1` means zero matches). For untracked files or non-git directories, add `--no-index --exclude-standard` only after confirming `.gitignore` excludes secrets.

If the user names their own marker word (e.g., `shortcut-debt TODO`), treat it as a fixed literal (pass via `-F -e` or escape metacharacters; never interpolate raw user input into a shell command).

Each hit is one ledger row. The comment prefix keeps prose that merely mentions the convention out of the ledger. Skip hits that are not a deferral, like a note about a keyboard shortcut.

## Output

One row per marker, grouped by file:

`<file>:<line>, <what was simplified>. ceiling: <the limit named>. upgrade: <the trigger to revisit>.`

The convention is `shortcut: <ceiling>, <upgrade path>`, so pull the ceiling and the trigger straight from the comment. Want an owner per row too? Add `git blame -L<line>,<line> -- <file>` (git repos only; tracked files only).

Flag the rot risk: any marker comment that names no upgrade path or trigger gets a `no-trigger` tag, those are the ones that silently rot.

End with `<N> markers, <M> with no trigger.` Nothing found: `No shortcut debt. Clean ledger.`

## Boundaries

Reads and reports only, changes nothing. To persist it, ask and it writes the ledger to a file (e.g. `SHORTCUT-DEBT.md`). One-shot.

## Attribution

- Adapted from [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail/tree/c018488/skills/ponytail-debt) (MIT License, commit `c018488`, renamed from `ponytail-debt`). See [`THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md).
