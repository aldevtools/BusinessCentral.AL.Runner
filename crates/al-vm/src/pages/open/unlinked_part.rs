//! The unlinked ListParts the corpus measured on a host that shows no row, and their landings after the test's calls
//! (al-runner issue 10668 open item 1, from issue 10655, and issue 10682). Business Central reads an unlinked part of a host
//! that shows no row as on a host that stands on a row, and after that open the part answers the test's calls as such a
//! part does. The cells, each the same on BC 27.5, 28.5 and 29.0; until each file is in the corpus pin its shapes run under
//! the assumptions named:
//! - Corpus PR 2072 (merged into corpus master as e5f2752), tests/al-language/pages/onopenpage-moves-rec/
//!   OpenFirstRowWhich.al:989 HostNoRow_OpenView_PartFirstRow: the part 68773 that fills its temporary source in its
//!   OnOpenPage through a log in mode FirstRow, on the Card host 68779 with no trigger (`open`
//!   `F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, `current` `R1`). Assumption::HostNoRowSelfFilledPartReads.
//! - Corpus PR 2107 (merged into corpus master as 330f396), NoRowHostNeighbors.al: the part 68789 that fills its temporary
//!   source in its own OnOpenPage, on a Document (:400), ListPlus (:418) or Card (:436) host with no trigger and a Card host
//!   whose only trigger is an empty OnOpenPage (:550), each `open` as above; the part 68793 over the stored table on a Card
//!   host, the store holding R1, R2, R3 (:491 `F:=><=Yes;...`, R1) or no row (:511 `F:=><=No;W;`). After the Card host's
//!   open, First, Next and Last on the part (:594, :618, :642) answer as on the Document host with a row (:691, :715, :739).
//!   Assumption::NoRowHostUnlinkedPartReads. The part's `Filter.SetFilter("No.", 'R2..R3')` after the open on that Card host
//!   (:569) and on the Document host with a row (:666) reads the new view from `-` with no step back (`F:-=Yes;R:R2;N:1=1;
//!   R:R3;N:1=0;`, R2). Assumption::UnlinkedPartFilterLandsAtStart.
//! - Corpus PR 2151 (merged into corpus master as 6bf578b, not in the pin yet), NoRowHostNeighborsMore.al, the parts of
//!   PR 2107 with their own log 68582: the first open of a host and its part in the session reads as a later one (:1580 -
//!   :1662); Document (:1729) and ListPlus (:1747) hosts with an empty OnOpenPage; the stored part with one row (:1784) or
//!   sixty (:1804, R01 shown); the part 68591 with an OnAfterGetCurrRecord (:1941). Assumption::NoRowHostUnlinkedPartReadsMore.
//!   The part's filter after the open, also after a First (:1889) and on Name (:1917), on both hosts (:1865 - :2041).
//!   Assumption::UnlinkedPartFilterLandsAtStartMore. OpenFirstRowWhich.al, after PR 2072's open: the part's filter (:1293,
//!   :1326), SetCurrentKey (:1359), Ascending(false) (:1392), the host's filter (:1425), each then First, and First
//!   (:1458). Assumption::HostNoRowSelfFilledPartCalls.
//! - Corpus PR 2179 (merged as df927f4, not in the corpus pin yet), NoRowHostCalls.al, the part 67229 (as 68773 with its own log
//!   67228) and the stored part 67230. The deciding facts: neither the host (Card, Document, ListPlus, each with no trigger
//!   or an empty OnOpenPage) nor which open of it (a first, a second with or without the log cleared, a third, after an
//!   earlier one that read or called the part or was an OpenEdit switched to view) changes the read (:1887 - :2374;
//!   NoRowHostAcrossCodeunits.al:191, :239 across test codeunits). Assumption::NoRowHostUnlinkedPartAnyOpen. After the
//!   open, the host's filter on any field and value, or cleared, reads nothing in the part (:2554, :2589, :2620); the part's
//!   filter of any value reads the new view from `-` with no step back (:2651 - :2813: 'R1|R2', '<>R1', 'R2', '>R1',
//!   'R2|R3', 'R2..', and '' after 'R2..R3'); SetCurrentKey or Ascending(false) then Last (:2844, :2871); Next, Previous
//!   (:2898, :2921); First, Next, Last, Previous, GoToKey, the filter and First in a row, on every host (:2944 - :3132,
//!   :3364 - :3536). Assumption::NoRowHostUnlinkedPartCalls.
//! - Corpus PR 2187 (merged into corpus master as b8189c8, not in the pin yet; green on every BC version of its CI), NoRowHostPartLogs.al: PR 2072's part (as 84117
//!   with its log 84116) reads exactly as PR 2179's (as 84120 with its log 84119) on each of PR 2179's opens and hosts
//!   (:1450 - :1795 against :1814 - :2176), so the part's code is no deciding fact (Assumption::NoRowHostUnlinkedPartAnyOpen
//!   for both); a OneRow open logs before a later FirstRow open of the same log (:1522), so that open is refused after an
//!   unserved one (`UNSERVED_BEFORE`).
//! - Corpus PR 2182 (merged into corpus master as 692b33c, not in the pin yet; green on every BC version of its CI at 6b64b34, whose file it merged unchanged and whose lines are cited), NoRowHostClose.al, the
//!   parts 84182 (as 67229) and 84183 (as 67230) with their log 84181: after a served open and the calls of `NCL_THEN`
//!   (`NCL_STORED_THEN`), the host's Close or OK, and the end of the test that leaves the host open, run the part's
//!   OnAfterGetRecord on the row it stands on
//!   exactly when OnAfterGetRecord ran for another row last (`unlinked_parts_read_at_end`). Previous right after the open
//!   answers No and reads nothing (also NoRowHostCalls.al:2921). Assumption::NoRowHostUnlinkedPartClose.
//! - Corpus PR 2231 (merged into corpus master as 27139c2, not in the pin yet; green on every BC version of CI run
//!   49162274772 at 71be826, whose file it merged unchanged and whose lines are cited),
//!   NoRowHostClosePartKinds.al, the parts of PR 2072 (OFR), PR 2107 (NRH), PR 2151 (NRX) and PR 2179 (NRC), each with its
//!   log, copied line for line: on the Card host with no row, the host's Close or OK after the calls of `PARTS_CLOSE_AFTER`
//!   reads by the same rule as PR 2182's parts (OFR :1472 - :2146, NRH :2880 - :3554, NRX :4288 - :4962, NRC :5696 -
//!   :6370), and the end of the test after the calls of `PARTS_TEST_END` (:7104 - :7269, :7452 - :7617, :7800 - :7965,
//!   :8148 - :8313). Assumption::NoRowHostUnlinkedPartCloseKinds.
//! - Corpus PR 2238 (open, not merged; asserted at 182f8586, green on every BC version of CI run 49182197455, whose lines
//!   are cited), NoRowHostCloseMoreCalls.al, those four parts with their logs, PR 2151's part with an
//!   OnAfterGetCurrRecord (68591) and the stored parts of PRs 2107, 2151 and 2179 (68793 with the logs 68788, 68582 and
//!   67228), each copied line for line: on the Card host with no row, the host's Close or OK reads by the same rule after
//!   the calls of `PARTS_CLOSE_MORE_AFTER` (:1569 - :3041), `CUR_CLOSE_AFTER` (:4955 - :5063) and `STORED_CLOSE_AFTER`
//!   (:3105 - :4795). Assumption::NoRowHostUnlinkedPartCloseMore.
//!
//! An open that is not served, on a host that stands on no stored row, marks the log's single instance for as long as it
//! lives (`note_unserved_open`): no later open of that log is served, and a host already served on it runs no more of its
//! part code (below; `UNSERVED_BEFORE`).
//!
//! Served: a part, its table and the whole log codeunit its triggers call that read line for line as a measured one
//! (`KINDS`, `pinned_body.rs`), on a host of `NO_ROW_HOSTS` (the test's own OpenView on no row, any open of it), landing as
//! the host opens; after that open the test's calls of `THEN` (the stored part: none), each landing as measured. On the
//! Document host of `ROW_HOST` the part's filter, also after a First. Every other part of a Document, Card or ListPlus host
//! opened for view on no row keeps the pinned "no row" (`page_first_row_from`; pages/parts/PartLineBeforeHostKey.al:1797
//! QH_OpenView_NoRow_BlankKeyLinesExist, a part linked by SubPageLink over a stored table whose rows have the blank key;
//! :1845 QH_OpenView_NoRow_UnlinkedPart, an unlinked part over an empty stored table), and every other filter landing of a
//! list part keeps `=><` and the step back (`filter_changed`). After a served open on no row the host takes
//! `AFTER_SERVED_OPEN`: calls that only read the host or the part run as on main, and so do the host's OK, Close and the
//! next open; every other call, and a sync or landing of the part no cell measures, is refused (review of al-runner PR
//! 10724). The host's Close and OK run after any start of the kind's `then`: after the calls its `close` measures they and
//! the end of the test read the part as PR 2182 measures; after other calls they keep main's path, reading nothing,
//! until the Close after those calls is measured on its part (owner's decision of 2026-12-13:
//! no new refusal of a shape main runs). The exception to all of the above: once an open marks the log the host was served
//! on, what would run its part code is refused: a landing (`served`), and a call on the part that does more than read and
//! the host's Close or OK when it reads the part (`refuse_marked_since_open`). The reads the end of the test makes still run, as BC makes them. Entry points: `Session::unlinked_part_reads` and
//! `Session::note_unserved_open` (by `page_first_row_from`), `Session::unlinked_part_view_lands_at_start` (by `filter_changed`),
//! `Session::unlinked_part_keeps_at_host_filter` (by `sync_part`), `Session::unlinked_part_previous_at_open` (by
//! `end_move_without_read`), `Session::unlinked_parts_read_at_close` (by `close_with`), `Session::unlinked_parts_read_at_test_end`
//! (by `close_test_pages_at_test_end`).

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

