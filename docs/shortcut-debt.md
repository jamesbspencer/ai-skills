# `shortcut-debt`

> **Skill definition:** [`skills/shortcut-debt/SKILL.md`](../skills/shortcut-debt/SKILL.md)  
> **Origin:** Curated from [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail) (MIT, `c018488`, `v5.4.0`, renamed from `ponytail-debt`)

---

## What does it do?

`shortcut-debt` scans a repository for every deliberate **`shortcut:`** comment (and legacy **`ponytail:`** comments, or a custom marker word you specify) and collects them into a single, read-only **tracked debt ledger**.

How it works:

- Runs `git grep` (respecting `.gitignore` so dependencies, caches, and build output are skipped automatically) matching comment prefixes (`#`, `//`, `/*`) followed by `shortcut:` or `ponytail:`. For non-git directories or untracked files, it only adds `--no-index --exclude-standard` after confirming `.gitignore` excludes secrets.
- Safely treats any user-supplied marker word as a fixed literal (never raw shell interpolation).
- Filters out prose or unrelated notes (such as comments about keyboard shortcuts).
- Formats one row per marker, grouped by file:
  ```text
  <file>:<line>, <what was simplified>. ceiling: <the limit named>. upgrade: <the trigger to revisit>.
  ```
- Optional owner attribution via `git blame` for tracked files.
- Flags rot risk with a **`no-trigger`** tag on any comment that fails to specify an upgrade path or revisit trigger.
- Closes with a summary count (`<N> markers, <M> with no trigger.`) or `No shortcut debt. Clean ledger.`

It is strictly read-only and one-shot; it only writes a file (such as `SHORTCUT-DEBT.md`) if you explicitly ask.

---

## How is it useful?

- **Prevents temporary shortcuts from becoming permanent rot:** Deliberate simplifications (encouraged by [`minimal-mode`](./minimal-mode.md)) stay visible and actionable instead of buried across hundreds of files.
- **Instantly flags incomplete deferrals:** The `no-trigger` tag immediately highlights shortcuts where nobody wrote down *when* to upgrade—the exact ones that silently break when traffic or scale grows.
- **Zero-noise signal:** Because it targets structured `shortcut:` comments (not noisy `TODO`s or prose), the ledger stays focused on real, conscious engineering trade-offs.

---

## When to use it?

Use `shortcut-debt` when:

- Asking *"list the shortcuts"*, *"what did we defer?"*, *"shortcut debt"*, or *"ponytail debt"*.
- Preparing for a scaling milestone or quarterly cleanup sprint and checking which ceilings you're approaching.
- Auditing whether existing `shortcut:` comments all have clear upgrade triggers.

---

## Usage Scenario

**Situation:** Over the past quarter, your team built several features using [`minimal-mode`](./minimal-mode.md), leaving `shortcut:` comments wherever you chose a simpler approach with a known limit. Traffic is about to triple, and you want to check which shortcuts need upgrading now.

1. You ask: *"Run `shortcut-debt` on this repo."*
2. The agent runs `git grep` across tracked files (skipping `node_modules/` and build output) and produces the grouped ledger:
   - `src/export/csv.py:42, in-memory CSV generation. ceiling: ~10k rows. upgrade: stream response when exports exceed 10k rows or 50MB.`
   - `src/cache/store.ts:18, single-process Map cache. ceiling: 1 app instance. upgrade: switch to Redis before horizontal scaling.`
   - `src/auth/rate_limit.go:73, fixed-window counter. no-trigger`
3. Summary: `3 markers, 1 with no trigger.`
4. You immediately spot that `store.ts` must move to Redis before scaling to multiple instances, and you add a proper upgrade trigger (or fix) for `rate_limit.go`.
