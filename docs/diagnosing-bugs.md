# `diagnosing-bugs`

> **Skill definition:** [`skills/diagnosing-bugs/SKILL.md`](../skills/diagnosing-bugs/SKILL.md)  
> **Supporting files:** [`scripts/hitl-loop.template.sh`](../skills/diagnosing-bugs/scripts/hitl-loop.template.sh)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`)

---

## What does it do?

`diagnosing-bugs` enforces a **disciplined, six-phase root-cause diagnosis loop** for hard bugs, flaky failures, and performance regressions.

1. **Build a Tight Red-Capable Feedback Loop:** Before guessing or theorizing, you construct a fast, deterministic, agent-runnable command that triggers the *exact* symptom and fails ("goes red"). It prioritizes: failing test → curl/HTTP script → CLI fixture diff → headless browser → trace replay → throwaway harness → property/fuzz loop → `git bisect` harness → differential loop → HITL bash script (`hitl-loop.template.sh`). For flaky bugs, it focuses on raising the reproduction rate until debuggable. It explicitly forbids hypothesizing until a red-capable command exists.
2. **Reproduce & Minimise:** Runs the loop to confirm it matches the user's exact failure mode, then cuts inputs, callers, config, and steps one at a time until every remaining element is load-bearing.
3. **Hypothesise (3–5 Ranked & Falsifiable):** Produces 3–5 ranked hypotheses, each stating a concrete prediction (*"If X is the cause, changing Y will make the bug disappear"*), and shares the list so domain knowledge can re-rank it immediately.
4. **Instrument:** Probes one variable at a time using a debugger/REPL or uniquely tagged logs (e.g., `[DEBUG-a4f2]`) for easy cleanup. For performance regressions, it switches to measurement-first (baseline timing/profiler/query plan, then bisect).
5. **Fix + Regression Test:** Turns the minimised repro into a failing test at the *correct seam* (or explicitly documents the lack of a seam as an architectural finding), applies the fix, verifies green, and re-runs the original un-minimised loop.
6. **Cleanup:** Confirms the original repro is gone, regression test passes, every `[DEBUG-...]` log is removed via `grep`, throwaway scripts are deleted, and the winning hypothesis is documented in the commit/PR message.

Throughout every phase, it enforces **secret redaction**—replacing credentials and auth headers with `<REDACTED>` in any shown output or captured artifact.

---

## How is it useful?

- **Stops premature guessing:** Jumping straight to reading code and forming theories burns time and often produces band-aid fixes for the wrong bug. Requiring a tight red-capable loop turns debugging into a systematic, repeatable process.
- **Shrinks flaky and complex bugs:** Minimising the repro reduces the search space dramatically and hands you a clean regression test for free.
- **Prevents leftover debug clutter:** Tagging temporary logs with a unique prefix guarantees complete cleanup before committing.
- **Protects secrets during triage:** Redacting tokens and auth headers by default keeps captured traces and terminal output safe to share in PRs and issues.

---

## When to use it?

Use `diagnosing-bugs` when:

- The user says "diagnose" or "debug this," or reports something broken, throwing, failing, or slow.
- A bug is intermittent, flaky, or only reproduces under specific timing or data conditions.
- A performance regression needs systematic baseline measurement rather than speculative optimization.
- Previous quick fixes failed or fixed a symptom instead of the root cause.

---

## Usage Scenario

**Situation:** Production logs show that ~2% of checkout requests intermittently fail with `DuplicateTransactionError`, and nobody can reproduce it locally.

1. You ask the agent to diagnose the failure using `diagnosing-bugs`.
2. **Phase 1:** Instead of skimming controllers, the agent builds a throwaway script that fires 50 concurrent checkout requests against a local test instance with seeded fixtures, raising the failure rate from 2% to ~40% in under 3 seconds.
3. **Phase 2:** It trims the scenario down until just 2 concurrent requests with the same `cartId` reliably trigger `DuplicateTransactionError`—every remaining element is load-bearing.
4. **Phase 3:** It presents 4 ranked, falsifiable hypotheses (e.g., #1 check-then-write race without a DB unique constraint, #2 retry middleware replaying before idempotency key commits, #3 stale cache read, #4 clock skew in token expiry).
5. **Phase 4:** You note the retry middleware was untouched; the agent adds tagged logs (`[DEBUG-7c1e]`) around the transaction boundary and confirms two requests both pass the pre-insert existence check before either commits.
6. **Phase 5 & 6:** It writes a concurrent integration regression test at the checkout seam, watches it fail, adds the missing unique constraint + conflict handling, confirms both the regression test and original 50-request stress loop pass, greps and removes all `[DEBUG-7c1e]` logs, and notes the winning hypothesis in the commit message.
