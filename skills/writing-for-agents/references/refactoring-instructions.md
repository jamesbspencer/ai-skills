# Refactoring Instruction Files & Verifying Skills

Disclosed reference for [`writing-for-agents`](../SKILL.md): how to refactor existing `AGENTS.md` / `CLAUDE.md` files for higher rule adherence, and how to verify a skill actually changes agent behavior.

---

## Refactoring `AGENTS.md` / `CLAUDE.md`

Agents often treat root instruction files as advisory context that *"may or may not be relevant"*. Long, flat walls of rules cause models to skip task-specific constraints. Refactor in four passes:

### 1. Keep Foundational Context Unwrapped
Leave material that applies to **every** task in plain Markdown at the top:
- Project identity and primary stack.
- Canonical build/test/verification commands.
- High-level layout and hard repository constraints.

### 2. Strip Fluff & Linter Territory
Delete rules that dilute attention without changing outcomes:
- Formatting, naming, or style rules already enforced by linters, formatters, or typecheckers.
- Vague advice ("write clean code", "follow best practices") that fails the no-op test in `SKILL.md`.
- Restated config or directory dumps the agent can read in one command (keep only non-obvious gotchas).

### 3. Gate Task-Specific Rules with `<important if="...">`
Wrap domain- or workflow-specific instructions in explicit conditional blocks so the agent knows exactly *when* to evaluate them:

```xml
<important if="you are writing or modifying tests">
- Run `npm test -- --run` instead of watch mode.
- Reuse fixtures from `tests/fixtures/` rather than creating ad-hoc mocks.
</important>

<important if="you are editing database migrations">
- Never rewrite a committed migration; add a new forward migration.
</important>
```

Rules for `<important if>` blocks:
- One clear condition per block, phrased around the task the agent is performing.
- Put universal rules outside the block; never wrap the entire file.
- Keep each block short and actionable; push deep reference into a linked file.

### 4. Verify Cross-Links & Size
- Confirm every relative path and command still resolves.
- Keep root instruction files concise enough to stay legible alongside task context.

---

## Behavioral Verification for Skills (Red → Green)

When creating or materially editing a skill, verify it beats the model's default behavior instead of assuming prose equals compliance:

1. **Baseline (Red):** Run a realistic prompt (or subagent task) *without* the skill and note the exact failure mode, skipped step, or rationalization.
2. **Targeted Edit:** Add or sharpen the minimum instruction, leading word, or completion criterion that addresses the observed failure.
3. **Retest (Green):** Re-run the same prompt *with* the skill loaded. Confirm the agent follows the process without skipping the guarded step.
4. **Pressure Test:** Retry with mild time/shortcut pressure ("just ship it quickly", "skip the boilerplate"). If the agent rationalizes around a rule, tighten the completion criterion or add an explicit gate.
5. **Prune No-Ops:** Delete any sentence whose removal does not change the tested run.

---

## Attribution

- The `<important if="...">` refactoring pattern is adapted from [`humanlayer/skills` (`improve-claude-md`)](https://github.com/humanlayer/skills).
- The Red → Green behavioral verification loop is adapted from [`obra/superpowers` (`writing-skills`)](https://github.com/obra/superpowers).
