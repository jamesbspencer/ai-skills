# Issue Triage (Phase 0 / Intake Mode)

Disclosed intake mode for [`plan`](../SKILL.md). Turn raw, ambiguous bug reports or requests into verified, deduplicated, prioritized issues that are ready for [`diagnosing-bugs`](../../diagnosing-bugs/SKILL.md), `plan` (Phase 1–3), or [`test-driven-dev`](../../test-driven-dev/SKILL.md).

## 1. Detect Tracker & Gather Context

Identify where issues live from `git remote -v` or user input:
- **GitHub:** `gh` CLI (`gh issue list`, `gh issue view <n>`)
- **Gitea:** `gt` CLI (`gitea-cli` v2.x; see [`gitea`](../../gitea/SKILL.md) and run `gt issue --help` for exact flags)
- **Local:** Markdown files under `.scratch/` or the path the user provides

Read the incoming issue(s) and check recent/open issues for duplicates or closely related threads.

## 2. Verify Against the Codebase

For each issue, do lightweight read-only investigation before labeling:
- **Bug reports:** Check the referenced code path and try to reproduce (or confirm from code/logs). Note exact file paths, line numbers, and whether it looks like a regression.
- **Feature requests:** Check if the capability already exists, conflicts with repo scope (`README.md`, `AGENTS.md`), or overlaps with an open spec/PR.
- **Insufficient info:** List the *minimum* concrete questions needed to reproduce or decide scope—avoid turning triage into a full design interview (use [grilling.md](./grilling.md) / `plan` Phase 1 if the user wants to design a new feature).

## 3. Classify & Recommend Disposition

Assign one **disposition**, one **type**, and one **priority** (mapping to the repo's existing labels where present):

| Disposition | Meaning | Next Step |
|---|---|---|
| **Accept (`ready-for-agent`)** | Clear, reproducible, bounded scope | Ready for `test-driven-dev` or `diagnosing-bugs` |
| **Needs planning** | Valid request, but ambiguous or multi-slice | Hand off to [`plan`](../SKILL.md) Phases 1–3 |
| **Needs info** | Missing repro steps, version, logs, or expected behavior | Post concise questions and wait |
| **Duplicate** | Matches an existing open issue/PR | Link canonical issue and suggest closing |
| **Won't fix / Out of scope** | Conflicts with goals or already handled | Explain briefly with evidence |

Priority guide:
- `P0` / critical: security vulnerability, data loss, outage, broken main branch.
- `P1` / high: broken core workflow with no clean workaround.
- `P2` / medium: non-blocking bug, rough edge, or targeted improvement.
- `P3` / low: minor polish, nice-to-have, or speculative enhancement.

## 4. Present Before Mutating Remote Issues

Show a concise triage table (or single-issue summary) to the user before creating, closing, commenting on, or relabeling remote issues:

```markdown
| # | Title | Type | Priority | Disposition | Notes / Evidence |
|---|---|---|---|---|---|
```

Once approved, apply updates via `gh` / `gt` (or local Markdown) and report the updated issue links and recommended next action.

## Completion Criteria

- Duplicate check and codebase verification performed for every triaged item.
- Each item has a clear type, priority, disposition, and evidence pointer (file path, repro result, or duplicate link).
- Remote mutations (labels, comments, closures) applied only with user approval.

## Attribution

Inspired by [`mattpocock/skills`](https://github.com/mattpocock/skills) (`skills/engineering/triage`). See [`THIRD_PARTY_NOTICES.md`](../../../THIRD_PARTY_NOTICES.md).
