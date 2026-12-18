//! A ListPart's `CurrPage.Update(false)` asked while its host reads its row at the open, before the part's first read: the
//! part reads its whole view a second time, from `OnFindRecord('=>')` (al-runner issue 10668, open item 2, from 10656;
//! the runner read it once).
//!
//! Measured by corpus PR 2072 (merged as e5f2752, not yet in the pin), pages/onopenpage-moves-rec/OpenFirstRowWhich.al,
//! codeunit 68775 "LT OFR Tests", the same on BC 27.5, 28.5 and 29.0:
//! - `HostUpdatesPart_OpenView_PartFirstRow` (:1046): Card 68782 "LT OFR Host Update" (:560) over a temporary table, whose
//!   OnOpenPage inserts one row H and whose OnAfterGetRecord calls the part's `UpdateNoSave`; the part `Lines` is ListPart
//!   68773 "LT OFR Part" (:241), unlinked, over a temporary table, whose OnOpenPage inserts R1, R2 and R3 and calls
//!   `FindFirst()` (log codeunit 68771, :67, in mode FirstRow); `UpdateNoSave` logs `P:Update` and calls
//!   `CurrPage.Update(false)`. OpenView, close, OpenView again: `open` =
//!   `P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`,
//!   `current` = `R1`.
//! - `HostFieldUpdatesPart_OpenView_PartFirstRow` (:1167): Card 68784 "LT OFR Host Field Update" (:650), the same but for a
//!   field `PartUpdate` whose source `AskPartUpdate()` calls the part's `UpdateNoSave`, and no OnAfterGetRecord: the same
//!   `open` and `current`. So BC computes that field as the host reads its row at the open, before the part's first read
//!   (`compute_host_field_asking_part`); the runner computed it only when the test read it (`shown.rs`).
//!
//! The second read starts with the find. It is not the refill of `part_refill_from_host.rs` (`refill_part`), which first runs
//! the part's OnAfterGetRecord on the row it stands on (`R30;F(=>)`, corpus PR 2007): there the part's read ended with Rec
//! on another row than the one it shows; here Rec is still on the row shown, R1, after `N:-1=0`.
//! The Which the part's first read asks (`=>` on BC, `=><` in the runner) is not this module's: al-runner issue 10481 owns it.
//!
//! Corpus PR 2157 (merged as c339a45, not yet in the pin; the same on BC 27.5, 28.5 and 29.0) measures the neighbors, same file, cells
//! from :1342 to :4863, on both hosts (68782 cell first, then 68784):
//! - every open of the host after the earlier opens of it in the codeunit reads the part twice, also the variable's first
//!   open (each cell's `first`), and whatever steps that earlier open made, in any number and order: a part Next
//!   (`_FirstOpenPartNext_Reopen`, :1342 and :1434), two (`_FirstOpenPartTwoNext_Reopen`, :1664 and :1810), a part filter
//!   (`_FirstOpenPartFilter_Reopen`, :1365 and :1457), one that leaves no row (`_FirstOpenPartFilterNoRow_Reopen`, :1618
//!   and :1764), one on Name (`_FirstOpenPartFilterName_Reopen`, :1641 and :1787), two (`_FirstOpenPartTwoFilters_Reopen`,
//!   :1740 and :1886), a filter and a Next in either order (`_FirstOpenPartFilterNext_Reopen`, :1690 and :1836;
//!   `_FirstOpenPartNextFilter_Reopen`, :1715 and :1861), a read of a host field (`_FirstOpenHostRead_Reopen`, :1388 and
//!   :1480; `HostFieldUpdatesPart_FirstOpenFieldRead_Reopen`, :1526), AssertEquals reads, forty reads and an Insert of the
//!   test between two reads (`HostUpdatesPart_FirstOpenAssertEquals_Reopen` :1912, `_FirstOpenFortyReads_Reopen` :1936,
//!   `_FirstOpenTestInsert_Reopen` :1964), Visible, Editable, Enabled or Caption of HostNo (`_FirstOpenVisible_Reopen`
//!   :2141, `_FirstOpenEditable_Reopen` :2165, `_FirstOpenEnabled_Reopen` :2189, `_FirstOpenCaption_Reopen` :2213), a
//!   failed AssertEquals on it (`_FirstOpenFailedAssertEquals_Reopen` :2237), a Modify, a Delete or two Inserts of the
//!   test between two reads (`_FirstOpenTestModify_Reopen` :2262, `_FirstOpenTestDelete_Reopen` :2295,
//!   `_FirstOpenTwoInserts_Reopen` :2328; on 68784 the `again` of the read cells below, also after a part filter and a
//!   read of the field), or log mode OneRow (`_FirstOpenOneRow_Reopen`, :1412 and :1504), whose first open reads its one
//!   row twice;
//! - a read of the field after the open gives the value computed at the open and does not run its source again
//!   (`HostFieldUpdatesPart_Reopen_FieldReadOnce` :1551 and `_FieldReadTwice` :1580: `U`, each read's log empty), also
//!   to AssertEquals and after AssertEquals on the part's field, forty reads and that Insert (`_Reopen_FieldAssertEquals`
//!   :1998, `_Reopen_PartAssertEquals_FieldRead` :2029, `_Reopen_FortyReads_FieldRead` :2062,
//!   `_Reopen_TestInsert_FieldRead` :2100), after Visible, Enabled or Caption of HostNo and PartUpdate and Editable of
//!   HostNo (`_Reopen_Visible_FieldRead` :2365, `_Reopen_Editable_FieldRead` :2402, `_Reopen_Enabled_FieldRead` :2439,
//!   `_Reopen_Caption_FieldRead` :2476), a failed AssertEquals on the field (`_Reopen_FailedAssertEquals_FieldRead`
//!   :2513), a part filter or Next (`_Reopen_PartFilter_FieldRead` :2551, `_Reopen_PartNext_FieldRead` :2587: the part
//!   then on R2), and a Modify, a Delete or two Inserts of the test (`_Reopen_TestModify_FieldRead` :2624,
//!   `_Reopen_TestDelete_FieldRead` :2668, `_Reopen_TwoInserts_FieldRead` :2712);
//! - so does a read after the part's Last (`_Reopen_PartLast_FieldRead` :2766: Yes, R3), Next then Previous
//!   (`_Reopen_PartNextPrevious_FieldRead` :2840), Last then Previous (`_Reopen_PartLastPrevious_FieldRead` :3542: R2),
//!   two Next then Previous (`_Reopen_PartTwoNextPrevious_FieldRead` :3581: R2), three Next
//!   (`_Reopen_PartNextNo_FieldRead` :2879: Yes, Yes, No, R3), Visible and Editable of the part control
//!   (`_Reopen_PartVisible_FieldRead` :2996, `_Reopen_PartEditable_FieldRead` :3033), a SetValue of HostNo to the value it
//!   holds (`_Reopen_HostSetValue_FieldRead` :2920), to another (`_Reopen_HostSetValueOther_FieldRead` :3622) and to one
//!   longer than the field (`_Reopen_HostSetValueTooLong_FieldRead` :3663), and in corpus PR 2191 (open, head 01535e62)
//!   to '' and to its full length (`_Reopen_HostSetValueEmpty_FieldRead` :5954, `_Reopen_HostSetValueMaxLength_FieldRead`
//!   :5996; on BC each SetValue of this OpenView page returns with no error and leaves HostNo on H), after three rounds of
//!   Visible of HostNo, the part's Next and Caption of PartUpdate (`_Reopen_ThreeRounds_FieldRead` :6038: Next Yes, Yes, No,
//!   R3), and after the test's writes `part_find_again_writes.rs` names;
//! - the same `U` with an empty log after the part's Previous at R1 (`_Reopen_PartPrevious_FieldRead` :2803: No), the Edit
//!   action (`_Reopen_EditAction_FieldRead` :2958, whose step runs the source again and reads the part) and an
//!   Insert(true) into a table whose OnInsert sets a field (`_Reopen_TriggerTableInsert_FieldRead` :3204) or inserts a row
//!   of the page's table (corpus PR 2191 `_Reopen_TriggerRowInsert_FieldRead` :5725). These stay
//!   refused: at R1 the runner's Previous logs a `Next(-1)` BC does not read, the runner does not model what the Edit
//!   action reruns, and a trigger's code is general. So does a read after a SetValue that changed Rec in the runner
//!   (`PageState::tree_write_changed_rec`): BC's OpenView page keeps H, the runner keeps another value and refuses the
//!   page's save (al-runner issue 10754, main's setter). A SetValue that left Rec on H is served, also one the runner fails
//!   (a value longer than the field, which BC's OpenView page ignores with no error: issue 10754 again); the read after it
//!   finds what BC's does.
//!
//! The part filter's own read in those cells (`F:-=`, no `Next(-1)` after it) is not this module's: main reads it as it
//! did. An `As*` read of these fields does not compile as a statement (AL0192) and fails on their Code and Text values,
//! which the runner refuses before any later read; no cell measures it.
//!
//! Served for those cells only, under assumption `host-open-read-part-finds-again` until the probes are pinned:
//! - the code: the host page, the part page, their one table (the same object) and the whole log codeunit (its globals,
//!   signatures and attributes too: a `Text[5]` log, a by-value `Row` or an `[EventSubscriber]` on `Add` would run
//!   otherwise) read line for line as the probe's (`pinned_body`); they call no other object, and none has an extension or
//!   subscriber (`probe_host`);
//! - the open: the test's own OpenView of the host, still as opened, on its one row, of a page the session opened before,
//!   each earlier open of it a measured one: the test's OpenView, ending in this state, with only the calls the cells
//!   make (`measured_call`) and the writes of the test they make (`part_find_again_writes.rs` `plain_writes_since`),
//!   closed by TestPage.Close() (`warm_by_measured_opens`, `note_probe_host_closed`);
//! - the part: its only part, open on a row, its view plain and holding the rows of the log codeunit's mode (R1, R2 and R3
//!   in mode FirstRow, R1 in mode OneRow), Rec on the first, which its first read showed; its refresh asked by
//!   `Update(false)` from the host's read and none waiting before it;
//! - the field: its value computed at the open, read after those calls and writes only (`field_value_run_at_open`).
//!
//! Every other open keeps main's path: the part is not read again, and a host field is computed when the test reads it.
//! No cell observes the first open of a host in the session. A host of the field cell whose field this module computed
//! and whose part then is not in the measured state is refused, and so is a read of that field after any other call or
//! write: main's path would run its source a second time, and no cell shows that. The log keeps the second read's entries
//! after the test, so its instance carries the entry (`mark_single_assumed`): every later read of it is flagged, until
//! the session drops it.
//!
//! Entry points: `compute_host_field_asking_part` (by `list_factbox_new_line.rs` `sync_parts_at_list_open`, before the
//! parts read at the open), `find_part_again_at_open` (by `fn_controls.rs` `refresh_parts_then_fn_tail`, at the end of the
//! open).

