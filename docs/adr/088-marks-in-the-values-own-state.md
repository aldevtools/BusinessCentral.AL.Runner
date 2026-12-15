# ADR-088: Marks live in the value's own state, with one resolver

- Status: Accepted (by the project owner, 2026-12-15)
- Date: 2026-12-15

## Context

A mark is a fact the runtime keeps about one piece of AL state, next to its BC-visible content. Three kinds exist today:

- **Assumed:** the content came from a path that runs on an assumption (`buffer_assumption`, `view_assumption`). A test
  that observes it is a flagged pass.
- **Unmeasured:** the content is not pinned. An observable use refuses (`unpinned_buffer`, `JsonCell::unpinned`,
  `Value::Unknown`, ADR-080).
- **Measured cell:** the state is the exact state a probe measured (`probed_source`, `codeunit_read`, `page_view`). A
  gate serves only when the fact is there.

Each feature chose its own place for its mark and its own rule for copies. The review study of 2026-12-15 (165 runner
pull requests with 3 or more review rounds, 760 blocking findings) counts the result:

| Fact from the study | Findings | PRs | In round 2 or later |
|---|---|---|---|
| Mark checked on one carrier of the value | 65 | 44 | 41 |
| State (mark) outlives its shape | 43 | 32 | 23 |
| Both | 108 | about 60 | 64 |

- 361 of the 477 findings with design weight are in `al-vm`.
- The findings repeat one per round. JSON unassigned null (PR 9804): JsonToken in round 2, the JsonValue view in round 3,
  the copy in round 4, the shared cell and `SetValue` in round 5. Appended key (PR 9797): key readers, then receivers,
  then `RecordRef`, `FieldRef` and `KeyRef`. Shared xRec (PR 10290): by-value copy, then `Page.SetRecord` and `Page.Run`.
  Stream stamp (PR 9316): `:=`, by-value, array, return value "listed one by one".
- The row-version pull request (PR 9787) was closed after 29 rounds and 235 hours. Carrier findings were still coming in
  rounds 22, 23 and 28.
- Six loops ended in the round that moved the mark into the state that carries the content: row marks stored with the
  row (PR 10036), by-value view (PR 10457), `LoadList` with private fields (PR 10289), `json/unassigned_null.rs`
  (PR 9804), `MemStore::written` (PR 9271), page state per open (PR 10505).

So the fix that works is known. It is applied once per feature, after the rounds, each time in a new form.

### Today's carriers (origin/main at e326a85cd9)

Paths are under `crates/`.

**A. Fields of `RecordState` (`al-builtins/src/value.rs:654`).** The struct derives `Clone`. Each field below has its
own copy and end rule in its doc comment.

| Field | Line | Copy rule today |
|---|---|---|
| `change_company_called` | 666 | kept by clone and `Copy`, never cleared |
| `decimal_cut_filters` | 676 | copied with `filters` |
| `declared_security_filtering_unpinned`, `security_filtering_unpinned`, `security_filtering_array` | 691, 698, 703 | per transfer, in `copy_as_new_variable` (`value.rs:1333`) and al-vm `call_inner` |
| `fields_from_other`, `whole_write_unmeasured`, `copied_in` | 734, 738, 741 | kept by clone, ended by `Clear` |
| `version_entry`, `own_read`, `rolled_read` | 760, 762, 764 | own `impl Clone` (967, 911, 926) |
| `probed_source`, `by_value_ref_source` | 766, 768 | own `impl Clone` (880, 896) |
| `unpinned_buffer` | 773 | kept by clone |
| `view_assumption`, `buffer_assumption` | 777, 783 | kept by clone; ended by `Reset`/`SetView`/`Clear`, or by an assignment into the record |
| `failed_insert_id`, `auto_calc_dropped` | 788, 792 | kept by clone, `:=`, `Copy` |
| `page_view` (`PageViewMark`) | 797 | own `impl Clone` gives `None` (834); `Record.Copy` keeps it by hand |
| `methods` (`MethodTrail`) | 799 | in `record_op` |
| `codeunit_read` | 801 | own `impl Clone` gives `false` (814) |

