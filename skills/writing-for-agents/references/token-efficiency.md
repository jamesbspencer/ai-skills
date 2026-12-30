# Token Efficiency for Agent Instructions & Workflows

Disclosed reference for [`writing-for-agents`](../SKILL.md): how to lower **tokens-per-task** without degrading code quality, reliability, or safety.

## Core Metric: Tokens-per-Task

Optimize total tokens spent to finish a verified task, not tokens in a single turn. A clear, slightly longer prompt that succeeds in one turn beats a vague, clipped prompt that triggers three corrective loops.

## Triage Order

Apply optimizations from highest leverage to lowest:

1. **Measure first:** Check where context actually goes—always-loaded files (`AGENTS.md`, `CLAUDE.md`, skill `description` blocks), repeated full-file reads, noisy shell output, or multi-turn rework.
2. **Protect prompt-cache stability:** Keep static instruction prefixes byte-stable. Avoid dynamic timestamps, session IDs, or volatile counters at the top of always-loaded files.
3. **Slim always-loaded files:** Move branch-specific guidance behind crisp context pointers (`references/`, `docs/`). Keep universal gotchas and task-gated `<important if="...">` blocks (see [`refactoring-instructions.md`](./refactoring-instructions.md)).
4. **Constrain tool-output load:** Prefer targeted reads (`StartLine`/`EndLine`), filtered searches, and compact diffs over dumping full logs, lockfiles, or entire directories into context.
5. **Delegate noisy reading:** Push heavy investigation, broad scans, or multi-file reading to a fresh-context subagent and return only a concise cited summary plus file paths.
6. **Trim output prose:** Cut pleasantries, hedging, pre-action narration, and restated code. Preserve code blocks, commands, paths, and error messages verbatim.

## Hard Safety Boundary

Never prune safety guardrails, security checks, validation rules, error-handling requirements, or compliance constraints to save tokens. Revert immediately to full, unambiguous prose when flagging security risks, destructive/irreversible actions, or genuine ambiguity.

## Attribution

- Concepts adapted (original rewrite, not vendored verbatim) from [`bm629/agent-skills`](https://github.com/bm629/agent-skills) (`token-optimization/SKILL.md`) *(unpinned; verify license before verbatim vendoring)*.