/// A host the part may stand on: its page type, its triggers and its lines.
struct Host {
    page_type: ir::PageType,
    triggers: &'static [&'static str],
    lines: &'static [&'static str],
}

/// The lines every host shares: over a temporary table, a field and the unlinked part, no global or procedure.
macro_rules! host_lines {
    ($page_type:literal $(, $trigger:literal)?) => {
        &[
            concat!("PageType = ", $page_type),
            "SourceTable = \"«T»\"",
            "SourceTableTemporary = true",
            "ApplicationArea = All",
            "UsageCategory = None",
            "field HostNo in - = No. {applicationarea=All}",
            "part Lines in - page «P» {applicationarea=All}",
            $($trigger,)?
        ]
    };
}

/// The hosts that show no row, line for line: a Card, Document or ListPlus host with no trigger, and each with an empty
/// OnOpenPage (68779 "LT OFR Host No Row", OpenFirstRowWhich.al:480; NoRowHostNeighbors.al:154 - :279;
/// NoRowHostNeighborsMore.al:219 - :332; NoRowHostCalls.al:248 - :324 of corpus PR 2179). Which of them the host is changes
/// nothing (NoRowHostCalls.al:1887 Card, :2015 Document, :2143 ListPlus, :2271 Card with an empty OnOpenPage;
/// NoRowHostNeighborsMore.al:1729 Document and :1747 ListPlus with an empty OnOpenPage).
const NO_ROW_HOSTS: &[Host] = &[
    Host {
        page_type: ir::PageType::Card,
        triggers: &[],
        lines: host_lines!("Card"),
    },
    Host {
        page_type: ir::PageType::Document,
        triggers: &[],
        lines: host_lines!("Document"),
    },
    Host {
        page_type: ir::PageType::ListPlus,
        triggers: &[],
        lines: host_lines!("ListPlus"),
    },
    Host {
        page_type: ir::PageType::Card,
        triggers: &["onopenpage"],
        lines: host_lines!("Card", "trigger onopenpage: begin end"),
    },
    Host {
        page_type: ir::PageType::Document,
        triggers: &["onopenpage"],
        lines: host_lines!("Document", "trigger onopenpage: begin end"),
    },
    Host {
        page_type: ir::PageType::ListPlus,
        triggers: &["onopenpage"],
        lines: host_lines!("ListPlus", "trigger onopenpage: begin end"),
    },
];

/// 68796 "LT NRH Doc Host Row" (NoRowHostNeighbors.al:302), 68586 "LT NRX Doc Host Row" and 68593 "LT NRX Doc Host Cur Row"
/// (NoRowHostNeighborsMore.al:238, :432), line for line: a Document host whose OnOpenPage inserts the row H it stands on.
const ROW_HOST: Host = Host {
    page_type: ir::PageType::Document,
    triggers: &["onopenpage"],
    lines: host_lines!(
        "Document",
        "trigger onopenpage: begin Rec.Init(); Rec.\"No.\" := 'H'; Rec.Insert(); end"
    ),
};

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

/// The log codeunit 67228 "LT NRC Log" (NoRowHostCalls.al:82 - :149 of corpus PR 2179), line for line as `object_code_lines`
/// writes it: the NRH log with a OneRow switch (Fill inserts R1 alone and finds nothing when it is set) and a public Insert.
const NRC_LOG: &[&str] = &[
    "SingleInstance = true",
    "var Entries: Text",
    "var OneRow: Boolean",
    "procedure Clear(): begin Entries := ''; OneRow := false; end",
    "procedure SetOneRow(NewOneRow: Boolean): begin OneRow := NewOneRow; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Take(): Text: begin Taken := Entries; Entries := ''; end",
    "procedure Fill(var Row: Record \"«T»\"): begin if OneRow then begin Insert(Row, 'R1', 'alpha'); exit; end; \
     InsertRows(Row); Row.FindFirst(); end",
    "procedure InsertRows(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R3', 'charlie'); end",
    "procedure Insert(var Row: Record \"«T»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); Row.\"No.\" := No; \
     Row.\"Name\" := RowName; Row.Insert(); end",
    "procedure Find(var Row: Record \"«T»\"; Which: Text): Boolean: begin Found := Row.Find(Which); \
     Add(((('F:' + Which) + '=') + Format(Found))); end",
    "procedure Next(var Row: Record \"«T»\"; Steps: Integer): Integer: begin Moved := Row.Next(Steps); \
     Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end",
];

/// The log codeunit 84181 "LT NCL Log" (NoRowHostClose.al:69 - :125 of corpus PR 2182), line for line as `object_code_lines`
/// writes it: the NRC log without its OneRow switch, its Insert local.
const NCL_LOG: &[&str] = &[
    "SingleInstance = true",
    "var Entries: Text",
    "procedure Clear(): begin Entries := ''; end",
    "procedure Add(Entry: Text): begin Entries := (Entries + (Entry + ';')); end",
    "procedure Take(): Text: begin Taken := Entries; Entries := ''; end",
    "procedure Fill(var Row: Record \"«T»\"): begin InsertRows(Row); Row.FindFirst(); end",
    "procedure InsertRows(var Row: Record \"«T»\"): begin Insert(Row, 'R1', 'alpha'); Insert(Row, 'R2', 'bravo'); \
     Insert(Row, 'R3', 'charlie'); end",
    "local procedure Insert(var Row: Record \"«T»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); Row.\"No.\" := No; \
     Row.\"Name\" := RowName; Row.Insert(); end",
    "procedure Find(var Row: Record \"«T»\"; Which: Text): Boolean: begin Found := Row.Find(Which); \
     Add(((('F:' + Which) + '=') + Format(Found))); end",
    "procedure Next(var Row: Record \"«T»\"; Steps: Integer): Integer: begin Moved := Row.Next(Steps); \
     Add(((('N:' + Format(Steps)) + '=') + Format(Moved))); end",
];

