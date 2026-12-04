# C3 step 2: counting diagnostic report (2026-12-04)

ADR-086 step 2 as a counting diagnostic only (`AL_C3_REACH`, al-vm `exec/reach.rs`). It changes no result. Steps 3
and 4 of ADR-086 are not started.

## Numbers

Clean -> flagged tests of stage 1 (`c3s1-measure/c2f-{v}.ids`), split by what their login marks did in the test:

| BC | clean -> flagged | reach an assert | read-only | no counted use |
|---|---|---|---|---|
| 27 | 3587 | 1056 | 2347 | 184 |
| 28 | 3583 | 1052 | 2347 | 184 |
| 29 | 3780 | 1201 | 2395 | 184 |

The 31 + 16 named tests, the same on all three versions:

| list | reach an assert | read-only | no counted use |
|---|---|---|---|
| 31 | 29 | 0 | 2 |
| 16 | 16 | 0 | 0 |

- The 2 with no counted use are the 2 that stage 1 already left clean: 60293
  `RetenPolAllowedTables_IsAllowedTable_UnregisteredTable_IsFalse` and 84840 `Item43_ModuleInfoVersions_DuringInstall`.
  Their flags are not among the c2f ids; they are listed here for completeness only.
- Which sink: on BC 29, 1170 of 1201 reach only through a conditional jump; 13 also through `TestField`/`FieldError`,
  17 also through a raise, 1 through a raise only.
- If read-only and no-use tests stayed clean, BC 29 would keep 1201 clean -> flagged instead of 3780.

## No behavior change

- Junit of the diagnostic binary equals the stage-1 head junit (the branch before the WIP commit), test by test, status
  and assumption ids, over all suite files: BC 29 with `AL_C3_REACH` unset (31089 tests, 0 differ), BC 29 / 27 / 28
  with it set (31089 / 30707 / 30922 tests, 0 differ).
- Fix in the WIP: two borrow errors in `Reach::finish` (targets taken out of the frame before they are applied).

## The assert rule

A marked value reaches an assert when, anywhere while the test runs:
1. it decides a conditional jump (`if`, `case`, `while`, `until`, short-circuit `and`/`or`; the
   `if not Equal(..) then Error(..)` of every Assert codeunit is one), or
2. it is an operand of `TestField` or `FieldError`, or
3. it is an operand of an instruction that raises (`Error`, a failing builtin, a call whose callee raised; also when
   `asserterror` catches it).

A use is a `marks_reach` that marks the thread (a marked row read, the login's WorkDate, a SingleInstance global, a
Global Triggers setup take). Read-only: at least one use, no sink. No counted use: the test carries the flag but no use
happened between its start and its end.

### What it over-counts
- A jump anywhere counts, not only in the test or in an Assert codeunit: a branch in library, trigger or runner-called
  code on a marked value counts as an assert even if the test never checks that value. The Y79 tests show thousands of
  branches per test; the 16 company tests show 53 per test, which looks like the company copy and open code, not the
  test's assert.
- Union at builtins: a builtin's result, receiver and every `var` argument take the union of all operands.
- Globals are per object and slot: every instance of a codeunit shares one bit.
- Frames started inside an op other than the called routine (triggers, subscribers) get every parameter set to the
  op's operand union.

### What it misses (under-counts)
- `for` loops and `foreach` over marked values; Variant copies (`StoreVariantCopy`); `BaseGlobal` / `ExtGlobal` places.
- Row writes of marked values: a row read back later has the bit only if the row marks carry it.
- Handler answers, and a table trigger's `Rec` (not a parameter).
- Marks set before the test start reset (codeunit `OnRun`, codeunit-level setup): these are the 184 "no counted use".
- Uses inside a value scope (`value_scope`): their marks go to the scope's values, not to the count.

## Samples (BC 29)

Tuples are `uses, outside, branch, check, raise` summed over the test's lines.

