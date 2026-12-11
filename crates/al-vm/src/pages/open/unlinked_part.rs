//! The unlinked ListParts the corpus measured on a host that shows no row, and their landing after a test filter (al-runner
//! issue 10668 open item 1, from issue 10655, and issue 10682). Business Central reads an unlinked part of a host that shows
//! no row as on a host that stands on a row. Until each file is in the corpus pin its cells run under an assumption:
//! - Corpus PR 2072 (merged into corpus master as e5f2752), tests/al-language/pages/onopenpage-moves-rec/
//!   OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow: the part 68773 that fills its temporary source in its
//!   OnOpenPage through a log in mode FirstRow, on the Card host 68779 with no trigger (`open`
//!   `F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, `current` `R1`). Assumption::HostNoRowSelfFilledPartReads.
//! - Corpus PR 2107 (merged into corpus master as 330f396), tests/al-language/pages/onopenpage-moves-rec/
//!   NoRowHostNeighbors.al: the part 68789 that fills its temporary source in its own OnOpenPage, on a Document host
//!   (:400 DocHostNoRow_OpenView_SelfFilledPart), a ListPlus host (:418), a Card host (:436) with no trigger, and a Card host
//!   whose only trigger is an empty OnOpenPage (:550), each `open` `F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`,
//!   `current` `R1`; the part 68793 over the stored table on a Card host with no trigger, the store holding R1, R2, R3 (:491
//!   CardHostNoRow_OpenView_StoredPartRows `F:=><=Yes;...`, `R1`) or no row (:511 CardHostNoRow_OpenView_StoredPartEmpty
//!   `F:=><=No;W;`, no row). After the Card host's open, First, Next and Last on the part answer as on the Document host
//!   with a row (:594, :618, :642 against :691, :715, :739). Assumption::NoRowHostUnlinkedPartReads.
//! - The same file: the test's `Filter.SetFilter("No.", 'R2..R3')` on the part 68789, as its first call after the open, on
//!   the Card host with no row (:569) and on the Document host with a row (:666): the new view is read from `-` with no step
//!   back (`call_log` `F:-=Yes;R:R2;N:1=1;R:R3;N:1=0;`, `after` `R2`). Assumption::UnlinkedPartFilterLandsAtStart.
//!
//! Only the cells themselves are served (`CELLS`): their pages (with their globals and procedures), table and whole log
//! codeunit line for line (`pinned_body.rs`), the host's open, the rows of the part's view, the test's calls. Every other
//! part of a Document, Card or ListPlus host opened for view on no row keeps the pinned "no row" (`page_first_row_from`;
//! pages/parts/PartLineBeforeHostKey.al:1797 QH_OpenView_NoRow_BlankKeyLinesExist, a part linked by SubPageLink over a
//! stored table whose rows have the blank key; :1845 QH_OpenView_NoRow_UnlinkedPart, an unlinked part over an empty stored
//! table), and every other filter landing of a list part keeps `=><` and the step back (`filter_changed`). Entry points: `Session::unlinked_part_reads` (by
//! `page_first_row_from`), `Session::unlinked_part_filter_lands_at_start` (by `filter_changed`).

use super::super::pinned_body::{Callees, Names, object_code_reads_as, page_is, table_is};
use super::super::pinned_shape::{PartStep, PinnedPart, TestCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// The structure `part_pages_are` checks next to a cell's lines, for a part over a temporary table that fills itself: both
/// pages over temporary tables, the part unlinked, no mark on the part's Rec and no filter but the test's own (with
/// `user_filter`), no extension or subscriber of the pages or the part's table.
const fn self_filled(
    host_type: ir::PageType,
    host_triggers: &'static [&'static str],
    user_filter: bool,
) -> PinnedPart<'static> {
    PinnedPart {
        host_type,
        host_triggers,
        part_triggers: &["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"],
        part_properties: &["sourcetabletemporary"],
        part_variable_controls: false,
        part_variable_validate: false,
        part_field_validate_update: false,
        part_expression_controls: false,
        unlinked: true,
        sibling_parts: false,
        user_filter,
        host_temporary: true,
        part_temporary: true,
    }
}

/// The same for the part 68793 over the stored table (NoRowHostNeighbors.al:211): no OnOpenPage, an OnNewRecord, no filter.
const STORED: PinnedPart<'static> = PinnedPart {
    host_type: ir::PageType::Card,
    host_triggers: &[],
    part_triggers: &["onfindrecord", "onnextrecord", "onaftergetrecord", "onnewrecord"],
    part_properties: &[],
    part_variable_controls: false,
    part_variable_validate: false,
    part_field_validate_update: false,
    part_expression_controls: false,
    unlinked: true,
    sibling_parts: false,
    user_filter: false,
    host_temporary: true,
    part_temporary: false,
};

