# `archify`

> **Skill definition:** [`skills/archify/SKILL.md`](../skills/archify/SKILL.md)  
> **Helper script:** [`skills/archify/scripts/check-archify.sh`](../skills/archify/scripts/check-archify.sh)  
> **Origin:** Thin wrapper delegating to [`tt-a1i/archify`](https://github.com/tt-a1i/archify) (Apache-2.0, pinned reference `e34325a` / `v3.5.0`).

---

## What does it do?

`archify` is a **thin wrapper skill** that connects your AI agent to an external [`tt-a1i/archify`](https://github.com/tt-a1i/archify) installation instead of vendoring the 29 MB Node.js engine inside `ai-skills`.

Through the external runtime, it supports:

- **10 interactive diagram types** rendered as standalone HTML (plus SVG, Excalidraw, and CLI-only `.pptx` exports): `architecture`, `workflow`, `sequence`, `dataflow`, `lifecycle`, `erd`, `class`, `tree`, `timeline`, `waterfall`.
- **Offline `Shift+E` Direct Edit** on generated HTML diagrams.
- **One-page Explainers** (default mode: **`offer`** — answer in text first and briefly offer an Explainer at most once per conversation for complex structured answers; generate only when asked or opted in).
- **Story decks & video** (requires Chromium/Chrome for WebM/MP4 export).
- **Code Analysis** for repository coupling/cycles/hotspots (on explicit request).

---

## Prerequisites & Setup

1. **Node.js ≥ 18** must be installed and available on `PATH`.
2. **External Archify checkout or install** (`v3.5.0` / commit `e34325a`):

   `archify` is opt-in and **not** installed automatically by bare `./install.sh`.

   ```bash
   # Option 1: Let install.sh link the skill and clone the external runtime
   # (verifies pinned commit SHA; destination defaults to ~/.local/share/archify, override with ARCHIFY_INSTALL_DIR)
   ./install.sh --with-archify archify
   ./install.sh --with-archify          # All skills including archify + runtime

   # Option 2: Clone manually, then link the skill explicitly
   git clone --depth 1 --branch v3.5.0 https://github.com/tt-a1i/archify "${HOME}/.local/share/archify"
   ./install.sh archify
   ```

   Alternatively, point to an existing checkout via `ARCHIFY_HOME=/path/to/archify` or `ARCHIFY_BIN=/path/to/archify/bin/archify.mjs`. (If you installed to a custom `ARCHIFY_INSTALL_DIR`, export `ARCHIFY_HOME` to the same path when running standalone `check-archify.sh`.)

3. **Verify:**

```bash
bash skills/archify/scripts/check-archify.sh
```

   - **Exit codes:** `0` ready, `1` Node.js missing / too old (< 18), `2` Archify CLI not found (or invalid explicit `ARCHIFY_BIN`), `3` unexpected control character in detected version/path.
   - **Key outputs:** `NODE_VERSION`, `ARCHIFY_BIN` (resolved absolute path), `ARCHIFY_ROOT` (when resolved to an `archify.mjs` checkout containing `SKILL.md`), `CHROMIUM_AVAILABLE` (`yes`/`no`), plus reminder lines `ARCHIFY_UPDATE_CHECK_DISABLED=1` and `ARCHIFY_UPDATE_NOTICE_DISABLED=1`.

> **Note:** The printed `ARCHIFY_UPDATE_*` lines are reminders only — the wrapper instructs agents to pass `ARCHIFY_UPDATE_CHECK_DISABLED=1` and `ARCHIFY_UPDATE_NOTICE_DISABLED=1` explicitly when invoking Archify so background update checks and embedded update notices stay disabled unless requested.

> **Optional:** Google Chrome or Chromium is only required for visual checks and WebM/MP4 video export; core HTML/SVG rendering works with Node.js alone.

---

## Explainer Modes

This wrapper preserves upstream's default **`offer`** policy:

| Mode | Behavior | Rule line |
|---|---|---|
| **`offer`** *(default)* | Text answer first; at most one brief offer per conversation for complex flows, diagnoses, comparisons, or reports | *(no rule line needed)* |
| `on-demand` | Never offer; generate only when explicitly requested | `[archify explainer: on-demand]` |
| `proactive` | Generate automatically for eligible complex answers | `[archify explainer: proactive]` |
| `always-on` | Add a compact page to each eligible reply with a conclusion | `[archify explainer: always-on]` |

---

## Boundaries with Other Skills

- **`archify` vs. `repo-audit`:** Use `archify` for interactive diagrams, Explainers, and Story decks. Use [`repo-audit`](./repo-audit.md) for whole-repo health, bloat, `shortcut:` debt, and shallow-module deepening reports (no Node.js required).
- **`archify` vs. `cpr`:** Use [`cpr`](./cpr.md) for commit, push, and PR workflows (supports both GitHub `gh` and Gitea `gt`). Upstream `archify-pr` is not wrapped here because it supports GitHub and GitLab only, not Gitea.
