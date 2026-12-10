# ADR-086: Values carry the assumption ids of the reads they come from

- Status: Accepted (owner, 2026-12-04). Staged rollout: stage 1 = the login slice (WorkDate, the SingleInstance
  globals and the Global Triggers setup cache the login leaves); every other site keeps thread marks until its stage.
- Date: 2026-12-04

## Context

A flagged pass is a pass that went through an assumption entry (CLAUDE.md hard rule 3; ADR-081). The runner marks a test
with every id whose code path ran while the test ran (al-builtins `assumptions.rs`, `assume`, the thread's hit bits).
Install code runs before any test, so its hits do not reach a test that way. The rows it leaves are the carrier.

Three granularities have been tried or approved for that carrier:

1. **Table marks** (branch `fix-bump-install-user-login`, first round). Every table that install code wrote after a hit
   carries the id. Any test that touches the table gets it. On BC 27, 28 and 29 alike: 71 clean passes became flagged.
2. **Table marks after the hit, per routine** (same branch, WIP commit f57f6a6513). 57 clean passes become flagged. A
   classification of the 57 on BC 29: 31 rest on the assumed rows (REAL), 26 do not (NOT-REAL). Of the 26, 10 read their
   own rows in a table where Microsoft's installers wrote other rows after an AllObj read (table granularity). 16 insert
   or copy a company. System Application's Company insert subscriber then Gets the per-database "Upgrade Tags" rows,
   which install code wrote after its AllObj read. Those rows hold constants: tag names from code.
3. **Row marks** (owner, 2026-12-04, option 1; plan `docs/parked/c3/c3-row-marks-plan.md`). A row written after the hit
   carries the id. A read that returns, counts or meets that row adds it. Predicted: 49 of the 57 stay flagged. Seven of
   the table-granularity 10 drop. The 16 stay, because the subscriber's Get returns a marked row. One REAL row is lost: a
   Get that finds no row carries nothing (60293 `RetenPolAllowedTables_IsAllowedTable_UnregisteredTable_IsFalse`).

Row marks still over-flag. The 16 subscriber tests read a marked row, but no value of it reaches anything the test
asserts. ADR-080 already says that an unmeasured value is refused only at its observable use, not at its read. That rule
covers refusals. Flags do not follow it yet. This ADR applies the same rule to flags.

## Decision

### 1. The rule

A value carries the set of assumption ids of the reads it comes from (its **marks**). A test is flagged with an id only
when a value that carries it reaches an **observable output**. A read alone does not flag.

Observable outputs are those of ADR-080 section 2, plus the results the runner judges a test by: an assert's arguments,
an `Error` text that ends the test, a value an `asserterror` compares, a handler's answer, and database state the test
reads back (that read is a read of a marked row and starts again at this rule). Control flow counts: a condition decided
by a marked value marks every value computed under it (section 3).

### 2. Sources

- **Rows.** A row written while marks are carried (install code after a hit, or any code that holds a marked value)
  stores the marks per field: a field's marks are those of the value written into it. Row marks (Context, item 3)
  are the special case where every field gets the row's marks.
- **Assumed reads.** Every `assume(id)` site that hands a value to AL code marks that value instead of the thread. Sites
  that decide a path without a value (an event order, a trigger that runs) keep marking the thread, as today. A thread
  mark is a mark on every value computed after it (section 3), so the current behavior is the upper bound and stays
  correct for every site not yet converted.
- **Absence.** A read that finds no row, in a table where marked code inserted or deleted rows, gives its result
  (`false`, 0, an empty record) the marks of that code. This closes the gap row marks leave (60293 above).

### 3. Transfers

- Assignment, parameter passing, return, record field copy, `TransferFields`, `Copy`, List and Dictionary values, text
  building and arithmetic: the result carries the union of its operands' marks.
- Control flow: inside a branch, loop body or `case` arm decided by a marked value, every value written and every row
  written carries those marks too (implicit flow). The same holds for an error raised under such a condition.
- Writes: a row stores the marks of the values written into each field. The row's key carries the key fields' marks; a
  read that finds or misses that key gets them.
- Copies of the store (commit, rollback, snapshot, company copy and rename, export, freeze, baseline bytes, login
  image) keep the marks with the rows, as row marks do.

### 4. Where the runner flags

The test's outcome is computed from observable outputs. The runner unions the marks of every value that reached one,
plus the thread marks (section 2). That union is the test's id set. The flag ratchet, the gate and `probes-needed.md`
read it as they read the hit bits today.

## Seams it changes

- **`Value`** (al-builtins `value.rs:142`). Each value needs a marks slot. The plan: no new variant. A side word in the
  value cells that hold AL values (variables, record fields, List and Dictionary slots, stack slots): a `HitSet` (`u32`,
  0 = none) from an interned table, as row marks introduce. `Value` itself stays the same size. This changes the
  interpreter's value cells and every builtin that builds a result from operands. That is a seam change.
- **The store** (al-data `Store` trait, `MemStore`, `Stored`, `ExportedTable`, `FrozenStore`). Row marks add one
  `HitSet` per row. This ADR makes it one per field (or per row plus a sparse per-field override). `insert`, `modify` and
  `rename` take the marks of the written values. `get`, `next`, `count` and `exists` return the marks of what they
  found or missed. The trait's result types change. ADR-003 is amended.
- **The assumption registry** (al-builtins `assumptions.rs`). `assume` stays for path assumptions. A new
  `assumed_value(id, v)` marks a value. Each entry states which of the two it is. A value entry's text names the value
  it marks. `docs/probes-needed.md` shows the kind.

## Cost

- Memory. One `u32` per value cell and per stored field when the side word is per field. Per million stored fields that is 4 MB; the
  real baseline size must be measured before acceptance. A sparse per-row override map costs
  near nothing when, as today, few rows are marked. Row marks alone cost 4 bytes per row (padded to 8).
- Speed. Every binary operation, assignment and field copy unions two `u32` sets. That is a branch on "both zero" in
  the common case, plus an interner lookup when either side is set. Not measured yet. It must be
  measured against the perf budgets (ADR-016) before acceptance, and must not raise one (perf-limit rule).
- Complexity. Implicit flow (section 3) needs a marks stack per frame, pushed at each branch on a marked condition. That
  is new interpreter state.

## Alternatives

1. **Table marks.** Simplest, sound for absence reads, but flags 26 of 57 tests that do not depend on the rows.
   Rejected: it makes the flag count useless as a measure of what rests on assumptions.
2. **Row marks** (approved for the current bump, plan `c3-row-marks-plan.md`). Small change, no seam change beyond a
   hidden field in `Stored`. Still flags the 16 subscriber tests. It loses absence reads (one REAL row on BC 29). This ADR
   builds on it: row marks become the default per-field marks of a row.
3. **Accept the upper bound.** Keep table or row marks and treat their flags as true. Rejected as the end state: a flag
   that a probe cannot remove (the 16 rest on constants, no probe changes them) never leaves the ratchet.
4. **Static proof per test** (which rows' values reach an assert, from the IR). Rejected: dynamic dispatch, events and
   RecordRef make it either unsound or refuse most tests.

## Migration

1. Land row marks (alternative 2) with the current bump. That gives the store side and the interned `HitSet`.
2. Add the value side word and the union in the interpreter behind no behavior change: thread marks still decide.
   A counting diagnostic reports, per test, the ids a value-mark run would give against the thread-mark run.
3. Convert the store reads: a read gives values the row's marks instead of marking the thread. Measure the flag diff on
   BC 27, 28 and 29. Expected: the 16 subscriber tests drop. Every difference is classified as in C3.
4. Add absence marks (section 2) and implicit flow (section 3). Measure again. The 60293 absence read must be flagged.
5. Convert `assume` sites that hand a value to AL code, one area at a time, each with its flag diff. Sites not converted
   keep thread marks (the upper bound).
6. The flag ratchet takes the new id sets through the one-time rename map rule (owner, 2026-12-03): a pass may only lose
   ids, never gain one. Step 3 is the one exception (owner, 2026-12-05, one-time, like ADR-083): its measured clean ->
   flagged lists are accepted within 5% of the expectation per BC version, with no lost pass.

### Step 3 built as the middle path (owner, 2026-12-04, through the supervisor)

The counting diagnostic of step 2 (`docs/parked/c3/step2-counting-report.md`) split the tests that stage 1 turned from
clean to flagged by what their login marks did:

| BC | clean -> flagged (stage 1) | data reaches an assert | jump in the test or code under test + in setup or library | read-only | OnRun only |
|---|---|---|---|---|---|
| 27 | 3587 | 67 | 969 + 20 | 2347 | 184 |
| 28 | 3583 | 66 | 966 + 20 | 2347 | 184 |
| 29 | 3780 | 80 | 1102 + 19 | 2395 | 184 |

The owner chose the middle path: step 3 with a coarse step 4.

- Values carry their marks up to the sink (al-vm `exec/reach.rs`; the diagnostic became the mechanism and is gone). A
  test is flagged with a value's marks only where the value decides a conditional jump anywhere (no exception for setup
  or library code), is an operand of `TestField` or `FieldError` or of an instruction that raises, or is written where
  the module does not follow it (a base or extension global). An operand that decides whether an instruction raises
  flags also when it did not raise: a divisor, a text fitted to a Text or Code length (a conversion, a record field
  store, `Validate`, `FieldRef.Value`), the operands of a statement-form `Get`, `Find*`, `Insert`, `Modify`, `Delete`,
  `Rename`, `Evaluate`, `Run`, `SelectToken` or `ReadFrom`. A value that is only read flags nothing.
- A user call hands each argument's marks to the parameter at its position; an event raise hands each subscriber the
  publisher arguments its parameters match by name, and what the subscribers give back joins the raise. An array
  index's marks join the element's, an interface call's result carries its receiver's, and a global keeps its marks as
  long as its instance lives, also into the next test. Each test is its own unit: the test runner's routines that
  run every test of the codeunit (its `Codeunit.Run`) neither hand their marks to a test, its runner steps and its
  method, nor take what those give back. A panic that unwinds past a routine ends it.
- Implicit flow is coarse: a routine that starts inside a marked instruction other than a user call (a trigger, a
  subscriber, a handler) runs with those marks on every value it reads, so any jump in it flags. A row written under
  marked operands stores them (row marks), so a later read is a use again.
- Uses outside every routine, in install code and in value scopes, and the marks the codeunit's OnRun left, flag as in
  stage 1. Absence marks and OnRun scoping are a later slice.
- A buffer that several variables share carries the marks of its content (owner, 2026-12-05 for the Blob; review
  round 1 for the rest): a Blob and its streams, a record buffer that `Record`, `RecordRef`, `FieldRef` and `KeyRef`
  share, a List, a Dictionary, an array, a Json value, a .NET object. One resolver (`exec/reach/cells.rs` `cell_of`)
  maps a value to its buffer. A builtin or .NET call reads the buffer marks of every operand. It writes its marks into
  the buffers of its receiver, of the `var` arguments it writes, and of every value it takes by value that holds one:
  a Blob and its streams, a List, a Dictionary, a Json value, a .NET object, a RecordRef, an array (`CompressArray` and
  `HttpHeaders.GetValues` write the caller's array in place) and a record (a builtin gets the caller's record, not a
  copy: `RecordRef.SetTable` writes it, and so does the lookup row `Page.RunModal(Id, Rec)` hands back,
  corpus:"LT Page RunModal Rec Close"/P174_NonTemp_StartA_HandlerGoToKeyCThenOk). No list of writers decides this: every such argument joins. Only a
  source the runtime only reads stays as it was: the source of `TransferFields`, `CopyFilters`, `CopyArray` and a
  record's `Copy`, and the record of `RecordRef.GetTable`, which copies it and leaves it alone
  (corpus:"Test RecordRef GetSetTable"/RecordRef_GetTable_FieldValuesAreDefault_NoCopyFromBuffer, corpus:"Test RecordRef GetSetTable"/RecordRef_GetTable_RecordGetByPk_LoadsData). An assignment or move reads the source's
  buffer marks. An OutStream write, an InStream read, `CopyStream`, a Blob assignment, a stored row and a
  TempBlob-style holder are one transfer.
- Every write joins (review round 4, supervisor decision 2026-12-06): a variable, a buffer and a row keep the marks
  they had and take the new ones, whole writes included. A write that keeps part of its target must not drop that
  part's marks, and AL's whole writes keep parts:
  - a record's `:=`, and every other write of another record's fields (`RecordRef.SetTable`, `Page.GetRecord`,
    `Page.SetSelectionFilter`), copies the fields; the target keeps its filters, key and marks
    (corpus:"LT P69 Proc Result Field"/RnBareExit);
  - `Clear` keeps the loaded fields and a temporary record's rows (corpus:"PA Misc Contracts":
    1259-1285, corpus:"Probe Type Forms"/Clear_TemporaryRecordWithRows_ThenCount);
  - `Copy` keeps the target's company and SecurityFiltering (record/TestChangeCompanyFiltersCopyDeleteContracts.al:
    124-126, corpus:"LT AC Attributes"/PX_Attr_SecurityFiltering_ClearAndAssign).

  So no write resets marks, `Clear` and `Copy` included, and a scalar variable joins too (one rule, no list of
  writers). Only the register of an instruction's result, above the routine's variables, takes its marks alone: it
  holds a new value. A variable that took a marked value and later a constant stays marked (a false flag, allowed).
