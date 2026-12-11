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
//! Which Which the part's first read asks (`=>` on BC, `=><` in the runner) is `open/first_row_which.rs`'s (al-runner issue
//! 10481), not this module's.
//!
//! Served for those two cells only, under assumption `host-open-read-part-finds-again` until the probe is pinned: the host
//! page, the part page, their one table (the same object) and the whole log codeunit (its globals, signatures and attributes
//! too: a `Text[5]` log, a by-value `Row` or an `[EventSubscriber]` on `Add` would run otherwise) read line for line as the
//! probe's (`pinned_body`), they call no other object, and none has an extension or subscriber; the test's own OpenView of
//! the host, still as opened, on its one row, after the variable's first open, an OpenView in the same test method with no
//! built-in View or Edit taken, that the test closed (the cells observe that second open); the part its only part, open on
//! a row, its view plain and holding three rows, Rec on the first, which its first read showed (the log codeunit in mode
//! FirstRow); its refresh asked by `Update(false)` from the host's read and none waiting before it. Every other shape
//! keeps main's path: the part is not read again, and a host field is computed when the test reads it. A host of the field
//! cell whose field this module computed and whose part then is not in the measured state is refused, and so is a read of
//! that field after the open. The log keeps the second read's entries after the test, so its instance carries the entry
//! (`mark_single_assumed`): every later read of it is flagged, until the session drops it.
//!
//! Entry points: `compute_host_field_asking_part` (by `list_factbox_new_line.rs` `sync_parts_at_list_open`, before the
//! parts read at the open), `find_part_again_at_open` (by `fn_controls.rs` `refresh_parts_then_fn_tail`, at the end of the
//! open).

use super::pinned_body::{Callees, Names, object_code_reads_as, page_is, table_is};
use super::state::{EarlierOpen, PriorOpen};
use super::*;
use al_builtins::assumptions::{Assumption, assume};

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

/// The rows the part's OnOpenPage inserts in mode FirstRow, by their primary key (OpenFirstRowWhich.al:105-107).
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
    /// `Update` is computed, as BC computes it there (the module; `HostFieldUpdatesPart_OpenView_PartFirstRow` `P:Update`
    /// before the part's first find). Its value is not kept, and a later read of the field at this open is refused
    /// (`refuse_read_of_field_run_at_open`): the cells never read it.
    pub(super) fn compute_host_field_asking_part(&mut self, st: &St) -> Result<(), Signal> {
        if self.probe_host(st) != Some(ProbeHost::Field) || !self.probe_state(st, false)? {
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
        self.control_routine(st, idx, r)?;
        st.borrow_mut().field_run_at_open = Some(idx);
        Ok(())
    }

    /// A read of control `idx` of `st` (`format.rs` `control_value`): refused when it is the field this module computed at
    /// the open. No case measures whether BC shows the value it computed then or runs the source again (the field cell
    /// reads `H.Lines.NoCtl.Value()` only, OpenFirstRowWhich.al:1178).
    pub(super) fn refuse_read_of_field_run_at_open(&self, st: &St, idx: usize) -> Result<(), Signal> {
        if st.borrow().field_run_at_open == Some(idx) {
            return unsupported(
                "reading a TestPage field whose source asked its part's CurrPage.Update(false) at the open (corpus PR 2072 \
                 measures that run, not a later read; al-runner issue 10668)",
            );
        }
        Ok(())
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
        if !waiting.is_empty() || !self.probe_state(st, true)? {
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
        assume(ENTRY);
        // The log keeps what the second read adds after this test (SingleInstance): a later read of it carries the entry.
        if let Some(log) = self.part_log(&part) {
            self.mark_single_assumed(log, ENTRY);
        }
        part.borrow_mut().refresh.cancel();
        // Three rows and a plain view: `=>` finds R1, which Rec stands on.
        if !self.nav_find(&part, "=>")? {
            return unsupported(
                "the second read at the open of a part whose host asked its Update found no row (corpus PR 2072 measures R1)",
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

    /// The state of the cells' open: the test's own OpenView of host `st`, still as opened, on its one row, after an earlier
    /// OpenView of the same variable in the same test method that the test closed; the log codeunit
    /// in mode FirstRow; the part open, its view plain (`rec_view_is`) and holding R1, R2 and R3, Rec on R1. Without `read`,
    /// before the part's first read: the part stands on no row yet. With `read`, after it: the part stands on a row, showed
    /// those three rows, and its refresh was asked by `Update(false)`.
    fn probe_state(&mut self, st: &St, read: bool) -> Result<bool, Signal> {
        let part = st.borrow().parts[0].1.clone();
        let host_ok = {
            let h = st.borrow();
            // The cells open, close and open again the same variable in one test method, and observe the second open
            // (OpenFirstRowWhich.al:1052-1056): the first open of a page in the session can read otherwise (the file's
            // header), and its log here is not observed. That first open was the variable's first, the test's own OpenView,
            // with no built-in View or Edit taken, closed by TestPage.Close(); a third open is not measured.
            let prior = PriorOpen {
                closed: EarlierOpen {
                    mode: PageMode::View,
                    test_close: true,
                    test_method: h.opened_in_test_method,
                },
                opened_by_test: Some(PageMode::View),
                mode_action_taken: false,
                first: true,
            };
            h.test_open_view()
                && h.prior_open == Some(prior)
                && h.still_as_opened()
                && h.cursor == Cursor::Row
                && !h.draft
                && !h.dirty
        };
        let part_ok = {
            let p = part.borrow();
            let cursor = if read { Cursor::Row } else { Cursor::None };
            p.open && p.cursor == cursor && !p.draft && !p.dirty
        };
        if !host_ok || !part_ok || !self.log_in_first_row_mode(&part) || !self.rec_view_is(&part, 0) {
            return Ok(false);
        }
        if self.view_row_count(st)? != 1 {
            return Ok(false);
        }
        let rec = self.page_rec(&part);
        let rows = self.view_rows(&rec, PART_ROWS.len() + 1)?;
        let table = self.table(&rec)?;
        let keys: Vec<Vec<Value>> = rows.iter().map(|r| table.primary_key(r)).collect();
        let rows_measured = keys.len() == PART_ROWS.len()
            && keys
                .iter()
                .zip(PART_ROWS)
                .all(|(k, want)| matches!(&k[..], [Value::Code(c)] if c.as_str() == want));
        if !rows_measured || !Self::same_key(&self.row_key(&rec)?, &keys[0]) {
            return Ok(false);
        }
        if !read {
            return Ok(true);
        }
        let p = part.borrow();
        Ok(p.refresh.asked_by_update_false()
            && p.window.len() == PART_ROWS.len()
            && p.window.iter().zip(&keys).all(|(w, k)| Self::same_key(&w.key, k)))
    }

    /// The log codeunit the part's triggers call holds mode FirstRow in its global `Mode` (the cells' `Log.SetMode(Mode::FirstRow)`,
    /// OpenFirstRowWhich.al:1052 and :1173): its OnOpenPage then ends with `Rec.FindFirst()`.
    fn log_in_first_row_mode(&self, part: &St) -> bool {
        let engine = self.engine();
        let program = &engine.program;
        let Some(log) = self.part_log(part) else {
            return false;
        };
        let Some(slot) = program.objects[log].globals.iter().position(|g| g.name == "Mode") else {
            return false;
        };
        self.singletons.get(&log).is_some_and(|i| {
            matches!(i.borrow().globals.get(slot), Some(Value::Option(0, members)) if members.first().is_some_and(|m| m == "FirstRow"))
        })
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