use super::pinned_body::{Callees, Names, object_code_reads_as, page_is, table_is};
use super::pinned_shape::{TestCall, TreeCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

const ENTRY: Assumption = Assumption::HostOpenReadPartFindsAgain;

/// The lines of Card 68782 "LT OFR Host Update" (OpenFirstRowWhich.al:560-588; `pinned_body::page_lines`). `«T»` is the table,
/// `«P»` the part page.
const HOST_UPDATE_PAGE: [&str; 9] = [
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onopenpage: begin Rec.Init(); Rec.\"No.\" := 'H'; Rec.Insert(); end",
    "trigger onaftergetrecord: begin CurrPage.Lines.UpdateNoSave(); end",
];

/// The lines of Card 68784 "LT OFR Host Field Update" (OpenFirstRowWhich.al:650-680).
const HOST_FIELD_PAGE: [&str; 9] = [
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "field PartUpdate in - = call expr begin exit(AskPartUpdate()); end {applicationarea=All; caption='Part Update'}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onopenpage: begin Rec.Init(); Rec.\"No.\" := 'H'; Rec.Insert(); end",
];

/// Its procedure (`pinned_body::object_code_lines`).
const HOST_FIELD_CODE: [&str; 1] =
    ["local procedure AskPartUpdate(): Text: begin CurrPage.Lines.UpdateNoSave(); exit('U'); end"];

/// The lines of ListPart 68773 "LT OFR Part" (OpenFirstRowWhich.al:241-303). `«L»` is the log codeunit.
const PART_PAGE: [&str; 12] = [
    "PageType = ListPart",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field NoCtl in Rows = No. {applicationarea=All}",
    "field NameCtl in Rows = Name {applicationarea=All}",
    "trigger onopenpage: var Log: Codeunit \"«L»\"; begin Log.Fill(Rec); end",
    "trigger onfindrecord: var Log: Codeunit \"«L»\"; begin exit(Log.Find(Rec, Which)); end",
    "trigger onnextrecord: var Log: Codeunit \"«L»\"; begin exit(Log.Next(Rec, Steps)); end",
    "trigger onaftergetrecord: var Log: Codeunit \"«L»\"; begin Log.Add(('R:' + Rec.\"No.\")); end",
];

/// Its procedures.
const PART_CODE: [&str; 2] = [
    "procedure MoveToSecond(): var Log: Codeunit \"«L»\"; begin Log.Add(('P:R2=' + Format(Rec.Get('R2')))); end",
    "procedure UpdateNoSave(): var Log: Codeunit \"«L»\"; begin Log.Add('P:Update'); CurrPage.Update(false); end",
];

/// The object-level code of codeunit 68771 "LT OFR Log" (OpenFirstRowWhich.al:67-189; `pinned_body::object_code_lines`), whole:
/// the pages call its Fill, Find, Next and Add, and those call Position and Insert.
const LOG_CODE: [&str; 15] = [
    "SingleInstance = true",
    "var Entries: Text",
    "var FirstRowId: Guid",
    "var Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared",
    "procedure SetMode(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared): begin Mode := NewMode; end",
    "procedure Clear(): begin Entries := ''; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Dump(): Text: begin exit(Entries); end",
    "procedure FindsInOpen(): Boolean: begin exit((Mode = option#FirstRow)); end",
    "procedure Fill(var Row: Record \"«T»\"): var Buffer: Record \"«T»\" temporary; begin if (Mode = option#CopyShared) then begin Insert(Buffer, 'R1', 'alpha'); Insert(Buffer, 'R2', 'bravo'); Insert(Buffer, 'R3', 'charlie'); Buffer.FindFirst(); Row.Copy(Buffer, true); exit; end; case Mode of option#OneRow, option#OneRowFirst: begin Insert(Row, 'R1', 'alpha'); end; option#Reverse, option#ReverseFindEq: begin Insert(Row, 'R3', 'charlie'); Insert(Row, 'R2', 'bravo'); Insert(Row, 'R1', 'alpha'); end; else begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); Insert(Row, 'R3', 'charlie'); end; end; Position(Row); end",
    "procedure Position(var Row: Record \"«T»\"): begin case Mode of option#FirstRow, option#OneRowFirst: begin Row.FindFirst(); end; option#SecondRow: begin Row.Get('R2'); end; option#GetFirst: begin Row.Get('R1'); end; option#Filtered: begin Row.SetRange(field#0, 'R2', 'R3'); Row.FindFirst(); end; option#FindMinus: begin Row.Find('-'); end; option#FindSetFirst: begin Row.FindSet(); end; option#LastBack: begin Row.FindLast(); Row.Next((- 1)); Row.Next((- 1)); end; option#BySystemId: begin Row.GetBySystemId(FirstRowId); end; option#ReverseFindEq: begin Row.Find('='); end; end; end",
    "procedure InsertRows(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); Insert(Row, 'R3', 'charlie'); end",
    "local procedure Insert(var Row: Record \"«T»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); Row.\"No.\" := No; Row.\"Name\" := RowName; Row.Insert(); if (No = 'R1') then begin FirstRowId := Row.\"SystemId\"; end; end",
    "procedure Find(var Row: Record \"«T»\"; Which: Text): Boolean: begin Found := Row.Find(Which); Add(((('F:' + Which) + '=') + Format(Found))); end",
    "procedure Next(var Row: Record \"«T»\"; Steps: Integer): Integer: begin Moved := Row.Next(Steps); Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end",
];

/// The lines of table 68770 "LT OFR Row" (OpenFirstRowWhich.al:52-65; `pinned_body::table_lines`), the source of the hosts
/// and the part.
const TABLE: [&str; 4] = [
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[10]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
];

/// The rows the part's OnOpenPage inserts in mode FirstRow, by their primary key (OpenFirstRowWhich.al:123-125); in mode
/// OneRow the first alone (:114-115).
const PART_ROWS: [&str; 3] = ["R1", "R2", "R3"];

/// Which of the two cells' hosts a page is.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum ProbeHost {
    /// 68782: the host's OnAfterGetRecord asks the part's Update.
    AfterGetRecord,
    /// 68784: the source of field `PartUpdate` asks it.
    Field,
}

