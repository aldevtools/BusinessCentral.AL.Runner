# Recurring review findings: examples

The examples, pull request stories and full lists behind each item of `recurring-findings.md`, under the same
numbers. Read an item here when your change touches it.

## 1. A new rule runs on shapes no case pins (29 of 34)

The gate of a new path is wider than the cells the corpus or the probe measured. Each round of review then
finds the next neighbor shape. Write the gate in allowlist form:

- One predicate next to the owner of the behavior. It requires every pinned fact **positively, by equality**.
  Never "the new path minus listed exceptions". Never a subset check ("has at least these properties").
- Each fact in the predicate cites its pin (file:line).
- Facts that were missed most often:
  - open mode: OpenEdit, OpenView and OpenNew are three exact flags (`mode != New` lets OpenView in);
  - "opened by the test's OpenEdit" is not `mode == Edit`: a page AL code ran and the test caught with Trap has the
    same mode. Use the one helper `PageState::test_open_edit` (al-vm `pages/state/mod.rs`), not a per-path check;
  - page type, host type, part kind, linked or unlinked part;
  - page properties (Editable, InsertAllowed, AutoSplitKey, DelayedInsert, SourceTableTemporary);
  - triggers declared by extensions (page, table and report extensions) and event subscribers;
  - what the trigger bodies do, not only which triggers exist;
  - the exact test call sequence (what comes before and after the pinned call);
  - a Write between two measured calls checked by its control index only: its validation is page and table code
    (control and field OnValidate, subscribers) that can write Rec, set the key or call CurrPage.Update. Require that
    the write ran no trigger, or that Rec changed only in the typed field;
  - data type, length, sign, position in a filter or expression;
  - record state: temporary, stored, dirty, saved by which call;
  - a flag of a verdict read as a fact about the grant: `Deny { indirect: false }` says the calling object has no object
    grant, not that the session level is blank. Require the session levels the pin measured (al-runner PR 8033).
  - a "not X" fact that is only proven while a helper is true (`held && last != anchor`): when the helper is false
    the negation passes. Require the positive fact (`held && last == anchor`) (al-runner PR 8055).
  - BC version: a gate that one major measured is not a gate for the others;
  - "the test assigned X" read from "the buffer differs from the stored row": a copied or stale buffer also
    differs. Require first that the buffer is the stored row's own image (SystemRowVersion, SystemId, how it
    was read).
  - an Insert cell checked without "no row has the key": the probe inserted a new key. An Insert of a stored key has a
    second error (the duplicate) and its order against the measured error is not measured. Require that no row has the
    key in every Insert cell of a deferred or raised error, through one helper (al-runner PRs 8058 and 8111).
  - "the test's filter" read from "filter group 0": page code (OnOpenPage, the record handed to Page.Run) writes group 0
    too. Keep which fields the test filtered, with the typed text, on the page state and require that (al-runner PR 8009).
  - the record handed to Page.Run checked by its filters and key only: its field values are state the page's code reads
    too. A probe that hands a fresh variable measured blank fields: require them, or measure a record after Get or with
    a field assigned (al-runner PR 8009).
  - an Enum fact read from the probe's enum, whose ordinals equal its positions (0, 1, 2): BC shows an Enum filter by
    ordinal. Require ordinals equal to positions and the measured positions, or measure an enum with gaps (al-runner
    PR 8009).
  - a stored origin or state compared with a value built from that same state (`o == f(o)`): the copied
    fields are never checked. Compare with the session's current value (commit count, transaction).
  - an error fact checked by code and kind only: `Error('')` and an error after a skipped save pass too. Require the
    text that is not empty and the step before it (the save ran, nothing else wrote).
  - the write log read at use time without tying it to the read: a rule over "the last N writes" serves the stale
    buffer (read, then another variable writes). Require one exact write sequence per pinned cell for the whole log,
    length included, and that the buffer's read is newer than the newest write (al-runner PR 9525, rounds 2 and 3: a
    committed-Get arm that read no write, a Get-after-Modify arm without order, a FindFirst check exact for the row only).
  - several entry points that each check a part: one function must prove every fact of the pinned cell, and every
    entry point must call it.
  - a trigger or subscriber whose effect the probe can only see in the database: an error rolls it back, so the probe
    does not show that it ran. Whether it ran before the error is measured only with a log that survives the rollback
    (a SingleInstance codeunit). Without that, require the measured body, and note that the record variable still shows what the trigger set after the error (al-runner PR 8058).
  - a fact kept as session state about a path (how a file was written, whether it is open): list every call that can
    set it and every call that can clear it. The fact must be set only by the measured call and counted for every
    handle, not only for handles that met the shape when they opened.
  - a step rule that reads only the state after the step: the state before the step is a pinned fact too
    (hidden to hidden is not shown to hidden). After a new path ran, the steps the pin makes next are facts
    as well: let only those through (`PinnedEnd`).
  - the arguments of a call whose failure is now caught: a stream or by-reference argument, or a stream an earlier
    call handed over, has effects that the failed call's reply does not carry. Require the measured argument kinds.
  - a body-shape check that accepts any call statement or any condition: Rec and CurrPage methods and procedures of
    the page pass too. Require the kind of callee and the kind of condition the pin has.
  - a pinned call on a variable checked by its current state only: the pin starts from a new or cleared variable. An
    earlier run, a filter set and removed, a Close, or a copy of the variable leave the same current state. Keep "first
    use since new or Clear" as a fact on the variable and require it (al-runner PR 8048; page records in al-runner PR 8009).
  - a handle state read as "never used" from the empty state: a failed Open, a Get that missed, a Clear and a Close leave the
    same empty state. Give each a state of its own, or require first use since new (al-runner PR 8120).
  - a body with branches (`case`, `if`) checked by its form only: the pin measured one branch. Require the branch that
    ran (a run-time fact), and the exact branches.
  - a static check over the lowered body (writes, reads, effects): lowering removes exactly the statements it could not
    read. Count a routine that `Engine.blocked` names, or a body with a statement lowered to `Refused`, `Fail`, `TddStub`
    or `FitOrRefuse`, as doing anything (al-runner PR 8015).
  - "Microsoft's app" read from the publisher string alone: the app under test can name "Microsoft" too. Require a
    dependency app as well (al-runner PR 8015).
  - an answer made by an outside component (BC's converter) that reads the host: fonts, locale, time zone. A cell that
    passes on one machine does not show the answer is the same on another. Before a layout feature is admitted, run its
    cell again with the host resource hidden (the font folder, another locale) and require the same bytes (al-runner
    PR 8159, list labels).
  - a pinned call checked by its name only: the pin also has its outcome (a `Next` that moved, a `GoToKey` that found its
    row, a `SetValue` that did not raise). Read the calls from the log that keeps outcomes (`tree_calls`, through
    `test_calls_all_succeeded`), not from the names (`test_calls`).
  - facts checked one by one where the pin measured pairs: host type and part kind, or step and host type, are
    measured cells. List the measured cells and require membership, not each factor alone.
  - whether the object exists in the database: TableType = Temporary, a Removed table, Enabled = false, FlowField and
    FlowFilter. A rule about related fields must name which of them count.
  - a value that does not carry its origin (a Blob handed to a Variant or a parameter): a gate on the field kind cannot be
    checked there. Pass the kind from the read site, or do not claim it in the entry (al-runner PR 7951).
  - a name-resolution shortcut checked against variables only: check every kind of declaration that can own the name
    (local, parameter, return value, global, procedure of the object), each measured (al-runner PR 7973), and every
    implicit record that can supply the name: OnRun, a page, a table, a data item, the request page SourceTable of a
    report or xmlport, a `with`. A diagnostic for a name the lookup did not resolve is emitted only in the object kind
    and routine kind alc measured, by equality (al-runner PR 7980).
  - an events exception list copied from a sibling row: the exception is true only where the caller raises the event
    (`format_unsupported_by_layout`). Check who raises each excepted event for the new row's shape (al-runner PR 7979).
  - an error raised for a line before the line is known to be the pinned kind: a parser that reads line by line and
    raises the pinned error from the value, before it checks the key, also raises it for comments, wrapped flow
    collections and other valid input. Check every fact of the pinned line (key, value, position) before the error
    (al-runner PR 8017).
  - a "same value, nothing to do" shortcut: skipping the write also skips the validation. The corpus pins that SetValue of
    the held value still runs OnValidate (corpus:"Probe TestPage Contracts"/TestPage_SetValue_OfTheValueAlreadyHeld_StillRunsOnValidate). Require no control, field or extension
    validate trigger and no subscriber before the shortcut (al-runner PR 8029).
  - `page_declares_within` checks page triggers, properties, extensions and subscribers, not control triggers and not table
    code. A gate whose text says "no trigger" needs the control check (`controls_are_rec_fields`) and the table check
    (`table_code_is`, `table_runs_no_code_for`) too (al-runner PR 8029).
  - a "cannot raise" list of builtins or operators checked by name only: the argument count, the argument values
    (a format text, a Where text, a lock flag), the operand types (Integer and Date addition overflows) and the
    properties of the field named (a CaptionClass runs AL code in FieldCaption) decide whether the call raises or runs
    code. Require each by equality, and run every listed name directly with a bad argument before hand-back
    (al-runner PR 8035).
  - a gate on Modify that excludes ModifyAll by the bulk flag: ModifyAll with RunTrigger = true, RecordRef.Modify and a page
    save reach the same arm. Require the Modify statement of AL code on a Record variable, and that the row exists
    (al-runner PR 8045).
  - a gate that checks the extension's side of a page and not the base's: the base request page (properties, triggers, the
    number and place of its fields) and the call that opened and closed the page are pinned facts too. Require the base
    object's shape, and name the measured open and close calls (al-runner PR 8053).
  - a page property the gate requires, read from the page's own declaration: a page extension can set InsertAllowed,
    ModifyAllowed, DeleteAllowed, Editable and DataCaptionExpression, and BC applies its value (corpus:"LT U Page Props Tests"/PageExt_PageLevel_Editable_And_DataCaptionExpression,
    BdPageExtTwice.al:30-35). Read the property through `effective_prop`, or require that no extension declares it (al-runner
    PR 8147). This is the reverse of the row before.
  - the rows of a pinned table checked by key only: the other field values are what the page's code reads (a caption
    expression, a trigger). Require every field of every measured row by equality (al-runner PR 8113; the same miss for a
    handed record in PR 8009).
  - a file-structure gate that checks the start and the last bytes but stops at the first scan segment: data after
    the real end marker, or no data before it, passes. Walk the file to its end marker and require that marker to be
    the last bytes (al-runner PR 8131, JPEG logo).
