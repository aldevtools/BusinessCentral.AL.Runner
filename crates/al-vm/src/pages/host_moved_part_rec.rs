//! A ListPart whose host's OnAfterGetRecord moved the part's Rec before the part's first read (al-runner issue 10668,
//! open item 3, from 10657).
//!
//! The host opens, its parts run their OnOpenPage (`open_parts`), the host reads its row and runs its OnAfterGetRecord, and
//! only then does each part read its rows (`sync_part`). When the host's OnAfterGetRecord calls a procedure of the part that
//! moves the part's Rec with `Rec.Get`, BC does not start the part's read where the procedure left Rec: Rec comes back to
//! the row the part's own OnOpenPage left, one OnAfterGetRecord of the part runs on that row, and then the part's open read
//! starts there, and the part shows that row.
//!
//! Measured by corpus PR 2072 (merged as e5f2752, not in the corpus pin), tests/al-language/pages/onopenpage-moves-rec/
//! OpenFirstRowWhich.al at e5f2752, :1027 HostMovesPartToSecond_OpenView_PartFirstRow, the same on BC 27.5, 28.5 and
//! 29.0: `open` `P:R2=Yes;R:R1;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, `current` `R1`. The host is
//! page 68781 (:529), the part page 68773 (:241), the part's procedure `MoveToSecond` (:289). Served under assumption
//! `host-moves-part-rec-before-first-read` until the probe is in the corpus pin. The Which of the part's first
//! OnFindRecord (`=>`) is not this module's: `open/landing.rs` `page_first_row` asks it.
//!
//! Only that shape is served (`host_move_measured`): the cell's host page, part page, table and called procedures line for
//! line (`HOST_PAGE`, `PART_PAGE`, `ROW_TABLE`, `CALLEES`, compared by `pinned_body`), the log in the cell's mode, a part
//! view of three rows, its OnOpenPage on the first, the procedure's `Rec.Get` on the second. Every other move of the part's
//! Rec before its first read (other code in a trigger, the table or the log, another page or control property, a view of
//! four rows, a Get onto the third row or back onto the first) keeps main's path, which reads from where Rec stands. Entry
//! points: `note_part_open_row` (by `parts.rs` `open_parts`), `part_rec_back_to_open_row` (by `parts.rs` `sync_part`).

use super::pinned_body::{Callees, Names, callees_with_calls_are, page_is, table_is};
use super::*;
use al_builtins::record_op::RecordOp;

/// The host, page 68781 "LT OFR Host Move" (OpenFirstRowWhich.al:529-557 at e5f2752), as `pinned_body::page_lines` writes
/// it: its OnAfterGetRecord's `CurrPage.Lines.Page.MoveToSecond()` is written `CurrPage.Lines.MoveToSecond()`.
const HOST_PAGE: &[&str] = &[
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field «A» in - = No. {applicationarea=All}",
    "part «C» in - page «P» {applicationarea=All}",
    "trigger onopenpage: begin Rec.Init(); Rec.\"No.\" := '«h»'; Rec.Insert(); end",
    "trigger onaftergetrecord: begin CurrPage.«C».«M»(); end",
];

/// The part, page 68773 "LT OFR Part" (:241-303): its procedures are not page lines, and the one the host calls is a
/// callee (`CALLEES`).
const PART_PAGE: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater «R» in - {}",
    "field «N» in «R» = No. {applicationarea=All}",
    "field «D» in «R» = Name {applicationarea=All}",
    "trigger onopenpage: var «V»: Codeunit \"«L»\"; begin «V».Fill(Rec); end",
    "trigger onfindrecord: var «V»: Codeunit \"«L»\"; begin exit(«V».Find(Rec, Which)); end",
    "trigger onnextrecord: var «V»: Codeunit \"«L»\"; begin exit(«V».Next(Rec, Steps)); end",
    "trigger onaftergetrecord: var «V»: Codeunit \"«L»\"; begin «V».Add(('R:' + Rec.\"No.\")); end",
];

