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
//! - Corpus PR 2151 (merged into corpus master as 6bf578b, not in the pin yet; its cells (1) to (4) asserted at 0b30e9ca, the same on BC 27.5, 28.5 and 29.0),
//!   tests/al-language/pages/onopenpage-moves-rec/NoRowHostNeighborsMore.al, the parts of PR 2107 with their own log 68582
//!   (:54): the first open of a host and its part in the session reads as a later one, on a Document (:1580), ListPlus
//!   (:1596) or Card (:1612) host with no trigger, a Card host with an empty OnOpenPage (:1628), and for the stored part with
//!   R1, R2, R3 (:1644) or no row (:1662); a Document (:1729) and a ListPlus (:1747) host with no row and an empty
//!   OnOpenPage read as the Card one (:1765); the stored part with one row (:1784, `F:=><=Yes;R:R1;N:1=0;N:-1=0;`) or sixty
//!   (:1804, one window of twenty rows, R01 shown); the part 68591 with an OnAfterGetCurrRecord (:355) on the Card host
//!   (:1941, the open ends `F:==Yes;R:R1;C:R1;`). Assumption::NoRowHostUnlinkedPartReadsMore.
//! - The same file: on the Card host with no row (:1865) and the Document host with a row (:1965), the part's
//!   `Filter.SetFilter` reads from `-` with no step back also after a First on the part (:1889, :1989; First answers Yes with
//!   no read), on Name (:1917, :2017), and in the part with OnAfterGetCurrRecord (:1941, :2041, then
//!   `R:R2;F:==Yes;R:R2;C:R2;`). Assumption::UnlinkedPartFilterLandsAtStartMore.
//! - The same PR (its round 3 asserted at a8a1b2c0), OpenFirstRowWhich.al: after the open of PR 2072's cell, the test's first
//!   call: the part's `Filter.SetFilter("No.", 'R2..R3')` (:1293) or `('R2')` (:1326) reads from `-` with no step back and
//!   shows R2; its `Filter.SetCurrentKey("No.")` (:1359) reads the view again from `-` and shows R1; its
//!   `Filter.Ascending(false)` (:1392) reads it from `-` downwards and shows R3; the host's `Filter.SetFilter("No.", 'H')`
//!   (:1425) reads nothing in the part, which stays on R1. After each, and alone (:1458), the part's First answers Yes and
//!   reads nothing. Assumption::HostNoRowSelfFilledPartCalls.
//!
//! Only the cells themselves are served (`CELLS`): their pages (with their globals and procedures), table and whole log
//! codeunit line for line (`pinned_body.rs`), the host's open, the rows of the part's view, the test's filter as it typed
//! it, the test's filter on the host, the test's calls. A first open is served only where no object but the running test
//! codeunit can open the host or the part (`first_in_session.rs`). After a served open on no row the host takes
//! `AFTER_SERVED_OPEN`: the calls that only read the host or the part run as on main, and so do the host's OK, Close and
//! the next open; the part's calls no cell makes after that open, every other call on the host, and a sync or landing of
//! the part no cell measures, are refused (review of al-runner PR 10724). Every other
//! part of a Document, Card or ListPlus host opened for view on no row keeps the pinned "no row" (`page_first_row_from`;
//! pages/parts/PartLineBeforeHostKey.al:1797 QH_OpenView_NoRow_BlankKeyLinesExist, a part linked by SubPageLink over a
//! stored table whose rows have the blank key; :1845 QH_OpenView_NoRow_UnlinkedPart, an unlinked part over an empty stored
//! table), and every other filter landing of a list part keeps `=><` and the step back (`filter_changed`). Entry points:
//! `Session::unlinked_part_reads` (by `page_first_row_from`), `Session::unlinked_part_view_lands_at_start` (by
//! `filter_changed`), `Session::unlinked_part_keeps_at_host_filter` (by `sync_part`).