const SET_FILTER: PartStep = PartStep::Own(TestCall::Other(PageMethod::SetFilter));
const SET_CURRENT_KEY: PartStep = PartStep::Own(TestCall::Other(PageMethod::SetCurrentKey));
const ASCENDING: PartStep = PartStep::Own(TestCall::Other(PageMethod::Ascending));
/// The test's `SetFilter` on the host's filter (its `Filter` only reads, `part_steps_past_reads`).
const HOST_SET_FILTER: PartStep = PartStep::Host(TestCall::Other(PageMethod::SetFilter));
const FIRST: PartStep = PartStep::Own(TestCall::Page(PageMethod::First));
const NEXT: PartStep = PartStep::Own(TestCall::Page(PageMethod::Next));
const LAST: PartStep = PartStep::Own(TestCall::Page(PageMethod::Last));
const PREVIOUS: PartStep = PartStep::Own(TestCall::Page(PageMethod::Previous));
/// `Previous` on the first row, which answers No.
const PREVIOUS_NO: PartStep = PartStep::OwnNo(TestCall::Page(PageMethod::Previous));
const GO_TO_KEY: PartStep = PartStep::Own(TestCall::Page(PageMethod::GoToKey));
/// The host's Close, and its OK action and the Invoke of it: the end of the calls (`calls_before_end`).
const HOST_CLOSE: PartStep = PartStep::Host(TestCall::Page(PageMethod::Close));
const HOST_OK: PartStep = PartStep::Host(TestCall::Page(PageMethod::OK));
const HOST_INVOKE: PartStep = PartStep::Host(TestCall::Other(PageMethod::Invoke));

/// The test's calls after a served open of a self-filled part on no row, each list in full: the calls the test made since
/// the open, past those that only read, are the start of one of them (`PinnedEnd::part_steps`). The filters take any value
/// (see the file header for the cells). The host's Close and OK after any start of them (`PinnedEnd::close`) read the part
/// after the calls of `PARTS_CLOSE_AFTER` and `PARTS_CLOSE_MORE_AFTER` (`unlinked_parts_read_at_close`); after the other
/// starts (a second filter of the part or the host, SetCurrentKey alone, Ascending(false) then Last, the sequence past
/// First) they keep main's path, which reads nothing, until the Close after those calls is measured on these parts (owner's decision of 2026-12-13
/// through the triage inbox: no new refusal of a shape main runs; al-runner PR 10724).
const THEN: &[&[PartStep]] = &[
    // The part's filter, a second one, First (NoRowHostCalls.al:2651 - :2813; OpenFirstRowWhich.al:1293, :1326).
    &[SET_FILTER, SET_FILTER, FIRST],
    &[SET_FILTER, FIRST],
    // The part's key or order, then First or Last (OpenFirstRowWhich.al:1359, :1392; NoRowHostCalls.al:2844, :2871).
    &[SET_CURRENT_KEY, FIRST],
    &[SET_CURRENT_KEY, LAST],
    &[ASCENDING, FIRST],
    &[ASCENDING, LAST],
    // The host's filter, a second one, First (NoRowHostCalls.al:2554, :2589, :2620; OpenFirstRowWhich.al:1425).
    &[HOST_SET_FILTER, HOST_SET_FILTER, FIRST],
    &[HOST_SET_FILTER, FIRST],
    // Next, then the part's filter (NoRowHostCalls.al:2898, and the earlier open of :1961).
    &[NEXT, SET_FILTER],
    // Previous on the first row (NoRowHostCalls.al:2921): running, it has no answer yet.
    &[PREVIOUS],
    &[PREVIOUS_NO],
    // The sequence on every host (NoRowHostCalls.al:2944 - :3132, :3364 - :3536); First and Next alone (NoRowHostNeighbors.al
    // :594, :618; OpenFirstRowWhich.al:1458).
    &[FIRST, NEXT, LAST, PREVIOUS, GO_TO_KEY, SET_FILTER, FIRST],
    // First, then the part's filter (NoRowHostNeighborsMore.al:1889).
    &[FIRST, SET_FILTER],
    // Last (NoRowHostNeighbors.al:642).
    &[LAST],
];

/// The calls after a served open of the part with OnAfterGetCurrRecord: its filter (NoRowHostNeighborsMore.al:1941).
const CUR_THEN: &[&[PartStep]] = &[&[SET_FILTER]];

/// The calls after a served open of the stored part holding R1, R2, R3: the sequence (NoRowHostCalls.al:3132, :3536).
const STORED_THEN: &[&[PartStep]] = &[&[FIRST, NEXT, LAST, PREVIOUS, GO_TO_KEY, SET_FILTER, FIRST]];

/// The calls after a served open of the self-filled part with the NCL log, each list from its start, any of them ended by
/// the host's Close or OK (`Kind::close`; NoRowHostClose.al of corpus PR 2182, each call's own log as NoRowHostCalls.al
/// measures it): the call cells (:1506 - :1899), the call sequence (:1924 - :2350), one call (:2396 -
/// :3371: the part's filter, First, Next, Last, Previous, GoToKey, SetCurrentKey then Last, Ascending(false), the host's
/// filter), two calls (:4075 - :4156).
const NCL_THEN: &[&[PartStep]] = &[
    &[SET_FILTER, SET_FILTER, FIRST],
    &[SET_FILTER, FIRST],
    &[SET_FILTER, NEXT],
    &[SET_FILTER, LAST],
    &[SET_CURRENT_KEY, LAST],
    &[ASCENDING, LAST],
    &[HOST_SET_FILTER, HOST_SET_FILTER, FIRST],
    &[HOST_SET_FILTER, FIRST],
    &[NEXT, SET_FILTER],
    // Previous on the first row: running, it has no answer yet.
    &[PREVIOUS],
    &[PREVIOUS_NO],
    &[FIRST, NEXT, LAST, PREVIOUS, GO_TO_KEY, SET_FILTER, FIRST],
    &[LAST, SET_FILTER],
    &[GO_TO_KEY],
];

/// The calls after a served open of the stored part with the NCL log over R1, R2, R3, each ended by the host's Close or OK
/// (NoRowHostClose.al of corpus PR 2182): the call sequence (:2120, :2350) and one call (:3728 - :4050).
const NCL_STORED_THEN: &[&[PartStep]] = &[
    &[SET_FILTER],
    &[SET_CURRENT_KEY, LAST],
    &[ASCENDING],
    &[HOST_SET_FILTER],
    &[NEXT],
    &[PREVIOUS],
    &[PREVIOUS_NO],
    &[FIRST, NEXT, LAST, PREVIOUS, GO_TO_KEY, SET_FILTER, FIRST],
    &[LAST],
    &[GO_TO_KEY],
];

/// The calls after which the host's Close or OK reads the self-filled parts of `THEN` as `unlinked_parts_read_at_end`
/// says (corpus PR 2231, NoRowHostClosePartKinds.al, each `Close` and `OK` cell on the Card host with no row; NRH's lines):
/// the part's filter :2924 'R2..R3' (`R:R2;`), :2978 'R1|R2' (`R:R1;`) and :3032 on Name
/// (`R:R2;`), First :3086 (`''`), Next :3140 (`R:R2;`), Last :3194 (`R:R3;`), Previous :3248 (`''`), SetCurrentKey then
/// Last :3356 (`''`), Ascending(false) :3416 (`R:R3;`), the host's filter :3470 (`''`), First then the part's filter :3524
/// (`R:R2;`); the OFR, NRX and NRC parts alike. After no call the Close reads nothing (:2880), as on main's path, which it
/// keeps. Its GoToKey cells are no start of `THEN`, so they stay refused.
const PARTS_CLOSE_AFTER: &[&[PartStep]] = &[
    &[SET_FILTER],
    &[FIRST],
    &[NEXT],
    &[LAST],
    &[PREVIOUS],
    &[PREVIOUS_NO],
    &[SET_CURRENT_KEY, LAST],
    &[ASCENDING],
    &[HOST_SET_FILTER],
    &[FIRST, SET_FILTER],
];

