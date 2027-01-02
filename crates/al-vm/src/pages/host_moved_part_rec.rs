//! A ListPart whose host's OnAfterGetRecord moved the part's Rec before the part's first read (al-runner issue 10668,
//! open item 3, from 10657; issue 11293 for a Get onto the first row).
//!
//! The host opens, its parts run their OnOpenPage (`open_parts`), the host reads its row and runs its OnAfterGetRecord, and
//! only then does each part read its rows (`sync_part`). When the host's OnAfterGetRecord calls a procedure of the part that
//! moves the part's Rec with `Rec.Get` off the row the part's own OnOpenPage left, BC does not start the part's read where
//! the procedure left Rec: Rec comes back to that row, one OnAfterGetRecord of the part runs on it, and then the part's open
//! read starts there, asking OnFindRecord `=>`, and the part shows that row. A Get onto the row OnOpenPage left moves
//! nothing: no OnAfterGetRecord of its own runs, and the read starts there with `=>`.
//!
//! Measured on BC 27.5, 28.5 and 29.0 alike:
//! - corpus PR 2072 (merged as e5f2752), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al at e5f2752,
//!   :1027 HostMovesPartToSecond_OpenView_PartFirstRow: rows R1, R2, R3, Get onto R2: `open`
//!   `P:R2=Yes;R:R1;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, `current` `R1` (host page 68781 :529, part
//!   page 68773 :241, its procedure `MoveToSecond` :289);
//! - corpus PR 2141 (merged as 9a79f35), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowCopyAndMoves.al at 9a79f35: the Get
//!   onto R2 and onto R3 over rows R1, R2, R3 (:996, :1015) and over R1, R2, R3, R4 (:1053, :1072), each `P:R<n>=Yes;R:R1;`
//!   and then the plain host's read from R1 (:939, :958), `current` `R1` (hosts 68839 :364, 68840 :395 and 68841 :426, part 68837
//!   :267); the Get onto R1 (:977, :1034) gives `P:R1=Yes;` and then the plain host's read.
//! - corpus PR 2620 (merged as e8cff97, not in the corpus pin), tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowFirstOpenMoves.al, codeunit 68515
//!   `FirstOpen_HostMovesPartTo*`: the same six Gets of 2141 on a first open (host and part pages nothing opened before,
//!   opened once) give the same logs, so for that cell an earlier open of the host is no fact of this gate. No cell
//!   measures a first open of 2072's :1027.
//!
//! Served under assumption `host-moves-part-rec-before-first-read` until the probes are in the corpus pin.
//!
//! Only those shapes are served (`host_move_measured`): one cell's host page, part page and table line for line (`HOST_PAGE`,
//! `PART_PAGE`, `ROW_TABLE`), the part's procedure the host calls with its signature (`PART_PROCEDURE`), and the one log
//! codeunit the pages call, whole, every procedure with its signature (its `Cell`'s `log`), compared by `pinned_body`; that
//! log in a measured mode; its OnOpenPage on the first row of the view; and the procedure's `Rec.Get` on a row position
//! that cell measured. Every other move of the part's Rec before its first read (other code or signatures in a trigger, a
//! procedure, the table or the log, another page or control property, another number of rows or another position) keeps
//! main's path. Entry points: `note_part_open_row` (by `parts.rs` `open_parts`), `part_rec_back_to_open_row` (by
//! `parts.rs` `sync_part`).

use super::pinned_body::{Callees, Names, object_code_reads_as, page_is, procedure_line, table_is};
use super::*;
use al_builtins::record_op::RecordOp;

/// The host, page 68781 "LT OFR Host Move" (OpenFirstRowWhich.al:529-557 at e5f2752), and pages 68839, 68840 and 68841
/// of OpenFirstRowCopyAndMoves.al (:364-393, :395-424, :426-455 at 9a79f35), as `pinned_body::page_lines` writes them: the
/// OnAfterGetRecord's `CurrPage.Lines.Page.MoveToSecond()` is written `CurrPage.Lines.MoveToSecond()`.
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