use super::super::pinned_body::{Callees, Names, object_code_reads_as, page_is, table_is};
use super::super::pinned_shape::{NextEnd, PartStep, PinnedEnd, PinnedPart, Reads, TestCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// The triggers of the self-filled parts 68773, 68789 and 68583.
const SELF_FILLED_TRIGGERS: &[&str] = &["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"];

/// The triggers of the part 68591 (NoRowHostNeighborsMore.al:355): the self-filled part's and an OnAfterGetCurrRecord.
const CUR_TRIGGERS: &[&str] = &[
    "onopenpage",
    "onfindrecord",
    "onnextrecord",
    "onaftergetrecord",
    "onaftergetcurrrecord",
];

/// The triggers of the stored parts 68793 and 68584 (NoRowHostNeighbors.al:211): no OnOpenPage, an OnNewRecord.
const STORED_TRIGGERS: &[&str] = &["onfindrecord", "onnextrecord", "onaftergetrecord", "onnewrecord"];

/// A Card host over a temporary table with no trigger, line for line: 68779 "LT OFR Host No Row" (OpenFirstRowWhich.al:480),
/// 68792 "LT NRH Card Host No Row" (NoRowHostNeighbors.al:192), 68794 "LT NRH Card Host Stored" (:260), 68585 "LT NRX Card
/// Host No Row" (NoRowHostNeighborsMore.al:219) and its other Card hosts with no trigger.
const CARD_HOST: &[&str] = &[
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
];

/// 68790 "LT NRH Doc Host No Row" (NoRowHostNeighbors.al:154), 68624 "LT NRX CH DocNoRow" (NoRowHostNeighborsMore.al:532), line
/// for line: a Document host with no trigger.
const DOC_HOST: &[&str] = &[
    "PageType = Document",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
];

/// 68791 "LT NRH ListPlus Host No Row" (NoRowHostNeighbors.al:173), 68626 "LT NRX CH ListPlusNoRow"
/// (NoRowHostNeighborsMore.al:602), line for line: a ListPlus host with no trigger.
const LIST_PLUS_HOST: &[&str] = &[
    "PageType = ListPlus",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
];

/// 68795 "LT NRH Card Host Open" (NoRowHostNeighbors.al:279), 68594 "LT NRX Card Host Open" and 68630 "LT NRX CH
/// CardOpenNoRow" (NoRowHostNeighborsMore.al:458, :742), line for line: a Card host whose only trigger is an empty OnOpenPage.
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

/// 68589 "LT NRX Doc Host Open" (NoRowHostNeighborsMore.al:309), line for line: a Document host whose only trigger is an
/// empty OnOpenPage.
const DOC_OPEN_HOST: &[&str] = &[
    "PageType = Document",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onopenpage: begin end",
];

/// 68590 "LT NRX ListPlus Host Open" (NoRowHostNeighborsMore.al:332), line for line: a ListPlus host whose only trigger is an
/// empty OnOpenPage.
const LIST_PLUS_OPEN_HOST: &[&str] = &[
    "PageType = ListPlus",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "ApplicationArea = All",
    "UsageCategory = None",
    "field HostNo in - = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "trigger onopenpage: begin end",
];

/// 68796 "LT NRH Doc Host Row" (NoRowHostNeighbors.al:302), 68586 "LT NRX Doc Host Row" and 68593 "LT NRX Doc Host Cur Row"
/// (NoRowHostNeighborsMore.al:238, :432), line for line: a Document host whose OnOpenPage inserts the row H it stands on.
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

/// The table of the probes, line for line: no trigger (68770 "LT OFR Row", OpenFirstRowWhich.al:52; 68787 "LT NRH Row",
/// NoRowHostNeighbors.al:31; 68581 "LT NRX Row", NoRowHostNeighborsMore.al:39).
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
/// and leaves Rec on R1 by FindFirst (:123); its other triggers call the log. So do 68583 "LT NRX Part" and its copies
/// 68623 - 68637 (NoRowHostNeighborsMore.al:119, :481).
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

/// The part 68793 "LT NRH Stored Part" (NoRowHostNeighbors.al:211), 68584 "LT NRX Stored Part" and its copies 68631 - 68639
/// (NoRowHostNeighborsMore.al:170, :765), line for line: over the stored table, no OnOpenPage, an OnNewRecord that logs.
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

/// The part 68591 "LT NRX Cur Part" (NoRowHostNeighborsMore.al:355), line for line: the part 68583 with an
/// OnAfterGetCurrRecord that logs.
const NRX_CUR_PART: &[&str] = &[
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
    "trigger onaftergetcurrrecord: var Log: Codeunit \"«L»\"; begin Log.Add(('C:' + Rec.\"No.\")); end",
];

/// The log codeunit 68582 "LT NRX Log" (NoRowHostNeighborsMore.al:54-:116), line for line as `object_code_lines` writes it:
/// the NRH log without Dump, with InsertOne and InsertSixty.
const NRX_LOG: &[&str] = &[
    "SingleInstance = true",
    "var Entries: Text",
    "procedure Clear(): begin Entries := ''; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Take(): Text: begin Taken := Entries; Entries := ''; end",
    "procedure InsertRows(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R3', 'charlie'); end",
    "procedure InsertOne(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); end",
    "procedure InsertSixty(var Row: Record \"«T»\"): var i: Integer; begin for i := 1 to 60 do begin Insert(Row, ('R' + \
     Format(i, 0, '<Integer,2><Filler Character,0>')), ('n' + Format(i))); end; end",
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
    /// The read after the test's `Filter.SetFilter` on the part: its first call after the open, or its second after a First
    /// on the part (`after_first`).
    Filter { after_first: bool },
    /// The read after the test's `Filter.SetCurrentKey` on the part, its first call after the open.
    Key,
    /// The read after the test's `Filter.Ascending(false)` on the part, its first call after the open.
    Descending,
    /// The host's sync of the part after the test's `Filter.SetFilter` on the host, its first call after the open: the part
    /// reads nothing and keeps what it shows (`unlinked_part_keeps_at_host_filter`).
    HostFilter,
}

/// The test's one filter on the part a cell measures, as `Filter.SetFilter` sets it. Another text that leaves the same rows
/// (`'>R1'`, `'R2|R3'`, `'R2..'`) is not measured (review of al-runner PR 10724, MED 1).
#[derive(Clone, Copy, PartialEq, Eq)]
enum TestFilter {
    /// `SetFilter("No.", 'R2..R3')` (NoRowHostNeighbors.al:569, NoRowHostNeighborsMore.al:1865, OpenFirstRowWhich.al:1293 of
    /// corpus PR 2151).
    NoRange,
    /// `SetFilter("No.", 'R2')` (OpenFirstRowWhich.al:1326 of corpus PR 2151).
    NoOne,
    /// The host's `SetFilter("No.", 'H')` (OpenFirstRowWhich.al:1425 of corpus PR 2151).
    NoH,
    /// `SetFilter(Name, 'bravo|charlie')` (NoRowHostNeighborsMore.al:1917).
    NameOr,
}

impl TestFilter {
    /// The position of the filtered field in `TABLE`.
    fn field(self) -> usize {
        match self {
            TestFilter::NoRange | TestFilter::NoOne | TestFilter::NoH => 0,
            TestFilter::NameOr => 1,
        }
    }

    /// Whether `expr` is this filter.
    fn is(self, expr: &al_builtins::filter::FilterExpr) -> bool {
        use al_builtins::filter::FilterExpr::{Eq, Or, Range};
        match (self, expr) {
            (TestFilter::NoRange, Range(Some(Value::Code(from)), Some(Value::Code(to)))) => {
                from.as_str() == "R2" && to.as_str() == "R3"
            }
            (TestFilter::NoOne, Eq(Value::Code(v))) => v.as_str() == "R2",
            (TestFilter::NoH, Eq(Value::Code(v))) => v.as_str() == "H",
            (TestFilter::NameOr, Or(alternatives)) => matches!(
                alternatives.as_slice(),
                [Eq(Value::Text(a)), Eq(Value::Text(b))] if a.as_str() == "bravo" && b.as_str() == "charlie"
            ),
            _ => false,
        }
    }
}

/// Which open of the host a cell observes.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Opens {
    /// The host's second open: the test opened it with OpenView once before and closed it with no other call, in the same
    /// test method, its statements right before the open being `H.OpenView(); H.Close(); Log.Clear();` on the cell's log
    /// (`PageState::test_reopen_cleared`, read as the host opens; OpenFirstRowWhich.al:995-998,
    /// NoRowHostNeighbors.al:405-408). A third open, or a reopen after another call or statement, without the Clear, or after
    /// an OpenEdit switched to view, is not measured (reviews of PR 10669).
    Again,
    /// The first open of the host's object and of the part's in the session (`PageState::first_open_of_object`;
    /// NoRowHostNeighborsMore.al:1580), where no object but the running test codeunit can open either
    /// (`only_test_codeunit_opens`), so that it is the first in BC's test session too (review of PR 10724).
    First,
    /// Either of them.
    Either,
}