/// The further calls after which the host's Close or OK reads the self-filled parts of `THEN` by the same rule (corpus PR
/// 2238, NoRowHostCloseMoreCalls.al, each `Close` cell on the Card host with no row and the `OK` cell after it; NRH's
/// lines): the part's filter then First :1953 'R2..R3' (`R:R2;`) and :2017 'R2' (`''`), SetCurrentKey then First :2081
/// (`R:R1;`), Ascending(false) then First :2145 (`R:R3;`), the host's filter then First :2209 (`''`), Next then the part's
/// filter :2273 (`R:R2;`); the OFR (:1569 - :1889), NRX (:2337 - :2657) and NRC (:2721 - :3041) parts alike. Next then the
/// part's filter also on the Document, ListPlus and empty-OnOpenPage Card hosts (NoRowHostCalls.al:2089, :2217, :2345
/// `pre_close` `R:R2;`, as on the Card host :1961).
const PARTS_CLOSE_MORE_AFTER: &[&[PartStep]] = &[
    &[SET_FILTER, FIRST],
    &[SET_CURRENT_KEY, FIRST],
    &[ASCENDING, FIRST],
    &[HOST_SET_FILTER, FIRST],
    &[NEXT, SET_FILTER],
];

/// The calls after which the host's Close or OK reads the part with an OnAfterGetCurrRecord (corpus PR 2238,
/// NoRowHostCloseMoreCalls.al): its filter 'R2..R3' :4955, 'R1|R2' :5009 and on Name :5063, each `''` (the filter reads
/// the row it lands on last, `F:==Yes;R:R2;C:R2;`). After no call it reads nothing (:4911), as on main's path, which it
/// keeps.
const CUR_CLOSE_AFTER: &[&[PartStep]] = &[&[SET_FILTER]];

/// The calls after which the host's Close or OK reads the stored parts holding R1, R2, R3 (corpus PR 2238,
/// NoRowHostCloseMoreCalls.al, the NRH stored part's lines): the starts of `STORED_THEN`, First :3105 (`''`), then Next
/// :3161 (`R:R2;`), Last :3227 (`R:R3;`), Previous :3303 (`R:R2;`), GoToKey :3389, the filter :3485 and First :3591 (each
/// `R:R2;`); the NRX (:3707 - :4193) and NRC (:4309 - :4795) stored parts alike.
const STORED_CLOSE_AFTER: &[&[PartStep]] = &[
    &[FIRST],
    &[FIRST, NEXT],
    &[FIRST, NEXT, LAST],
    &[FIRST, NEXT, LAST, PREVIOUS],
    &[FIRST, NEXT, LAST, PREVIOUS, GO_TO_KEY],
    &[FIRST, NEXT, LAST, PREVIOUS, GO_TO_KEY, SET_FILTER],
    &[FIRST, NEXT, LAST, PREVIOUS, GO_TO_KEY, SET_FILTER, FIRST],
];

/// The calls after which the end of the test reads the self-filled parts of `THEN` (corpus PR 2231,
/// NoRowHostClosePartKinds.al, each `Scope_..._A` with its `_B`, on the Card host with no row; NRH :7452 - :7617): the
/// part's filter on No. or Name, First, Next, Last, First then the part's filter. After no call it reads nothing, as on
/// main's path, which it keeps.
const PARTS_TEST_END: &[&[PartStep]] = &[&[SET_FILTER], &[FIRST], &[NEXT], &[LAST], &[FIRST, SET_FILTER]];

/// The calls after which the end of the test reads PR 2182's parts (NoRowHostClose.al:4247 B2 after no call, :4224 B1
/// after the part's filter).
const NCL_TEST_END: &[&[PartStep]] = &[&[], &[SET_FILTER]];

/// No call after a served open but those that only read the host or the part: one empty list (`PinnedEnd::part_steps`, where
/// no list at all lets every call through). The host's Close and OK right after the open start it (NoRowHostCalls.al:1940
/// `pre_close` `''`).
const OPEN_ENDS: &[&[PartStep]] = &[&[]];

/// The refusal of a test call after a served open on a host with no row that no cell makes, and of a landing of that part
/// no cell measures (review of al-runner PR 10724: main showed no row there, the part now holds rows).
const NOT_MEASURED_AFTER: &str =
    "a test call after an unlinked part read on a host that shows no row is not measured (al-runner issue 10682)";

/// What the host lets through after a served open on no row (`served`): the calls on the host that only read it
/// (`call_only_reads`), the calls of the kind's `then` (`OPEN_ENDS` when none are measured), the host's Close or OK after
/// any start of them, while the calls tell what the part shows (a write to the store between two calls ends that), and
/// an open after a Close. Every other call on the host, and on the part, is refused (review of al-runner PR 10724), and, once
/// an open marks the served log, what would run the part's code (`refuse_marked_since_open`).
const AFTER_SERVED_OPEN: PinnedEnd = PinnedEnd {
    reason: NOT_MEASURED_AFTER,
    reads: Reads::Any,
    caption: false,
    part_reads: false,
    one_action: false,
    first_ends: false,
    part_visible: false,
    no_writes: false,
    next: NextEnd::Refused,
    close: true,
    ok: true,
    walk: false,
    set_filter: false,
    part_steps: OPEN_ENDS,
    reopen: true,
    steps_assumption: Some(Assumption::NoRowHostUnlinkedPartCalls),
};

/// The refusal of a served read of a log that an open of its part, not served, wrote into: before the served open
/// (`served`) or while the served host stays open (`refuse_marked_since_open`).
const UNSERVED_BEFORE: &str = "an unlinked part read on a host that shows no row after an earlier open of it that was not \
                               served is not measured: the log may not hold what BC logged there (corpus PR 2187, \
                               NoRowHostPartLogs.al:1522)";

const R1_R3: &[&str] = &["R1", "R2", "R3"];
const R3_R1: &[&str] = &["R3", "R2", "R1"];
/// The views of the stored part at the open: R1, R2, R3 (NoRowHostNeighbors.al:491, NoRowHostCalls.al:2399), none (:511),
/// R1 alone (NoRowHostNeighborsMore.al:1784) or R01 to R60 (:1804, `Log.InsertSixty`).
const STORED_VIEWS: &[&[&str]] = &[
    R1_R3,
    &[],
    &["R1"],
    &[
        "R01", "R02", "R03", "R04", "R05", "R06", "R07", "R08", "R09", "R10", "R11", "R12", "R13", "R14", "R15", "R16",
        "R17", "R18", "R19", "R20", "R21", "R22", "R23", "R24", "R25", "R26", "R27", "R28", "R29", "R30", "R31", "R32",
        "R33", "R34", "R35", "R36", "R37", "R38", "R39", "R40", "R41", "R42", "R43", "R44", "R45", "R46", "R47", "R48",
        "R49", "R50", "R51", "R52", "R53", "R54", "R55", "R56", "R57", "R58", "R59", "R60",
    ],
];

