# C3 step 2 report (ADR-086, login slice): STOPPED on open seam questions, 2026-12-04

Branch `fix-bump-install-user-login`, base head 636b3a14a2 (local, not pushed). No code changed in step 2. No measurement
run: nothing to measure until the questions below are decided.

## Why it stopped

The task rule: "If the ADR leaves a design question open that changes a seam, stop and report it." To make a login mark
travel with the value and flag only at an assert, four questions must be decided first. Each changes a seam or the
meaning of a flag. ADR-086 does not decide them.

## Q1. What is an "assert" (the sink)?

- ADR-086 section 1 names "an assert's arguments" and "an `Error` text that ends the test". It does not define an assert.
- On a pass, an assert codeunit never reaches its `Error`: `if not Equal(a, b) then Error(..)` takes no branch. So the
  `Error` sink catches nothing on a pass. Only the call's arguments, or the condition, can carry the marks.
- The corpus uses its own codeunit: `codeunit 60021 Assert` (`corpus/tests/al-language/_fixtures/Assert.al:1`, 756
  declarations `Assert: Codeunit Assert`). Microsoft uses 130000/130002. Partner suites use their own helpers. A sink
  by codeunit id or name misses these. Each miss is a false clean pass (hard rule 3).
- Options:
  1. Sink = arguments of calls into a named assert codeunit. Simple. Misses partner helpers and hand-written
     `if X <> Y then Error(..)`: false clean passes.
  2. Sink = every condition decided by a marked value. Sound. Brings back the read rule for every `if` on a marked
     value, including runner decisions (Q2). Probably keeps most of the 3.6k-3.8k flags.
  3. Sink = a condition decided by a marked value whose arm can raise (static bit per branch from lowering: the arm
     holds `Error`, `TestField`, `FieldError`, a failing builtin or any call). Sound. Catches `Assert.AreEqual`
     (`if not Equal then Error`) without naming the codeunit. Drops conditions whose arms only assign.
- Recommendation: option 3. It is sound and does not depend on names. It needs a new IR fact (a seam change).

## Q2. Runner decisions on a marked value

- Global Triggers setup take (`globaltriggers.rs` `GlobalSetup::take`), held-login replay (`reads_again`) and
  SingleInstance-state reads decide whether AL code runs. The stage 1 trace puts most of the 3.6k-3.8k flags here.
- ADR-086 section 2: "Sites that decide a path without a value (an event order, a trigger that runs) keep marking the
  thread." That keeps these flags. Section 3 (implicit flow) would instead mark only what the raised trigger writes or
  raises. The two sections conflict for this site class.
- Recommendation: implicit flow. The subscriber body runs under the setup's marks. Values it writes and errors it raises
  carry them. No thread mark. An answer that enables no event carries nothing, as `take` does today. With Q1 option 3,
  a subscriber arm that can raise still marks the test.

## Q3. Where the value marks live, and who unions them

- ADR-086 "Seams it changes": a side word in the value cells, `Value` keeps its size. It does not place the word for the
  real cells: exec registers (ADR-034 register bytecode, `exec/mod.rs`), `Value::List(Rc<RefCell<ListVec>>)`,
  `Value::Dictionary(Rc<RefCell<Vec<(Value, Value)>>>)`, record fields inside `RecordState` (`value.rs:633`), globals,
  `var` arguments written back.
- It also says "every value-producing builtin must union its operands' marks". `Value::` appears in 814 files. A
  per-builtin union means touching most of them.
- Options:
  1. Per-builtin unions (ADR text). Large. A builtin that forgets drops a mark: a false clean pass.
  2. One owner module in al-vm, at the call dispatch: the result and every `var` argument get the union of all argument
     marks. Over-approximates, so it is sound. No al-builtins signature change.
- Recommendation: a parallel marks array next to the register file, a marks slot per element in `ListVec`, dictionary
  entries and `RecordState` fields, and option 2 for builtins. This is still a seam change to the value cells.

## Q4. Which ADR step is "step 2"?

- ADR-086 migration step 2: add the side word and the union, with no behavior change; thread marks still decide. A
  counting diagnostic reports, per test, the ids a value-mark run would give.
- The task goal is a behavior change: flag only at the sink. That is ADR steps 3 and 4 for the slice.
- Step 3 without step 4 (implicit flow) gives false clean passes. Example: `if WorkDate <> D then Error(..)` passes,
  and no marked value reaches an argument.
- Recommendation: build ADR step 2 as written first (side word, union, counting diagnostic, thread marks decide). It
  measures read versus sink on BC 27, 28 and 29 without a false clean pass. Then decide whether steps 3 and 4 pay off.

## Size and cost

- Any answer needs taint flow through the interpreter: registers, collections, record fields, calls, returns, globals,
  row writes and reads. That is several sessions, not one.
- ADR-086 "Cost": a perf measurement against the ADR-016 budgets before acceptance is still open.

## State of the branch

- Unchanged from 636b3a14a2 apart from this file. Stage 1 numbers stand (`stage1-report.md`).
- `.worktrees/flagdiff-main` not rebuilt (no measurement to run).