/// A Card host over a temporary table with no trigger, line for line: 68779 "LT OFR Host No Row" (OpenFirstRowWhich.al:480),
/// 68792 "LT NRH Card Host No Row" (NoRowHostNeighbors.al:192), 68794 "LT NRH Card Host Stored" (:260).
const CARD_HOST: &[&str] = &[
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
];

/// 68790 "LT NRH Doc Host No Row" (NoRowHostNeighbors.al:154), line for line: a Document host with no trigger.
const DOC_HOST: &[&str] = &[
    "PageType = Document",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
];

/// 68791 "LT NRH ListPlus Host No Row" (:173), line for line: a ListPlus host with no trigger.
const LIST_PLUS_HOST: &[&str] = &[
    "PageType = ListPlus",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
];

/// 68795 "LT NRH Card Host Open" (:279), line for line: a Card host whose only trigger is an empty OnOpenPage.
const CARD_OPEN_HOST: &[&str] = &[
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onopenpage: begin end",
];

/// 68796 "LT NRH Doc Host Row" (:302), line for line: a Document host whose OnOpenPage inserts the row H it stands on.
const DOC_ROW_HOST: &[&str] = &[
    "PageType = Document",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onopenpage: begin Rec.Init(); Rec.\"No.\" := 'H'; Rec.Insert(); end",
];

/// The part 68773 "LT OFR Part" (OpenFirstRowWhich.al:241), line for line: its triggers (:261-:288) call the log codeunit.
const OFR_PART: &[&str] = &[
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

/// The globals and procedures of the part 68773 (OpenFirstRowWhich.al:289-:302), line for line as `object_code_lines`
/// writes them: two procedures the cell does not call, and no global. The NRH parts and every host have neither.
const OFR_PART_CODE: &[&str] = &[
    "procedure MoveToSecond(): var Log: Codeunit \"«L»\"; begin Log.Add(('P:R2=' + Format(Rec.Get('R2')))); end",
    "procedure UpdateNoSave(): var Log: Codeunit \"«L»\"; begin Log.Add('P:Update'); CurrPage.Update(false); end",
];

/// The table of both probes, line for line: no trigger (68770 "LT OFR Row", OpenFirstRowWhich.al:52; 68787 "LT NRH Row",
/// NoRowHostNeighbors.al:31).
const TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[10]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
];

/// The log codeunit 68771 "LT OFR Log" (OpenFirstRowWhich.al:67-:190), line for line as `object_code_lines` writes it: its SingleInstance, its
/// globals with their types (`Mode`'s members in the cell's order) and every procedure with its signature. The test and the
/// part's triggers share its one instance, so Fill's rows are the ones Find and Next read.
const OFR_LOG: &[&str] = &[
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

/// The part 68789 "LT NRH Part" (NoRowHostNeighbors.al:103), line for line: its OnOpenPage inserts R1, R2, R3 through the log
/// and leaves Rec on R1 by FindFirst (:123); its other triggers call the log.
const NRH_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field NoCtl in Rows = No. {applicationarea=All}",
    "field NameCtl in Rows = Name {applicationarea=All}",
    "trigger onopenpage: var Log: Codeunit \"«L»\"; begin Log.InsertRows(Rec); Rec.FindFirst(); end",
    "trigger onfindrecord: var Log: Codeunit \"«L»\"; begin exit(Log.Find(Rec, Which)); end",
    "trigger onnextrecord: var Log: Codeunit \"«L»\"; begin exit(Log.Next(Rec, Steps)); end",
    "trigger onaftergetrecord: var Log: Codeunit \"«L»\"; begin Log.Add(('R:' + Rec.\"No.\")); end",
];

/// The part 68793 "LT NRH Stored Part" (:211), line for line: over the stored table, no OnOpenPage, an OnNewRecord that logs.
const NRH_STORED_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field NoCtl in Rows = No. {applicationarea=All}",
    "field NameCtl in Rows = Name {applicationarea=All}",
    "trigger onfindrecord: var Log: Codeunit \"«L»\"; begin exit(Log.Find(Rec, Which)); end",
    "trigger onnextrecord: var Log: Codeunit \"«L»\"; begin exit(Log.Next(Rec, Steps)); end",
    "trigger onaftergetrecord: var Log: Codeunit \"«L»\"; begin Log.Add(('R:' + Rec.\"No.\")); end",
    "trigger onnewrecord: var Log: Codeunit \"«L»\"; begin Log.Add('W'); end",
];