/// A measured part with the log codeunit its triggers call, and what the cells measure of it.
struct Kind {
    part_triggers: &'static [&'static str],
    /// The part is over a temporary table and fills it itself; else over the stored table.
    part_temporary: bool,
    part: &'static [&'static str],
    /// The part's globals and procedures (`object_code_lines`); the hosts have none.
    part_code: &'static [&'static str],
    log: &'static [&'static str],
    /// The log's `Mode` is FirstRow (the OFR log, `Log.SetMode(Mode::FirstRow)`, OpenFirstRowWhich.al:994).
    mode_first_row: bool,
    /// The primary keys of the part's view at the open, as one of these lists, in order.
    opens: &'static [&'static [&'static str]],
    /// Rec stands on the first row of the view at the open, as the part's OnOpenPage left it.
    rec_on_first_row: bool,
    /// The test's calls after a served open on no row whose view holds R1, R2 and R3.
    then: &'static [&'static [PartStep]],
    /// The part's filter on `ROW_HOST` is measured, alone or after a First.
    row_host: bool,
    /// The assumption of the part's read at the open, and of its landings after it.
    reads: Assumption,
    calls: Assumption,
    /// What the host's Close or OK and the end of the test read in the part (`unlinked_parts_read_at_end`), each entry
    /// under its own assumption; after calls none of them measures: main's path, reading nothing.
    close: &'static [Close],
}

/// After which calls a kind's host's Close or OK and the end of the test read the part, as `unlinked_parts_read_at_end`
/// says, and under which assumption. After every other start of the kind's `then` they keep main's path.
struct Close {
    assumption: Assumption,
    /// The calls after which the Close or OK is measured; `None`: after any start of a list of `then`.
    after: Option<&'static [&'static [PartStep]]>,
    /// The calls after which the end of the test is measured.
    test_end: &'static [&'static [PartStep]],
}

impl Close {
    /// Whether the Close or OK (`test_end`: the end of the test) after the test's calls `steps` on a part of `kind` is
    /// measured.
    fn measured(&self, kind: &Kind, steps: &[PartStep], test_end: bool) -> bool {
        let lists = if test_end { Some(self.test_end) } else { self.after };
        match lists {
            Some(lists) => lists.contains(&steps),
            None => steps.is_empty() || kind.then.iter().any(|t| t.starts_with(steps)),
        }
    }
}

/// The self-filled parts of `THEN` with their logs (corpus PRs 2231 and 2238).
const PARTS_CLOSE: &[Close] = &[
    Close {
        assumption: Assumption::NoRowHostUnlinkedPartCloseKinds,
        after: Some(PARTS_CLOSE_AFTER),
        test_end: PARTS_TEST_END,
    },
    Close {
        assumption: Assumption::NoRowHostUnlinkedPartCloseMore,
        after: Some(PARTS_CLOSE_MORE_AFTER),
        test_end: &[],
    },
];

/// The part with an OnAfterGetCurrRecord (corpus PR 2238).
const CUR_CLOSE: &[Close] = &[Close {
    assumption: Assumption::NoRowHostUnlinkedPartCloseMore,
    after: Some(CUR_CLOSE_AFTER),
    test_end: &[],
}];

/// The stored parts holding R1, R2, R3 (corpus PR 2238).
const STORED_CLOSE: &[Close] = &[Close {
    assumption: Assumption::NoRowHostUnlinkedPartCloseMore,
    after: Some(STORED_CLOSE_AFTER),
    test_end: &[],
}];

/// PR 2182's parts with the log 84181.
const NCL_CLOSE: &[Close] = &[Close {
    assumption: Assumption::NoRowHostUnlinkedPartClose,
    after: None,
    test_end: NCL_TEST_END,
}];

/// The self-filled part 68773 with its log in mode FirstRow (OpenFirstRowWhich.al:241, :67).
const OFR: Kind = Kind {
    part_triggers: SELF_FILLED_TRIGGERS,
    part_temporary: true,
    part: OFR_PART,
    part_code: OFR_PART_CODE,
    log: OFR_LOG,
    mode_first_row: true,
    opens: &[R1_R3],
    rec_on_first_row: true,
    then: THEN,
    row_host: false,
    reads: Assumption::HostNoRowSelfFilledPartReads,
    calls: Assumption::HostNoRowSelfFilledPartCalls,
    close: PARTS_CLOSE,
};

/// The part 68789 with its log 68788 (NoRowHostNeighbors.al:103, :46).
const NRH: Kind = Kind {
    part: NRH_PART,
    part_code: &[],
    log: NRH_LOG,
    mode_first_row: false,
    row_host: true,
    reads: Assumption::NoRowHostUnlinkedPartReads,
    calls: Assumption::UnlinkedPartFilterLandsAtStart,
    ..OFR
};

/// The part 68583 with its log 68582 (NoRowHostNeighborsMore.al:119, :54).
const NRX: Kind = Kind {
    log: NRX_LOG,
    reads: Assumption::NoRowHostUnlinkedPartReadsMore,
    calls: Assumption::UnlinkedPartFilterLandsAtStartMore,
    ..NRH
};

/// The stored part 68793 with the log 68788 (NoRowHostNeighbors.al:211); the same part with the logs 68582 and 67228 below.
const STORED: Kind = Kind {
    part_triggers: STORED_TRIGGERS,
    part_temporary: false,
    part: NRH_STORED_PART,
    part_code: &[],
    log: NRH_LOG,
    mode_first_row: false,
    opens: STORED_VIEWS,
    rec_on_first_row: false,
    then: STORED_THEN,
    row_host: false,
    reads: Assumption::NoRowHostUnlinkedPartReads,
    calls: Assumption::NoRowHostUnlinkedPartReads,
    close: STORED_CLOSE,
};

/// The measured parts (see the file header).
const KINDS: &[Kind] = &[
    OFR,
    // The part 67229 (NoRowHostCalls.al:151): 68773's lines without its procedures, its log 67228, which fills R1 alone
    // when OneRow is set (:2533, `F:=>=Yes;R:R1;N:1=0;N:-1=0;`).
    Kind {
        part_code: &[],
        log: NRC_LOG,
        mode_first_row: false,
        opens: &[R1_R3, &["R1"]],
        reads: Assumption::NoRowHostUnlinkedPartAnyOpen,
        calls: Assumption::NoRowHostUnlinkedPartCalls,
        ..OFR
    },
    NRH,
    NRX,
    // The part 68591 with an OnAfterGetCurrRecord (NoRowHostNeighborsMore.al:355): its open ends `F:==Yes;R:R1;C:R1;`.
    Kind {
        part_triggers: CUR_TRIGGERS,
        part: NRX_CUR_PART,
        then: CUR_THEN,
        close: CUR_CLOSE,
        ..NRX
    },
    STORED,
    Kind {
        log: NRX_LOG,
        reads: Assumption::NoRowHostUnlinkedPartReadsMore,
        calls: Assumption::NoRowHostUnlinkedPartReadsMore,
        ..STORED
    },
    // The stored part 67230 with the log 67228 (NoRowHostCalls.al:200, :2399).
    Kind {
        log: NRC_LOG,
        reads: Assumption::NoRowHostUnlinkedPartAnyOpen,
        calls: Assumption::NoRowHostUnlinkedPartAnyOpen,
        ..STORED
    },
    // The part 84182 (NoRowHostClose.al:127 of corpus PR 2182): 68773's lines without its procedures, its log 84181.
    Kind {
        part_code: &[],
        log: NCL_LOG,
        mode_first_row: false,
        then: NCL_THEN,
        reads: Assumption::NoRowHostUnlinkedPartClose,
        calls: Assumption::NoRowHostUnlinkedPartClose,
        close: NCL_CLOSE,
        ..OFR
    },
    // The stored part 84183 with the log 84181 (NoRowHostClose.al:176).
    Kind {
        log: NCL_LOG,
        then: NCL_STORED_THEN,
        reads: Assumption::NoRowHostUnlinkedPartClose,
        calls: Assumption::NoRowHostUnlinkedPartClose,
        close: NCL_CLOSE,
        ..STORED
    },
];