Reach an assert:
1. 50898 `Report_SaveAs_DependencyExtension_UsesOwnedDataItem` (8, 0, 7, 0, 0): 7 jumps on marked values.
2. 60051 `Record_ModifyAll_RunTriggerTrue_FiresTriggerPerRecord` (49, 0, 282, 0, 0): setup takes per record, the
   trigger loop branches on them.
3. 60293 `RetenPolAllowedTables_IsAllowedTable_BaseAppRegisteredChangeLogEntry_IsTrue` (1, 0, 1, 0, 0): one marked
   row read decides one jump (list 31).
4. 94700 `Y88_DateFormula_CalcDate` (6, 0, 181, 0, 1): jumps and one raise (list 31).
5. 68391 `ChangeCompany_KeepsFiltersKeyAndMarks_AndCopyDoesNotMoveTheTarget` (46, 0, 53, 0, 0): list 16; same
   counts as most company tests, see over-count.

Read-only:
1. 60052 `Record_DeleteAll_AllRecordsDeleted_TableIsEmpty` (1, 0, 0, 0, 0): `Initialize` -> `Cleanup.Initialize`
   (TestRecordDelete.al:216-219) makes one Global Triggers setup take; its value decides nothing.
2. 60050 `Record_Insert_DuplicateKey_ReturnsFalse` (1, 0, 0, 0, 0): one use, no sink.
3. 60022 `TestPageControl_BoundToExtField_Get_ReturnsRecValue` (1, 0, 0, 0, 0): one use, no sink.
4. 52003 `SaveXml_ExplicitParentLinks_SelectRelatedRows` (2, 0, 0, 0, 0): two uses, no sink.
5. 60041 `GuardedImport_LeavingImportedRows_DoesNotBlockTheNextGuardedImport` (1, 0, 0, 0, 0): one use, no sink.
- Largest read-only codeunits: 88980 (133 tests), 60119 (49), 60135 (46), 60055 (38), 75134 (34).

No counted use:
1. 60153 `Boolean_AND_FalseLeftOperand_RightOperandIsStillEvaluated` (0, 0, 0, 0, 0): the codeunit's `OnRun` calls
   `Cleanup.Initialize()` (TestTypeSystemContracts.al:6-9) before the first test; the flag is carried, not used.
2. 60161 `Abs_NegativeDecimal_ReturnsPositive`: same pattern, a pure language test.
3. 60162 `CalcDate_CM_ReturnsEndOfCurrentMonth`: same.
4. 60164 `Dictionary_Add_ExistingKey_Throws`: same.
5. 60185 `Exit_EarlyExit_SkipsRemainingCode`: same.

## Test state

- `cargo test --no-fail-fast -p al-vm -p al-builtins -p al-testrun`: green (45 test binaries).
- al-test-cli `--lib --bins` and `--test` demand_audit, dev_tooling, file_size_ratchet, fn_length_ratchet,
  os_access_ratchet, must_not_compile, platform_tables, workspace_cache_equality, outside_session_state: green.
- `outside_session_state`: the hand-off said it already failed on this branch for `CARRYING` / `HIT_SETS`. On this
  head those two are listed (al-vm `session_fields.rs`) and do not fail. It failed only for the diagnostic's new state
  (`MARKED_USES`, reach `ON` / `STATE`, c3_reach `ON`); now listed in `session_fields.rs` and
  `login_start/outside.rs`. `AL_C3_REACH` is named in the env scan list (`env_scan_tests.rs`).
- clippy: al-vm and al-builtins clean; al-testrun shows `result_large_err` only in `install.rs` and
  `baseline_roots.rs`, files this work does not touch.

## Data

`~/.cache/claude-tmp/claude-1000/s/698928507341/scratchpad/c3s2/`: `on-{27,28,29}.log` (C3REACH lines), `groups.tsv`
(group per c2f and named test), `count.py`, `same.py`, `off-29*.xml`, `on-*.xml`.