/// The log codeunit 68788 "LT NRH Log" (:46-:100), line for line as `object_code_lines` writes it: its SingleInstance, its
/// global and every procedure with its signature. The test and the part's triggers share its one instance.
const NRH_LOG: &[&str] = &[
    "SingleInstance = true",
    "var Entries: Text",
    "procedure Clear(): begin Entries := ''; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Dump(): Text: begin exit(Entries); end",
    "procedure Take(): Text: begin Taken := Entries; Entries := ''; end",
    "procedure InsertRows(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R3', 'charlie'); end",
    "local procedure Insert(var Row: Record \"«T»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); Row.\"No.\" := No; \
     Row.\"Name\" := RowName; Row.Insert(); end",
    "procedure Find(var Row: Record \"«T»\"; Which: Text): Boolean: begin Found := Row.Find(Which); \
     Add(((('F:' + Which) + '=') + Format(Found))); end",
    "procedure Next(var Row: Record \"«T»\"; Steps: Integer): Integer: begin Moved := Row.Next(Steps); \
     Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end",
];

/// Which landing of the part a cell measures.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Landing {
    /// The read as the host opens: the test made no call on the host or its parts yet.
    Open,
    /// The read after the test's `Filter.SetFilter` on the part, its first call after the open.
    Filter,
}

/// One measured cell, every fact required.
struct Cell {
    landing: Landing,
    pages: PinnedPart<'static>,
    host: &'static [&'static str],
    part: &'static [&'static str],
    /// The part's globals and procedures (`object_code_lines`); the host has none in every cell.
    part_code: &'static [&'static str],
    log: &'static [&'static str],
    /// The host stands on its row (it inserted one in its OnOpenPage); else on no row.
    host_row: bool,
    /// The primary keys of the part's view at the landing, as one of these lists, in order.
    views: &'static [&'static [&'static str]],
    /// Rec stands on the first row of the view, as the part's OnOpenPage left it by FindFirst.
    rec_on_first_row: bool,
    /// The log's `Mode` is FirstRow (the OFR log, `Log.SetMode(Mode::FirstRow)`, OpenFirstRowWhich.al:994).
    mode_first_row: bool,
    /// The one filter of the part's Rec is the test's, in filter group 0 on the key field (`Filter.SetFilter("No.", ..)`).
    test_filter: bool,
    assumption: Assumption,
}

const R1_R3: &[&str] = &["R1", "R2", "R3"];

