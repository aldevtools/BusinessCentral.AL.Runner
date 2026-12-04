# C3 step 3 (ADR-086 middle path): STOPPED on the numbers, 2026-12-04

Branch `fix-bump-install-user-login`, local only, WIP commit on top of f4c6ca20cf. No push, no PR.

## Built
- al-vm `exec/reach.rs`: the diagnostic became the mechanism. Marks are `HitSet` per register / global; uses inside
  AL routines are collected (al-builtins `assumptions::marks_reach` -> `REACHED`) and flag only at a sink: any
  conditional jump, `for` bounds, `foreach` collection, `TestField`/`FieldError`, raise operands, writes to
  BaseGlobal/ExtGlobal. Coarse implicit flow: frames started inside a non-call instruction get a context (its operands
  and uses); what they give back joins the instruction. Row writes store `ctx | operands | uses` (`set_write_marks`,
  read by `carried`). `flag` sets the thread also inside value scopes.
- OnRun keeps stage-1 behavior: `assumptions::every_use_flags` around before_on_run / OnRun / after_on_run (run.rs).
- Deleted: al-testrun `c3_reach.rs`, `AL_C3_REACH`, `MARKED_USES`/`ORIGIN`.
- Tests: al-vm `tests/language/login_marks_reach.rs` (red on f4c6ca20cf for read-only, green now; jump/for/raise/call/
  row cases). `install_hits.rs` Get1/Get2 now jump on the read (`if R.Get(..) then;`).
- ADR-086: section "Step 3 built as the middle path" with the counting numbers and why step 4 was not built.

## Measured (head vs main ed6eb36ca8 junits in c3s1-measure; data in scratchpad c3s3/, cmp.py, diff-{v}.txt)
| BC | clean->flagged | expected | in stage-1 c2f, not read-only | read-only still flagged | not in stage-1 c2f | lost |
|---|---|---|---|---|---|---|
| 27 | 1382 | ~1240 | 1240 (969+67+20+184) | 43 | 99 | 0 |
| 28 | 1464 | ~1240 | 1236 | 77 | 151 | 0 |
| 29 | 1601 | ~1385 | 1384 | 79 | 138 | 0 |
- Unexplained clean (stage-1 c2f, not read-only, clean on head): 0 / 0 / 1 (BC 29 72761
  P195_SaveAsXml_PreRenderingOrder; one use in object 8703 whose marks reach no sink here; diagnostic saw 30 jumps).

## Open (next agent)
1. Explain the 99/151/138 new flags (top: 70518, 69210, 70583, 60118). Suspects: `flag` inside value scopes now sets
   the thread (Global Triggers ask / held-login replay), row write marks, ctx frames. Decide per cause with the owner.
2. Explain the 43/77/79 read-only tests still flagged (same suspects).
3. P195 false clean on BC 29: trace where object 8703's use goes (a SingleInstance global read by name?).
4. Not run yet: the al-testrun and al-test-cli test binaries (outside_session_state, fn_length/file_size ratchets),
   clippy. al-builtins and al-vm were green before the last edits (OnRun scope, flag in scopes). Perf not measured:
   `step` now runs on every instruction (RefCell borrow, one TLS write per op, one Vec per call).
5. Neighbor app, self-check 1-11, probes-needed: not done (no PR this round).
