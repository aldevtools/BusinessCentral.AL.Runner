//! A ListPart that fills its own temporary source in its OnOpenPage reads its rows when its Card host, opened for view,
//! shows no row (al-runner issue 10668, open item 1, from issue 10655). Business Central reads such a part in full, as on a
//! host that stands on a row: corpus PR 2072 (merged into corpus master as e5f2752, not in the pin),
//! tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow (`open`
//! `F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, `current` `R1`), the same on BC 27.5, 28.5 and 29.0. Until that
//! file is in the corpus pin the shape runs under Assumption::HostNoRowSelfFilledPartReads.
//!
//! Only the cell itself is served: its host and part (with their globals and procedures), table and whole log codeunit
//! line for line (`pinned_body.rs`), the log
//! in the cell's mode, the test's own second OpenView right after its statements OpenView, Close and Log.Clear
//! (`test_reopens_as_cell`), the part landing as the host opens. Every other part of a Document, Card
//! or ListPlus host opened for view on no row keeps the pinned "no row" (`page_first_row_from`;
//! pages/parts/PartLineBeforeHostKey.al:1797 QH_OpenView_NoRow_BlankKeyLinesExist, a part linked by SubPageLink over a stored
//! table whose rows have the blank key; :1845 QH_OpenView_NoRow_UnlinkedPart, an unlinked part over an empty stored table),
//! After the served open the host takes `AFTER_SERVED_OPEN`: the test's calls that only read the host or the part run as on
//! main, and so do the host's OK, Close and the next open; every other call on the host or the part is refused, since main's
//! answers there rest on the no row it no longer shows (Claude sanity check of al-runner PR 10669, HIGH 1). Entry point:
//! `Session::self_filled_part_reads` (by `page_first_row_from`).

use super::super::pinned_body::{Callees, Names, object_code_reads_as, page_is, table_is};
use super::super::pinned_shape::{NextEnd, PartStep, PinnedEnd, PinnedPart, Reads};
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The refusal of a call after the served open that no cell measures.
const NOT_MEASURED_AFTER: &str = "a test call after the read of a self-filled part on a host that shows no row is not measured (al-runner issue 10668)";

/// No call on the part after the served open but those that only read it (`PinnedEnd::part_steps`).
const NO_STEPS: &[&[PartStep]] = &[&[]];

/// What the host lets through after the served open: the calls on the host or the part that only read them
/// (`call_only_reads`; a part's value read also after a write to the store, its table being temporary), the host's OK,
/// Close and the next open. Every other call is refused.
const AFTER_SERVED_OPEN: PinnedEnd = PinnedEnd {
    reason: NOT_MEASURED_AFTER,
    reads: Reads::Any,
    caption: false,
    part_reads: false,
    one_action: false,
    first_ends: false,
    part_visible: false,
    part_moves: false,
    no_writes: false,
    next: NextEnd::Refused,
    close: true,
    ok: true,
    walk: false,
    part_steps: NO_STEPS,
    reopen: true,
    steps_assumption: None,
};

/// The structure `part_pages_are` checks next to the lines below: both pages over temporary tables, the part unlinked,
/// no filter or mark on the part's Rec, no extension or subscriber of the pages or the part's table.
const PAGES: PinnedPart = PinnedPart {
    host_type: ir::PageType::Card,
    host_triggers: &[],
    part_triggers: &["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"],
    part_properties: &["sourcetabletemporary"],
    part_variable_controls: false,
    part_variable_validate: false,
    part_field_validate_update: false,
    part_expression_controls: false,
    unlinked: true,
    sibling_parts: false,
    user_filter: false,
    temporary: true,
};

/// The host 68779 "LT OFR Host No Row" (OpenFirstRowWhich.al:480), line for line: no trigger, so it shows no row, and no
/// global or procedure.
const HOST: &[&str] = &[
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
];

/// The part 68773 "LT OFR Part" (:241), line for line: its triggers (:261-:288) call the log codeunit.
const PART: &[&str] = &[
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

/// The part's globals and procedures (:289-:302), line for line as `object_code_lines` writes them: two procedures the cell
/// does not call, and no global. The host has neither (`object_code_lines` is empty for it).
const PART_CODE: &[&str] = &[
    "procedure MoveToSecond(): var Log: Codeunit \"«L»\"; begin Log.Add(('P:R2=' + Format(Rec.Get('R2')))); end",
    "procedure UpdateNoSave(): var Log: Codeunit \"«L»\"; begin Log.Add('P:Update'); CurrPage.Update(false); end",
];

/// The table 68770 "LT OFR Row" (:52), line for line: no trigger.
const TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[10]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
];