/// Which landing of the part the test's calls since the open make (`Session::landing`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Landing {
    /// The read as the host opens: the test made no call on the host or its parts yet.
    Open,
    /// The read after the test's `Filter.SetFilter` on the part.
    Filter,
    /// The read after the test's `Filter.SetCurrentKey` on the part.
    Key,
    /// The read after the test's `Filter.Ascending(false)` on the part.
    Descending,
    /// The host's sync of the part after the test's `Filter.SetFilter` on the host: the part reads nothing and keeps what it
    /// shows (`unlinked_part_keeps_at_host_filter`).
    HostFilter,
}

impl Kind {
    /// The structure `part_pages_are` checks next to the lines, on host `h` at `landing`: the host's type and triggers, the
    /// part's triggers, both pages over temporary tables but a stored part, the part unlinked, no mark on the part's Rec and
    /// no filter but the test's own after its filter, no extension or subscriber of the pages or the part's table.
    fn pinned(&self, h: &Host, landing: Landing) -> PinnedPart<'static> {
        PinnedPart {
            host_type: h.page_type.clone(),
            host_triggers: h.triggers,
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
            card_part: false,
            view_filter: false,
            source_view_filter: false,
            sibling_parts: false,
            user_filter: landing == Landing::Filter,
            host_temporary: true,
            part_temporary: self.part_temporary,
        }
    }
}

impl Session {
    /// Whether part `st` reads its rows although its host shows no row, as a measured part does (see the file header): the
    /// landing as the host opens, or the landing from `-` after the test's filter, key or order
    /// (`unlinked_part_view_lands_at_start`). When it does, its assumptions are marked. Every other part keeps the no-row
    /// landing. A landing of a part served at the open (`AFTER_SERVED_OPEN`) that no cell measures is refused.
    pub(in crate::pages) fn unlinked_part_reads(&mut self, st: &St) -> Result<bool, Signal> {
        let served = match Self::part_steps_past_reads(st) {
            Some(steps) => match Self::landing(&steps) {
                Some(landing) if landing != Landing::Open && !st.borrow().landed_from_view_start => false,
                Some(landing) => self.served(st, landing, &steps)?,
                None => false,
            },
            None => false,
        };
        if !served && Self::after_served_open(&Self::tree_root(st).0) {
            return unsupported(NOT_MEASURED_AFTER);
        }
        Ok(served)
    }

