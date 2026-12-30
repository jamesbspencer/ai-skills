# `test-driven-dev`

> **Skill definition:** [`skills/test-driven-dev/SKILL.md`](../skills/test-driven-dev/SKILL.md)  
> **Supporting files:** [`tests.md`](../skills/test-driven-dev/tests.md), [`mocking.md`](../skills/test-driven-dev/mocking.md)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`, renamed from `tdd`)

---

## What does it do?

`test-driven-dev` guides **strict vertical-slice Test-Driven Development (red → green)** focused on producing resilient, behavior-based tests at agreed public seams.

Before writing any test:
- Reads `GLOSSARY.md` (if present) and relevant ADRs so test names and vocabulary match the project's domain language.
- **Confirms seams with the user first:** Proposes the public boundaries (seams) under test—with a one-line note on what each catches and misses—and waits for agreement before writing a single test. Consults [`codebase-design`](./codebase-design.md) if the interface shape itself is in question.

During the loop, it actively guards against four classic TDD anti-patterns:

- **Implementation-coupled tests:** Mocking internals, testing private methods, or asserting through side channels (e.g., querying the DB instead of the public interface).
- **Tautological tests:** Recomputing the expected value the same way the implementation does (`expect(add(a, b)).toBe(a + b)`), instead of using an independent source of truth.
- **Mock drift:** Returning fake mock values that the real dependency would never emit.
- **Horizontal slicing:** Writing all tests in bulk before any implementation, instead of **vertical slices** (one test → one minimal implementation → repeat).

Core rules of the loop:
- **Red before green:** Watch the test fail first, then write only enough code to pass it.
- **One slice at a time:** One seam, one test, one minimal implementation per cycle.
- **No refactoring inside the red → green loop:** Refactoring happens later in the review stage ([`code-review`](./code-review.md)).

---

## How is it useful?

- **Tests that survive refactors:** Testing behavior through public seams instead of internal collaborators lets you reorganize implementation freely without rewriting brittle test suites.
- **Focuses effort where it matters:** Agreeing on seams up front directs testing toward critical paths and real invariants rather than chasing 100% coverage of trivial code.
- **Eliminates fake confidence:** Catching tautological assertions and mock drift ensures green tests actually prove the code works against real contracts.
- **Tight feedback for agents:** Vertical tracer-bullet cycles prevent agents from writing huge speculative test suites detached from how the code actually evolves.

---

## When to use it?

Use `test-driven-dev` when:

- Building a new feature or ticket test-first (especially tickets produced by [`plan`](./plan.md)).
- Fixing a bug with a regression test before applying the fix.
- The user mentions *"TDD"*, *"red-green-refactor"*, *"test-first"*, or asks for integration tests.

---

## Usage Scenario

**Situation:** You're implementing a discount coupon engine from an approved ticket with three rules: percentage off, minimum order subtotal, and single-use expiration.

1. You ask: *"Implement the coupon rules using `test-driven-dev`."*
2. The agent checks `GLOSSARY.md` and proposes a single seam: `applyCoupon(order, coupon, now)` (catches rule math, min-subtotal gating, and expiry; misses DB persistence concurrency, which belongs in the checkout integration test).
3. You confirm the seam.
4. **Slice 1 (Red → Green):** Writes one test `"applies 20% off when subtotal meets minimum"` using a hand-calculated literal (`100.00 → 80.00`), runs it to confirm red, writes minimal code to pass.
5. **Slice 2 (Red → Green):** Writes `"rejects coupon below minimum subtotal"`, watches it fail, adds the guard, watches it pass.
6. **Slice 3 (Red → Green):** Writes `"rejects expired coupon"`, watches it fail, adds the expiry check using injected `now`, watches it pass.
7. Leaves structural refactoring and anti-bloat review to [`code-review`](./code-review.md) after the slices are green.