impl Session {
    /// Before the parts of host `st` read at its open: on the field cell's host, the field whose source asks the part's
    /// `Update` is computed, as BC computes it there (the module; `P:Update` before the part's first find), and its value is
    /// kept for the reads of the test (`field_value_run_at_open`).
    pub(super) fn compute_host_field_asking_part(&mut self, st: &St) -> Result<(), Signal> {
        if self.probe_host(st) != Some(ProbeHost::Field) || !self.probe_state_before_read(st)? {
            return Ok(());
        }
        let (idx, r) = {
            let engine = self.engine();
            let found = page_of(&engine, st)
                .controls
                .iter()
                .enumerate()
                .find_map(|(i, c)| match c.binding {
                    ir::Binding::Expr(r) if c.expr_call && c.name == "PartUpdate" => Some((i, r)),
                    _ => None,
                });
            let Some(found) = found else { return Ok(()) };
            found
        };
        assume(ENTRY);
        let value = self.control_routine(st, idx, r)?;
        st.borrow_mut().field_run_at_open = Some((idx, value));
        Ok(())
    }

    /// The names of the controls of host `st`, by index (`TreeCall::control`).
    fn control_names(&self, st: &St) -> Vec<String> {
        let engine = self.engine();
        page_of(&engine, st).controls.iter().map(|c| c.name.clone()).collect()
    }