impl Opens {
    /// Whether an open that is the cell's reopen (`again`) or the first in the session (`first`) is the one the cell observes.
    fn holds(self, again: bool, first: bool) -> bool {
        match self {
            Opens::Again => again,
            Opens::First => first,
            Opens::Either => again || first,
        }
    }
}

/// The page type of a cell's host.
#[derive(Clone, Copy)]
enum HostType {
    Card,
    Document,
    ListPlus,
}

/// One measured cell, every fact required.
#[derive(Clone, Copy)]
struct Cell {
    landing: Landing,
    opens: Opens,
    /// The host's page type and triggers, and the part's triggers, as `part_pages_are` checks them (`Cell::pinned`).
    host_type: HostType,
    host_triggers: &'static [&'static str],
    part_triggers: &'static [&'static str],
    /// The part is over a temporary table and fills it itself; else over the stored table.
    part_temporary: bool,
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
    /// The one filter of the part's Rec is the test's, in filter group 0; `None`: no filter.
    test_filter: Option<TestFilter>,
    /// The one filter of the host's Rec is the test's, in filter group 0; `None`: no filter.
    host_filter: Option<TestFilter>,
    /// The part's Rec reads descending (the test's `Filter.Ascending(false)`); else ascending.
    descending: bool,
    /// The test's calls on the part a cell of `CELLS` makes after this open, on a host with no row opened again
    /// (`Opens::Again`), each list in full (`AFTER_SERVED_OPEN`); empty: none.
    then: &'static [&'static [PartStep]],
    /// The assumption the calls of `then` run under, when they are not measured with the open (`PinnedEnd::steps_assumption`).
    then_assumption: Option<Assumption>,
    assumption: Assumption,
}