/// The part, page 68773 "LT OFR Part" (OpenFirstRowWhich.al:241-303) and page 68837 "LT OFC Part"
/// (OpenFirstRowCopyAndMoves.al:267-335): its procedures are not page lines, and the one the host calls reads as
/// `PART_PROCEDURE`.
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

/// The table of both pages, table 68770 "LT OFR Row" (OpenFirstRowWhich.al:52-65) and table 68833 "LT OFC Row"
/// (OpenFirstRowCopyAndMoves.al:36-49).
const ROW_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[10]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
];

/// The part's procedure the host calls, with its signature (`pinned_body::procedure_line`; OpenFirstRowWhich.al:289-294
/// `MoveToSecond`, OpenFirstRowCopyAndMoves.al:315-334 `MoveToFirst`, `MoveToSecond`, `MoveToThird`): it logs the answer of
/// one `Rec.Get`.
const PART_PROCEDURE: &str =
    "procedure «M»(): var «V»: Codeunit \"«L»\"; begin «V».Add(('«a»' + Format(Rec.Get('«b»')))); end";

/// One probe's code and what it measured: its log codeunit whole, as `pinned_body::object_code_lines` writes it (its
/// properties, globals, and every procedure with its signature and body), the modes of the log it ran the host move in,
/// and each position measured as (rows in the part's view, the index of the row the host's Get left Rec on), the row
/// OnOpenPage left being the first.
struct Cell {
    log: &'static [&'static str],
    modes: &'static [&'static str],
    positions: &'static [(usize, usize)],
}

/// The cells: OpenFirstRowWhich.al at e5f2752 (log 68771, mode FirstRow :1032, the Get onto R2 of three rows :1027) and
/// OpenFirstRowCopyAndMoves.al at 9a79f35 (log 68834, modes FirstRow and FourRows :977-1090, the Get onto R1, R2 and R3 of
/// three and of four rows).
const CELLS: [Cell; 2] = [
    Cell {
        log: OFR_LOG,
        modes: &["FirstRow"],
        positions: &[(3, 1)],
    },
    Cell {
        log: OFC_LOG,
        modes: &["FirstRow", "FourRows"],
        positions: &[(3, 0), (3, 1), (3, 2), (4, 0), (4, 1), (4, 2)],
    },
];

/// Log codeunit 68771 "LT OFR Log" (OpenFirstRowWhich.al:67-190).
const OFR_LOG: &[&str] = &[
    "SingleInstance = true",
    "var Entries: Text",
    "var FirstRowId: Guid",
    "var Mode: Option \
     FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared",
    "procedure SetMode(NewMode: Option \
     FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared): \
     begin Mode := NewMode; end",
    "procedure Clear(): begin Entries := ''; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Dump(): Text: begin exit(Entries); end",
    "procedure FindsInOpen(): Boolean: begin exit((Mode = option#FirstRow)); end",
    "procedure Fill(var Row: Record \"«T»\"): var Buffer: Record \"«T»\" temporary; begin if (Mode = \
     option#CopyShared) then begin Insert(Buffer, 'R1', 'alpha'); Insert(Buffer, 'R2', 'bravo'); \
     Insert(Buffer, 'R3', 'charlie'); Buffer.FindFirst(); Row.Copy(Buffer, true); exit; end; case Mode of \
     option#OneRow, option#OneRowFirst: begin Insert(Row, 'R1', 'alpha'); end; option#Reverse, \
     option#ReverseFindEq: begin Insert(Row, 'R3', 'charlie'); Insert(Row, 'R2', 'bravo'); Insert(Row, 'R1', \
     'alpha'); end; else begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); Insert(Row, 'R3', \
     'charlie'); end; end; Position(Row); end",
    "procedure Position(var Row: Record \"«T»\"): begin case Mode of option#FirstRow, option#OneRowFirst: \
     begin Row.FindFirst(); end; option#SecondRow: begin Row.Get('R2'); end; option#GetFirst: begin \
     Row.Get('R1'); end; option#Filtered: begin Row.SetRange(field#0, 'R2', 'R3'); Row.FindFirst(); end; \
     option#FindMinus: begin Row.Find('-'); end; option#FindSetFirst: begin Row.FindSet(); end; \
     option#LastBack: begin Row.FindLast(); Row.Next((- 1)); Row.Next((- 1)); end; option#BySystemId: begin \
     Row.GetBySystemId(FirstRowId); end; option#ReverseFindEq: begin Row.Find('='); end; end; end",
    "procedure InsertRows(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', \
     'bravo'); Insert(Row, 'R3', 'charlie'); end",
    "local procedure Insert(var Row: Record \"«T»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); \
     Row.\"No.\" := No; Row.\"Name\" := RowName; Row.Insert(); if (No = 'R1') then begin FirstRowId := \
     Row.\"SystemId\"; end; end",
    "procedure Find(var Row: Record \"«T»\"; Which: Text): Boolean: begin Found := Row.Find(Which); \
     Add(((('F:' + Which) + '=') + Format(Found))); end",
    "procedure Next(var Row: Record \"«T»\"; Steps: Integer): Integer: begin Moved := Row.Next(Steps); \
     Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end",
];