    /// A read of control `idx` of `st` (`format.rs` `control_value`) when it is the field this module computed at the open:
    /// the value computed then, with no new run of its source, when every call since the open is one the cells make before
    /// such a read and every write of the test a plain one (`calls_since_open`; corpus PR 2157
    /// `HostFieldUpdatesPart_Reopen_*_FieldRead`, `_Reopen_FieldReadOnce`, `_FieldReadTwice` and
    /// `HostFieldUpdatesPart_FirstOpenFieldRead_Reopen`: `U` each time, the log of each read empty, the part on R1, or on
    /// R2 after its filter, Next or a Previous after two moves, R3 after its Last). `None` for every other control. After any other call or write the
    /// read is refused: the open ran the source already, and main's path, which runs it at the read, would run it a second
    /// time (the neighbors' `KeepTests.al`: a SetValue that changed Rec, the Edit action, a trigger write, the part's Previous answering
    /// No, and the writes `part_find_again_writes.rs` does not take: RunTrigger true through a RecordRef or outside the
    /// two-field shape, a RecordRef Insert outside it, a Modify of the NotBlank shape, a NotBlank = false field).
    pub(super) fn field_value_run_at_open(&self, st: &St, idx: usize) -> Result<Option<Value>, Signal> {
        if st.borrow().field_run_at_open.as_ref().is_none_or(|(i, _)| *i != idx) {
            return Ok(None);
        }
        let names = self.control_names(st);
        let s = st.borrow();
        let Some((_, value)) = s.field_run_at_open.as_ref() else {
            return Ok(None);
        };
        if !calls_since_open(&s, false, &names) {
            return unsupported(
                "reading a TestPage field whose source asked its part's CurrPage.Update(false) at the open, after a call or \
                 write no corpus cell makes before that read (corpus PR 2157; al-runner issue 10668)",
            );
        }
        assume(ENTRY);
        Ok(Some(value.clone()))
    }