- Expected: the read-only column leaves the flagged list (2347 / 2347 / 2395); the other columns stay flagged.
- Measured (2026-12-05, against main): 1279 / 1275 / 1466 tests turned from clean to flagged on BC 27 / 28 / 29 at
  the first head, none lost, against 1239 / 1236 / 1385 from the columns above. After the review fixes (the same
  measurement at the round-3 head): 1278 / 1274 / 1465, none lost; 10 more tests flagged per version (the owner's
  exception, step 6; `docs/parked/c3/flag-ratchet/`) and 11 fewer (each test is its own unit). Measured directly
  against main 89cbe18aec, the round-3 head gives 1299 / 1295 / 1486 (the subtraction above assumed a main that
  already served the Relation tests before those 11). With every write joining (round 4): 1305 / 1301 / 1495, none
  lost, the NP suite 0 clean -> flagged and 0 lost; owner limit 1343 / 1339 / 1539. The 6 / 6 / 9 more than the
  round-3 head (`docs/parked/c3/flag-ratchet/bc*-writes-join-clean-to-flagged.txt`) are one false flag by design: a
  test codeunit's global Probe Observer or SingleInstance log keeps an earlier test's marks through its reset
  (`Pairs := ''`, `Clear(Ignored)`, `Calls := ''`), and the next test's checks jump on it. The rest of the first
  head's count: read-only tests that still reach a real sink
  (43 / 42 / 84; for example an Assert, a `foreach` over a marked list, a character loop), and on BC 29 the report
  dataset tests that assert the dataset text (corpus:"BD Region Tests" and others). Their source is the Company Information
  row: Company-Initialize `InitSetupTables` writes it in install code after reads of
  `allobjwithcaption-tabledata-columns` and `install-platform-tables-as-session`, so the row carries both ids. The
  BC 29 dataset header reads that row (corpus:"W3 Dataset Probe"/Header_CompanyInformation_NameAndAddress), the header text goes through the report's
  stream and Blob into the text the test checks, and the check's jumps flag. BC 27 and 28 have no company block in
  the header, and those tests discard the dataset there.