const SET_FILTER: PartStep = PartStep::Own(TestCall::Other(PageMethod::SetFilter));
const FIRST: PartStep = PartStep::Own(TestCall::Page(PageMethod::First));
const SET_CURRENT_KEY: PartStep = PartStep::Own(TestCall::Other(PageMethod::SetCurrentKey));
const ASCENDING: PartStep = PartStep::Own(TestCall::Other(PageMethod::Ascending));
/// The test's `SetFilter` on the host's filter (its `Filter` only reads, `part_steps_past_reads`).
const HOST_SET_FILTER: PartStep = PartStep::Host(TestCall::Other(PageMethod::SetFilter));
const NEXT: PartStep = PartStep::Own(TestCall::Page(PageMethod::Next));
const LAST: PartStep = PartStep::Own(TestCall::Page(PageMethod::Last));

/// The refusal of a test call after a served open of a cell on a host with no row that no cell makes, and of a landing of
/// that part no cell measures (review of al-runner PR 10724: main showed no row there, the part now holds rows).
const NOT_MEASURED_AFTER: &str =
    "a test call after an unlinked part read on a host that shows no row is not measured (al-runner issue 10682)";

/// No call on a part after a served open but those that only read it (`PinnedEnd::part_steps`).
const NO_STEPS: &[&[PartStep]] = &[&[]];

/// What the host lets through after a served open on no row (`served_cell`): the calls on the host that only read it
/// (`call_only_reads`), its OK, Close and an open after them, and the part's calls of the cell's `then` (`NO_STEPS` when it has
/// none) while the calls tell what the part shows (a write to the store between two calls ends that). Every other call
/// on the host, and on the part, is refused (review of al-runner PR 10724).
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

const R1_R3: &[&str] = &["R1", "R2", "R3"];
const R2_R3: &[&str] = &["R2", "R3"];
/// The sixty rows of NoRowHostNeighborsMore.al:1804 (`Log.InsertSixty`).
const R01_R60: &[&str] = &[
    "R01", "R02", "R03", "R04", "R05", "R06", "R07", "R08", "R09", "R10", "R11", "R12", "R13", "R14", "R15", "R16",
    "R17", "R18", "R19", "R20", "R21", "R22", "R23", "R24", "R25", "R26", "R27", "R28", "R29", "R30", "R31", "R32",
    "R33", "R34", "R35", "R36", "R37", "R38", "R39", "R40", "R41", "R42", "R43", "R44", "R45", "R46", "R47", "R48",
    "R49", "R50", "R51", "R52", "R53", "R54", "R55", "R56", "R57", "R58", "R59", "R60",
];

/// The cell of PR 2107 every other self-filled cell of the part 68789 differs from: :436 CardHostNoRow_OpenView_SelfFilledPart
/// (and :569, :594, :618, :642 open the same way).
const NRH_CARD: Cell = Cell {
    landing: Landing::Open,
    opens: Opens::Again,
    host_type: HostType::Card,
    host_triggers: &[],
    part_triggers: SELF_FILLED_TRIGGERS,
    part_temporary: true,
    host: CARD_HOST,
    part: NRH_PART,
    part_code: &[],
    log: NRH_LOG,
    host_row: false,
    views: &[R1_R3],
    rec_on_first_row: true,
    mode_first_row: false,
    test_filter: None,
    host_filter: None,
    descending: false,
    then: &[],
    then_assumption: None,
    assumption: Assumption::NoRowHostUnlinkedPartReads,
};

/// #10669's cell, OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow: the part 68773 and its log 68771 in mode FirstRow
/// on the Card host 68779 with no trigger.
const OFR_CARD: Cell = Cell {
    part: OFR_PART,
    part_code: OFR_PART_CODE,
    log: OFR_LOG,
    mode_first_row: true,
    assumption: Assumption::HostNoRowSelfFilledPartReads,
    ..NRH_CARD
};

/// The cell of PR 2151 every other open cell of the part 68583 differs from: the Card host with no row, opened first
/// (NoRowHostNeighborsMore.al:1612) or again (:1865 and the other cells of (4) open so).
const NRX_CARD: Cell = Cell {
    opens: Opens::Either,
    log: NRX_LOG,
    assumption: Assumption::NoRowHostUnlinkedPartReadsMore,
    ..NRH_CARD
};

/// The filter cell of PR 2151 every other one differs from: NoRowHostNeighborsMore.al:1865
/// CardHostNoRow_OpenView_SelfFilledPart_ThenSetFilter.
const NRX_CARD_FILTER: Cell = Cell {
    landing: Landing::Filter { after_first: false },
    opens: Opens::Again,
    views: &[R2_R3],
    rec_on_first_row: false,
    test_filter: Some(TestFilter::NoRange),
    assumption: Assumption::UnlinkedPartFilterLandsAtStartMore,
    ..NRX_CARD
};