    /// At the end of the open of `st`, before main's refresh of the parts its code asked (`refresh_parts_asked_by_host`):
    /// on either cell's host, the part whose `Update(false)` the host's read asked reads its whole view again from
    /// `OnFindRecord('=>')`; `waiting`: the parts whose refresh was asked before the open read. Any other shape keeps main's
    /// path. The field cell's host, whose field `compute_host_field_asking_part` computed, is refused when its part is not
    /// in the measured state; when that field did not run (another route or state), it keeps main's path too.
    pub(super) fn find_part_again_at_open(&mut self, st: &St, waiting: &[(usize, St)]) -> Result<(), Signal> {
        let Some(host) = self.probe_host(st) else {
            return Ok(());
        };
        // Whether this open ends in the probe's state: when the test closes it with measured steps only, it counts as a
        // measured earlier open of the page (`note_probe_host_closed`).
        let host_ok = waiting.is_empty() && Self::host_as_opened(&st.borrow());
        let ended = host_ok && self.shows_probe_rows(st, true)?;
        st.borrow_mut().open_ended_pinned = ended;
        let asked = st.borrow().parts[0].1.borrow().refresh.asked_by_update_false();
        if !ended || !asked || !self.warm_by_measured_opens(st) {
            // On the field cell's host only the field `compute_host_field_asking_part` computed asks the part's Update (the
            // pinned code has no other caller of `UpdateNoSave`): an ask means that field ran at this open.
            let asked = st.borrow().parts[0].1.borrow().refresh.asked_by_update();
            if host == ProbeHost::Field && asked {
                return unsupported(
                    "TestPage open of a host whose field source asks its part's CurrPage.Update(false), with the part not \
                     in the state corpus PR 2072 measured after its first read (al-runner issue 10668)",
                );
            }
            return Ok(());
        }
        let part = st.borrow().parts[0].1.clone();
        let rows = part.borrow().window.len();
        assume(ENTRY);
        // The log keeps what the second read adds after this test (SingleInstance): a later read of it carries the entry.
        if let Some(log) = self.part_log(&part) {
            self.mark_single_assumed(log, ENTRY);
        }
        part.borrow_mut().refresh.cancel();
        // A plain view of one or three rows: `=>` finds R1, which Rec stands on.
        if !self.nav_find(&part, "=>")? {
            return unsupported(
                "the second read at the open of a part whose host asked its Update found no row (corpus PRs 2072 and 2157 \
                 measure R1)",
            );
        }
        {
            let mut p = part.borrow_mut();
            p.window.clear();
            p.stale = false;
            p.landing_first = true;
        }
        let r = self.populate_window(&part);
        let mut p = part.borrow_mut();
        p.landing_first = false;
        p.window_from_start = true;
        if r.is_ok() && p.window.len() != rows {
            return unsupported(
                "the second read at the open of a part showed other rows than its first read (not measured)",
            );
        }
        r
    }