/// Log codeunit 68834 "LT OFC Log" (OpenFirstRowCopyAndMoves.al:51-167).
const OFC_LOG: &[&str] = &[
    "SingleInstance = true",
    "var Entries: Text",
    "var Flag: Text",
    "var Mode: Option FirstRow,CopyNoShare,CopyNoShareSecond,FourRows",
    "procedure SetMode(NewMode: Option FirstRow,CopyNoShare,CopyNoShareSecond,FourRows): begin Mode := \
     NewMode; end",
    "procedure Clear(): begin Entries := ''; Flag := ''; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Dump(): Text: begin exit(Entries); end",
    "procedure SetFlag(NewFlag: Text): begin Flag := NewFlag; end",
    "procedure GetFlag(): Text: begin exit(Flag); end",
    "procedure Fill(var Row: Record \"«T»\"): var Buffer: Record \"«T»\" temporary; begin InsertRows(Row); \
     case Mode of option#FourRows: begin Insert(Row, 'R4', 'delta'); Row.FindFirst(); end; option#CopyNoShare, \
     option#CopyNoShareSecond: begin InsertRows(Buffer); PositionBuffer(Buffer); Row.Copy(Buffer, false); end; \
     else begin Row.FindFirst(); end; end; end",
    "procedure Position(var Row: Record \"«T»\"): var Buffer: Record \"«T»\"; begin case Mode of \
     option#CopyNoShare, option#CopyNoShareSecond: begin PositionBuffer(Buffer); Row.Copy(Buffer, false); end; \
     else begin Row.FindFirst(); end; end; end",
    "local procedure PositionBuffer(var Buffer: Record \"«T»\"): begin if (Mode = option#CopyNoShareSecond) \
     then begin Buffer.Get('R2'); end else begin Buffer.FindFirst(); end; end",
    "procedure InsertRows(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', \
     'bravo'); Insert(Row, 'R3', 'charlie'); end",
    "local procedure Insert(var Row: Record \"«T»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); \
     Row.\"No.\" := No; Row.\"Name\" := RowName; Row.Insert(); end",
    "procedure Find(var Row: Record \"«T»\"; Which: Text): Boolean: begin Found := Row.Find(Which); if (Flag = \
     '') then begin Add(((('F:' + Which) + '=') + Format(Found))); end else begin Add(((((('F:' + Which) + \
     '=') + Format(Found)) + '@') + Flag)); end; end",
    "procedure Next(var Row: Record \"«T»\"; Steps: Integer): Integer: begin Moved := Row.Next(Steps); \
     Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end",
];