`LoadState` (`value.rs:1631`) holds `LoadList` (`al-builtins/src/load_list.rs:11`), whose one reader takes the mark.

**B. Handle cells.**

- `JsonCell::unpinned` and `JsonCell::unassigned_null` (`al-builtins/src/json.rs:48`, `:51`); `deep_clone`
  (`json.rs:176`) decides per call what a copy keeps.
- Emptied XmlNode: a thread-local list of weak cells, `EMPTIED` (`al-builtins/src/xml/emptied.rs:32`). The login image
  lost it (PR 9506).
- `BlobBuf` (`al-builtins/src/stream.rs:45`): about 25 flag fields at lines 48 to 135. Some are BC state, some are
  marks (`render_pending` :80, `dotnet_view` :101, `dotnet_rewritten` :106). I have not classified each one.
- Stream stamp for .NET zip writes: a map from cell address to weak cell (`al-vm/src/dotnet/zip_blob_writes.rs:174`),
  with the bridge fields in `al-vm/src/dotnet/mod.rs:111`.

**C. Session tables keyed by a weak pointer to the state.**

- `al-vm/src/state.rs`: `failed_sql_rename` :67, `InsertBuffer` :261, `curr_field_no` :625, `set_view_filters` :937,
  and the report lists at :874 to :919 (`report_methods_ran`, `report_executed`, `report_save_tried`, `prepared`,
  `caller_writes`, `rp_init_done`, and others).
- `al-vm/src/temp_blob_impl_field.rs:37` and `:82` (`TempBlobImplFields`, `TestLocalBlobFields`).
- `al-vm/src/group1_sessions.rs:92` (`find_set_readers`).
- `al-vm/src/records/insert_buffer.rs:216` (the record's address as an id).

I have not read each of these tables. Some hold run state and are no marks. Step 6 decides per table.

**D. Marks that are values.** `Value::Unknown` (`value.rs:196`), `Value::SqlCount` (:199), `Value::PlaceholderSize`
(:203), and the marker character in a `Txt` (`al-builtins/src/text.rs:33`, `:228`). These already move with every copy,
because the mark is the value.

**E. Stored rows.** `MemStore::written` (`al-data/src/memory.rs:196`) and `al-data/src/memory/row_writes.rs`. The store
already owns these.

**F. Not on main.** `al-vm/src/exec/reach.rs` (login marks, PR 10360) and `al-vm/src/platform/install_reads.rs`
(PR 9795) are named by the study and do not exist on main.

Assumption ids are recorded by `assume(id)` (`al-builtins/src/assumptions.rs:179`) into a thread-local bit set
(`HITS`, :173). Each feature calls it from its own readers.

## Decision

### 1. One type, `Marks`, in the state that carries the content

A new module `al-builtins/src/marks.rs` (it moves with `Value` when ADR-072 moves it) defines:

- `Mark`: one enum, one variant per kind of mark, with the kind's data (an assumption id, a refusal reason, a page open
  id).
- `Marks`: the set of marks of one state. `Option<Box<..>>` inside, so a state without marks costs one pointer and one
  branch.
- `Scope`: where a kind lives. It is a fixed property of the kind:

| Scope | Carrier | Example |
|---|---|---|
| Variable | `RecordState` | "this variable read the row" (`codeunit_read`) |
| Buffer and view | `RecordState` | "the buffer is the xRec copy at the call" |
| Temporary table | `TempToken` (`value.rs:419`) | a fact that `Copy(x, true)` shares |
| Blob | `BlobBuf` | "the content is a placeholder" |
| Stream | the `InStream`/`OutStream` cell | the .NET zip stamp |
| JSON or XML node | `JsonCell`, the XML cell | unassigned null, emptied node |
| One field | the value in the field's slot (`Value::Unknown`) | a column nothing pins |

A fact about shared content sits on the shared cell, so every handle sees it. A fact about one variable sits on the
variable. The study's "Blob fact read as a fact of one stream" (PR 9316) and "shared-cell fact read as a fact of one
variable" (PR 9804) are a wrong scope; the scope is now written down once per kind and reviewed once.