    /// Which cell's host `st` is, by its code alone: the host page, its part, their table and the log codeunit they call read
    /// line for line as the probe's (`pinned_body`), with no extension or subscriber. It runs at every list open of a page
    /// with one part, so the page triggers are compared first: they turn away almost every other page before the line-for-line
    /// pins render anything.
    fn probe_host(&self, st: &St) -> Option<ProbeHost> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let (part, table) = {
            let h = st.borrow();
            match (&h.parts[..], h.hidden_parts.is_empty()) {
                ([(_, p)], true) => (p.borrow().object as usize, self.page_source_table(p)?),
                _ => return None,
            }
        };
        // The host shows the part's table, the same object (a table of the same name in another namespace is another).
        if self.page_source_table(st)? != table {
            return None;
        }
        let program = &engine.program;
        if !triggers_are(
            program,
            part,
            &["onaftergetrecord", "onfindrecord", "onnextrecord", "onopenpage"],
        ) {
            return None;
        }
        [
            (
                ProbeHost::AfterGetRecord,
                &HOST_UPDATE_PAGE[..],
                &[][..],
                &["onaftergetrecord", "onopenpage"][..],
            ),
            (
                ProbeHost::Field,
                &HOST_FIELD_PAGE[..],
                &HOST_FIELD_CODE[..],
                &["onopenpage"][..],
            ),
        ]
        .into_iter()
        .find(|(_, page, code, triggers)| {
            let (mut callees, mut names) = (Callees::new(), Names::default());
            triggers_are(program, object, triggers)
                && page_is(&engine, object, page, &mut callees, &mut names)
                && object_code_reads_as(program, object, code, &mut callees, &mut names)
                && names.line_is(&program.objects[object].name, "«H»")
                && page_is(&engine, part, &PART_PAGE, &mut callees, &mut names)
                && object_code_reads_as(program, part, &PART_CODE, &mut callees, &mut names)
                && names.line_is(&program.objects[part].name, "«P»")
                && names.line_is(&program.objects[table].name, "«T»")
                && table_is(&engine, table, &TABLE, &mut callees, &mut names)
                && fields_declare_nothing(program, table)
                && log_is(&engine, &callees, [object, part], &mut names)
        })
        .map(|(host, _, _, _)| host)
    }

    /// Host `st` closed: an open that ended in the probe's state (`open_ended_pinned`), that the test closed with
    /// TestPage.Close() and in which the test made measured steps only (`calls_since_open`) counts as a measured earlier
    /// open of its page (`warm_by_measured_opens`).
    pub(super) fn note_probe_host_closed(&mut self, st: &St) {
        let names = self.control_names(st);
        let (object, measured) = {
            let mut s = st.borrow_mut();
            let ended = std::mem::take(&mut s.open_ended_pinned);
            (
                s.object,
                ended && s.closed_by == Some(ClosedBy::TestClose) && calls_since_open(&s, true, &names),
            )
        };
        if measured {
            *self.pages.measured_host_opens.entry(object).or_default() += 1;
        }
    }

    /// Whether host `st` opened before in this session, and every earlier open of it was a measured one
    /// (`note_probe_host_closed`). Corpus PR 2157 measures the second read on such an open, whether it is the variable's
    /// first open (each cell's `first`) or its second (`open`), and corpus PR 2072 on the second open of its two cells,
    /// whose first open is the page's first in the session (unobserved). No cell observes the page's first open in the session
    /// (the file's header): it keeps main's path, and so does an open after any earlier open the corpus does not measure
    /// (another route, mode, step or close, or one still open).
    fn warm_by_measured_opens(&self, st: &St) -> bool {
        let object = st.borrow().object;
        let earlier = self
            .pages
            .object_opens
            .get(&object)
            .copied()
            .unwrap_or(0)
            .saturating_sub(1);
        earlier > 0 && self.pages.measured_host_opens.get(&object).copied().unwrap_or(0) == earlier
    }

    /// The state of the cells' open before the part's first read: the test's own OpenView of host `st`, on a page the
    /// session opened before with measured opens only (`warm_by_measured_opens`), with the part's rows as the probe has them
    /// and no row read yet (`shows_probe_rows`).
    fn probe_state_before_read(&mut self, st: &St) -> Result<bool, Signal> {
        Ok(
            Self::host_as_opened(&st.borrow())
                && self.warm_by_measured_opens(st)
                && self.shows_probe_rows(st, false)?,
        )
    }

    /// Host `h` is the test's own OpenView, still as opened, on a row, with no draft and nothing typed.
    fn host_as_opened(h: &PageState) -> bool {
        h.test_open_view() && h.still_as_opened() && h.cursor == Cursor::Row && !h.draft && !h.dirty
    }

    /// The rows of the probe: host `st` holds one row, and its part is open, its view plain (`rec_view_is`) and holding the
    /// rows of the log codeunit's mode (`log_mode_rows`), Rec on the first. Without `read`, before the part's first read:
    /// the part stands on no row yet. With `read`, after it: the part stands on a row and showed those rows.
    fn shows_probe_rows(&mut self, st: &St, read: bool) -> Result<bool, Signal> {
        let part = st.borrow().parts[0].1.clone();
        let part_ok = {
            let p = part.borrow();
            let cursor = if read { Cursor::Row } else { Cursor::None };
            p.open && p.cursor == cursor && !p.draft && !p.dirty
        };
        let Some(want) = self.log_mode_rows(&part) else {
            return Ok(false);
        };
        if !part_ok || !self.rec_view_is(&part, 0) || self.view_row_count(st)? != 1 {
            return Ok(false);
        }
        let rec = self.page_rec(&part);
        let rows = self.view_rows(&rec, want.len() + 1)?;
        let table = self.table(&rec)?;
        let keys: Vec<Vec<Value>> = rows.iter().map(|r| table.primary_key(r)).collect();
        let rows_measured = keys.len() == want.len()
            && keys
                .iter()
                .zip(want)
                .all(|(k, want)| matches!(&k[..], [Value::Code(c)] if c.as_str() == *want));
        if !rows_measured || !Self::same_key(&self.row_key(&rec)?, &keys[0]) {
            return Ok(false);
        }
        let p = part.borrow();
        Ok(!read
            || (p.window.len() == want.len() && p.window.iter().zip(&keys).all(|(w, k)| Self::same_key(&w.key, k))))
    }

    /// The rows of the log codeunit's mode, held in its global `Mode` (the cells' `Log.SetMode`): FirstRow, whose OnOpenPage
    /// inserts R1, R2 and R3 and ends with `Rec.FindFirst()` (OpenFirstRowWhich.al:1052 and :1173), and OneRow, which
    /// inserts R1 alone (corpus PR 2157 `HostUpdatesPart_FirstOpenOneRow_Reopen` and `HostFieldUpdatesPart_FirstOpenOneRow_Reopen`
    /// `first`). `None` in every other mode.
    fn log_mode_rows(&self, part: &St) -> Option<&'static [&'static str]> {
        let engine = self.engine();
        let program = &engine.program;
        let log = self.part_log(part)?;
        let slot = program.objects[log].globals.iter().position(|g| g.name == "Mode")?;
        let instance = self.singletons.get(&log)?;
        let globals = &instance.borrow().globals;
        let Some(Value::Option(n, members)) = globals.get(slot) else {
            return None;
        };
        match usize::try_from(*n)
            .ok()
            .and_then(|n| members.get(n))
            .map(String::as_str)
        {
            Some("FirstRow") => Some(&PART_ROWS[..]),
            Some("OneRow") => Some(&PART_ROWS[..1]),
            _ => None,
        }
    }

    /// The log codeunit the triggers of `part` call: the type of their local `Log`.
    fn part_log(&self, part: &St) -> Option<usize> {
        let engine = self.engine();
        let object = part.borrow().object as usize;
        engine.program.objects[object]
            .routines
            .iter()
            .flat_map(|r| r.locals.iter())
            .find_map(|l| match l.ty {
                al_builtins::value::RtType::Codeunit(c) if l.name == "Log" => Some(c as usize),
                _ => None,
            })
    }
}