- Probe the neighbors yourself: flip one fact at a time and check that the path refuses or keeps main's
  result.

## 2. A shape main answered now refuses or answers differently (13 of 34)

A neighbor shape outside the new rule must keep main's result: main's answer, or main's refusal. A new
refusal on a shape main ran is a regression, often in Base App code that partner tests reach.

- Add Rust tests that out-of-scope shapes keep main's outcome. Compare with a main binary.
- Keep a refusal only as wide as its reason. Check its order: look the fact up first, refuse only when it
  matters.
- A refusal at a move (an assignment, a store into a library's Variant array) for a value whose unmeasured part nobody may read
  later. Microsoft's Library - Variable Storage moves every enqueued value Variant to Variant. Refuse at the read of the
  unmeasured part, and run the Microsoft buckets with the head binary before hand-back when a new refusal sits on an assignment
  (al-runner PR 8107).
- Work moved to the open (a resolve, a fill) carries every refusal of the function it calls to tests that never read the
  value. Before the move, require in the gate every fact that function refuses on, and return to main's path when one fails
  (al-runner PR 8052).
- A refusal for a session mode kept as a flag in a shared provider or stats cell: a flag set once does not follow install code
  or a page background task worker, so they lose their own pinned answer. Check the mode at the read through the one session
  predicate (`Session::no_client_test_session`), or keep the copy in step from every writer of its inputs through one function
  (al-runner PR 8163).
- A new measured open that sets a `PinnedEnd` on a page main ran without one: every test call beyond the pinned end now
  refuses. Before a page moves from main's path (or from a "skip" entry) to a measured path, run a handler that moves, writes
  and invokes on it with the main binary; keep main's path where main answered (al-runner PR 8108).

## 3. Text that does not match the code or CI (comments 13, pull request body or ADR 9)

- Code comments that overstate what is pinned ("all eight", "never stored"), name a moved function, or sit
  on the wrong item after a splice.
- PR body claims that the code does not do ("outside shapes keep the old path", "stays refused"), a refused
  cells list that misses cells, file names that changed, "green on 27.5 and 28.5" when that CI failed.
- An ADR or PR body says an issue is closed because a step now runs. Check the outcome of the corpus case the
  text cites as the pin, on the binary. A cited case that is on a not-passing list is not closed (ADR-076 draft,
  al-runner #8160).
- Before hand-back, read the PR body and the area table against the final diff and the actual CI result.
- Run the tests of every crate whose tests call the changed path, not only the crates whose source changed:
  `grep -rn` the changed member or refusal text under `crates/*/tests` first.

## 4. More than one owner (10 of 34)

- A rule placed in a shared helper with many callers (a truth test, every list, every listing) changes
  callers nobody measured. Put it at the one site the pin covers.
- A second copy of a check or a text beside its owner. Call the owner.
- Matching by the wrong key: error text instead of the raise site, source text instead of the IR, a short
  name with first match instead of the resolver, trigger names instead of trigger kinds.
- State in a session slot instead of the run or page it belongs to.

## 5. New refusals without a Rust test (10 of 34)

Every new refusal gets a Rust test that reaches it, unless a corpus case reaches it.

## 6. Assumption registry and probe rows (registry or row 7, flag lost 5)

- A path without a pin runs only through an assumption entry (CLAUDE.md rule 3). The entry text matches what
  the code does (for example "no subscriber" when the code checks none).
- Before hand-back, read each clause of the entry text against one line of the gate. A fact the text names
  (the empty page, OpenEdit, "the action committed", "assigned from a Variant") and no line checks is a finding:
  add the check, or narrow the text.
- When a native check is replaced (for example by Microsoft's code run as AL), reread every entry that names the old check,
  not only the entry the pull request adds (al-runner PR 7979).
- Do not mark where the assumed change has no reader on that page: a pinned clean pass turns into a flagged
  pass. Check `--top-assumptions` for corpus passes under the new id.
- Regenerate `docs/probes-needed.md` (`--assumptions-doc`) when an entry changes. Do not delete a row while
  unprobed shapes remain.
- The flag must be raised on every pass through the assumed path, at the place the path runs, not at a later
  sync point that a test can skip (close, test end, an undo).
- A mark or flag on a value must survive every copy path: a second stream on the same buffer, `push_str`,
  a copy into another variable. Clear it only when the content is gone.
- A mark set on a shared buffer at a read or a write says nothing about a later move by another holder, and a buffer that is
  empty after Insert, Modify, Clear or Init looks like a new one. Take the fact from the expression at the move site (assignment
  right-hand side, call argument) and from the record's own state, not from the buffer (al-runner PR 7951).
- A mark on a record variable that its own methods follow must also end where another object writes the
  variable's buffer (RecordRef.SetTable, Page.GetRecord). The call that starts the mark is checked as strictly
  as the call that reads it: its arguments, its triggers and subscribers, and the variable's state.
- A mark on a record variable that is ended by a list of calls misses the next platform fill (Page.RunModal handing back the
  picked row, SetSelectionFilter). End it at the one place a record goes by reference into platform code, and exempt by name
  only the calls the pin made (al-runner PR 7951, round 3).
- A buffer written again after Insert, Modify or Init has the flags of one written in memory. A state the probe names (mem,
  ins) is a fact of the record's history: keep it on the record, set by the calls the probe made (al-runner PR 7981).
- A mark that says "the record refuses every read and copy" is checked at the record's own methods, field reads and
  Record-to-Record copies, but not at RecordRef.GetTable (Record or Variant), FieldRef reads of that copy, or Format(Rec).
  Put the check in the one clone helper and in the whole-buffer readers, then probe the next test of the codeunit through a
  global (al-runner PR 8120).
- A mark set by a scan over a band: when the table has a poisoned row the band is the whole table, and filters on real
  columns are not evaluated. A read whose key or pinned filters leave the assumed row out is flagged too, and pinned
  clean passes turn flagged. Mark only rows that every filter on a real column keeps (al-runner PR 8131).
- An entry retired after its pin landed: read the entry's own "not measured", "not checked" and "treated as measured"
  clauses. Each is a shape that ran flagged. After the retirement it must refuse or keep the path main had before the
  entry; "gate already exact" is true only when none of those clauses is left (al-runner PR 8149: group 2 enum
  FlowFilter, GetTable alias, open generic Dictionary).

## 7. State that outlives its shape (6 of 34)

A flag set for the pinned shape must be cleared on every move, close, host change and exit. A value tied to
one run or session must use that run's or session's id, not a shared slot or a per-session counter.

A run-time guard that replaces a static refusal: list every later path that runs the same code (moves, refills, parts), and
check that the flag the guard reads is set somewhere (`grep -rn` the field: a flag with a reader and no writer guards nothing).
The guard covers every kind the static refusal covered (a dialog guard that lets Error through runs what main refused)
(al-runner PR 8034).

## 7a. A value stamped at a measured landing outlives the landing (al-runner PRs 7929 and 7932)

A value put on a record at a measured landing is read after steps the landing does not include. Tie the value to its landing:
every later page step that does not make the page read again (a test call on the host or the part, a page-code call such as
`CurrPage.Update`, a write to the store) must end it, and every other site that writes the same value (a second stamp
function) must go through the owner's allowlist. End the value where it can be READ from, not only on calls made on the page that
holds it: code of another page that calls into it (a host calling a part's procedure), a rollback, and a write or an error inside
a kept call also leave the measured shape. Keep the store state of the landing (writes and rollbacks) with the value and compare
it at each read. Take the store state from the store's own change counter, not only from the places in the VM that count
writes: a call that writes another way (Truncate) is missed. A control whose source is an expression is code that reads Rec: a
value read of it is a read of the stamped value. A value that is on the record only while one call runs is also there for code
that call lets in: a UI handler of the test that calls the page again. End the window at any test call on the page tree that
starts inside it.

Prefer the allowlist form of the same rule (round 3 of PR 7932): keep the value off the record (unknown, a read refuses), put
it on only while the measured read runs and its landing facts still hold, and take it off when that read ends. Then no list of
"events that end the value" exists that the next reader or the next kind of write can be missing from.

## 8. Citations (6 of 34)

- Cite `file:line`, not only a test name.
- The cited line must run the same move with the same kinds of source and target as the cell it is cited for (a field read
  is not a record assignment; a stored record is not a temporary one) (al-runner PR 7981).
- A citation to a probe that is not in the pinned corpus yet is an assumption entry that cites the open
  probe PR, not a plain citation. "Probe queued" is true only when the spec is written down.

## 9. Caps, budgets and ratchets (5 of 34)

Never raise a cap, budget or allowance. Measure best of 3 and state the noise. An allowance only goes down.
A perf cost on a hot path (a check on every write) is measured before and after.
- A new guard in the builtin dispatch (`run_plain_builtin`, `run_builtin`) runs on every call. Gate it with a cheap flag or a
  bit on the call site, as `sqlcount`, `placeholder_output` and `rendered_text` do, and run `perf_vm` on main and on the
  branch before hand-back (al-runner PR 8005).
- A "walk from the newest row" shortcut assumes keys rise. Measure with keys that fall too (al-runner PR 8005).

## 10. Checks run on one major only, or on an old binary (4 of 34)

Run `--baseline-diff` on BC 27, 28 and 29. Rerun Microsoft suite comparisons with the head binary, not the
first commit. A rule gated to BC 28 must still answer the BC 27 cells the corpus measures.

## 11. The answer says more than the pin (4 of 34)

- An exact length or byte count where only the sign (`> 0`, `<> 0`, `= 0`) is pinned.
- A return value that depends on the content, used where only the statement form is pinned.
- Bytes beyond the prefix that the corpus pins.
- An error text composed from parts, or a shown text that is not in the corpus.

## 12. Unknown reach counted as safe (3 of 34)

A check that proves "nothing else can see this" fails when its reach analysis has unknown entries (RecordRef
with a run-time id, dynamic object ids), unless the owner named that kind of unknown as safe.

## 13. Microsoft text in fixtures (al-runner PR 7979, and PR 7949 before it)

A stand-in of a Base Application object in a Rust fixture is written from the pinned behavior, never from the object's
source (CLAUDE.md hard rule 7). Only object ids and names, field ids and names, and procedure and event signatures may
match. Before hand-back, compare the fixture's lines with the files in the artifact cache; only signatures, one-word
lines and one-statement assignments of an answer value (`Success := true;`) may match.

## 14. A shape the checker now lets compile, followed only to the checker (al-runner PR 7980)

A checker change that lets a new shape compile: follow the name into lowering. Two declarations the checker tells apart
may share one slot there (a declared global `Rec` and the implicit Rec of a codeunit with TableNo). Run the shape and
read a value that tells them apart.

## 15. A comment says "X members are pinned" while the gate takes the whole type (al-runner PR 8017)

A doc comment or area-table row says "X members are pinned" while the gate takes the whole type (any text, any
Integer). The pins measured a few values. Name the measured values in the comment and gate on them (rounds 1 and 2:
`yaml_text`, `array_item`, `inner_value`).

## 16. A restore or undo applied because code stopped, justified by a pin where the stopped code would have undone it (al-runner PR 8105)

A restore or undo applied because code stopped, justified by a pin where the stopped code would have undone the change
itself: require that set-back in the stopped routine, or treat the state as unknown and refuse its readers.

## 17. A gate on code inside a trigger, checked by the frame stack only (al-runner PR 8106)

A gate on code that runs inside a trigger, checked by the frame stack only: the method that started the trigger
(Delete, DeleteAll(true), RecordRef.Delete, a page delete), its RunTrigger argument and whether the record is temporary
are pinned facts too. Keep them where the trigger starts and require them.

An entry text that names an argument expression (Code, a field) states a fact. The IR check must compare that argument,
not only count the arguments (round 2: `SetRange(<field>, 'P1')` passed).

## 18. Session state that ends or carries because a routine set it, also when the runner stopped that routine (al-runner PR 8114)

A session state that ends or carries because a routine set it: the pin measured a routine that ran to its end. A routine
the runner stops (rows rolled back) leaves state the pin does not cover. Give the state its new rule only when the routine
returns Ok.

## 19. An outside report's shape differs from the probed shapes in several facts, and the gate reads only one (al-runner PR 8116)

An outside report says BC allows shape S; a probe then measures denial in shapes that differ from S in several facts. The
gate that now denies must require every measured value of every fact that differs from S (the sets and how they were
assigned, the test codeunit's properties, the frames' attributes), not only one of them.

## 20. Rows the runner does not know have more readers than the test (al-runner PR 8119)

Rows the runner does not know (the tables of a stopped or not-run routine): list every kind of code that can read them
(later install code, tests, OnRun, the test session's Company Triggers and login subscribers), and what a refused reader
leaves outside the database (SingleInstance globals, session state). Refuse each, in one owner.

Code that is rolled back also takes the rows it wrote. Refuse the readers of every table it wrote at run time, not only
the tables its record variables name (al-runner PR 8119, probe n19).

Code that stopped did not write what came after the stop. A write set from the run covers only what ran. For the rest,
use the static reach, RecordRef opens included (al-runner PR 8119, probe n19d).

## 21. A mark set on the first read only (al-runner PR 8138, and the SingleInstance lane reviews)

A value read once flows on: a later test reads it after a keeping write, through a copy in another global, or through a
row. Mark the first reader and every test after it, and count a keeping write (`+=`, `List.Add`, a `var` argument) as a
read. Code that runs before the first test (session-open subscribers, OnRun) is a reader too. A write frees a value only when it drops every part of it (a simple type; not a record's filters or temporary rows)
and only after its right side ran (a call on the right side may read the value).

## 22. Code moved to a session of its own, with a restore of what it left (al-runner PR 8153)

List every field of `Session` the code can write, not only the fields the existing snapshot type has (media, encryption
key, files, scheduled tasks, table connections, last error, application areas, the Random stream). Take the new path only
when the other fields equal a new session's, in one predicate next to the snapshot that names every field (no `..`), so a
new field does not compile until it is decided. Probe each with code that writes it and a test that reads it, head
against main.

Al-runner PR 9334 round 3: a runner-130450 codeunit after the held login ran a login of its own, so BC gives it a
session of its own, but the session kept the hub session's `SessionId()`. Its login rows carried the hub's id and a
test of it found "same session as the snapshot" (corpus PR 1644, LgnHeldLoginRunners.al:664, :705). A session of its
own also has an identity of its own: list the readers of the host identity too (`SessionId()`, the Session and Active
Session rows, the ids of started sessions, `IsSessionActive`, the login replay key). Probe each reader that sees
another session (the hub session's id, an earlier such session's id) and refuse the ones no probe measures.

## 23. A workflow or action change made without the Rust tests that read workflow text (al-runner PR 8179, and earlier CI edits)

Rust tests in `crates/al-test-cli/tests/suite/ci_*.rs` read the text of `.github/workflows/*.yml` and
`.github/actions/*/action.yml` (step order, cache keys, conditions). A change to a workflow or an action changes what
they read. Before hand-back, grep those tests for the step text you changed and run
`cargo test -p al-test-cli --test suite ci_`.

## 24. A corpus bump deletes an assumption entry, and the shapes it did not measure keep running (al-runner PR 8515)

An assumption entry lists what its evidence measured, what the code assumes beyond it and what is still to measure. When
a corpus bump pins the probe and the entry is deleted, the gate must narrow to the pinned cell: every fact of the cell by
equality. The by-value subscriber cell (corpus:"BVV By Value View Tests"/ByValue_EventSubscriberParameter) has one publisher parameter, one
local subscriber with skip flags false, and a caller record with one group-0 filter on a Normal field that read no row.
The first version of the bump kept `EventArg::Measured` as wide as the old entry ("any publisher, any argument"), so
two subscribers, a publisher with more parameters and a record that had read a row ran unmarked. Read the deleted entry's
"assumed beyond" and "wanted next" lists, and give each item a Rust test that shows it refuses.

## 25. A gate compares names, not bodies (al-runner PR 7838 round 2, PR 8536 round 3)

A gate that checks which triggers, procedures or subscribers exist lets any body run under the pin. PR 7838 round 2: the
entry checked names or a subset of the page, so pages the repro does not show ran flagged; `pinned_body.rs` was written for
it. PR 8536 round 3: the SaveRecord cells' gate named the table's OnInsert and OnModify and the page triggers, so a table
OnModify that inserted into another table, set a field or raised, and an OnAfterGetCurrRecord that wrote, ran flagged.
State the pin's lines (`pinned_body::page_lines`, `table_lines`) and require them all with `page_is`, `table_is` and
`callees_are`. Extend the renderer when the pin holds a statement it does not write yet; never compare less.

## 26. A value kind a new lowering builds reaches every reader of the old kind (al-runner PR 8003, and the TextConstant readers of main 233c9ea)

- A Label assigned to a local Variant became a TextConstant (`Value::TextConst`) where main built a Text. A record field
  assignment, `Validate`, `SetFilter`, `FieldRef.Value`, `List.Add`, `Evaluate` and `StrSubstNo` did not know the new kind
  and refused mid-run, where main answered.
- Fix: one owner of what a reader gets (`conv/text_constant.rs`), called from every place a Variant's value is read. Rust
  tests that each old reader keeps main's value.

## 30. A shared store reader changes its contract for one caller (al-runner PR 8665, PR 9043)

- PR 9043: `committed_row_changes_from` began to compare a table the base holds no entry for with the backing's rows, for
  the install footprint's safety net. A merge of main had added a second caller, the login image, which reads such a
  table as whole. A login that wrote one row of a test-data table left a thawed session with that one row. Fix: an
  explicit argument per caller (`BeforeRows::Backing` for the safety net, `BeforeRows::Empty` for the login image).
- PR 8665: `same_unshown_marks` was added for the login reader while the footprint reader also uses it.

## 31. A new store cell admits reference kinds the as-measured walk does not check (al-runner PR 9211 round 1, and the earlier ClearAll register PRs)

- PR 9211: the tree cell (`Store::Tree`) admitted List, Dictionary and RecordRef globals at three levels of nodes, while
  `register_as_measured` checked only Records and codeunits. A register List another variable shared, a node RecordRef
  that read a row, and a node RecordRef or FieldRef another variable shared ran flagged through the entry. A first fix
  counted holders of the RecordRef handle; `X := RR` gives `X` a new handle on the same record buffer
  (`recordref_variant::own_copy`), so the count stayed 1. Fix: `tree_ref_as_measured` counts holders of the buffer,
  less the instance's own RecordRef, FieldRef and KeyRef globals, and checks `state_stamp::no_row_io`.

## 32. An assumption serves a probe's first observe round that BC did not answer stably (al-runner PR 9256 round 1)

- PR 9256 served the cells of `SeqNextHubFunction.al` as merged in corpus PR 1580 (no Commit after OnRun). Corpus issue
  1595 (BC 29.0) and issue 1614 (BC 28.5, even with the commits added later) showed test b reading the sequence as
  missing now and then. The fix refuses every sequence OnRun inserted until reworked cells are pinned.

## 39. A served shape the cited probe does not measure, filed as a follow-up (three reviews, 2026-11-29)

- PR 9501: four `GetLastErrorObject` raise shapes were served but not measured. Measured on a local BC, all four
  matched.
- PR 9572: an earlier read-only test before test a was served. The gate was narrowed to the measured shape.
- PR 9568: a refused Disabled codeunit was served without a measurement (issue 9579).

## 40. A TryFunction in the shape, gated without whether its result is used (al-runner PR 9564 rounds 1 and 3)

- Round 1 H1: the caller gate accepted any TryFunction caller. Its cells used the result (`if TryVar(...) then`). A
  discarded result and `asserterror` around the call let the error go on, and BC answered differently there. Fix: cells
  for both caller shapes (corpus PR 1669 `VarArg_TryResultDiscarded`, `VarArg_CallerAndRecordOrigin`).
- Round 3 H1: the callee gate accepted any `[TryFunction]` callee. The one cell (`field_trycallee_1e16`) calls it as a
  statement; the entry said so, the gate did not read it. `if TrySetTo(Row.Amount, 1e16) then` was served with no cell.
  Fix: `decimal_fields_of` requires `try_call` false for a TryFunction callee.

## 42. A count stands for one composition: read the order too (al-runner PR 9722 rounds 6 to 8)

- Round 6: the gate read the frame depth alone. A chain of six procedure calls (D6, depth 7, the depth of the poster
  cells CD-CK that have a Codeunit.Run in the chain) was served with no cell.
- Round 7: the gate read the pair (depth, run frames). A Codeunit.Run whose OnRun commits (U1, depth 2 with one run
  frame) was served, though only a depth-2 commit with no run frame has a cell (CA).
- Round 8: the pair read no order. A Codeunit.Run straight from the body into a chain of two (R3, a Run first, depth 4
  with one run frame) was served with (4, 1), though CL has a procedure above its Run and CR has the Run last. Fix: the
  gate compares the whole frame sequence by equality with the cells' own (`PPRP` for CL, `PPPR` for CR, `PPPRPPP` for
  CD-CK); R3 and R7 (a Run first, then a chain to depth 7) keep main's answer.

## 43. A counter gate compares two snapshots and does not see what a frame or handler does outside them (al-runner PR 9722, Copilot round, train 9880)

- Comment 2: a table OnInsert trigger takes the sequence and returns. The body writes and commits, the failed test closes a
  page. Served, because the open trigger frame sits in both snapshots of the side-code count. Fix: `side_frames_open`, a
  gauge read at the insert, must be 0 (neighbor app `9473-seq-insert-in-trigger`, TI1, TI3-TI6).
- Comment 3: `IsolatedStorage.Set` before `P.Close()` in a PageHandler after the Commit(). Served, because
  `unmeasured_kind_calls` was read only from the insert to the Commit(). Fix: a handler counts every call kind
  (`9473-seq-pagehandler-extra-call`, PH2-PH6; PH6 is `NumberSequence.Next`, which `note_session_call` returned on early).
- Review high: the failed test's own body after the Commit() calls `IsolatedStorage.Set`, `UserId`, a DotNet method or
  `Codeunit.Run` on a record. Served, because no counter read builtin kinds in that window. Fix: `Measured::after_commit`
  with its own counter, an allowlist of what the cells' failed tests do there (`9473-seq-failed-body-extra-call`, F1-F4).