Stored rows (E) and marks that are values (D) keep their carrier. This ADR does not change them.

### 2. Copies go through one function

`Marks::transfer(&self, Transfer) -> Marks` is the only way marks reach another state. `Transfer` is one enum of the
ways AL state is copied or shared:

- `Assign` (`:=`), `RecordCopy`, `RecordCopyShared`, `TransferFields`
- `ByValueParam`, `ReturnValue`, `VariantBox`, `ArrayElement`
- `RecordRefGetTable`, `RecordRefSetTable`, `RecordRefDuplicate`, `FieldRefRead`, `FieldRefWrite`
- `PageSetRecord`, `PageGetRecord`, `PageRun`
- `XRecSnapshot`, `EventArgument`
- `SessionImage` (login image freeze and thaw, baseline hand-over)
- `JsonClone`, `XmlClone`, `BlobCopy`, `StreamCopy`

One function, `marks::on_transfer(kind, transfer)`, answers `Carry` or `Drop` for every pair. It is one `match` with no
wildcard arm, so a new kind or a new transfer does not compile until every pair has an answer. Each arm cites the corpus
case or the assumption that measures it.

`Marks` implements `Clone` as the `Assign` transfer. A state cloned by a path that names no transfer still gets a
defined result. A check (see Conformance) keeps the number of such unnamed clones of a state at zero outside the module.

How each carrier follows from this:

- **Clone, `:=`, by-value parameter, return value:** the VM copies the `RecordState`; the copy site names its
  `Transfer`; `Marks` goes with the struct.
- **RecordRef:** a RecordRef holds a `RecordState`. `GetTable`, `SetTable` and `Duplicate` are transfers.
- **FieldRef:** a FieldRef points at its record's state and reads that state's marks. It has no marks of its own. A
  mark on one field is the value in the slot.
- **Variant:** a Variant holds a `Value::Record` whose state was made by the `VariantBox` transfer.
- **Arrays:** each element is a `Value` with its own state; `ArrayElement` covers the element passed by value, and the
  whole array by value applies it per element.
- **JSON, XML, Blob, streams:** the cell holds `Marks`; handles that share the cell share the marks; `deep_clone` is a
  transfer.

### 3. Ends are events, in the same table

`marks::on_event(kind, Event)` answers `Keep` or `End`. `Event` lists what changes the state: `Clear`, `Init`, `Reset`,
`SetView`, `FilterChange(group)`, `Fetch`, `FieldWrite`, `WholeWrite`, `Insert`, `Modify`, `Delete`, `PageClose`,
`TestEnd`. The state's own methods raise the event. A feature no longer clears its flag at each caller.

### 4. One resolver

Every reader asks one function in `al-vm` (`Session::resolve_marks(state, use) -> Verdict`):

- `Clean`: no mark applies to this use.
- `Flag(ids)`: the use observes assumed content. The resolver calls `assume(id)` for each id. A feature never calls
  `assume` for a mark itself.