/// Whether every call of the test on host `s` and its part since the open, for any number of calls and in any order
/// (`tree_call_set`), is one corpus PR 2157 makes on both hosts (`measured_call`), the host's `Close` too with `close`,
/// and every write of the test before the first call or between two one the cells make (`tree_gap_not_plain`,
/// `part_find_again_writes.rs`). The host is a top-level page (`host_as_opened`): no call on it is on a part of a part.
fn calls_since_open(s: &PageState, close: bool, names: &[String]) -> bool {
    let closing = |c: &TreeCall| close && c.part.is_none() && c.call == TestCall::Page(PageMethod::Close) && !c.failed;
    let name = |c: &TreeCall| c.control.and_then(|i| names.get(i)).map(String::as_str);
    !s.tree_gap_not_plain
        && !s.tree_write_changed_rec
        && s.tree_call_set.iter().all(|c| measured_call(c, name(c)) || closing(c))
}

/// A call corpus PR 2157 makes on a host, or on its part, before a read of the field and in an earlier open, as it ended
/// there (`TreeCall::no` is any answer No, also `Editable()` answering No):
/// - `Value()` and `AssertEquals` of any field, answered (`_HostRead_`, `_FieldRead_`, `_AssertEquals_`, `_FortyReads_`);
///   on the host also a failed `AssertEquals` (`_FailedAssertEquals_`). The `As*` reads are not among them: on the cells'
///   Code and Text fields each fails, and the runner refuses that conversion before any later read;
/// - on the host's field `name`, as it answered there: `Visible` and `Enabled` answering Yes and `Caption` of `HostNo` and
///   `PartUpdate`, and `Editable` of `HostNo` (`_Visible_`, `_Enabled_`, `_Caption_`, `_Editable_`). The set holds each
///   running call as answered Yes, so a No answer of `Editable` is not told apart; on the pinned host, opened by OpenView
///   with no Edit action in this list, `HostNo` answers No, the cells' answer;
/// - a SetValue (or the `Value` setter, the same TestField call) of `HostNo`, also one the runner fails (`_HostSetValue_`,
///   `_HostSetValueOther_`, `_HostSetValueTooLong_`: on BC none fails and HostNo stays H); `calls_since_open` also asks
///   that none changed Rec (`PageState::tree_write_changed_rec`);
/// - the part's `Next` and `Last`, whatever they answer, its `Previous` answering Yes, and its filter (`_PartNext_`,
///   `_PartTwoNext_`, `_PartNextNo_`: the third answers No, `_PartNextPrevious_`, `_PartLastPrevious_`,
///   `_PartTwoNextPrevious_`, `_PartLast_`, `_PartFilter*_`, `_PartTwoFilters_`); `Visible` (Yes) and `Editable` (No) of
///   the part control (`_PartVisible_`, `_PartEditable_`). A `Previous` answering No (`_PartPrevious_`: at R1 the runner
///   logs a `Next(-1)` BC does not read), an action and every other call are not among them (the module header).
fn measured_call(c: &TreeCall, name: Option<&str>) -> bool {
    let on_host = c.part.is_none();
    let field = on_host && !c.failed && matches!(name, Some("HostNo" | "PartUpdate"));
    match c.call {
        TestCall::Read => !c.failed,
        TestCall::Other(PageMethod::AssertEquals) => !c.failed || on_host,
        TestCall::Other(PageMethod::Visible | PageMethod::Enabled) => field && !c.no,
        TestCall::Other(PageMethod::Caption) => field,
        TestCall::Other(PageMethod::Editable) => field && name == Some("HostNo"),
        // A SetValue of HostNo, also one that failed, that left Rec as it was (`PageState::tree_write_changed_rec`).
        TestCall::Write(_) => on_host && name == Some("HostNo"),
        TestCall::Page(PageMethod::Next | PageMethod::Last) => !on_host && !c.failed,
        TestCall::Page(PageMethod::Previous) => !on_host && !c.failed && !c.no,
        TestCall::Page(PageMethod::Visible | PageMethod::Editable) => !on_host && !c.failed,
        TestCall::Page(PageMethod::Filter) | TestCall::Other(PageMethod::SetFilter) => !on_host && !c.failed,
        _ => false,
    }
}