/// The same on the Document host with a row: NoRowHostNeighborsMore.al:1965 DocHostRow_OpenView_SelfFilledPart_ThenSetFilter.
const NRX_DOC_ROW_FILTER: Cell = Cell {
    host_type: HostType::Document,
    host_triggers: &["onopenpage"],
    host: DOC_ROW_HOST,
    host_row: true,
    ..NRX_CARD_FILTER
};

/// The stored part 68793 on a Card host with no trigger and no row (PR 2107).
const STORED_CARD: Cell = Cell {
    part_triggers: STORED_TRIGGERS,
    part_temporary: false,
    part: NRH_STORED_PART,
    views: &[R1_R3, &[]],
    rec_on_first_row: false,
    ..NRH_CARD
};

/// The measured cells (see the file header).
const CELLS: &[Cell] = &[
    // OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow, and the calls after its open of corpus PR 2151 (a8a1b2c0):
    // :1293, :1326 the part's filter, :1359 its key, :1392 its order, :1425 the host's filter, each then First; :1458 First.
    Cell {
        then: &[
            &[SET_FILTER, FIRST],
            &[SET_CURRENT_KEY, FIRST],
            &[ASCENDING, FIRST],
            &[HOST_SET_FILTER, FIRST],
            &[FIRST],
        ],
        then_assumption: Some(Assumption::HostNoRowSelfFilledPartCalls),
        ..OFR_CARD
    },
    // OpenFirstRowWhich.al:1293 OfrHostNoRow_OpenView_ThenSetFilterRange (corpus PR 2151 at a8a1b2c0).
    Cell {
        landing: Landing::Filter { after_first: false },
        views: &[R2_R3],
        rec_on_first_row: false,
        test_filter: Some(TestFilter::NoRange),
        assumption: Assumption::HostNoRowSelfFilledPartCalls,
        ..OFR_CARD
    },
    // :1326 OfrHostNoRow_OpenView_ThenSetFilterOne.
    Cell {
        landing: Landing::Filter { after_first: false },
        views: &[&["R2"]],
        rec_on_first_row: false,
        test_filter: Some(TestFilter::NoOne),
        assumption: Assumption::HostNoRowSelfFilledPartCalls,
        ..OFR_CARD
    },
    // :1425 OfrHostNoRow_OpenView_ThenHostFilter: the part stays on R1.
    Cell {
        landing: Landing::HostFilter,
        host_filter: Some(TestFilter::NoH),
        assumption: Assumption::HostNoRowSelfFilledPartCalls,
        ..OFR_CARD
    },
    // :1359 OfrHostNoRow_OpenView_ThenSetCurrentKey.
    Cell {
        landing: Landing::Key,
        rec_on_first_row: false,
        assumption: Assumption::HostNoRowSelfFilledPartCalls,
        ..OFR_CARD
    },
    // :1392 OfrHostNoRow_OpenView_ThenDescending.
    Cell {
        landing: Landing::Descending,
        views: &[&["R3", "R2", "R1"]],
        rec_on_first_row: false,
        descending: true,
        assumption: Assumption::HostNoRowSelfFilledPartCalls,
        ..OFR_CARD
    },
    // :436, and the calls after its open: :594 First, :618 Next, :642 Last, :569 the filter.
    Cell {
        then: &[&[FIRST], &[NEXT], &[LAST], &[SET_FILTER]],
        ..NRH_CARD
    },
    // :400 DocHostNoRow_OpenView_SelfFilledPart.
    Cell {
        host_type: HostType::Document,
        host: DOC_HOST,
        ..NRH_CARD
    },
    // :418 ListPlusHostNoRow_OpenView_SelfFilledPart.
    Cell {
        host_type: HostType::ListPlus,
        host: LIST_PLUS_HOST,
        ..NRH_CARD
    },
    // :550 CardHostOpenPageNoRow_OpenView_SelfFilledPart.
    Cell {
        host_triggers: &["onopenpage"],
        host: CARD_OPEN_HOST,
        ..NRH_CARD
    },
    // :491 CardHostNoRow_OpenView_StoredPartRows, :511 CardHostNoRow_OpenView_StoredPartEmpty.
    STORED_CARD,
    // :569 CardHostNoRow_OpenView_SelfFilledPart_ThenSetFilter.
    Cell {
        log: NRH_LOG,
        assumption: Assumption::UnlinkedPartFilterLandsAtStart,
        ..NRX_CARD_FILTER
    },
    // :666 DocHostRow_OpenView_SelfFilledPart_ThenSetFilter.
    Cell {
        log: NRH_LOG,
        assumption: Assumption::UnlinkedPartFilterLandsAtStart,
        ..NRX_DOC_ROW_FILTER
    },
    // NoRowHostNeighborsMore.al:1612 FirstOpen_CardHostNoRow_OpenView_SelfFilledPart, and the opens of :1865, :1889 and
    // :1917 with the calls after them: the filter, First and the filter.
    Cell {
        then: &[&[SET_FILTER], &[FIRST, SET_FILTER]],
        ..NRX_CARD
    },
    // :1580 FirstOpen_DocHostNoRow_OpenView_SelfFilledPart.
    Cell {
        opens: Opens::First,
        host_type: HostType::Document,
        host: DOC_HOST,
        ..NRX_CARD
    },
    // :1596 FirstOpen_ListPlusHostNoRow_OpenView_SelfFilledPart.
    Cell {
        opens: Opens::First,
        host_type: HostType::ListPlus,
        host: LIST_PLUS_HOST,
        ..NRX_CARD
    },
    // :1628 FirstOpen_CardHostOpenPageNoRow_OpenView_SelfFilledPart, :1765 CardHostOpenPageNoRow_OpenView_SelfFilledPart.
    Cell {
        host_triggers: &["onopenpage"],
        host: CARD_OPEN_HOST,
        ..NRX_CARD
    },
    // :1729 DocHostOpenPageNoRow_OpenView_SelfFilledPart.
    Cell {
        opens: Opens::Again,
        host_type: HostType::Document,
        host_triggers: &["onopenpage"],
        host: DOC_OPEN_HOST,
        ..NRX_CARD
    },
    // :1747 ListPlusHostOpenPageNoRow_OpenView_SelfFilledPart.
    Cell {
        opens: Opens::Again,
        host_type: HostType::ListPlus,
        host_triggers: &["onopenpage"],
        host: LIST_PLUS_OPEN_HOST,
        ..NRX_CARD
    },
    // :1941 CardHostNoRow_OpenView_CurrRecordPart_ThenSetFilter, its open and the filter after it.
    Cell {
        opens: Opens::Again,
        part_triggers: CUR_TRIGGERS,
        part: NRX_CUR_PART,
        then: &[&[SET_FILTER]],
        ..NRX_CARD
    },
    // :1644 FirstOpen_CardHostNoRow_OpenView_StoredPartRows, :1662 FirstOpen_CardHostNoRow_OpenView_StoredPartEmpty.
    Cell {
        opens: Opens::First,
        log: NRX_LOG,
        assumption: Assumption::NoRowHostUnlinkedPartReadsMore,
        ..STORED_CARD
    },
    // :1784 CardHostNoRow_OpenView_StoredPartOneRow, :1804 CardHostNoRow_OpenView_StoredPartSixtyRows.
    Cell {
        views: &[&["R1"], R01_R60],
        log: NRX_LOG,
        assumption: Assumption::NoRowHostUnlinkedPartReadsMore,
        ..STORED_CARD
    },
    // :1865 and :1965.
    NRX_CARD_FILTER,
    NRX_DOC_ROW_FILTER,
    // :1889 CardHostNoRow_OpenView_SelfFilledPart_ThenFirstThenSetFilter, :1989 DocHostRow_..._ThenFirstThenSetFilter.
    Cell {
        landing: Landing::Filter { after_first: true },
        ..NRX_CARD_FILTER
    },
    Cell {
        landing: Landing::Filter { after_first: true },
        ..NRX_DOC_ROW_FILTER
    },
    // :1917 CardHostNoRow_OpenView_SelfFilledPart_ThenSetFilterName, :2017 DocHostRow_..._ThenSetFilterName.
    Cell {
        test_filter: Some(TestFilter::NameOr),
        ..NRX_CARD_FILTER
    },
    Cell {
        test_filter: Some(TestFilter::NameOr),
        ..NRX_DOC_ROW_FILTER
    },
    // :1941 CardHostNoRow_OpenView_CurrRecordPart_ThenSetFilter, :2041 DocHostRow_OpenView_CurrRecordPart_ThenSetFilter.
    Cell {
        part_triggers: CUR_TRIGGERS,
        part: NRX_CUR_PART,
        ..NRX_CARD_FILTER
    },
    Cell {
        part_triggers: CUR_TRIGGERS,
        part: NRX_CUR_PART,
        ..NRX_DOC_ROW_FILTER
    },
];