/// The table of both pages, table 68770 "LT OFR Row" (:52-65).
const ROW_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[10]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
];

/// The procedures the pages call: the part's `MoveToSecond` (:289-294), which logs the answer of one `Rec.Get`, and the log
/// codeunit 68771's `Add`, `Fill`, `Position`, `Insert`, `Find` and `Next` (:86-89, :101-188). What `Fill` and `Position`
/// do turns on the log's `Mode`, which the cell sets to `FirstRow` (:1032, `log_mode_is_first_row`).
const CALLEES: &[&str] = &[
    "\"«P»\".«M»: var «V»: Codeunit \"«L»\"; begin «V».Add(('«a»' + Format(Rec.Get('«b»')))); end",
    "\"«L»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«L»\".Fill: var Buffer: Record \"«T»\" temporary; begin if (Mode = option#CopyShared) then begin \
     Insert(Buffer, 'R1', 'alpha'); Insert(Buffer, 'R2', 'bravo'); Insert(Buffer, 'R3', 'charlie'); Buffer.FindFirst(); \
     Row.Copy(Buffer, true); exit; end; case Mode of option#OneRow, option#OneRowFirst: begin Insert(Row, 'R1', 'alpha'); \
     end; option#Reverse, option#ReverseFindEq: begin Insert(Row, 'R3', 'charlie'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R1', 'alpha'); end; else begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R3', 'charlie'); end; end; Position(Row); end",
    "\"«L»\".Position: begin case Mode of option#FirstRow, option#OneRowFirst: begin Row.FindFirst(); end; \
     option#SecondRow: begin Row.Get('R2'); end; option#GetFirst: begin Row.Get('R1'); end; option#Filtered: begin \
     Row.SetRange(field#0, 'R2', 'R3'); Row.FindFirst(); end; option#FindMinus: begin Row.Find('-'); end; \
     option#FindSetFirst: begin Row.FindSet(); end; option#LastBack: begin Row.FindLast(); Row.Next((- 1)); \
     Row.Next((- 1)); end; option#BySystemId: begin Row.GetBySystemId(FirstRowId); end; option#ReverseFindEq: begin \
     Row.Find('='); end; end; end",
    "\"«L»\".Insert: begin Row.Init(); Row.\"No.\" := No; Row.\"Name\" := RowName; Row.Insert(); if (No = 'R1') then \
     begin FirstRowId := Row.\"SystemId\"; end; end",
    "\"«L»\".Find: begin Found := Row.Find(Which); Add(((('F:' + Which) + '=') + Format(Found))); end",
    "\"«L»\".Next: begin Moved := Row.Next(Steps); Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end",
];

impl Session {
    /// The part `child` ran its OnOpenPage as its host opened (`open_parts`): it keeps the fields of Rec as that left them,
    /// until its first read (`part_rec_back_to_open_row`) or its close.
    pub(super) fn note_part_open_row(&self, child: &St) {
        if !child.borrow().open || !self.has_source(child) {
            return;
        }
        let fields = self.page_rec(child).borrow().fields.to_vec();
        child.borrow_mut().part_open_row = Some(fields);
    }