/// The log codeunit 68771 "LT OFR Log" (:67-:190), line for line as `object_code_lines` writes it: its SingleInstance, its
/// globals with their types (`Mode`'s members in the cell's order) and every procedure with its signature. The test and the
/// part's triggers share its one instance, so Fill's rows are the ones Find and Next read.
const LOG: &[&str] = &[
    "SingleInstance = true",
    "var Entries: Text",
    "var FirstRowId: Guid",
    "var Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,\
     BySystemId,ReverseFindEq,CopyShared",
    "procedure SetMode(NewMode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,\
     FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared): begin Mode := NewMode; end",
    "procedure Clear(): begin Entries := ''; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Dump(): Text: begin exit(Entries); end",
    "procedure FindsInOpen(): Boolean: begin exit((Mode = option#FirstRow)); end",
    "procedure Fill(var Row: Record \"«T»\"): var Buffer: Record \"«T»\" temporary; begin if (Mode = option#CopyShared) then \
     begin Insert(Buffer, 'R1', 'alpha'); Insert(Buffer, 'R2', 'bravo'); Insert(Buffer, 'R3', 'charlie'); Buffer.FindFirst(); \
     Row.Copy(Buffer, true); exit; end; case Mode of option#OneRow, option#OneRowFirst: begin Insert(Row, 'R1', 'alpha'); \
     end; option#Reverse, option#ReverseFindEq: begin Insert(Row, 'R3', 'charlie'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R1', 'alpha'); end; else begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R3', 'charlie'); end; end; Position(Row); end",
    "procedure Position(var Row: Record \"«T»\"): begin case Mode of option#FirstRow, option#OneRowFirst: begin \
     Row.FindFirst(); end; option#SecondRow: begin Row.Get('R2'); end; option#GetFirst: begin Row.Get('R1'); end; \
     option#Filtered: begin Row.SetRange(field#0, 'R2', 'R3'); Row.FindFirst(); end; option#FindMinus: begin Row.Find('-'); \
     end; option#FindSetFirst: begin Row.FindSet(); end; option#LastBack: begin Row.FindLast(); Row.Next((- 1)); \
     Row.Next((- 1)); end; option#BySystemId: begin Row.GetBySystemId(FirstRowId); end; option#ReverseFindEq: begin \
     Row.Find('='); end; end; end",
    "procedure InsertRows(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R3', 'charlie'); end",
    "local procedure Insert(var Row: Record \"«T»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); Row.\"No.\" := No; \
     Row.\"Name\" := RowName; Row.Insert(); if (No = 'R1') then begin FirstRowId := Row.\"SystemId\"; end; end",
    "procedure Find(var Row: Record \"«T»\"; Which: Text): Boolean: begin Found := Row.Find(Which); \
     Add(((('F:' + Which) + '=') + Format(Found))); end",
    "procedure Next(var Row: Record \"«T»\"; Steps: Integer): Integer: begin Moved := Row.Next(Steps); \
     Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end",
];

