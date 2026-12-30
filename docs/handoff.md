# `handoff`

> **Skill definition:** [`skills/handoff/SKILL.md`](../skills/handoff/SKILL.md)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`)  
> **Model auto-invocation:** Disabled (`disable-model-invocation: true`) — invoke explicitly when ending or transferring a session.

---

## What does it do?

`handoff` compacts the current conversation into a **portable, timestamped handoff document** saved in the OS temporary directory (`$TMPDIR`, `/tmp`, or `%TEMP%`)—never polluting the repository workspace—so a fresh agent session can pick up the work cleanly.

Every handoff document:

- Starts with the **date and time written**, warning the next agent that every claim was true at that moment and any mutable state (branches, PRs, issues) must be re-verified before acting.
- Includes a **Suggested Skills** section naming the specific skills the next agent should invoke.
- **Avoids duplicating existing artifacts:** Links to specs, plans, ADRs, issues, commits, and diffs by path or URL instead of copy-pasting their contents.
- **Redacts sensitive data:** Strips API keys, passwords, tokens, and PII before writing.
- **Preserves compaction-critical state:** Captures active rules/constraints, rejected approaches (to prevent loops), and the exact next command or seam—recommended around ~70–80% context usage.
- **Accepts optional focus arguments** describing what the next session will be used for, tailoring the summary to that goal.

---

## How is it useful?

- **Clean context resets without losing momentum:** When a session grows long or noisy, you can start a fresh context window with only the distilled state, open decisions, and exact pointers needed to continue.
- **Prevents stale-state mistakes:** Timestamping and flagging mutable claims nudges the next agent to run `git status` / `gh pr view` / tests rather than trusting old memory.
- **Zero repo clutter:** Writing to the OS temp directory ensures temporary session notes never accidentally get committed.
- **Cross-agent portability:** Works whether you hand off to a fresh conversation in the same tool, a different directory, or another AI coding assistant.

---

## When to use it?

Use `handoff` when:

- A conversation is getting long and you want to continue in a fresh session without re-explaining everything.
- You are pausing work for the day or switching focus to a different branch/repo and want a crisp restart point.
- You want to pass context from a planning or investigation session to a separate implementation agent.

---

## Usage Scenario

**Situation:** You just spent an hour diagnosing a flaky integration test and designing the fix on branch `fix/flaky-auth-test`. The context window is heavy, so you want a fresh agent to implement and ship the fix.

1. You explicitly invoke `handoff` with the argument: *"Implement the agreed fix and open a PR."*
2. The agent writes `/tmp/handoff-flaky-auth-test-20261230-1650.md` containing:
   - Timestamp and reminder to verify branch/test state first.
   - Concise summary of the root cause discovered, links to the failing test and relevant commit/issue URLs (without pasting full diffs).
   - Redacted references to any env vars needed.
   - **Suggested skills:** `test-driven-dev`, `code-review`, `cpr`.
3. In your new conversation, you point the fresh agent to that temp file. It immediately verifies `git status`, reads only the linked artifacts, and starts implementing the fix with a completely clean context window.