impl Cell {
    /// The structure `part_pages_are` checks next to the cell's lines: the host's type and triggers, the part's triggers,
    /// both pages over temporary tables but a stored part, the part unlinked, no mark on the part's Rec and no filter but
    /// the test's own, no extension or subscriber of the pages or the part's table.
    fn pinned(&self) -> PinnedPart<'static> {
        PinnedPart {
            host_type: match self.host_type {
                HostType::Card => ir::PageType::Card,
                HostType::Document => ir::PageType::Document,
                HostType::ListPlus => ir::PageType::ListPlus,
            },
            host_triggers: self.host_triggers,
            part_triggers: self.part_triggers,
            part_properties: if self.part_temporary {
                &["sourcetabletemporary"]
            } else {
                &[]
            },
            part_variable_controls: false,
            part_variable_validate: false,
            part_field_validate_update: false,
            part_expression_controls: false,
            unlinked: true,
            sibling_parts: false,
            user_filter: self.test_filter.is_some(),
            host_temporary: true,
            part_temporary: self.part_temporary,
        }
    }
}

impl Session {
    /// Whether part `st` reads its rows although its host shows no row, as a measured cell does (see the file header): the
    /// landing as the host opens, or the landing from `-` after the test's filter, key or order
    /// (`unlinked_part_view_lands_at_start`).
    /// When it does, the cell's assumption is marked. Every other part keeps the no-row landing.
    /// A landing of a part served at the open (`AFTER_SERVED_OPEN`) that no cell measures is refused.
    pub(in crate::pages) fn unlinked_part_reads(&mut self, st: &St) -> Result<bool, Signal> {
        let served = match Self::cell_landing(st) {
            Some(landing) if landing != Landing::Open && !st.borrow().landed_from_view_start => false,
            Some(landing) => self.served_cell(st, landing)?,
            None => false,
        };
        let (host, _) = Self::tree_root(st);
        let after_served_open = host.borrow().pinned_end.is_some_and(|e| e.reason == NOT_MEASURED_AFTER);
        if !served && after_served_open {
            return unsupported(NOT_MEASURED_AFTER);
        }
        Ok(served)
    }