    /// The first read of part `child` (control `control` of `host`) after its open, with `open_row` the fields its OnOpenPage
    /// left on Rec: in the measured shape (see the module header) Rec comes back to that row and the part's OnAfterGetRecord
    /// runs on it, before the read. Elsewhere nothing changes.
    pub(super) fn part_rec_back_to_open_row(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        open_row: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        let Some(open_row) = open_row else {
            return Ok(());
        };
        if !self.host_move_measured(host, control, child, &open_row)? {
            return Ok(());
        }
        // Not in the corpus pin yet: corpus PR 2072, merged as e5f2752 (`host-moves-part-rec-before-first-read`).
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::HostMovesPartRecBeforeFirstRead);
        let rec = self.page_rec(child);
        let mut pk = self.table(&rec)?.primary_key(&open_row);
        self.ret_used = true;
        self.record_op(RecordOp::Get, &rec, &mut pk)?;
        self.populate_current(child)
    }

    /// The facts of OpenFirstRowWhich.al:1027, each by equality: the pages, table, code and log mode of
    /// `host_and_part_measured`; the part's view its primary key, ascending, with no filter and no mark, of three rows (R1,
    /// R2, R3); the row its OnOpenPage left (`open_row`) the first of them, as stored (`Rec.FindFirst()`); and Rec now on the
    /// second, as stored
    /// (the procedure's `Rec.Get('R2')`, `P:R2=Yes`). Another number of rows, or a move onto another position, is not
    /// measured and keeps main's path.
    fn host_move_measured(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        open_row: &[Value],
    ) -> Result<bool, Signal> {
        if !self.host_and_part_measured(host, control, child) {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        let view_measured = {
            let r = rec.borrow();
            r.filters.is_empty() && r.key == 0 && r.ascending && r.marks.is_empty() && !r.marked_only
        };
        if !view_measured {
            return Ok(false);
        }
        let rows = self.view_rows(&rec, 4)?;
        let [first, second, _] = rows.as_slice() else {
            return Ok(false);
        };
        let rec_fields = rec.borrow().fields.to_vec();
        Ok(Self::same_values(first, open_row) && Self::same_values(second, &rec_fields))
    }

    /// The pages and code of the cell, each line by equality (`HOST_PAGE`, `PART_PAGE`, `ROW_TABLE`, `CALLEES`), with no
    /// extension and no subscriber: the host, a page of its own that the test opened with OpenView (:1033-1036) and that
    /// stands on a row, calls a procedure of part `child` in its control `control`; and the log's `Mode` is `FirstRow`.
    fn host_and_part_measured(&self, host: &St, control: usize, child: &St) -> bool {
        let host_state = {
            let h = host.borrow();
            h.host.is_none() && h.opened_by_test && h.mode == PageMode::View && h.cursor == Cursor::Row
        };
        if !host_state || !self.has_source(host) || !self.has_source(child) {
            return false;
        }
        let host_object = host.borrow().object as usize;
        let part_object = child.borrow().object as usize;
        let table = self.page_rec(child).borrow().table as usize;
        let engine = self.engine();
        let part_control =
            (page_of(&engine, host).controls.get(control)).is_some_and(|c| c.part_page == Some(part_object));
        let mut names = Names::default();
        let mut callees = Callees::new();
        let pinned = part_control
            && page_is(&engine, host_object, HOST_PAGE, &mut callees, &mut names)
            && page_is(&engine, part_object, PART_PAGE, &mut callees, &mut names)
            && names.bound('P') == Some(engine.program.objects[part_object].name.as_str())
            && table_is(&engine, table, ROW_TABLE, &mut callees, &mut names)
            && callees_with_calls_are(&engine, &callees, CALLEES, &mut names);
        pinned
            && names
                .bound('L')
                .is_some_and(|log| self.log_mode_is_first_row(&engine.program, log))
    }

    /// Whether the `Mode` of the single instance of log codeunit `log` is `FirstRow`, as the cell sets it
    /// (`Log.SetMode(Mode::FirstRow)`, OpenFirstRowWhich.al:1032): `Fill` and `Position` then insert R1, R2 and R3 and
    /// leave Rec on R1 by `FindFirst`. Every other mode is another source of the part's rows, not measured with a host.
    fn log_mode_is_first_row(&self, program: &al_ir::Program, log: &str) -> bool {
        let Some(object) = program.objects.iter().position(|o| o.name == log) else {
            return false;
        };
        let Some(mode) = program.objects[object]
            .globals
            .iter()
            .position(|g| g.name.eq_ignore_ascii_case("Mode"))
        else {
            return false;
        };
        matches!(self.single_global(object, mode),
            Some(Value::Option(at, members)) if usize::try_from(at).ok().and_then(|i| members.get(i)).is_some_and(|m| m == "FirstRow"))
    }
}