/// The measured cells (see the file header).
const CELLS: &[Cell] = &[
    // OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow.
    Cell {
        landing: Landing::Open,
        pages: self_filled(ir::PageType::Card, &[], false),
        host: CARD_HOST,
        part: OFR_PART,
        part_code: OFR_PART_CODE,
        log: OFR_LOG,
        host_row: false,
        views: &[R1_R3],
        rec_on_first_row: true,
        mode_first_row: true,
        test_filter: false,
        assumption: Assumption::HostNoRowSelfFilledPartReads,
    },
    // NoRowHostNeighbors.al:436 CardHostNoRow_OpenView_SelfFilledPart (and :569, :594, :618, :642 open the same way).
    Cell {
        landing: Landing::Open,
        pages: self_filled(ir::PageType::Card, &[], false),
        host: CARD_HOST,
        part: NRH_PART,
        part_code: &[],
        log: NRH_LOG,
        host_row: false,
        views: &[R1_R3],
        rec_on_first_row: true,
        mode_first_row: false,
        test_filter: false,
        assumption: Assumption::NoRowHostUnlinkedPartReads,
    },
    // :400 DocHostNoRow_OpenView_SelfFilledPart.
    Cell {
        landing: Landing::Open,
        pages: self_filled(ir::PageType::Document, &[], false),
        host: DOC_HOST,
        part: NRH_PART,
        part_code: &[],
        log: NRH_LOG,
        host_row: false,
        views: &[R1_R3],
        rec_on_first_row: true,
        mode_first_row: false,
        test_filter: false,
        assumption: Assumption::NoRowHostUnlinkedPartReads,
    },
    // :418 ListPlusHostNoRow_OpenView_SelfFilledPart.
    Cell {
        landing: Landing::Open,
        pages: self_filled(ir::PageType::ListPlus, &[], false),
        host: LIST_PLUS_HOST,
        part: NRH_PART,
        part_code: &[],
        log: NRH_LOG,
        host_row: false,
        views: &[R1_R3],
        rec_on_first_row: true,
        mode_first_row: false,
        test_filter: false,
        assumption: Assumption::NoRowHostUnlinkedPartReads,
    },
    // :550 CardHostOpenPageNoRow_OpenView_SelfFilledPart.
    Cell {
        landing: Landing::Open,
        pages: self_filled(ir::PageType::Card, &["onopenpage"], false),
        host: CARD_OPEN_HOST,
        part: NRH_PART,
        part_code: &[],
        log: NRH_LOG,
        host_row: false,
        views: &[R1_R3],
        rec_on_first_row: true,
        mode_first_row: false,
        test_filter: false,
        assumption: Assumption::NoRowHostUnlinkedPartReads,
    },
    // :491 CardHostNoRow_OpenView_StoredPartRows, :511 CardHostNoRow_OpenView_StoredPartEmpty.
    Cell {
        landing: Landing::Open,
        pages: STORED,
        host: CARD_HOST,
        part: NRH_STORED_PART,
        part_code: &[],
        log: NRH_LOG,
        host_row: false,
        views: &[R1_R3, &[]],
        rec_on_first_row: false,
        mode_first_row: false,
        test_filter: false,
        assumption: Assumption::NoRowHostUnlinkedPartReads,
    },
    // :569 CardHostNoRow_OpenView_SelfFilledPart_ThenSetFilter.
    Cell {
        landing: Landing::Filter,
        pages: self_filled(ir::PageType::Card, &[], true),
        host: CARD_HOST,
        part: NRH_PART,
        part_code: &[],
        log: NRH_LOG,
        host_row: false,
        views: &[&["R2", "R3"]],
        rec_on_first_row: false,
        mode_first_row: false,
        test_filter: true,
        assumption: Assumption::UnlinkedPartFilterLandsAtStart,
    },
    // :666 DocHostRow_OpenView_SelfFilledPart_ThenSetFilter.
    Cell {
        landing: Landing::Filter,
        pages: self_filled(ir::PageType::Document, &["onopenpage"], true),
        host: DOC_ROW_HOST,
        part: NRH_PART,
        part_code: &[],
        log: NRH_LOG,
        host_row: true,
        views: &[&["R2", "R3"]],
        rec_on_first_row: false,
        mode_first_row: false,
        test_filter: true,
        assumption: Assumption::UnlinkedPartFilterLandsAtStart,
    },
];

impl Session {
    /// Whether part `st` reads its rows although its host shows no row, as a measured cell does (see the file header): the
    /// landing as the host opens, or the landing from `-` after the test's filter (`unlinked_part_filter_lands_at_start`).
    /// When it does, the cell's assumption is marked. Every other part keeps the no-row landing.
    pub(in crate::pages) fn unlinked_part_reads(&mut self, st: &St) -> Result<bool, Signal> {
        let landing = match Self::part_steps(st).as_deref() {
            Some([]) => Landing::Open,
            Some([PartStep::Own(TestCall::Other(PageMethod::SetFilter))]) if st.borrow().landed_from_view_start => {
                Landing::Filter
            }
            _ => return Ok(false),
        };
        self.served_cell(st, landing)
    }

    /// Whether the test's `Filter.SetFilter` on part `st`, its first call on the host or its parts since the open, lands
    /// from `-` with no step back, as a measured cell does (see the file header). When it does, the cell's assumption is
    /// marked. Every other filter landing keeps `=><` and the step back (`filter_changed`).
    pub(in crate::pages) fn unlinked_part_filter_lands_at_start(&mut self, st: &St) -> Result<bool, Signal> {
        if !matches!(
            Self::part_steps(st).as_deref(),
            Some([PartStep::Own(TestCall::Other(PageMethod::SetFilter))])
        ) {
            return Ok(false);
        }
        self.served_cell(st, Landing::Filter)
    }