    /// Whether the test's `Filter.SetFilter`, `SetCurrentKey` or `Ascending` on part `st`, its first call on the host or its
    /// parts since the open (or the filter as its second after a First on the part), lands from `-` with no step back, as a
    /// measured cell does (see the file header). When it does, the cell's assumption is marked. Every other landing after
    /// such a call keeps `=><` and the step back (`filter_changed`).
    pub(in crate::pages) fn unlinked_part_view_lands_at_start(&mut self, st: &St) -> Result<bool, Signal> {
        match Self::cell_landing(st) {
            Some(landing @ (Landing::Filter { .. } | Landing::Key | Landing::Descending)) => {
                self.served_cell(st, landing)
            }
            _ => Ok(false),
        }
    }

    /// Whether part `child`, served at its host's open on no row (`AFTER_SERVED_OPEN`), keeps what it shows and reads nothing
    /// as its host syncs it after the test's filter on the host, as a measured cell does (OpenFirstRowWhich.al:1425 of corpus
    /// PR 2151: `call_log` empty, the part on R1). When it does, the cell's assumption is marked (by `sync_part`). Every other
    /// sync of such a part is refused: no cell measures it.
    pub(in crate::pages) fn unlinked_part_keeps_at_host_filter(
        &mut self,
        host: &St,
        child: &St,
    ) -> Result<bool, Signal> {
        if !host.borrow().pinned_end.is_some_and(|e| e.reason == NOT_MEASURED_AFTER) {
            return Ok(false);
        }
        // Any other sync of the part after the served open moves it from what it shows: not measured.
        let served = matches!(Self::cell_landing(child), Some(Landing::HostFilter))
            && self.served_cell(child, Landing::HostFilter)?;
        if served {
            Ok(true)
        } else {
            unsupported(NOT_MEASURED_AFTER)
        }
    }

    /// The landing of a cell the test's calls since the open make (`part_steps`): none, the part's `Filter.SetFilter`, a
    /// First on the part and then its `Filter.SetFilter`, or the part's `Filter.SetCurrentKey` or `Filter.Ascending`.
    fn cell_landing(st: &St) -> Option<Landing> {
        match Self::part_steps_past_reads(st).as_deref()? {
            [] => Some(Landing::Open),
            [SET_FILTER] => Some(Landing::Filter { after_first: false }),
            [FIRST, SET_FILTER] => Some(Landing::Filter { after_first: true }),
            [SET_CURRENT_KEY] => Some(Landing::Key),
            [ASCENDING] => Some(Landing::Descending),
            [HOST_SET_FILTER] => Some(Landing::HostFilter),
            _ => None,
        }
    }