Known gap (owner, 2026-12-05): a Global Triggers setup answer that enables no trigger drops its marks
(`globaltriggers.rs` `take`), so a marked login that only decides "no global trigger here" leaves no mark on the run.
Example: 79100 `CodeKey_FromBlank_NoRelatedRow` asks the setup of every RBK table in `Runner.DeleteAllRows`. Every ask
carries login marks; all of them but one answer all-false and are dropped, so the test stays clean. Step 3 keeps this
gap; a later slice gives the all-false answer its marks as an absence mark.

Step 4 (precise implicit flow: mark only what a branch on a marked value computes, instead of flagging at the branch)
was not built. It could release at most part of the jump column (989 / 986 / 1121), only where the jump decides nothing
that reaches an output, and the count cannot say how much: it does not separate the test's own checks from jumps in the
code it calls. It needs a marks stack per frame and every flow closed precisely, at the full seam cost of this ADR. The
read-only column, the bulk of the over-flagging, leaves without it.

Effects the marks do not follow (owner, 2026-12-07, after review round 1 of the writes-join redesign). The marks follow
a fixed set of carriers: variables, globals, shared buffers, rows. A builtin that changes anything else (WorkDate, the
random seed, IsolatedStorage, a number sequence, the collected errors, a file, a page, the rows a `DeleteAll` removes)
leaves the value where a later read is clean. Two parts close this:

- One list of the builtins whose every effect is a carrier (`exec/reach/tracked.rs` `tracked`), and one resolver from a
  value to the buffers that hold what it shows (`exec/reach/cells.rs` `cells_of`: a Json or Xml node and every node
  above it, a header list and its owner).
- A value marked with `install-user-login-other-company` that is an operand of a builtin off the list or of a .NET
  call, that such an instruction used while it ran, or that is written to a base or extension global, refuses the test
  (`Signal::Unsupported`) when the test itself read a row that the assumed install code wrote. Main refuses that
  install code and does not run a test that touches its tables, so this refusal takes no test main runs. This is the
  owner-approved exception to "no interim refusal": it stops the false clean passes the review named.
- A test that got the marked value another way (a global or a row that an earlier test wrote) is a test main runs. It
  is not refused: it is flagged with `install-user-login-other-company` and runs on, and the tests after it run as
  after a test refused while it ran (`ran-after-refused-step`), because what it left is not followed
  (`exec/reach/leak.rs` `unfollowed`, review round 1 of PR 10360, H1). Such a pass gains the id (owner, 2026-12-07:
  the flag ratchet exception of that PR lists the tests).
- The same two rules hold for a builtin off the list, a .NET call and a write to a base or extension global that
  run after a value marked with `install-user-login-other-company` decided the test's course: a conditional jump, a
  `TestField` or `FieldError`, an instruction that raises or may raise (`exec/reach.rs` `Reach::decided`, review
  round 2 of PR 10360, W3). Whether the effect ran depended on the marked value, and what it leaves (the work date a
  `WorkDate(..)` under a marked `if` set) carries no mark. Every such effect after the decision counts, up to the end
  of the test method, not only the ones inside the branch: the branch may have raised or left the routine instead.
  This closes the leak into later tests through effects the marks do not follow.
