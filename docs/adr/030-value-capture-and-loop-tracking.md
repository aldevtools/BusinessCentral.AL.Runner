# ADR-030: Value capture and loop tracking (`captureValues`, `iterationTracking`)

- Status: Accepted (2026-10-15, orchestrator; tool-lane scope decided by the owner in ADR-016) (the owner decided in ADR-016 that both are in v3.0; this ADR fixes the design)
- Date: 2026-10-15
- Related: ADR-016 (tools), ADR-028 (`alrunner serve`), ADR-029 (incremental compile), `docs/integrations/alchemist-lethal.md`
  (A12: what ALchemist reads)

## Context

ALchemist shows the value of a local next to the statement that set it, and steps through the passes of a loop. AL Runner
v2 gets both from a rewrite of the compiled C# (hooks on `StmtHit`) and has to guess the passes of a loop from the hit
stream. v3 interprets the IR, so the interpreter itself knows when a statement starts and ends, when a loop starts, when a
pass starts and how the loop ended. The same data serves live testing as you type (`docs/ideas.md`): the values of a test
that just ran, next to the code that was just typed.

## Decision

1. **Opt in, per request.** `captureValues` and `iterationTracking` are fields of `execute` and `runTests`. Off, a run
   pays nothing: `Session::capture` is `None`, a block runs in the loop it always had, and the loop statements make one
   test of that option per pass. (Measured: a nested loop of 1.5 million statement executions, five runs each, alternating the build before this step and this build: medians 455 ms and 425 ms, then 321 ms and 333 ms. The difference is the noise of a shared machine.)
2. **What a statement is.** The lowering marks each statement with a `Stmt::Pos(id)`. With capture on, `exec_block` runs a
   block through `exec_block_captured`, which treats a marker and the statement after it as one statement. `id` is the
   position id that `coverage` uses (`coverage[].statements[].id`), so a `statementId` finds its place there.