    /// Whether part `st` is a cell of `CELLS` at `landing`, every fact of the cell required, and marks its assumption:
    /// - the host is the test's own OpenView (`test_open_view`), on its row or on no row as the cell's, opened as the cell's
    ///   (`Opens`): again right after the test method's own OpenView, Close and Clear of the cell's log
    ///   (`PageState::test_reopen_cleared`), or first of its object and the part's
    ///   in the session where only the running test codeunit can open them (`only_test_codeunit_opens`);
    /// - the pages have the structure of `Cell::pinned`, and the host and the part (layout and triggers, and globals
    ///   and procedures), the part's table and the whole log codeunit the part's triggers call read line for line as the
    ///   cell's (under any object names), nothing subscribing to the table or the log;
    /// - the part's Rec reads in its primary key, ascending, with the cell's filter (none, or the test's one on the cell's
    ///   field), its view holds the cell's rows, and Rec stands on the first of them where the cell's OnOpenPage left it;
    /// - the OFR log is in the cell's mode FirstRow.
    fn served_cell(&mut self, st: &St, landing: Landing) -> Result<bool, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        let (again, first) = {
            let h = host.borrow();
            if !h.test_open_view() {
                return Ok(false);
            }
            (
                h.test_reopen_cleared,
                h.first_open_of_object && st.borrow().first_open_of_object,
            )
        };
        // The first open in the runner's session is the first in BC's only when no other object can open the pages
        // (`only_test_codeunit_opens`); asked once, after every other fact of a cell holds.
        let mut first_in_bc: Option<bool> = None;
        for cell in CELLS.iter().filter(|c| c.landing == landing) {
            let host_ok = cell.opens.holds(again.is_some(), first) && {
                let h = host.borrow();
                if cell.host_row {
                    h.cursor == Cursor::Row && !h.draft
                } else {
                    h.cursor == Cursor::None
                }
            };
            if !host_ok || !self.part_pages_are(st, &cell.pinned())? {
                continue;
            }
            let Some(log) = self.cell_log(&host, st, cell)? else {
                continue;
            };
            // The reopen is the cell's only after its own statements, which clear the cell's log (`test_reopen_cleared`).
            let again = again == Some(log);
            if !cell.opens.holds(again, first) {
                continue;
            }
            if !self.part_rec_is(st, cell)? || !self.host_filter_is(&host, cell) {
                continue;
            }
            if !(cell.opens == Opens::Again || again) {
                let pages = [host.borrow().object as usize, st.borrow().object as usize];
                if !*first_in_bc.get_or_insert_with(|| self.only_test_codeunit_opens(&pages)) {
                    continue;
                }
            }
            assume(cell.assumption);
            if landing == Landing::Open && !cell.host_row {
                let then = if again && !cell.then.is_empty() {
                    cell.then
                } else {
                    NO_STEPS
                };
                let mut h = host.borrow_mut();
                if h.pinned_end.is_none() {
                    h.pinned_end = Some(PinnedEnd {
                        part_steps: then,
                        steps_assumption: cell.then_assumption,
                        ..AFTER_SERVED_OPEN
                    });
                }
            }
            return Ok(true);
        }
        Ok(false)
    }

    /// Whether the host's Rec has the cell's filter (`Cell::host_filter`): none, or the test's one in filter group 0.
    fn host_filter_is(&self, host: &St, cell: &Cell) -> bool {
        let rec = self.page_rec(host);
        let r = rec.borrow();
        match cell.host_filter {
            Some(filter) => {
                matches!(r.filters.as_slice(), [f] if f.group == 0 && f.field == filter.field() && filter.is(&f.expr))
            }
            None => r.filters.is_empty(),
        }
    }

    /// Whether the part's Rec reads as the cell's (see `served_cell`).
    fn part_rec_is(&mut self, st: &St, cell: &Cell) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let order_and_filter = {
            let r = rec.borrow();
            let filter_ok = match cell.test_filter {
                Some(filter) => {
                    matches!(r.filters.as_slice(), [f] if f.group == 0 && f.field == filter.field() && filter.is(&f.expr))
                }
                None => r.filters.is_empty(),
            };
            r.key == 0 && r.adhoc.is_none() && r.ascending != cell.descending && r.field_descending == 0 && filter_ok
        };
        if !order_and_filter {
            return Ok(false);
        }
        let longest = cell.views.iter().map(|v| v.len()).max().unwrap_or(0);
        let Some(view) = self.view_keys(&rec, longest)? else {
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

    /// The log codeunit the part's triggers call, when the host and the part (with their globals and procedures), the part's
    /// table and that log are the cell's, line for line, and the OFR log is in the cell's mode (see `served_cell`); `None`
    /// otherwise.
    fn cell_log(&self, host: &St, part: &St, cell: &Cell) -> Result<Option<usize>, Signal> {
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
            return Ok(None);
        };
        if !lines
            || names.bound('L') != Some(engine.program.objects[log].name.as_str())
            || engine.events.any_subscriber_of(log)
            || !object_code_reads_as(&engine.program, log, cell.log, &mut callees, &mut names)
            || callees.iter().any(|&(o, _)| o != log)
        {
            return Ok(None);
        }
        if !cell.mode_first_row {
            return Ok(Some(log));
        }
        // `Mode`'s members are the cell's (`OFR_LOG`), so ordinal 0 is FirstRow. `None` is a log not used yet, whose `Mode`
        // holds ordinal 0 too: that holds only because `OFR_LOG` pins SingleInstance = true (`single_global` reads only a
        // single-instance codeunit), so this arm must not outlive that pin.
        let mode = engine.program.objects[log]
            .globals
            .iter()
            .position(|g| g.name.eq_ignore_ascii_case("Mode"));
        let first_row = mode.is_some_and(|g| match self.single_global(log, g) {
            None => true,
            Some(Value::Option(ordinal, _)) => ordinal == 0,
            Some(_) => false,
        });
        Ok(first_row.then_some(log))
    }
}