- The decision itself counts as such an effect for the tests after it (orchestrator decision 2026-12-07, review
  round 2 of PR 10360, rows V2b and V10b). What the test writes after the decision into a carrier (a global, a row,
  a buffer) takes no mark from it, and neither does the carrier the branch not taken would have written. So a test
  one of whose jumps, checks or raises a value of `install-user-login-other-company` decided is followed by tests
  that run as after a test refused while it ran (`ran-after-refused-step`; `exec/reach/leak.rs` `decide`). That is
  main's result: main refuses the test that read the source and runs the tests after it that way, so this loses no
  pass of main. Carrier marks for the writes after the decision (step 4 for this source) were built first and
  deleted for this one rule: they marked the written carriers, not the ones left alone. The decisions of every
  other source change nothing for later tests, as before.
- The same holds for the codeunits after it (review round 3 of PR 10360, HIGH-1). Such a test may be the last or
  only test of a codeunit with `RequiredTestIsolation = Disabled` and pass: no test of the codeunit ran after it and
  no outcome names it. Its step is kept for the codeunit (`Scratch::unfollowed`) and goes onto what the codeunit
  carries (`run.rs` `carry_disabled`, `Carried::after_refused`): a later codeunit that reads a table it wrote or
  names runs flagged `ran-after-refused-step`. Main does not run such a reader (the test that read the source was
  not run there). The carry mark is per codeunit (`mark_unit`), so a test of a later codeunit that touches no
  carried table is flagged too, and a true pass of main becomes flagged: the neighbor rows
  `Last0_Before_WritesRow` and `NotTaken0_Before_WritesRow` (they do not read the carried table; a later test of
  their codeunit does). Issue 10459 makes the mark per test. In a `--strict-order` session the codeunit stops the session as on
  main, and the later codeunits name that step (`strict_walk.rs` `stop_reason`).
- The write-side twin of the `DeleteAll` case: `ModifyAll` under a marked filter, and `Modify` or `Insert` with a
  marked key and a used result, write no row when the filter or key matches none, and raise nothing. The rows they
  leave alone carry no mark. These three stay on the list (the rows they do write carry the write marks), and their
  operands flag the test at the instruction, as a jump does (`exec/reach/sinks.rs` `picks_rows_to_write`, review
  round 1, M1). This holds for the marks of every source.
- The marks of every other source pass such an instruction as before; their false cleans of this kind stay open, inside
  the owner's limits on flagged passes. Making every source refuse or flag there is a later slice.

## Consequences

- A flagged pass then means: a value that came from an assumed read reached what the test checks. The count of flagged
  passes drops to what probes can remove.
- Every value-producing builtin must union its operands' marks. A builtin that forgets drops a mark silently. A
  conformance test that runs each builtin with a marked operand and checks the result's marks guards this.
- Implicit flow over-approximates: a marked condition that does not change the result still marks. That is safe.

## Conformance

- al-builtins: one test per builtin family that a marked operand gives a marked result. Not built (2026-12-07): the
  list of `exec/reach/tracked.rs` names the builtins by type and method and was checked by reading, not by a run per
  builtin; its own tests only keep the names real and the known state setters off it.
- al-data: the store contract suite (`contract.rs`) gains marks round trips for every write, read and copy path.
- al-vm: a test per source and transfer of sections 2 and 3, and the C3 cases: the 16 subscriber tests clean, 60293
  `UnregisteredTable_IsFalse` flagged, the 30 REAL rows flagged.
