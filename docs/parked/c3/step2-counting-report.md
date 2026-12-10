# C3 step 2: counting diagnostic report (2026-12-04)

ADR-086 step 2 as a counting diagnostic only (`AL_C3_REACH`, al-vm `exec/reach.rs`). It changes no result. Steps 3
and 4 of ADR-086 are not started.

## Numbers

Clean -> flagged tests of stage 1 (`c3s1-measure/c2f-{v}.ids`), split by what their login marks did in the test. Second
count (tightening pass): the old "reach an assert" column is split by how and where the marked value reached.

| BC | clean -> flagged | (a) data | (b) jump, test or code under test | (c) jump, setup or library only | read-only | no counted use |
|---|---|---|---|---|---|---|
| 27 | 3587 | 67 | 969 | 20 | 2347 | 184 |
| 28 | 3583 | 66 | 966 | 20 | 2347 | 184 |
| 29 | 3780 | 80 | 1102 | 19 | 2395 | 184 |

- (a) + (b) + (c) equals the first count's "reach an assert" (1056 / 1052 / 1201); no test moved between the other
  columns. Between two runs of the same binary one test moved between (a) and (b) on BC 27 and one between (b) and
  (c) on BC 29; the table is the final binary's run. A fourth reach group, "only an operand of a user call whose callee raised", has 0 tests on all three.
- The marks of every c2f test are the two login ids (`allobjwithcaption-tabledata-columns`,
  `install-platform-tables-as-session`) on 3750 of 3780 (BC 29); the rest carry `install-platform-tables-as-session`,
  `package-data-dateformula-brackets` or the extension-order ids.
- The test's mark list the diagnostic prints equals its junit ids for every c2f test (0 mismatches on each version).

The 31 + 16 named tests, the same on all three versions:

| list | (a) data | (b) jump, test or code under test | (c) setup only | read-only | no counted use |
|---|---|---|---|---|---|
| 31 | 3 | 26 | 0 | 0 | 2 |
| 16 | 0 | 16 | 0 | 0 | 0 |

- The 2 with no counted use are the 2 that stage 1 already left clean: 60293
  `RetenPolAllowedTables_IsAllowedTable_UnregisteredTable_IsFalse` and 84840 `Item43_ModuleInfoVersions_DuringInstall`.
  Their flags are not among the c2f ids; they are listed here for completeness only.

### The 184 "no counted use": OnRun marks scoped after the per-test reset

Counted only, no behavior change. Per test the diagnostic prints its marks twice more: without the marks that only the
codeunit's OnRun left (`on_run_marks` minus the company-open marks, al-testrun `run.rs`) unless the test set them again
itself. Two bounds: "set again" counts only `assume` and marked uses (upper bound of what leaves), or also
`add_hit_bits` hand-backs (lower bound; these re-add what a take removed and can re-add OnRun's marks).

| BC | no counted use | leave the flagged list (upper / lower bound) | other c2f tests that leave |
|---|---|---|---|
| 27 | 184 | 184 / 184 | 0 |
| 28 | 184 | 184 / 184 | 0 |
| 29 | 184 | 184 / 184 | 0 |

- All 184 carry their login ids only through OnRun (`Cleanup.Initialize()` in the codeunit's OnRun, for example
  corpus:"Test Type System Contracts"/OnRun). No read-only or reach test leaves: each of them sets the ids again in the test (its
  own `Initialize` -> `Cleanup.Initialize`, corpus:"Test Record Delete"/Initialize).
- A real fix is a behavior change and is not applied. It would run the codeunit's OnRun as a marking scope (as install
  routines run under `al_builtins::assumptions::carrying`): its marks go onto the rows and globals it writes, not onto
  every test. The test start then drops `on_run_marks`. What it needs first: absence marks (ADR-086 step 4), because
  OnRun's `DeleteAll` leaves empty tables and a test that finds a table empty reads OnRun's work without a marked row;
  and marks on the codeunit globals and SingleInstance state OnRun sets. Without those it gives false clean passes, so
  it belongs to steps 3+4 (or the middle path below), not to a one-site change.

## No behavior change

- Junit of the diagnostic binary equals the stage-1 head junit (the branch before the WIP commit), test by test, status
  and assumption ids, over all suite files: BC 29 with `AL_C3_REACH` unset (31089 tests, 0 differ), BC 29 / 27 / 28
  with it set (31089 / 30707 / 30922 tests, 0 differ).
- Second count, same check against the first count's junit: BC 29 unset (31089, 0 differ), BC 29 / 27 / 28 set
  (31089 / 30707 / 30922, 0 differ). The new state (`ORIGIN` in al-builtins `assumptions.rs`, `ON_RUN` in al-testrun
  `c3_reach.rs`) is only written and read by the diagnostic; `start_test_unit` adds the same bits as before.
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

### Where it reaches (the second count)

- (a) data: the marked value is an operand of `TestField` / `FieldError`, of the instruction where an error began (an
  `Error` or a failing builtin; not a user call that only passes the error on), or decides a jump inside an Assert
  codeunit (object name `Assert` or `Library Assert`, and every routine it calls). The corpus uses codeunit 60021
  `Assert`; Microsoft's test libraries use `Library Assert`.
- (b) jump, test or code under test: a jump on a marked value in any other frame that is not setup or library code.
- (c) jump, setup or library only: the rule is the call stack. A frame is setup or library when its routine is named
  `Initialize`, its codeunit's name starts with `Library`, or it was started by such a frame (triggers and subscribers
  included). Not used: the object's app (the corpus tests and their fixtures share one app, so it does not separate)
  and OnRun (it runs before the per-test reset; its effect is the 184 above).