3. **Values** (`captureValues`). After each statement of a routine of an app of the run (never a dependency's) that ends
   without an error, every named local of the routine is rendered and compared with what was last seen. A record
   `{scopeName, variableName, value, statementId}` is made for a local that changed, and for a local the statement
   writes by its shape: the target of `:=`, the receiver of a method called as a statement (`Rec.Insert()`,
   `List.Add(1)`), a `var` argument. So `x := 5; x := 5;` is two records. A parameter's value at entry is the baseline and
   no record; a local never written has none. A `for` or `foreach` variable is recorded for the loop statement when each
   pass starts.
4. **Values as JSON.** Integer, BigInteger, Byte, Char: number. Decimal: number. Boolean: boolean. Text, Code, DateFormula: string.
   Date, Time, DateTime, Duration, Guid: string in the XML form (`Format(x, 0, 9)`). Option, Enum: the member name.
   Record: its primary key, the values joined by `, `. Anything else (a List, a codeunit variable, a DotNet value, ...):
   `value: null` and `captureError: "<kind> is not rendered yet"`, never a made-up value. Globals are not captured.
5. **Loops** (`iterationTracking`). Each execution of a loop statement is a loop instance with an `id` (unique in the
   response), `scope`, `file`, `line`, `column`, `endLine`, `iterationCount` (the passes whose body began), `closedBy`
   (`exit`: the loop ended, also by `break`; `scopeExit`: the routine returned from inside it; `unfinished`: an error went
   through it), `parentLoop` and `parentIteration` (the loop and pass active when it started, across calls), and
   `iterations[]` of `{index, statements, lines}` (the statements of the loop's own routine that the pass ran, nested loops'
   included). No loop is "unsegmentable": the interpreter counts the passes. A loop over a DotNet collection is not
   tracked yet. `endColumn` is not known to v3 and not sent.
6. **Tags.** A value record or a `Message` made inside a loop carries `loop` and `iteration`: the innermost loop active
   across calls, and its pass. With `iterationTracking` the response also has the tagged `messages`
   `{text, scopeName, statementId, loop, iteration}` of an `execute`, as v2.
7. **Where it comes back.** `execute`: `capturedValues` and `loops` on each test of the response, `messages` on the
   response. `runTests` (a v3 extension of v2, which has it for `execute` only): `capturedValues` and `loops` on each `test`
   line, so a client that runs tests as you type gets the values of the test that just ran. Loop ids are unique within a
   request.
8. **Bounded.** A capture keeps at most 200,000 value records and 200,000 messages per test (`MAX_RECORDS`); past that it
   drops them and the test has `capturedValuesTruncated: true`. The run itself goes on.
9. **Cost when on.** Each statement renders every local of its routine: a loop of 1.5 million passes with two locals takes
   5.7 s instead of 0.4 s, and stops recording at the bound. Scratch code and tests are small; the bound keeps a mistake
   from filling the memory.

## Consequences

- No Cecil-style rewrite and no heuristics: the passes are exact, also for loops v2 cannot segment.
- Tags follow the dynamic loop, so a value produced in a procedure called from pass 2 is tagged with that pass.
- The statement ids are the coverage ids of the current program. In live testing the ids move when the program is renumbered
  (ADR-029 renumbers exactly as a complete compile does), so a client reads `coverage` of the same response.
- A later step can keep the render cheap (compare without rendering) if capture on a big test becomes slow.

## Amendment 2026-12-02: places, messages of tests, `"hit"` on `execute`

Additive, tooling only (ADR-009). A value record and a tagged message also carry the `file`, `line` and `column` of
their statement, as a loop does (al-runner issue 9986), so a client places them without `coverage`; `statementId` stays.
A `runTests` `test` line also carries the tagged `messages` of its test (issue 9984): the capture records each `Message`
call of a test method, the ones a handler takes and the ones that fail as Unhandled UI alike, and keeps messages with
`iterationTracking` only (without it nothing shows them, and they would count toward the bound of decision 8). `execute`
takes `"coverage": "hit"` as `runTests` does (issue 9983).

## Amendment 2026-12-13: the field an assignment assigned

Additive, tooling only (ADR-009). The value of a captured record is its primary key (decision 4), so `L.Amount := 20`
showed the key and nothing of what it assigned. When a statement assigns one field of a record local, its value record
also carries that field (`al_vm::AssignedField`), on the wire `field` `{id, name}` and `fieldValue`; `value` does not change.

- **Which statements.** An assignment (`:=`, `+=`, `-=`, `*=`, `/=`) to a field of a record local or parameter, or to a
  character of its text field, and `Validate` of a field of one, called as a statement. Read from the shape of the
  statement when the captured form of a routine is compiled, beside the locals it writes. Every other write of a field
  (a method of the record, a whole record, an element of an array of records, a `var` argument, `Clear`, `Evaluate`, a
  `FieldRef`, the variable of a `for`) names no field. A global record and the `Rec` of a trigger are not captured at all (decision 4).
- **Which value.** The one the field has after the statement, rendered as `value` is for a variable of the field's type:
  after `Validate` what the triggers left, not the argument. A FlowField or FlowFilter gives what the record variable holds; nothing is calculated.
- **No content.** A Blob, Media or MediaSet field gives a marker, not its content and not its id. A field the record does
  not hold after the statement (partial records: a read would load it) is left out: the capture loads nothing.
- **Cost.** Nothing with capture off: the field is worked out only for the captured form. On, one more value is rendered
  per statement that assigns a field.

## Amendment 2026-12-13: an Enum is its member name

Tooling only (ADR-009). Decision 4 says an Enum is the member name; the code gave the caption, as `Format` does. It now gives the
name, in `value`, in `fieldValue` and in the debugger, which shows the same values (ADR-048 decision 8).

- **How the name is written.** As declared, without the quotes AL code needs, as for an Option. The blank name is one space.
- **No name.** An ordinal no member has, and a member named `""`, give the ordinal as text (`"99"`), as `Format` does
  (corpus:"LT OB Enum"/EnumBlank_FS_Format `f3`, EnumBlank_MQ_Format). A Caption on such a member is not shown, though `Format` gives it.
- **Unchanged.** An Enum in a record's key stays the ordinal. What AL code sees (`Format`, `Message`, an error) stays the caption.

## Amendment 2026-12-16: record events

Additive, tooling only (ADR-009), al-runner issue 10894. `recordEvents` gives the writes of records in the order the rows reached
the store, each with its key, its changed fields and its statement. The wire format is in
`docs/manual/tool-protocol.md`, section 4c.

- **A recorder of its own** (`al-vm` `capture/events.rs`), beside the value records and not on the log of ADR-087 (owner,
  2026-12-16). Its hooks are few: the start and end of `Session::record_op`, and the one place a record method writes
  its row (`records/store_write.rs`), so they can move to the log later.
- **The values are the stored ones**, taken where the row is written, not from the variable: a trigger may have changed them.
- **The order** is one count over values, messages and writes. A write has the number of the moment its row is written; a write of
  many rows that of its start; a write without a row that of its end.
- **Nothing is passed over in silence.** A successful call that showed no row is an event marked `incomplete`. What does not
  go through a record method is listed in the manual.
- **No effect.** The read of the row before a write is not counted as an operation of the store, so the SQL counters AL
  can read are the same. Records taken without the flag do not change, in content or in cost.

## Amendment 2026-12-19: transaction ends

Additive, tooling only (ADR-009), al-runner issue 10894 part 3; the maintainer's answers on the issue, 2026-12-19. With
`recordEvents`, each commit and each rollback that AL code reached in the test is an event of kind `transactionEnd` in the
same list and the same count (`seq`) as the writes. Capability `recordTransactionEnds`. The wire format is in
`docs/manual/tool-protocol.md`, section 4c.

- **One hook in the owner that exists.** Every commit and rollback passes `Session::note_tx_end`
  (`al-vm` `sequence_start.rs`), which already knows who ended the transaction (`access_notes.commit_by`,
  `access_notes.rollback_by`). The recorder hook reads those notes there, before they are taken; it classifies nothing of its
  own. An end whose note is empty is the runner's or the platform's (the test-end commit or rollback, the restore of
  `TestIsolation = Function`, seeding commits) and is not reported. When ADR-087 step 2 replaces `note_tx_end` and
  `CommitBy`, the log's transaction-end entry calls the same hook; the recorder and the wire stay.
- **The isolated subscriber.** The rollback of an isolated subscriber that raised puts back a copy of the store
  (`dispatch.rs`) and does not pass `note_tx_end`. A named function (`Session::undo_isolated_subscriber`, `transactions.rs`)
  restores the copy and calls only the recorder hook,
  so `tx_log` and `settle_tx_changes` see what they saw before. It is the one transaction end outside the owner: ADR-087
  risk 2 ("an effect that does not reach the log") names this gap, and moving it to the owner belongs to ADR-087.
- **`RollbackBy::FailedCommit`** (additive): a guarded run that fails at its own commit (a deferred duplicate Insert) is told
  apart from a report's rollback. Every other reader treats it as `OtherInRun`, so no answer changes.
- **What a rollback undid.** A rollback lists the `seq` of the writes it undid, in `seq` order: the writes a row of which
  reached the session's store since the end before (not a temporary record's, not a CRM connection's), whatever their `ok`: an `Insert` whose
  `OnAfterInsertEvent` subscriber raised and a `ModifyAll` that wrote rows and then raised are listed, a write that never
  reached the store is not. The recorder notes it where the row reaches the store (`Recorder::reached`); every end clears
  the mark of the writes still running (`Session::cap_end`), so a `ModifyAll` whose trigger commits is listed again by
  the next rollback once another of its rows reaches the store. The client does
  not compute it, because a guarded run and an isolated subscriber have transactions of their own. When the bound of events dropped
  some of those writes, the event says its list is incomplete (`undoneIncomplete`). A rollback that undoes nothing new (an
  asserterror around a report that already rolled back) is an event with an empty list.
- **The place.** The statement that ended the transaction; of an asserterror, the `asserterror` statement and no loop of
  its body: `op_assert` closes the statements and the loops the error left open (the loops as `Unfinished`) before it
  rolls back (`Session::cap_close_to`).
- **An isolated subscriber that commits and then raises.** The restore puts back the store as it was at the subscriber's last
  Commit (`al-vm isolated_commit.rs`, issue 10987, corpus PRs 2400 and 2405), so the committed row stays and is not in
  `undone`. When a demo table was written while the subscriber ran, the restore goes back to the subscriber's start instead: the
  committed rows are gone too, and `undone` does not list them (a known gap).
- **The bound.** The ends have a bound of their own, equal to that of the writes (`MAX_RECORD_EVENTS`), so an end after
  the writes' bound is still kept (proposal (a), accepted by the maintainer on al-runner issue 10894). One rule serves both
  lists (`room` in `capture/events.rs`): past its bound an event is dropped, its list's flag is set
  (`recordEventsTruncated` for the writes, `transactionEndsTruncated` for the ends), and the dropped event still uses up
  its `seq`. So a kept end's `seq` comes after that of every kept write, and a client never reads "no more ends" as
  "nothing was rolled back".
- **Not reported:** a TryFunction, which never ends a transaction; a background session's ends
  (`Session::background_session`), which no corpus test pins yet (a probe is welcome; the event follows its pin).
- **No effect.** The hook reads no store and changes no count; without the flag it is the same `capture.is_some()` check as
  the write hooks.

## Conformance

`crates/al-testrun/tests/suite/capture_transaction_ends.rs` (the transaction ends); `crates/al-testrun/tests/suite/capture.rs` (values, parameters, callee scopes, loop passes and tags, nesting across calls and
`closedBy`, an error through a loop, each flag alone, the bound) and `capture_assigned_field.rs` and `capture_enum.rs` beside it (the assigned field, the Enum values); `crates/alrunner-cli/src/capture.rs` (the JSON shapes);
`crates/alrunner-cli/tests/serve.rs` (`execute` with both flags against the example of v2's documentation, and `runTests`
lines).

## Amendment 2026-12-22: loads

Additive, tooling only (ADR-009), al-runner issue 10894 part 2. With `recordEvents`, each `Get`, `Find`, `FindFirst`,
`FindLast`, `FindSet`, `Next` and `GetBySystemId` of AL code is an event of kind `load` in the same list and the same count
(`seq`). Capability `recordLoads`. The wire format is in `docs/manual/tool-protocol.md`, section 4c.

- **The hooks are at the end of the call of AL code** (`al-vm` `capture/events/loads.rs`): `Session::record_op_of_al`, which
  a Record and a RecordRef both pass, and the two reads a RecordRef makes without it (`Session::recordref_get`,
  `Session::recordref_get_by_system_id`). The runtime's own reads pass none of them, so no list of exceptions is needed.
- **No new check on a read without the flag.** The call end in `record_op_of_al` tested `capture` before; it still tests it
  once.
- **The key** is read from the record variable after the call. Only a `Get` that found nothing builds it again, with the
  functions the Get builds it with (`get_record_id_key`, `get_key`); nothing reads the store.
- **A bound and a flag of their own** (`MAX_RECORD_EVENTS`, `recordLoadsTruncated`), as the transaction ends have: a loop
  that reads many rows never pushes a write out of the list.