/// Whether no field of table `object` declares a property, as none of the probe's does (OpenFirstRowWhich.al:52-65):
/// `pinned_body::table_lines` writes a field's properties only with a TableRelation, and one such as `NotBlank` changes what
/// the table does (review of al-runner PR 10673, 2026-12-11).
fn fields_declare_nothing(program: &ir::Program, object: usize) -> bool {
    program.objects[object].table.as_ref().is_some_and(|t| {
        // The platform's own fields (SystemId and the audit fields) every table has.
        t.fields
            .iter()
            .filter(|f| f.id < 2_000_000_000)
            .all(|f| f.properties.is_empty())
    })
}

/// Whether page `object` declares exactly the page triggers `want` (lower-case names, sorted), with no extension trigger.
fn triggers_are(program: &ir::Program, object: usize, want: &[&str]) -> bool {
    let Some(page) = program.objects[object].page.as_ref() else {
        return false;
    };
    let mut have: Vec<&str> = page.triggers.iter().map(|(n, _)| n.as_str()).collect();
    have.sort_unstable();
    page.ext_triggers.is_empty() && have == want
}

/// Whether the procedures `callees` the host and the part call are theirs or those of one other object, the log, whose
/// whole code reads as `LOG_CODE`, which calls only itself and has no subscriber.
fn log_is(engine: &crate::Engine, callees: &Callees, pages: [usize; 2], names: &mut Names) -> bool {
    let program = &engine.program;
    let mut others: Vec<usize> = callees.iter().map(|&(o, _)| o).filter(|o| !pages.contains(o)).collect();
    others.sort_unstable();
    others.dedup();
    let [log] = others[..] else {
        return false;
    };
    let mut inner = Callees::new();
    !engine.events.any_subscriber_of(log)
        && object_code_reads_as(program, log, &LOG_CODE, &mut inner, names)
        && names.line_is(&program.objects[log].name, "«L»")
        && inner.iter().all(|&(o, _)| o == log)
}