impl Session {
    /// The part `child` ran its OnOpenPage as its host opened (`open_parts`): it keeps the fields of Rec as that left them,
    /// until its first read (`part_rec_back_to_open_row`) or its close.
    pub(super) fn note_part_open_row(&self, child: &St) {
        if !child.borrow().open || !self.has_source(child) {
            return;
        }
        let fields = self.page_rec(child).borrow().fields.to_vec();
        if self.page_rec(child).borrow().temporary {
            child.borrow_mut().temporary_open_row = Some(fields.clone());
        }
        child.borrow_mut().part_open_row = Some(fields);
    }

    /// The first read of part `child` (control `control` of `host`) after its open, with `open_row` the fields its OnOpenPage
    /// left on Rec: in the measured shapes (see the module header), before the read, Rec comes back to that row and the part's
    /// OnAfterGetRecord runs on it (neither when Rec is still on it), and the read asks `=>`. Elsewhere nothing changes.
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
        // Not in the corpus pin yet: corpus PRs 2072 (merged as e5f2752), 2141 and 2620 (`host-moves-part-rec-before-first-read`).
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::HostMovesPartRecBeforeFirstRead);
        let rec = self.page_rec(child);
        // A Get onto the row OnOpenPage left moved nothing: BC runs no OnAfterGetRecord of its own (:977, :1034).
        if !Self::same_values(&rec.borrow().fields, &open_row) {
            let mut pk = self.table(&rec)?.primary_key(&open_row);
            self.ret_used = true;
            self.record_op(RecordOp::Get, &rec, &mut pk)?;
            self.populate_current(child)?;
        }
        // The cells' first OnFindRecord of this read gets `=>` (`F:=>=Yes`). `first_row_which.rs` does not serve a host whose
        // OnAfterGetRecord has code, so this module asks for it, for its own shapes only.
        child.borrow_mut().part_refind_forward = true;
        Ok(())
    }

    /// The facts of the cells, each by equality: the pages, table, code and log mode of one `Cell` (`host_move_cell`); the
    /// part's view its primary key, ascending, with no filter and no mark; the row its OnOpenPage left (`open_row`) the first
    /// row of the view, as stored (`Rec.FindFirst()`); and Rec now, as stored, on a position of the view that cell measured
    /// (`P:R2=Yes`, `P:R3=Yes`). On the first row Rec looks the same whether the Get found it or found nothing, so there
    /// the procedure's Get must name that row's "No." (`P:R1=Yes`). Another number of rows, another position or Rec on no
    /// stored row is not measured and keeps main's path.
    fn host_move_measured(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        open_row: &[Value],
    ) -> Result<bool, Signal> {
        let Some((cell, got)) = self.host_move_cell(host, control, child) else {
            return Ok(false);
        };
        let rec = self.page_rec(child);
        let view_measured = {
            let r = rec.borrow();
            r.filters.is_empty() && r.key == 0 && r.ascending && r.marks.is_empty() && !r.marked_only
        };
        if !view_measured {
            return Ok(false);
        }
        let most = cell.positions.iter().map(|&(rows, _)| rows).max().unwrap_or(0);
        let rows = self.view_rows(&rec, most + 1)?;
        let rec_fields = rec.borrow().fields.to_vec();
        let Some(at) = rows.iter().position(|r| Self::same_values(r, &rec_fields)) else {
            return Ok(false);
        };
        // "No." is the first field of `ROW_TABLE`.
        let got_names_it = at != 0 || matches!(rows[at].first(), Some(Value::Code(no)) if no.as_str() == got);
        Ok(rows.first().is_some_and(|first| Self::same_values(first, open_row))
            && cell.positions.contains(&(rows.len(), at))
            && got_names_it)
    }

    /// The cell whose pages and code these are, each line by equality, with no extension and no subscriber: the host page
    /// (`HOST_PAGE`), the part page (`PART_PAGE`), their table (`ROW_TABLE`), the part's procedure the host calls
    /// (`PART_PROCEDURE`), and the one log codeunit the part's code calls, whole (the cell's `log`), in a mode the cell
    /// measured. The host, a page of its own that the test opened with OpenView and that stands on a row, calls a
    /// procedure of part `child` in its control `control`. With the cell comes the key that procedure's `Rec.Get` names.
    fn host_move_cell(&self, host: &St, control: usize, child: &St) -> Option<(&'static Cell, String)> {
        let host_state = {
            let h = host.borrow();
            h.host.is_none() && h.opened_by_test && h.mode == PageMode::View && h.cursor == Cursor::Row
        };
        if !host_state || !self.has_source(host) || !self.has_source(child) {
            return None;
        }
        let host_object = host.borrow().object as usize;
        let part_object = child.borrow().object as usize;
        let table = self.page_rec(child).borrow().table as usize;
        let engine = self.engine();
        if !(page_of(&engine, host).controls.get(control)).is_some_and(|c| c.part_page == Some(part_object)) {
            return None;
        }
        let program = &engine.program;
        CELLS.iter().find_map(|cell| {
            let mut names = Names::default();
            let mut calls = Callees::new();
            let pages = page_is(&engine, host_object, HOST_PAGE, &mut calls, &mut names)
                && page_is(&engine, part_object, PART_PAGE, &mut calls, &mut names)
                && names.bound('P') == Some(program.objects[part_object].name.as_str())
                && table_is(&engine, table, ROW_TABLE, &mut calls, &mut names);
            // The part's procedures the host calls, with what they call in turn.
            let mut part_calls = Callees::new();
            let part_procedures = pages
                && (calls.iter().filter(|&&(o, _)| o == part_object)).all(|&(_, r)| {
                    procedure_line(program, part_object, r, &mut part_calls)
                        .is_some_and(|line| names.line_is(&line, PART_PROCEDURE))
                });
            // The log: the one object other than the part that the pages and the part's procedures call.
            calls.extend(part_calls);
            let log = (calls.iter().map(|&(o, _)| o)).find(|&o| o != part_object)?;
            let mut log_calls = Callees::new();
            let is_cell = part_procedures
                && calls.iter().all(|&(o, _)| o == part_object || o == log)
                && !engine.events.any_subscriber_of(log)
                && object_code_reads_as(program, log, cell.log, &mut log_calls, &mut names)
                && names.bound('L') == Some(program.objects[log].name.as_str())
                && log_calls.iter().all(|&(o, _)| o == log)
                && self.log_mode_is(program, log, cell.modes);
            // Bound only when the host calls a procedure of the part (`PART_PROCEDURE`).
            let got = names.bound('b').filter(|_| is_cell)?;
            Some((cell, got.to_string()))
        })
    }

    /// Whether the `Mode` of the single instance of log codeunit `log` is one of `modes`, as the cell's test sets it
    /// (`Log.SetMode(Mode::FirstRow)`, OpenFirstRowWhich.al:1032; `Mode::FirstRow` or `Mode::FourRows`,
    /// OpenFirstRowCopyAndMoves.al:977-1090): its `Fill` then inserts the rows and leaves Rec on R1 by `FindFirst`. Every
    /// other mode is another source of the part's rows, not measured with a host move.
    fn log_mode_is(&self, program: &al_ir::Program, log: usize, modes: &[&str]) -> bool {
        let Some(mode) = (program.objects[log].globals.iter()).position(|g| g.name.eq_ignore_ascii_case("Mode")) else {
            return false;
        };
        matches!(self.single_global(log, mode), Some(Value::Option(at, members))
            if usize::try_from(at).ok().and_then(|i| members.get(i)).is_some_and(|m| modes.contains(&m.as_str())))
    }
}