- `Refuse(reason)`: the use observes unmeasured content (`Signal::Unsupported`, ADR-080's list of observable uses).

A use that is not observable gives `Clean` and marks nothing (ADR-080). So a copy that is never read does not flag the
test (PR 10290 round 3, PR 10289 round 1).

A gate that needs a measured-cell fact asks `Marks::cell(kind)`. It gets the fact, or nothing. It cannot read the
field without going through the resolver, because the fields are private (the form `LoadList` took in PR 10289).

### 5. Assumption ids and flags

- A `Mark` holds its basis: `Pinned` (the table arm cites the corpus case), `Assumed(Assumption)` or
  `Unmeasured(reason)`.
- A state that passed through several assumed steps holds every id. The resolver reports all of them (hard rule 3:
  a chain "carries all their assumption ids").
- `version-inherits-nearest-measured` is added by the resolver when the kind's fact came from the nearest measured
  version. No reader adds it by hand (PR 10505 round 5).
- Deleting an `Assumption` entry still makes the compiler name every place that sets the mark.

### 6. What this ADR does not decide

- Which transfers BC keeps a fact across. That stays a corpus question per kind. The table records the answer in one
  place.
- Tracking marks through scalar arithmetic. That is ADR-080 (opaque values).
- "What ran between two points". That is the effect log proposal (change 4 of the same study).

## Does this change a seam

Precisely:

- **Adding** `marks.rs`, a `Marks` field on `RecordState`, `BlobBuf`, `JsonCell`, the XML and stream cells, and
  `Session::resolve_marks`: additive. No seam changes. Hard rule 5 needs no ADR for this part.
- **Removing** the public fields listed under A and B from `RecordState`, `JsonCell` and `BlobBuf`: these structs are
  part of the value model, and ADR-010 says the shape of the value model is a seam. Removing fields changes it. That
  part needs this ADR. This ADR amends ADR-010.
- **Not changed:** the `Value` enum (no variant added, changed or removed), the IR, `Ctx`, `Store`, `SnapshotStore`,
  the host traits, the serve protocol, report formats.

So: yes, a narrow seam change, in the removal steps only.

## What it deletes

- About 20 mark fields of `RecordState` and 6 hand-written `impl Clone` blocks (`value.rs:814`, 834, 880, 896, 911,
  926).
- The per-transfer branches in `copy_as_new_variable` and in the by-value paths (`al-vm/src/by_value.rs:22`, `:59`,
  `:69`) that exist only for a mark.
- `JsonCell::unpinned`, `JsonCell::unassigned_null`, and the module `json/unassigned_null.rs` as lifecycle owner.
- The thread-local `EMPTIED` list and its login-image handling.
- The stamp map in `dotnet/zip_blob_writes.rs`.
- Those session tables of C that turn out to be marks.
- The direct `assume(...)` calls of readers of these marks.

## Migration

Every step is one or more pull requests. Every step keeps `cargo test` green and `--baseline-diff` empty on BC 27, 28
and 29, except where a step names a difference.

1. **Types and table, no kinds.** `marks.rs` with `Marks`, `Transfer`, `Event`, the two table functions and unit
   tests. Field `value_marks` on `RecordState`, always empty (`marks` is
   AL's `Mark` method there). Measure the VM speed budget.
2. **Name the copy sites.** Every site that clones a `RecordState` names its `Transfer`. Every state method that
   changes the state raises its `Event`. No marks exist yet, so nothing changes. Add the check on unnamed clones.
3. **Move the content marks of `RecordState`,** one kind per pull request, starting with `buffer_assumption` (open
   carrier findings in PR 10290), then `view_assumption`, `unpinned_buffer`, `failed_insert_id`, `auto_calc_dropped`.
   For each kind, write the old rule as table arms first. Where the old code lost the mark on a transfer, the pull
   request lists the tests that change from clean to flagged or to refused (see risk 1) before it changes them.
4. **Move the measured-cell facts** (`codeunit_read`, `page_view`, `probed_source`, `by_value_ref_source`, `own_read`,
   `rolled_read`, the SecurityFiltering three, `fields_from_other`, `whole_write_unmeasured`, `copied_in`). Delete the
   `impl Clone` blocks.
5. **Handle cells:** JSON, XML, then Blob and stream. Classify the `BlobBuf` flags first; only marks move.
6. **Session tables of C,** one by one. A table that is run state stays and gets a comment that says so.
7. **Close.** The check forbids a new mark field or weak-keyed table outside `marks.rs`. Update `docs/codemap.md` and
   `docs/agents/recurring-findings.md`.

Steps 1 and 2 can land without steps 3 to 7 and cost nothing if the ADR is later dropped. No step raises a file-size
or function-length cap; `value.rs` (2766 lines) gets shorter from step 3 on.

## Performance

- A state without marks: one pointer per state, one branch per observable read. Today a `RecordState` clone copies
  about 20 mark fields; after step 4 it copies one pointer.
- A state with marks: one heap block, cloned with the state. Marked states are rare (an assumption or an unmeasured
  shape is in use).
- Step 1 measures the six benchmarks of ADR-031. The budget is not raised for this ADR.

## Risks

1. **Clean passes become flagged or refused.** Where today's code loses a mark on a copy, the test passes clean and is
   a false pass. Carrying the mark by construction corrects that, and the flag ratchet counts each one as a lost pass.
   Each step-3 pull request needs the list of such tests up front, and the owner's OK where the list is not empty.
2. **The table becomes the next list of cases.** `Carry` on a transfer no probe measured is a guess about BC. For
   content marks `Carry` only adds flags or refusals. For measured-cell facts `Drop` gives main's behavior. But a wrong
   arm is now wrong for every reader at once, and a review must check a 2-dimensional table (about 30 kinds by about 23
   transfers). The rule for the table: an arm with no citation is `Carry` for content marks and `Drop` for
   measured-cell facts, never the reverse.
3. **Wrong scope, and many open pull requests touch the same file.** The facility cannot stop an author from putting
   a Blob fact on a stream or a shared-cell fact on a variable. And steps 2 to 4 edit `value.rs` and the copy paths
   that most open xRec and by-value pull requests also edit. Land step 2 in one train with nothing else on those files.
4. **Events are missed the way carriers were.** A state method that changes the buffer and raises no `Event` leaves a
   mark alive. Step 2 has to find every such method.
5. **Marks that are values stay a second mechanism** (D). A reader has to check both until ADR-080's opaque values
   and this resolver are joined.

## Alternatives considered

- **Keep per-feature fields and add a review checklist.** No code change. Rejected: the checklist exists as recurring
  findings, and 64 findings still came in round 2 or later.
- **One session table keyed by cell address for all marks.** One resolver, no struct change. Rejected: every path that
  makes a new cell loses the mark (PR 9506, PR 10290), and the table's lifetime is the session's, not the value's
  (PR 9271, PR 10036).
- **Marks on every `Value`, scalars included.** Complete by construction. Rejected: it changes the `Value` enum for
  every crate, costs every scalar operation, and ADR-080 already covers scalars with opaque values.
- **Static tracking in `al-sema` or lowering.** No run-time cost. Rejected as the only mechanism: aliasing through
  RecordRef, Variant and shared handles is known only at run time. The login-marks attempt (PR 10360) had 12 findings
  of this kind.
- **A type map per state, each feature with its own type and `Clone`.** Marks travel with the state. Rejected: the
  copy rule stays per feature, so the table and the resolver are missing.

## Size (estimate)

- About 30 carriers to move (about 20 `RecordState` fields, 2 JSON, 1 XML, 2 Blob or stream tables, and the session
  tables that are marks).
- Steps 1 and 2: 2 pull requests, 3 to 5 days. Step 2 is the large one: every clone site of a record state.
- Steps 3 to 6: about 9 pull requests at 3 to 4 carriers each.
- Total: about 11 pull requests, 2.5 to 3.5 weeks for one agent, more if step 3 finds many false passes.
- Code: about 600 to 900 lines deleted, 500 to 700 added.

This is more than the study's "1-2 weeks". The difference is step 2 and the false-pass lists of step 3. All figures in
this section are estimates; none is measured.

## Consequences

- A new mark is one `Mark` variant, one scope, and one arm per transfer and event. The compiler asks for all of them.
- A reviewer checks the table arms against the probe cells, not every copy path of the VM.
- Readers cannot see a mark without the resolver, so "read with no flag" (PR 10289 round 6) does not compile.
- The value model's state structs lose public fields; code outside `al-builtins` that reads them changes in the same
  step.

## Conformance

- Unit tests in `marks.rs`: every kind through every transfer and event, compared with the table.
- A round trip of every kind through the login image and the baseline hand-over.
- One check script: no `RecordState` clone outside the named transfer sites; no new mark field on the state structs;
  no new weak-keyed session table. Counts only go down.
- The corpus cases each arm cites, and the flag ratchet per assumption id.
- The ADR-031 speed budget.
