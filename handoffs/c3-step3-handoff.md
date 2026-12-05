# C3 step 3 (ADR-086 middle path): two mechanism fixes, counts within 5 %, 2026-12-05

Branch `fix-bump-install-user-login`, local only. No push, no PR (owner: supervisor sees the numbers first).

## Numbers (corpus + side suites; main = ed6eb36ca8, stage 1 = f4c6ca20cf, fix = this commit's code)

| BC | clean->flagged | expected | stage-1 reach | stage-1 none (OnRun) | stage-1 read-only still flagged | new (not in stage 1) | expected but clean | lost |
|---|---|---|---|---|---|---|---|---|
| 27 | 1279 (was 1382) | 1239 | 1052 | 184 | 43 | 0 (was 99) | 3 | 0 |
| 28 | 1275 (was 1464) | 1236 | 1049 | 184 | 42 | 0 (was 151) | 3 | 0 |
| 29 | 1423 (was 1601) | 1385 | 1197 | 184 | 42 | 0 (was 138) | 4 | 0 |

Off expected: +3.2 % / +3.2 % / +2.7 %. The same counts with 1 and 4 test threads on BC 29.

## Causes found and fixed (red/green in al-vm `tests/language/login_marks_reach.rs`)
1. **Global marks keyed per object, not per instance** (`exec/reach.rs`). A marked global of one instance flagged
   every other instance of the object, also in a later codeunit's session (company open ran before `start_test`
   cleared the map). Result depended on test order and thread count. Fix: key by instance address, with a weak handle
   per instance so the address is not reused. Test `a_marked_global_of_another_instance_flags_nothing`.
2. **`assumptions::flag` set the thread inside a value scope.** A jump in the login (company open) flagged the
   thread; `run.rs` then took it as company-open marks for every test. Fix: inside a scope the scope gets the marks
   (as uses already did). Test `a_jump_inside_a_value_scope_marks_the_scope_not_the_test`.
   Causes 1+2 removed all "new" flags and most read-only ones (BC 29 trace: 95/95 new came from company-open marks).

## Still open (the exact next step)
- **27 of the 42 read-only = OnRun** (`or=true`): OnRun keeps stage-1 behavior (`every_use_flags`) by design; the
  ~1385 expectation wrongly removed them. Corrected expectation is about 1266 / 1263 / 1412.
- **15 read-only (BC 29) = real sinks the step-2 diagnostic missed**: `foreach` on a marked collection
  (1410:Take, 1375:Joined, 1346:Dump), character loops in `Scrub`/`ReplaceBetween` on marked text, `IsSaaS`, assert
  jumps. Legit under the middle-path rule.
- **3 expected but clean, 79100/79104/79105 (`*_FromBlank_*`)**: the marks now reach the take of a Global
  Triggers setup during `DeleteAll` on an empty table (`GlobalSetup::take`, then `DeleteAll` inner, no sink). Before
  the fixes, the flag came from a jump inside the ask scope. Next step: trace whether a later Insert takes the cached
  setup and runs a subscriber jump, and confirm the clean result is right.
- **P195 (72761, BC 29), expected but clean**: the use happens while `Report.SaveAs` renders (after OnPostReport).
  Its marks go onto `OutStr`, not onto the TempBlob behind it. The test result does not depend on the value
  (`Length > 0`). The gap is real, though: stream-to-blob aliasing is not followed.
- **Not run**: the al-vm, al-testrun and al-test-cli test binaries (stopped at the token cap; al-builtins passed,
  1682 passed / 0 failed; the al-vm `login_marks_reach` tests pass), clippy, the per-instruction `step` cost (plan:
  `perf stat -e instructions:u` with main-bin vs fix2-bin on `--codeunit 80045`, the slowest codeunit). Neighbor app
  and self-check 1-11 not done.

## Owner questions
1. **Global Triggers "answer enables none" rule** (stage 1, `globaltriggers.rs` `take`): the ask's marks are dropped
   when no event is enabled, even when a marked value decided that answer. This is an absence case (ADR-086 step 4,
   not built). Recommendation: keep it for step 3 and list it as a known gap in ADR-086.
2. **Stream/Blob aliasing** (P195): marks on an OutStream/InStream do not reach the Blob or TempBlob it is bound to.
   Recommendation: add it as one transfer in step 3 before the PR. It is a missed flow, not a semantic question.

## Paths
- Scratch: `~/.cache/claude-tmp/claude-1000/s/494079203368/scratchpad/c3s3b/` (this scratchpad may be cleared;
  copy out what you need): `{main,s1,head,fix1}-{27,28,29}*.xml`, `s1-*.log` (C3REACH lines), `cmp.py` (usage:
  `python3 -I cmp.py 29 fix1`), `cls-fix1-*.txt` (per-test class), `tr1-29.log` (single-thread trace), `red-tests.txt`,
  `red-scope.txt`, `run.sh`. Binaries: `main-bin`, `s1-bin`, `fix1-bin`.
- Worktrees: `.worktrees/c3s3-main` (ed6eb36ca8), `.worktrees/c3s3-stage1` (f4c6ca20cf), both detached with release
  builds. Delete them when done.