    /// Whether part `st` is a cell of `CELLS` at `landing`, every fact of the cell required, and marks its assumption:
    /// - the host is the test's own OpenView (`test_open_view`), on its row or on no row as the cell's, and the test opened
    ///   it with OpenView and closed it once before in the same test method (`reopened_after_test_view`; every cell does,
    ///   OpenFirstRowWhich.al:995-996, NoRowHostNeighbors.al:405-406);
    /// - the pages have the structure of the cell's `pages`, and the host and the part (layout and triggers, and globals
    ///   and procedures), the part's table and the whole log codeunit the part's triggers call read line for line as the
    ///   cell's (under any object names), nothing subscribing to the table or the log;
    /// - the part's Rec reads in its primary key, ascending, with the cell's filter (none, or the test's one on the key
    ///   field), its view holds the cell's rows, and Rec stands on the first of them where the cell's OnOpenPage left it;
    /// - the OFR log is in the cell's mode FirstRow.
    fn served_cell(&mut self, st: &St, landing: Landing) -> Result<bool, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        if !host.borrow().test_open_view() || !host.borrow().reopened_after_test_view {
            return Ok(false);
        }
        for cell in CELLS.iter().filter(|c| c.landing == landing) {
            let host_ok = {
                let h = host.borrow();
                if cell.host_row {
                    h.cursor == Cursor::Row && !h.draft
                } else {
                    h.cursor == Cursor::None
                }
            };
            if !host_ok || !self.part_pages_are(st, &cell.pages)? || !self.cell_code_is(&host, st, cell)? {
                continue;
            }
            if !self.part_rec_is(st, cell)? {
                continue;
            }
            assume(cell.assumption);
            return Ok(true);
        }
        Ok(false)
    }

    /// Whether the part's Rec reads as the cell's (see `served_cell`).
    fn part_rec_is(&mut self, st: &St, cell: &Cell) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key_field = self.table(&rec)?.keys[0].first().copied();
        let order_and_filter = {
            let r = rec.borrow();
            let filter_ok = if cell.test_filter {
                matches!(r.filters.as_slice(), [f] if f.group == 0 && Some(f.field) == key_field)
            } else {
                r.filters.is_empty()
            };
            r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0 && filter_ok
        };
        if !order_and_filter {
            return Ok(false);
        }
        let Some(view) = self.view_keys(&rec, 4)? else {
            return Ok(false);
        };
        if !cell
            .views
            .iter()
            .any(|v| v.iter().copied().eq(view.iter().map(String::as_str)))
        {
            return Ok(false);
        }
        Ok(!cell.rec_on_first_row || self.on_first_row_of_view(&rec)?)
    }

    /// The primary keys of the rows of `rec`'s view, in its order, each a one-field Code key; `None` past `max` rows or for
    /// any other key.
    fn view_keys(&mut self, rec: &Rec, max: usize) -> Result<Option<Vec<String>>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        let mut keys = Vec::new();
        self.ret_used = true;
        let mut found = matches!(
            self.record_op(RecordOp::FindFirst, &probe, &mut [])?,
            Value::Boolean(true)
        );
        while found {
            let key = self.row_key(&probe)?;
            let [Value::Code(no)] = key.as_slice() else {
                return Ok(None);
            };
            if keys.len() == max {
                return Ok(None);
            }
            keys.push(no.to_string());
            self.ret_used = true;
            found = matches!(
                self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(1)])?,
                Value::Integer(n) if n != 0
            );
        }
        Ok(Some(keys))
    }

    /// Whether the host and the part (with their globals and procedures), the part's table and the log codeunit are the
    /// cell's, line for line, and the OFR log is in the cell's mode (see `served_cell`).
    fn cell_code_is(&self, host: &St, part: &St, cell: &Cell) -> Result<bool, Signal> {
        let table = self.table(&self.page_rec(part))?.object as usize;
        let (host_object, part_object) = (host.borrow().object as usize, part.borrow().object as usize);
        let engine = self.engine();
        let mut callees = Callees::new();
        let mut names = Names::default();
        let lines = page_is(&engine, host_object, cell.host, &mut callees, &mut names)
            && page_is(&engine, part_object, cell.part, &mut callees, &mut names)
            && object_code_reads_as(&engine.program, host_object, &[], &mut callees, &mut names)
            && object_code_reads_as(&engine.program, part_object, cell.part_code, &mut callees, &mut names)
            && names.bound('P') == Some(engine.program.objects[part_object].name.as_str())
            && table_is(&engine, table, TABLE, &mut callees, &mut names)
            && names.bound('T') == Some(engine.program.objects[table].name.as_str());
        let Some(&(log, _)) = callees.first() else {
            return Ok(false);
        };
        if !lines
            || names.bound('L') != Some(engine.program.objects[log].name.as_str())
            || engine.events.any_subscriber_of(log)
            || !object_code_reads_as(&engine.program, log, cell.log, &mut callees, &mut names)
            || callees.iter().any(|&(o, _)| o != log)
        {
            return Ok(false);
        }
        if !cell.mode_first_row {
            return Ok(true);
        }
        // `Mode`'s members are the cell's (`OFR_LOG`), so ordinal 0 is FirstRow. `None` is a log not used yet, whose `Mode`
        // holds ordinal 0 too: that holds only because `OFR_LOG` pins SingleInstance = true (`single_global` reads only a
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
}