- Precedence: a test is (a) if any (a) event happened, else (b), else (c). An Assert called from setup counts as (a).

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
- Marks set before the test start reset (codeunit `OnRun`, codeunit-level setup): these are the 184 "no counted use";
  their scoped count is above.
- Site (second count): setup helpers not named `Initialize` (for example `CreateX`, `Setup`) count as (b), so (c) is a
  lower bound. (b) does not separate the test codeunit from the code under test.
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
   (corpus:"Test Record Delete"/Initialize) makes one Global Triggers setup take; its value decides nothing.
2. 60050 `Record_Insert_DuplicateKey_ReturnsFalse` (1, 0, 0, 0, 0): one use, no sink.
3. 60022 `TestPageControl_BoundToExtField_Get_ReturnsRecValue` (1, 0, 0, 0, 0): one use, no sink.
4. 52003 `SaveXml_ExplicitParentLinks_SelectRelatedRows` (2, 0, 0, 0, 0): two uses, no sink.
5. 60041 `GuardedImport_LeavingImportedRows_DoesNotBlockTheNextGuardedImport` (1, 0, 0, 0, 0): one use, no sink.
- Largest read-only codeunits: 88980 (133 tests), 60119 (49), 60135 (46), 60055 (38), 75134 (34).

No counted use:
1. 60153 `Boolean_AND_FalseLeftOperand_RightOperandIsStillEvaluated` (0, 0, 0, 0, 0): the codeunit's `OnRun` calls
   `Cleanup.Initialize()` (corpus:"Test Type System Contracts"/OnRun) before the first test; the flag is carried, not used.
2. 60161 `Abs_NegativeDecimal_ReturnsPositive`: same pattern, a pure language test.
3. 60162 `CalcDate_CM_ReturnsEndOfCurrentMonth`: same.
4. 60164 `Dictionary_Add_ExistingKey_Throws`: same.
5. 60185 `Exit_EarlyExit_SkipsRemainingCode`: same.

## Test state

- `cargo test --no-fail-fast -p al-vm -p al-builtins -p al-testrun`: green (45 test binaries), first and second count;
  al-vm again after the last edit. Second count: the al-test-cli tests below green again, `fn_length_ratchet` after the
  `reach::enter` call was shortened (it had grown `call_inner` past 250 lines).
- al-test-cli `--lib --bins` and `--test` demand_audit, dev_tooling, file_size_ratchet, fn_length_ratchet,
  os_access_ratchet, must_not_compile, platform_tables, workspace_cache_equality, outside_session_state: green.
- `outside_session_state`: the hand-off said it already failed on this branch for `CARRYING` / `HIT_SETS`. On this
  head those two are listed (al-vm `session_fields.rs`) and do not fail. It failed only for the diagnostic's new state
  (`MARKED_USES`, reach `ON` / `STATE`, c3_reach `ON`); now listed in `session_fields.rs` and
  `login_start/outside.rs`. `AL_C3_REACH` is named in the env scan list (`env_scan_tests.rs`).
- clippy: al-vm and al-builtins clean; al-testrun shows `result_large_err` only in `install.rs` and
  `baseline_roots.rs`, files this work does not touch.

## Data

Kept outside git (a session scratch folder): `on-{27,28,29}.log` (C3REACH lines), `groups.tsv`
(group per c2f and named test), `count.py`, `same.py`, `off-29*.xml`, `on-*.xml`. Second count (final binary): `on3-{27,28,29}.log`,
`groups2.tsv` (group, first-count group, counts, marks, the two scoped mark lists), `count2.py`, `on3-*.xml`, `off2-29*.xml`
(the binary before a no-op argument refactor, same junit), the binary `bin2`.

## Build-or-not for steps 3+4

Numbers are BC 29 (BC 27 / 28 in brackets). Leaving the flagged list is an upper bound: the diagnostic under-counts
the flows listed above, and every flow it misses is a false clean pass if a build trusts it.

1. **Build steps 3+4** (values carry marks, flag at the sink, precise implicit flow). At most 2579 of 3780 leave
   (2531 / 2531): read-only 2395 and no counted use 184. Precise implicit flow can release part of (b) + (c), at most
   1121 more (989 / 986), only where the jump decides nothing that reaches an output. This count does not measure
   that part: (b) does not separate the test's own checks from jumps in the code it calls. At least 80 (67 / 66) stay flagged as (a). Cost: the ADR-086 seam
   changes, every under-counted flow closed, the flag diff per step on three versions.
2. **Do not build; accept the flagged tests.** 3780 (3587 / 3583) stay clean -> flagged, counted as lost passes under
   the flag ratchet. No new risk, no work; the flagged list says nothing about which of them a measured probe needs.
3. **Middle path: step 3 with a coarse step 4.** Values carry marks; a marked value that decides any jump, or reaches
   `TestField`, `FieldError` or a raise, flags the thread as today (the rule this diagnostic counts). Same upper bound
   as option 1 for what leaves: 2579 (2531 / 2531); the 1201 (1056 / 1052) reach tests stay flagged. It skips the
   precise implicit-flow work, which could gain at most the 1121 (989 / 986) of option 1. It still needs the
   under-counted flows closed (`for` / `foreach`, Variant copies, `BaseGlobal` / `ExtGlobal`, row writes, handler
   answers, a trigger's `Rec`, value scopes) and absence marks for the OnRun case. A smaller first slice of it: the
   OnRun scoping alone, 184 on every version, with the absence-mark precondition above.