    /// At an open of part `st` that is not served, on a host that stands on no stored row (a new record is not one): when the
    /// part, its table and log read as a measured kind's, on any host, in whatever mode, opened however, the log is marked
    /// for as long as it lives. Main's path does not log there what BC logs: in OneRow BC reads `F:=>=Yes;R:R1;N:1=0;N:-1=0;`
    /// (corpus PR 2179, NoRowHostCalls.al:2533; PR 2187, NoRowHostPartLogs.al:1522), and after an OpenEdit the View action
    /// logs `F:==Yes;R:R1;` (PR 2179, NoRowHostCalls.al:1990), which the runner does not.
    pub(in crate::pages) fn note_unserved_open(&mut self, st: &St) -> Result<(), Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(());
        };
        let on_stored_row = {
            let h = host.borrow();
            h.cursor == Cursor::Row && !h.draft
        };
        // Only the open: a later landing of the host adds nothing to the mark.
        if on_stored_row || !Self::part_steps(st).is_some_and(|steps| steps.is_empty()) || !self.has_source(st) {
            return Ok(());
        }
        for kind in KINDS {
            if let Some(log) = self.kind_log(&host, st, None, kind)? {
                self.mark_unserved(log);
                break;
            }
        }
        Ok(())
    }

    /// Marks the single instance of `log` (`PageClients::unlinked_part_unserved`), made here if nothing used it yet: a
    /// part over the stored table calls it only as it reads.
    fn mark_unserved(&mut self, log: usize) {
        let inst = match self.singletons.get(&log) {
            Some(inst) => inst.clone(),
            None => {
                let inst = self.instance(log);
                self.shared_instance(inst)
            }
        };
        let marks = &mut self.pages.unlinked_part_unserved;
        marks.retain(|m| m.strong_count() > 0);
        if !marks.iter().any(|m| std::ptr::eq(m.as_ptr(), Rc::as_ptr(&inst))) {
            marks.push(Rc::downgrade(&inst));
        }
    }

    /// Refuses a part call that does more than read, or the read a Close or OK makes, on open `host` when an open marked
    /// the log it was served on since then: its entries would land in a log that lacks what BC logged at that open
    /// (`mark_unserved`; a second page's open may write no row, so no call list sees it).
    pub(in crate::pages) fn refuse_marked_since_open(&self, host: &St) -> Result<(), Signal> {
        let h = host.borrow();
        // A closed host runs no part code: a new open lands the part again (`served`), and any other call is BC's error.
        match h.unlinked_served_log {
            Some(log) if h.open && self.unserved_before(log) => unsupported(UNSERVED_BEFORE),
            _ => Ok(()),
        }
    }

    /// Whether the single instance of `log` carries the mark of `mark_unserved`.
    fn unserved_before(&self, log: usize) -> bool {
        self.singletons.get(&log).is_some_and(|inst| {
            (self.pages.unlinked_part_unserved.iter()).any(|m| std::ptr::eq(m.as_ptr(), Rc::as_ptr(inst)))
        })
    }

    /// Whether the test's `Filter.SetFilter`, `SetCurrentKey` or `Ascending` on part `st` lands from `-` with no step back,
    /// as a measured part does after the calls before it (see the file header). When it does, its assumptions are marked.
    /// Every other landing after such a call keeps `=><` and the step back (`filter_changed`).
    pub(in crate::pages) fn unlinked_part_view_lands_at_start(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(steps) = Self::part_steps_past_reads(st) else {
            return Ok(false);
        };
        match Self::landing(&steps) {
            Some(landing @ (Landing::Filter | Landing::Key | Landing::Descending)) => self.served(st, landing, &steps),
            _ => Ok(false),
        }
    }

    /// Whether part `child`, served at its host's open on no row (`AFTER_SERVED_OPEN`), keeps what it shows and reads nothing
    /// as its host syncs it after the test's filter on the host, as the measured parts do (NoRowHostCalls.al:2554, :2589,
    /// :2620; OpenFirstRowWhich.al:1425: `call_log` empty, the part on R1). When it does, its assumptions are marked. Every
    /// other sync of such a part is refused: no cell measures it.
    pub(in crate::pages) fn unlinked_part_keeps_at_host_filter(
        &mut self,
        host: &St,
        child: &St,
    ) -> Result<bool, Signal> {
        if !Self::after_served_open(host) {
            return Ok(false);
        }
        let steps = Self::part_steps_past_reads(child).unwrap_or_default();
        if Self::landing(&steps) == Some(Landing::HostFilter) && self.served(child, Landing::HostFilter, &steps)? {
            Ok(true)
        } else {
            unsupported(NOT_MEASURED_AFTER)
        }
    }

    /// Whether the test's `Previous` on part `st`, its first call after its host's served open on no row (`AFTER_SERVED_OPEN`),
    /// stands on the first row of the part's view: that open read the view from its start, so the part answers No and reads
    /// nothing (NoRowHostCalls.al:2921 of corpus PR 2179, `previous` No and `previous_log` ''; NoRowHostClose.al:1899, :2537 of
    /// corpus PR 2182). Previous on another row moves inside the rows read and reads nothing on main's path too.
    pub(in crate::pages) fn unlinked_part_previous_at_open(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        if !Self::after_served_open(&host)
            || st.borrow().cursor != Cursor::Row
            || Self::part_steps_past_reads(st).as_deref() != Some(&[PREVIOUS])
            || !self.on_first_row_of_view(&self.page_rec(st))?
        {
            return Ok(false);
        }
        assume(Assumption::NoRowHostUnlinkedPartCalls);
        Ok(true)
    }

    /// Host `host` closes by the test's Close or its OK action (`action` OK, as these hosts report both): its parts read
    /// as `unlinked_parts_read_at_end` says.
    pub(in crate::pages) fn unlinked_parts_read_at_close(&mut self, host: &St, action: &str) -> Result<(), Signal> {
        if action != "OK" || !Self::after_served_open(host) {
            return Ok(());
        }
        self.unlinked_parts_read_at_end(host, false)
    }

    /// The test method ends with `host` open, a local TestPage of it: its parts read as `unlinked_parts_read_at_end` says.
    pub(in crate::pages) fn unlinked_parts_read_at_test_end(&mut self, host: &St) -> Result<(), Signal> {
        if !Self::after_served_open(host) {
            return Ok(());
        }
        self.unlinked_parts_read_at_end(host, true)
    }

    /// Host `host`, served at its open on no row (`AFTER_SERVED_OPEN`), closes (`test_end`: its test method ends with it
    /// open). A part of a kind with a `close`, after the calls it measures (`Close::measured`), reads the row it stands on
    /// (its OnAfterGetRecord runs) exactly when OnAfterGetRecord ran for another row last (`agr_row`): the row the part read last
    /// is the last row of its view after its latest filter, key or order, or the first after the open alone, and First,
    /// Next, Last, Previous, GoToKey and the host's filter read nothing. Corpus PR 2182, NoRowHostClose.al, the cells that
    /// decide it: First :2465 and SetCurrentKey then Last :2585 (on the row read last: `''`), the part's filter 'R2..R3'
    /// then Next :4075 (`''`) against Next then that filter :4102 (`R:R2;`), Last then the filter 'R1|R2' :4156 (`R:R1;`),
    /// the filter 'R2' then First :1667 (`''`), and the test's end after the filter :4224 (B1 `A1:end;R:R2;`). As BC's
    /// client does for a refilled part (`read_refilled_parts_on_close`). Corpus PR 2231 measures the same rule on the
    /// self-filled parts of `THEN` (`PARTS_CLOSE_AFTER`, `PARTS_TEST_END`), and corpus PR 2238 on them, the part with an
    /// OnAfterGetCurrRecord and the stored parts (`PARTS_CLOSE_MORE_AFTER`, `CUR_CLOSE_AFTER`, `STORED_CLOSE_AFTER`).
    /// After calls no cell measures, the Close, the OK and the end of the test keep main's path, reading nothing (the end
    /// of the test cannot be refused), until they are measured.
    fn unlinked_parts_read_at_end(&mut self, host: &St, test_end: bool) -> Result<(), Signal> {
        let parts: Vec<St> = host.borrow().parts.iter().map(|(_, p)| p.clone()).collect();
        for part in parts {
            let Some(kind) = self.close_kind(host, &part)? else {
                continue;
            };
            let Some(steps) = Self::part_steps_past_reads(&part) else {
                // A write to the store since the open: `refuse_after_pinned_end` refused the Close or OK already.
                if test_end {
                    continue;
                }
                return unsupported(NOT_MEASURED_AFTER);
            };
            let calls = if test_end {
                &steps[..]
            } else {
                Self::calls_before_end(&steps)
            };
            let Some(close) = kind.close.iter().find(|c| c.measured(kind, calls, test_end)) else {
                continue;
            };
            assume(close.assumption);
            let shown = self.row_key(&self.page_rec(&part))?;
            let read_last_elsewhere = part
                .borrow()
                .agr_row
                .as_ref()
                .is_some_and(|k| !Self::same_key(k, &shown));
            if part.borrow().cursor == Cursor::Row && read_last_elsewhere {
                // The host's Close or OK reads into the log here; the end of a test cannot be refused, and BC reads there too.
                if !test_end {
                    self.refuse_marked_since_open(host)?;
                }
                self.page_trigger(&part, "onaftergetrecord", vec![])?;
            }
        }
        Ok(())
    }

    /// The test's calls `steps` before the host's running Close, or its OK and the Invoke of that action (both are the
    /// test's calls on the host, `part_steps`). Other steps are kept as they are, and no list measures them.
    fn calls_before_end(steps: &[PartStep]) -> &[PartStep] {
        match steps {
            [before @ .., HOST_CLOSE] | [before @ .., HOST_OK, HOST_INVOKE] => before,
            _ => steps,
        }
    }

    /// The kind with a `close` that part `part` of `host` reads as, on a host of `NO_ROW_HOSTS`.
    fn close_kind(&mut self, host: &St, part: &St) -> Result<Option<&'static Kind>, Signal> {
        for kind in KINDS {
            if kind.close.is_empty() {
                continue;
            }
            for h in NO_ROW_HOSTS {
                if !self.part_pages_are(part, &kind.pinned(h, Landing::Filter))? {
                    continue;
                }
                let Some(log) = self.kind_log(host, part, Some(h), kind)? else {
                    continue;
                };
                if !kind.mode_first_row || self.log_in_first_row(log) {
                    return Ok(Some(kind));
                }
            }
        }
        Ok(None)
    }

    /// Whether `host` took `AFTER_SERVED_OPEN` at a served open on no row.
    pub(in crate::pages) fn after_served_open(host: &St) -> bool {
        host.borrow().pinned_end.is_some_and(|e| e.reason == NOT_MEASURED_AFTER)
    }

    /// The landing the test's calls since the open (`steps`, past those that only read) make: none, or the last of them
    /// when it is the part's filter, key or order or the host's filter.
    fn landing(steps: &[PartStep]) -> Option<Landing> {
        Some(match steps.last() {
            None => Landing::Open,
            Some(&SET_FILTER) => Landing::Filter,
            Some(&SET_CURRENT_KEY) => Landing::Key,
            Some(&ASCENDING) => Landing::Descending,
            Some(&HOST_SET_FILTER) => Landing::HostFilter,
            Some(_) => return None,
        })
    }

    /// Whether part `st` at `landing`, after the test's calls `steps`, is a measured part of `KINDS`, every fact required,
    /// and marks its assumptions:
    /// - the host is the test's own OpenView (`test_open_view`); on no row, a host of `NO_ROW_HOSTS`, served at its open
    ///   for any landing but the open's, `steps` the start of a list of the kind's `then`; on its row (`ROW_HOST`), the
    ///   part's filter alone or after a First, of a kind measured there;
    /// - the pages have the structure of `Kind::pinned`, and the host and the part (layout and triggers, and globals and
    ///   procedures), the part's table and the whole log codeunit the part's triggers call read line for line as the
    ///   kind's (under any object names), nothing subscribing to the table or the log, the OFR log in mode FirstRow;
    /// - the part's Rec and view are the landing's (`part_view_lands`), and the host's Rec has no filter but the test's
    ///   one at the host's filter.
    fn served(&mut self, st: &St, landing: Landing, steps: &[PartStep]) -> Result<bool, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(false);
        };
        let no_row = {
            let h = host.borrow();
            if !h.test_open_view() {
                return Ok(false);
            }
            match h.cursor {
                Cursor::None => true,
                Cursor::Row if !h.draft => false,
                _ => return Ok(false),
            }
        };
        let hosts: &[Host] = if no_row {
            if landing != Landing::Open && !Self::after_served_open(&host) {
                return Ok(false);
            }
            NO_ROW_HOSTS
        } else if landing == Landing::Filter && matches!(steps, [SET_FILTER] | [FIRST, SET_FILTER]) {
            std::slice::from_ref(&ROW_HOST)
        } else {
            return Ok(false);
        };
        // A host without a source table has no Rec to hold a filter and is no measured host (al-runner issue 11239).
        if !self.has_source(&host) {
            if steps == [SET_FILTER] && self.sourceless_filter_on_empty_part(&host, st)? {
                return Ok(false);
            }
            return crate::pages::sourceless_host_filter::refuse_sourceless_host_filter().map(|()| false);
        }
        if !self.host_filter_is(&host, landing) {
            return Ok(false);
        }
        for kind in KINDS {
            let measured = if no_row {
                steps.is_empty() || kind.then.iter().any(|t| t.starts_with(steps))
            } else {
                kind.row_host
            };
            if !measured {
                continue;
            }
            for h in hosts {
                if !self.part_pages_are(st, &kind.pinned(h, landing))? {
                    continue;
                }
                let Some(log) = self.kind_log(&host, st, Some(h), kind)? else {
                    continue;
                };
                if kind.mode_first_row && !self.log_in_first_row(log) {
                    continue;
                }
                let Some(view) = self.part_view_lands(st, kind, landing)? else {
                    continue;
                };
                // A served open of a marked log (`note_unserved_open`), in this test method or a later one (the log is
                // SingleInstance: its entries outlive the method), would read into a log that lacks the earlier open's
                // entries, cleared since or not (nothing tells a Clear apart from a log that was already empty): BC's log
                // holds both opens (corpus PR 2187, NoRowHostPartLogs.al:1522: the OneRow open logs
                // F:=>=Yes;R:R1;N:1=0;N:-1=0; before the FirstRow open's full read), so it is refused (hard rule 4). So is
                // a later landing after such an open, but for the host's filter, at which the part reads nothing.
                if no_row && landing != Landing::HostFilter && self.unserved_before(log) {
                    return unsupported(UNSERVED_BEFORE);
                }
                if landing == Landing::Open {
                    assume(kind.reads);
                    assume(Assumption::NoRowHostUnlinkedPartAnyOpen);
                } else {
                    assume(kind.calls);
                    assume(Assumption::NoRowHostUnlinkedPartCalls);
                }
                if no_row {
                    host.borrow_mut().unlinked_served_log = Some(log);
                }
                if landing == Landing::Open && no_row {
                    // The calls after an open whose view is not R1, R2, R3 (the OneRow log, the stored part with other
                    // rows) are not measured.
                    let then = if view.iter().map(String::as_str).eq(R1_R3.iter().copied()) {
                        kind.then
                    } else {
                        OPEN_ENDS
                    };
                    let mut h = host.borrow_mut();
                    if h.pinned_end.is_none() {
                        h.pinned_end = Some(PinnedEnd {
                            part_steps: then,
                            ..AFTER_SERVED_OPEN
                        });
                    }
                }
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// Whether the host's Rec has the landing's filter: at the host's filter at most the test's one, in filter group 0, on
    /// any field (NoRowHostCalls.al:2554 on No., :2589 on Name, :2620 cleared); else none.
    fn host_filter_is(&self, host: &St, landing: Landing) -> bool {
        let rec = self.page_rec(host);
        let r = rec.borrow();
        match landing {
            Landing::HostFilter => r.filters.len() <= 1 && r.filters.iter().all(|f| f.group == 0),
            _ => r.filters.is_empty(),
        }
    }

    /// The primary keys of the part's view when its Rec reads as the kind's at `landing`, in the primary key with no other
    /// mark; `None` otherwise:
    /// - at the open: no filter, ascending, the view one of the kind's `opens`, Rec on its first row where the kind's
    ///   OnOpenPage leaves it so;
    /// - after the part's filter: at most the test's one, in filter group 0, on any field and of any value, ascending, the
    ///   view not empty and of R1, R2, R3 in order (NoRowHostCalls.al:2651 - :2813);
    /// - after the part's key, and after the host's filter: no filter, ascending, R1, R2, R3;
    /// - after the part's order: no filter, descending, R3, R2, R1.
    fn part_view_lands(&mut self, st: &St, kind: &Kind, landing: Landing) -> Result<Option<Vec<String>>, Signal> {
        let rec = self.page_rec(st);
        let order_and_filter = {
            let r = rec.borrow();
            let filter_ok = match landing {
                Landing::Filter => r.filters.len() <= 1 && r.filters.iter().all(|f| f.group == 0),
                _ => r.filters.is_empty(),
            };
            r.key == 0
                && r.adhoc.is_none()
                && r.ascending == (landing != Landing::Descending)
                && r.field_descending == 0
                && filter_ok
        };
        if !order_and_filter {
            return Ok(None);
        }
        let longest = kind.opens.iter().map(|v| v.len()).max().unwrap_or(0).max(R1_R3.len());
        let Some(view) = self.view_keys(&rec, longest)? else {
            return Ok(None);
        };
        let is = |want: &[&str]| want.iter().copied().eq(view.iter().map(String::as_str));
        let lands = match landing {
            Landing::Open => {
                kind.opens.iter().any(|v| is(v)) && (!kind.rec_on_first_row || self.on_first_row_of_view(&rec)?)
            }
            Landing::Filter => {
                let mut rows = R1_R3.iter();
                !view.is_empty() && view.iter().all(|k| rows.any(|r| *r == k.as_str()))
            }
            Landing::Key | Landing::HostFilter => is(R1_R3),
            Landing::Descending => is(R3_R1),
        };
        Ok(lands.then_some(view))
    }

    /// The primary keys of the rows of `rec`'s view, in its order, each a one-field Code key; `None` past `max` rows or for
    /// any other key.
    fn view_keys(&mut self, rec: &Rec, max: usize) -> Result<Option<Vec<String>>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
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

    /// The log codeunit when the host reads as `h` (`None`: any host) and the part (layout and triggers, and globals and
    /// procedures), the part's table and the whole log codeunit its triggers call read line for line as `kind`'s (under any
    /// object names), nothing subscribing to the log; `None` otherwise.
    fn kind_log(&self, host: &St, part: &St, h: Option<&Host>, kind: &Kind) -> Result<Option<usize>, Signal> {
        let table = self.table(&self.page_rec(part))?.object as usize;
        let (host_object, part_object) = (host.borrow().object as usize, part.borrow().object as usize);
        let engine = self.engine();
        let mut callees = Callees::new();
        let mut names = Names::default();
        let host_is = h.is_none_or(|h| {
            page_is(&engine, host_object, h.lines, &mut callees, &mut names)
                && object_code_reads_as(&engine.program, host_object, &[], &mut callees, &mut names)
                && names.bound('P') == Some(engine.program.objects[part_object].name.as_str())
        });
        let lines = host_is
            && page_is(&engine, part_object, kind.part, &mut callees, &mut names)
            && object_code_reads_as(&engine.program, part_object, kind.part_code, &mut callees, &mut names)
            && table_is(&engine, table, TABLE, &mut callees, &mut names)
            && names.bound('T') == Some(engine.program.objects[table].name.as_str());
        let Some(&(log, _)) = callees.first() else {
            return Ok(None);
        };
        let log_is = lines
            && names.bound('L') == Some(engine.program.objects[log].name.as_str())
            && !engine.events.any_subscriber_of(log)
            && object_code_reads_as(&engine.program, log, kind.log, &mut callees, &mut names)
            && callees.iter().all(|&(o, _)| o == log);
        Ok(log_is.then_some(log))
    }

    /// Whether the OFR `log` (read as `OFR_LOG`) is in its mode FirstRow.
    fn log_in_first_row(&self, log: usize) -> bool {
        // `Mode`'s members are the kind's (`OFR_LOG`), so ordinal 0 is FirstRow. `None` is a log not used yet, whose `Mode`
        // holds ordinal 0 too: that holds only because `OFR_LOG` pins SingleInstance = true (`single_global` reads only a
        // single-instance codeunit), so this arm must not outlive that pin.
        let engine = self.engine();
        let mode = engine.program.objects[log]
            .globals
            .iter()
            .position(|g| g.name.eq_ignore_ascii_case("Mode"));
        mode.is_some_and(|g| match self.single_global(log, g) {
            None => true,
            Some(Value::Option(ordinal, _)) => ordinal == 0,
            Some(_) => false,
        })
    }
}