impl Session {
    /// Whether part `st` reads its rows although its host shows no row, as the cell measures (see the file header): every
    /// fact required.
    /// - The host is the test's own OpenView (`test_open_view`) on no row, its second open, after a first OpenView the test
    ///   closed with no other call (`reopened_after_test_view`, :995-998), and the test made no call on it or its parts yet
    ///   (`part_steps`): the part lands as the host opens. The first open, a third, and a reopen after other calls or after
    ///   an OpenEdit switched to view are not measured (review of al-runner PR 10669).
    /// - The test method's statements before that open are the cell's `H.OpenView(); H.Close(); Log.Clear();`
    ///   (`test_reopens_as_cell`): a reopen without the Clear or after another statement is not measured.
    /// - The host and the part (layout and triggers, and globals and procedures), the part's table and the whole log
    ///   codeunit the part's triggers call read line for line as the cell's (`HOST`, `PART`, `PART_CODE`, `TABLE`, `LOG`,
    ///   under any object names), with the structure of `PAGES`, and nothing
    ///   subscribes to the table or the log.
    /// - The log's `Mode` is the cell's FirstRow (`Log.SetMode(Mode::FirstRow)`, :994): Fill inserted R1, R2, R3 and left Rec
    ///   on R1 by FindFirst. Rec stands on the first row of its view, in the primary key ascending, as that leaves it.
    ///
    /// When they hold, the shape is marked under Assumption::HostNoRowSelfFilledPartReads and the host takes
    /// `AFTER_SERVED_OPEN`. Every other part keeps the no-row landing.
    pub(in crate::pages) fn self_filled_part_reads(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        let route = {
            let h = host.borrow();
            h.test_open_view() && h.reopened_after_test_view && h.cursor == Cursor::None
        } && Self::part_steps(st).is_some_and(|steps| steps.is_empty());
        if !route || !self.part_pages_are(st, &PAGES)? || !self.cell_code_is(&host, st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let primary_ascending = {
            let r = rec.borrow();
            r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0
        };
        if !primary_ascending || !self.on_first_row_of_view(&rec)? {
            return Ok(false);
        }
        assume(Assumption::HostNoRowSelfFilledPartReads);
        let mut h = host.borrow_mut();
        if h.pinned_end.is_none() {
            h.pinned_end = Some(AFTER_SERVED_OPEN);
        }
        Ok(true)
    }

    /// Whether the host and the part (with their globals and procedures), the part's table and the log codeunit are the
    /// cell's, line for line, and the log is in the
    /// cell's mode (see `self_filled_part_reads`).
    fn cell_code_is(&self, host: &St, part: &St) -> Result<bool, Signal> {
        let table = self.table(&self.page_rec(part))?.object as usize;
        let (host_object, part_object) = (host.borrow().object as usize, part.borrow().object as usize);
        let engine = self.engine();
        let mut callees = Callees::new();
        let mut names = Names::default();
        let lines = page_is(&engine, host_object, HOST, &mut callees, &mut names)
            && page_is(&engine, part_object, PART, &mut callees, &mut names)
            && object_code_reads_as(&engine.program, host_object, &[], &mut callees, &mut names)
            && object_code_reads_as(&engine.program, part_object, PART_CODE, &mut callees, &mut names)
            && names.bound('P') == Some(engine.program.objects[part_object].name.as_str())
            && table_is(&engine, table, TABLE, &mut callees, &mut names)
            && names.bound('T') == Some(engine.program.objects[table].name.as_str());
        let Some(&(log, _)) = callees.first() else {
            return Ok(false);
        };
        if !lines
            || names.bound('L') != Some(engine.program.objects[log].name.as_str())
            || engine.events.any_subscriber_of(log)
            || !object_code_reads_as(&engine.program, log, LOG, &mut callees, &mut names)
            || callees.iter().any(|&(o, _)| o != log)
            || !self.test_reopens_as_cell(log)
        {
            return Ok(false);
        }
        // `Mode`'s members are the cell's (`LOG`), so ordinal 0 is FirstRow. `None` is a log not used yet, whose `Mode` holds
        // ordinal 0 too: that holds only because `LOG` pins SingleInstance = true (`single_global` reads only a
        // single-instance codeunit), so this arm must not outlive that pin.
        let mode = engine.program.objects[log]
            .globals
            .iter()
            .position(|g| g.name.eq_ignore_ascii_case("Mode"));
        Ok(mode.is_some_and(|g| match self.single_global(log, g) {
            None => true,
            Some(Value::Option(ordinal, _)) => ordinal == 0,
            Some(_) => false,
        }))
    }

    /// Whether the open that runs now is the test method's own statement `H.OpenView()` right after the cell's statements
    /// `H.OpenView(); H.Close(); Log.Clear();` (OpenFirstRowWhich.al:995-998): each a statement of the test method itself,
    /// in the same statement list, on the same TestPage variable, `Log.Clear` a call of the log codeunit `log`, and no other
    /// statement between them. So the log the test reads holds only the second open's entries, and the first open ran in
    /// the mode the second checks (`cell_code_is`): nothing between the two opens sets it, as the host has no trigger and
    /// the part's triggers call only Fill, Find, Next and Add. A test without the Clear, with another statement between, or
    /// that sets another mode before the first open is not measured (Claude sanity check of al-runner PR 10669 after READY,
    /// HIGH 1; probe requested).
    fn test_reopens_as_cell(&self, log: usize) -> bool {
        use al_builtins::builtin_id::ids::{TESTPAGE_CLOSE_1, TESTPAGE_OPENVIEW_1};
        use ir::{Expr, Stmt};
        let base = self.test_frame_base();
        let (Some(f), Some(&object)) = (self.call_stack.get(base), self.frames.get(base)) else {
            return false;
        };
        let engine = self.engine();
        let o = &engine.program.objects[object];
        let Some(r) = o
            .routines
            .get(f.routine)
            .filter(|_| !f.event && Self::is_test_codeunit(o))
        else {
            return false;
        };
        let page_call = |s: &Stmt, call| match s {
            Stmt::Expr(Expr::Builtin {
                id,
                receiver: Some(h),
                args,
                ..
            }) if *id == call && args.is_empty() => Some(h.clone()),
            _ => None,
        };
        let clears_log = |s: &Stmt| match s {
            Stmt::Expr(Expr::Call {
                object,
                routine,
                args,
                try_call: false,
                ..
            }) => {
                *object == log
                    && args.is_empty()
                    && engine.program.objects[log].routines[*routine]
                        .name
                        .eq_ignore_ascii_case("Clear")
            }
            _ => false,
        };
        r.body.read(|stmts| {
            let Some(at) = stmts.iter().position(|s| *s == Stmt::Pos(f.pos)) else {
                return false;
            };
            let code = |s: &&Stmt| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_));
            let before: Vec<&Stmt> = stmts[..at].iter().filter(code).collect();
            let Some(h) = stmts[at..]
                .iter()
                .find(code)
                .and_then(|s| page_call(s, TESTPAGE_OPENVIEW_1))
            else {
                return false;
            };
            matches!(before.as_slice(), [.., open, close, clear]
                if page_call(open, TESTPAGE_OPENVIEW_1).as_ref() == Some(&h)
                    && page_call(close, TESTPAGE_CLOSE_1).as_ref() == Some(&h)
                    && clears_log(clear))
        })
    }
}
