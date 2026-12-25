//! The objects of the cells that measured a part's calls after the test's own filter read its refilled rows (al-runner issue
//! 8537, `part_update_left_view.rs`), line for line as `pinned_body.rs` renders them: the probe's (pages/parts/
//! PartRefillTestFilter.al, corpus PRs 1474 and 1475, pinned, and the styled part of corpus PR 1534, pinned) and
//! the reporters' repros in issues 8537 and 8704; and the Card cells of al-runner issue 10256 (pages/parts/PartRefillCardAction.al,
//! corpus PR 1918, merged, and that reporter's repro), whose part fills itself and filters its own Rec, and whose host the test
//! opened itself; and the routes and header card of al-runner issue 10407 (pages/parts/PartRefillTrappedRun.al, corpus PR
//! 2008, pinned): the Card and the Select Card opened by a trapped Page variable Run() or static Page.Run
//! (`Route`), and a Card whose header fields' OnValidate and actions fill the part; each route with the host steps measured
//! asking the part's Update (`AskedBy`; pages/parts/PartRefillHostStep.al, corpus PR 2031, merged). Name slots: `«T»` the
//! host's table, `«P»` the part page, `«L»` the part's table, `«C»` the codeunit that calculates the rows, `«B»` the table it reads, `«K»` the id of the
//! background task's codeunit.
//!
//! A cell is one host with one part, as measured: another combination of a host and a part from different cells is no cell.
//!
//! The objects of the cells measured for a filtered part whose view its own CurrPage.Update left (al-runner issue 8537), line for line
//! through `pinned_body.rs`: the probe's hosts with their parts, tables, part procedures, calculation
//! and background task, and the reporter's repro; the Card cells of issues 10256 and 10407. Entry points: `refill_cell` (by
//! `part_update_left_view.rs` `measured_reread`).

use super::part_update_left_view::HostStep;
use super::pinned_body::{Callees, Names, callees_with_calls_are, object_named, page_is, routine_text, table_is};
use super::*;
use al_builtins::page_op::PageMethod;

/// One measured combination of objects, the position of the part's key field the test's filter is on, and the moves and reads
/// its tests made after that filter (`part_update_left_view.rs` `measured_step_after_test_filter`).
#[derive(Debug, PartialEq, Eq)]
pub(crate) struct Cell {
    host: &'static [&'static str],
    host_table: &'static [&'static str],
    part: &'static [&'static str],
    part_table: &'static [&'static str],
    /// The table the calculation reads (`«B»`), for the cells whose host fills the part from a calculation.
    booking_table: Option<&'static [&'static str]>,
    callees: &'static [&'static str],
    /// The `OnRun` of the background task's codeunit, for the host that fills the part from a page background task.
    task: Option<&'static str>,
    pub(super) filter_field: usize,
    /// The filters the part's own code left on its Rec when the test's filter read the rows again, one entry per measured
    /// shape: `Some(field)`, that field of the part's table filtered with `Rec.SetRange` on one value, in group 0 next to the
    /// test's filter (the Card cells of al-runner issues 10256 and 10407); `None`, no filter.
    pub(super) code_filters: &'static [Option<usize>],
    /// The routes the cell's tests opened the host on, each with the host steps that asked the part's Update on it; `None` for
    /// the cells of issue 8537, whose gate never read the route or the step.
    routes: Option<&'static [(Route, AskedBy)]>,
    /// `Last()` right after the filter.
    pub(super) last: bool,
    /// `Next()` after `First()`, then `Previous()`.
    pub(super) next_previous: bool,
    /// The controls whose `Value` the tests read after `First()`.
    pub(super) value_reads: &'static [&'static str],
    /// The AsDate and AsDecimal reads the tests made after each move: (control, method).
    pub(super) fact_reads: &'static [(&'static str, PageMethod)],
    /// Those reads right after the filter, before any move.
    pub(super) read_without_move: bool,
    /// The writes the cell's tests made on the part before the action, one entry per measured shape: `None`, no write.
    pub(super) writes: &'static [Option<MeasuredWrite>],
}

/// How a cell's tests opened the host. On every route the host is still as it opened (`PageState::still_as_opened`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Route {
    /// The test's own `TestPage.OpenEdit` (`PageState::test_open_edit`).
    OpenEdit,
    /// The test's own `TestPage.OpenView` (`PageState::test_open_view`).
    OpenView,
    /// A Page variable's `SetTableView` and `SetRecord`, then `Run()`, caught by `TestPage.Trap`
    /// (`PageState::trapped_run_after_view_and_record`).
    TrappedVariableRun,
    /// The static `Page.Run(Id, Rec)` caught by `TestPage.Trap` (`PageState::trapped_static_run_with_record`).
    TrappedStaticRun,
}

impl Route {
    fn opened(self, host: &PageState) -> bool {
        host.still_as_opened()
            && match self {
                Self::OpenEdit => host.test_open_edit(),
                Self::OpenView => host.test_open_view(),
                Self::TrappedVariableRun => host.trapped_run_after_view_and_record(),
                Self::TrappedStaticRun => host.trapped_static_run_with_record(),
            }
    }
}

/// The host steps a cell serves on one route after they asked the part's Update that left its view
/// (`part_update_left_view.rs` `HostStep`, `PageState::left_view_asked_by`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum AskedBy {
    /// Only these.
    Steps(&'static [MeasuredStep]),
    /// Any host step: main's path on the routes the Card cells of al-runner issue 10256 served before the gate read the step
    /// (OpenEdit and OpenView), kept so no pass of main is taken away. Measured there: the action (corpus PR 1918) and, on the
    /// Card, a host GoToRecord in place of the action (corpus PR 2008); any other host step is not measured.
    AnyStep,
}

/// A host step a cell's tests measured asking the part's Update.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum MeasuredStep {
    /// An action of the host.
    Action,
    /// The test's `SetValue` on the host control of this name.
    SetValue(&'static str),
}

impl AskedBy {
    fn admits(self, step: HostStep, host_controls: &[ir::Control]) -> bool {
        let Self::Steps(steps) = self else {
            return true;
        };
        steps.iter().any(|m| match (*m, step) {
            (MeasuredStep::Action, HostStep::Action) => true,
            (MeasuredStep::SetValue(name), HostStep::SetValue(i)) => {
                host_controls.get(i).is_some_and(|c| c.name.eq_ignore_ascii_case(name))
            }
            _ => false,
        })
    }
}

/// Only the action was measured asking the Update (the trapped routes of the Card and the Select Card, corpus PR 2008).
const BY_ACTION: AskedBy = AskedBy::Steps(&[MeasuredStep::Action]);

/// The header card's action, and a second Demand Date `SetValue` in place of it (corpus PR 2008).
const BY_ACTION_OR_DEMAND_DATE: AskedBy = AskedBy::Steps(&[MeasuredStep::Action, MeasuredStep::SetValue("DemandDate")]);

/// A test's `SetValue` on a control of the held row, the one write a cell measured before the action (`part_update_left_view.rs`
/// `writes_measured`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum MeasuredWrite {
    /// On the control of the test's filter field, a code (capitals and digits) other than the filter's text: the row leaves the
    /// test's filter (corpus PR 1918 :784 and :809, `'SEAT'` on Component No. filtered to `SADDLE`).
    OutOfTestFilter(&'static str),
    /// `true` on the control (corpus PR 1918 :713 and :738, Selected).
    True(&'static str),
}

/// The reads of every probe cell after each move (the `Fact` of PartRefillTestFilter.al).
const PROBE_READS: &[(&str, PageMethod)] = &[
    ("Period Start", PageMethod::AsDate),
    ("Allocated Qty.", PageMethod::AsDecimal),
];

/// The host's code that fills the part in its own OnAfterGetCurrRecord (:152 "LT PR Load Host", :200, :403, PR 1475's
/// "LT PR Typed Trig Host", and the repro's host).
const FILL_IN_TRIGGER: &str = "trigger onaftergetcurrrecord: var LoadCalc: Codeunit \"«C»\"; begin if \
     CurrPage.Load.IsLoadedFor(Rec.\"Resource No.\") then begin exit; end; CurrPage.Load.ClearLines(Rec.\"Resource No.\"); \
     CurrPage.Load.SetLoadLines(LoadCalc.Calculate(Rec.\"Resource No.\")); end";
const REFRESH_ACTION: &str = "  trigger onaction: begin CurrPage.Load.Invalidate(); CurrPage.Update(false); end";

/// :152 "LT PR Load Host", :403 "LT PR Load Trig Host" and PR 1475's "LT PR Typed Trig Host".
const WORKSHEET_HOST: &[&str] = &[
    "PageType = Worksheet",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Ops in - {}",
    "field No. in Ops = No. {applicationarea=All}",
    "field Resource No. in Ops = Resource No. {applicationarea=All}",
    "part Load in - page «P» {applicationarea=All}",
    "action Refresh in - {applicationarea=All}",
    REFRESH_ACTION,
    "area Processing: Refresh",
    FILL_IN_TRIGGER,
];

/// :200 "LT PR Load List Host".
const LIST_HOST: &[&str] = &[
    "PageType = List",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Ops in - {}",
    "field No. in Ops = No. {applicationarea=All}",
    "field Resource No. in Ops = Resource No. {applicationarea=All}",
    "part Load in - page «P» {applicationarea=All}",
    "action Refresh in - {applicationarea=All}",
    REFRESH_ACTION,
    "area Processing: Refresh",
    FILL_IN_TRIGGER,
];

/// :248 "LT PR Load Bg Host": the part is filled from a page background task.
const BACKGROUND_HOST: &[&str] = &[
    "PageType = Worksheet",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Ops in - {}",
    "field No. in Ops = No. {applicationarea=All}",
    "field Resource No. in Ops = Resource No. {applicationarea=All}",
    "part Load in - page «P» {applicationarea=All}",
    "action Refresh in - {applicationarea=All}",
    REFRESH_ACTION,
    "area Processing: Refresh",
    "trigger onaftergetcurrrecord: var Params: Dictionary of [Text, Text]; begin if \
     CurrPage.Load.IsLoadedFor(Rec.\"Resource No.\") then begin exit; end; if (LoadTaskId <> 0) then begin \
     CurrPage.CancelBackgroundTask(LoadTaskId); end; LoadTaskId := 0; CurrPage.Load.ClearLines(Rec.\"Resource No.\"); \
     Params.Add('Resource', Rec.\"Resource No.\"); CurrPage.EnqueueBackgroundTask(LoadTaskId, «K», Params, 120000, \
     option#Warning); end",
    "trigger onpagebackgroundtaskcompleted: begin if (TaskId <> LoadTaskId) then begin exit; end; LoadTaskId := 0; \
     CurrPage.Load.SetLoadLines(Results); end",
];

/// :311 "LT PR Load Task".
const BACKGROUND_TASK: &str = "var LoadCalc: Codeunit \"«C»\"; Params: Dictionary of [Text, Text]; begin Params := \
     GetBackgroundParameters(); SetBackgroundTaskResult(LoadCalc.Calculate(CopyStr(Params.Get('Resource'), 1, 20))); end";

/// The repro's host `Repro Load Host` (issue 8537): no ApplicationArea on its controls.
const REPRO_HOST: &[&str] = &[
    "PageType = Worksheet",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Ops in - {}",
    "field No. in Ops = No. {}",
    "field Resource No. in Ops = Resource No. {}",
    "part Load in - page «P» {}",
    "action Refresh in - {}",
    REFRESH_ACTION,
    "area Processing: Refresh",
    FILL_IN_TRIGGER,
];

/// :90 "LT PR Load Part": no trigger.
const PLAIN_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "Editable = false",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Lines in - {}",
    "field Period Start in Lines = Period Start {applicationarea=All}",
    "field Allocated Qty. in Lines = Allocated Qty. {applicationarea=All}",
];

/// Corpus PR 1534's "LT PR Styled Part" (al-runner issue 8704): the plain part with StyleExpr on Allocated Qty. set in its
/// OnAfterGetRecord.
const STYLED_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "Editable = false",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Lines in - {}",
    "field Period Start in Lines = Period Start {applicationarea=All}",
    "field Allocated Qty. in Lines = Allocated Qty. {applicationarea=All; styleexpr=LoadStyle}",
    "trigger onaftergetrecord: begin LoadStyle := 'Standard'; if (Rec.\"Allocated Qty.\" > 20) then begin LoadStyle := \
     'Unfavorable'; end; end",
];

/// :323 "LT PR Load Trig Part" and PR 1475's "LT PR Typed Trig Part": OnOpenPage and OnAfterGetRecord.
const TRIGGER_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "Editable = false",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Lines in - {}",
    "field Period Start in Lines = Period Start {applicationarea=All}",
    "field Allocated Qty. in Lines = Allocated Qty. {applicationarea=All; styleexpr=QtyStyle}",
    "field QtyText in Lines = var QtyText: Text {applicationarea=All; styleexpr=QtyStyle}",
    "field Scope in Lines = var ScopeText: Text {applicationarea=All}",
    "trigger onopenpage: begin ScopeText := 'open'; end",
    "trigger onaftergetrecord: begin QtyText := ('agr' + Format(Rec.\"Allocated Qty.\", 0, 9)); QtyStyle := 'Standard'; \
     if (Rec.\"Allocated Qty.\" > 20) then begin QtyStyle := 'Unfavorable'; end; end",
];

/// The repro's part `Repro Load Part`.
const REPRO_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "Editable = false",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Lines in - {}",
    "field Period Start in Lines = Period Start {}",
    "field Allocated Qty. in Lines = Allocated Qty. {}",
];

/// The part of the repro of al-runner issue 8704: the repro's part of issue 8537 with StyleExpr on Allocated Qty. set in its
/// OnAfterGetRecord.
const REPRO_STYLED_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "Editable = false",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Lines in - {}",
    "field Period Start in Lines = Period Start {}",
    "field Allocated Qty. in Lines = Allocated Qty. {styleexpr=LoadStyle}",
    "trigger onaftergetrecord: begin LoadStyle := 'Standard'; if (Rec.\"Allocated Qty.\" > 20) then begin LoadStyle := \
     'Unfavorable'; end; end",
];

/// :18 "LT PR Op", :34 "LT PR Booking", :52 "LT PR Load Line", PR 1475's "LT PR Load Line Typed".
const OP_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Resource No.\": Code[20]",
    "key \"No.\" {Clustered=true}",
];
const BOOKING_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Entry No.\": Integer",
    "field 2 \"Resource No.\": Code[20]",
    "field 3 \"Day\": Date",
    "field 4 \"Qty\": Decimal",
    "key \"Entry No.\" {Clustered=true}",
];
const LINE_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "TableType = Temporary",
    "field 1 \"Period Start\": Date",
    "field 2 \"Allocated Qty.\": Decimal",
    "key \"Period Start\" {Clustered=true}",
];
const TYPED_LINE_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "TableType = Temporary",
    "field 1 \"Period Type\": Option Day,Week",
    "field 2 \"Period Start\": Date",
    "field 3 \"Allocated Qty.\": Decimal",
    "key \"Period Type\", \"Period Start\" {Clustered=true}",
];

/// The repro's tables `Repro Op`, `Repro Booking` and `Repro Load Line`.
const REPRO_OP_TABLE: &[&str] = &[
    "DataClassification = CustomerContent",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Resource No.\": Code[20]",
    "key \"No.\" {Clustered=true}",
];
const REPRO_BOOKING_TABLE: &[&str] = &[
    "DataClassification = CustomerContent",
    "field 1 \"Entry No.\": Integer",
    "field 2 \"Resource No.\": Code[20]",
    "field 3 \"Day\": Date",
    "field 4 \"Qty\": Decimal",
    "key \"Entry No.\" {Clustered=true}",
];
const REPRO_LINE_TABLE: &[&str] = &[
    "DataClassification = CustomerContent",
    "TableType = Temporary",
    "field 1 \"Period Start\": Date",
    "field 2 \"Allocated Qty.\": Decimal",
    "key \"Period Start\" {Clustered=true}",
];

/// The procedures the host's code calls: the part's four and the calculation (:69 "LT PR Load Calc", the repro's
/// `Repro Load Calc`).
const CALCULATE: &str = "\"«C»\".Calculate: var Booking: Record \"«B»\"; DayKey: Text; Qty: Decimal; begin \
     Booking.SetRange(field#1, ResourceNo); if Booking.FindSet() then begin repeat DayKey := Format(Booking.\"Day\", 0, 9); \
     Qty := 0; if Results.ContainsKey(DayKey) then begin Evaluate(Qty, Results.Get(DayKey), 9); end; Qty := (Qty + \
     Booking.\"Qty\"); Results.Set(DayKey, Format(Qty, 0, 9)); until (Booking.Next() = 0); end; end";
const IS_LOADED_FOR: &str = "\"«P»\".IsLoadedFor: begin exit((LinesLoaded and (NewResourceNo = ResourceNo))); end";
const INVALIDATE: &str = "\"«P»\".Invalidate: begin LinesLoaded := false; end";
const CLEAR_LINES: &str = "\"«P»\".ClearLines: begin ResourceNo := NewResourceNo; LinesLoaded := false; Rec.Reset(); \
     Rec.DeleteAll(false); CurrPage.Update(false); end";
const PART_CALLEES: &[&str] = &[
    CALCULATE,
    IS_LOADED_FOR,
    INVALIDATE,
    CLEAR_LINES,
    "\"«P»\".SetLoadLines: var DayKey: Text; begin foreach DayKey in Results.Keys() do begin Rec.Init(); \
     Evaluate(Rec.\"Period Start\", DayKey, 9); Evaluate(Rec.\"Allocated Qty.\", Results.Get(DayKey), 9); Rec.Insert(); \
     end; LinesLoaded := true; if Rec.FindFirst() then begin end; CurrPage.Update(false); end",
];
/// PR 1475's "LT PR Typed Trig Part": SetLoadLines also sets `Period Type`.
const TYPED_PART_CALLEES: &[&str] = &[
    CALCULATE,
    IS_LOADED_FOR,
    INVALIDATE,
    CLEAR_LINES,
    "\"«P»\".SetLoadLines: var DayKey: Text; begin foreach DayKey in Results.Keys() do begin Rec.Init(); \
     Rec.\"Period Type\" := option#Day; Evaluate(Rec.\"Period Start\", DayKey, 9); Evaluate(Rec.\"Allocated Qty.\", \
     Results.Get(DayKey), 9); Rec.Insert(); end; LinesLoaded := true; if Rec.FindFirst() then begin end; \
     CurrPage.Update(false); end",
];

/// The Card cells of al-runner issue 10256 (pages/parts/PartRefillCardAction.al, corpus PR 1918, pinned): a Card host whose
/// OnAfterGetRecord and whose action call the part's `Refill`, which resets the part's Rec, deletes its rows, inserts two through
/// `AddLine`, filters Rec on the host's item and ends with `CurrPage.Update(false)`. :160 "LT PFU Card" and the reporter's
/// repro `Repro Filter Upd Card` read the same.
const CARD_HOST: &[&str] = &[
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = Administration",
    "group General in - {}",
    "field No. in General = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "action UpdateLines in - {applicationarea=All; caption='Update'}",
    "  trigger onaction: begin CurrPage.Lines.Refill(Rec.\"No.\"); end",
    "area Processing: UpdateLines",
    "trigger onaftergetrecord: begin CurrPage.Lines.Refill(Rec.\"No.\"); end",
];

/// :259 "LT PFU Round Card": OnAfterGetRecord counts its calls and refills with that count, the action with 100.
const ROUND_CARD_HOST: &[&str] = &[
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = Administration",
    "group General in - {}",
    "field No. in General = No. {applicationarea=All}",
    "part Lines in - page «P» {applicationarea=All}",
    "action UpdateLines in - {applicationarea=All; caption='Update'}",
    "  trigger onaction: begin CurrPage.Lines.Refill(Rec.\"No.\", 100); end",
    "area Processing: UpdateLines",
    "trigger onaftergetrecord: begin Reads := (Reads + 1); CurrPage.Lines.Refill(Rec.\"No.\", Reads); end",
];

/// :348 "LT PFU Select Lines": the Round part with its three controls not editable and an editable Selected.
const SELECT_CARD_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Line No. in Rows = Line No. {applicationarea=All; editable=false}",
    "field Component No. in Rows = Component No. {applicationarea=All; editable=false}",
    "field Round in Rows = Round {applicationarea=All; editable=false}",
    "field Selected in Rows = Selected {applicationarea=All}",
];

/// :114 "LT PFU Lines" and the repro's `Repro Filter Upd Lines`.
const CARD_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Line No. in Rows = Line No. {applicationarea=All}",
    "field Component No. in Rows = Component No. {applicationarea=All}",
];

/// :208 "LT PFU Round Lines": a Round control more.
const ROUND_CARD_PART: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "repeater Rows in - {}",
    "field Line No. in Rows = Line No. {applicationarea=All}",
    "field Component No. in Rows = Component No. {applicationarea=All}",
    "field Round in Rows = Round {applicationarea=All}",
];

/// :31 "LT PFU Host", :52 "LT PFU Line", :81 "LT PFU Round Line", and the repro's
/// `Repro Filter Upd Host` and `Repro Filter Upd Line`.
const CARD_HOST_TABLE: &[&str] = &[
    "DataClassification = CustomerContent",
    "field 1 \"No.\": Code[20]",
    "key \"No.\" {Clustered=true}",
];
const CARD_LINE_TABLE: &[&str] = &[
    "DataClassification = CustomerContent",
    "field 1 \"Item No.\": Code[20]",
    "field 2 \"Line No.\": Integer",
    "field 3 \"Component No.\": Code[20]",
    "key \"Item No.\", \"Line No.\" {Clustered=true}",
];
const ROUND_LINE_TABLE: &[&str] = &[
    "DataClassification = CustomerContent",
    "field 1 \"Item No.\": Code[20]",
    "field 2 \"Line No.\": Integer",
    "field 3 \"Component No.\": Code[20]",
    "field 4 \"Round\": Integer",
    "key \"Item No.\", \"Line No.\" {Clustered=true}",
];

/// The part's `Refill` and the `AddLine` it calls.
const CARD_CALLEES: &[&str] = &[
    "\"«P»\".Refill: begin Rec.Reset(); Rec.DeleteAll(); AddLine(ItemNo, 10000, 'WHEEL'); AddLine(ItemNo, 20000, 'SADDLE'); \
     Rec.SetRange(field#0, ItemNo); CurrPage.Update(false); end",
    "\"«P»\".AddLine: begin Rec.Init(); Rec.\"Item No.\" := ItemNo; Rec.\"Line No.\" := LineNo; Rec.\"Component No.\" := \
     ComponentNo; Rec.Insert(); end",
];
/// :311 "LT PFU Select Line": the Round table with a Selected field.
const SELECT_LINE_TABLE: &[&str] = &[
    "DataClassification = CustomerContent",
    "field 1 \"Item No.\": Code[20]",
    "field 2 \"Line No.\": Integer",
    "field 3 \"Component No.\": Code[20]",
    "field 4 \"Round\": Integer",
    "field 5 \"Selected\": Boolean",
    "key \"Item No.\", \"Line No.\" {Clustered=true}",
];
/// The Round Card's and the Select Card's: :406 "LT PFU Select Card" reads as the Round Card (`ROUND_CARD_HOST`).
const ROUND_CARD_CALLEES: &[&str] = &[
    "\"«P»\".Refill: begin Rec.Reset(); Rec.DeleteAll(); AddLine(ItemNo, 10000, 'WHEEL', NewRound); AddLine(ItemNo, 20000, \
     'SADDLE', NewRound); Rec.SetRange(field#0, ItemNo); CurrPage.Update(false); end",
    "\"«P»\".AddLine: begin Rec.Init(); Rec.\"Item No.\" := ItemNo; Rec.\"Line No.\" := LineNo; Rec.\"Component No.\" := \
     ComponentNo; Rec.\"Round\" := NewRound; Rec.Insert(); end",
];

/// The header cells of al-runner issue 10407 (pages/parts/PartRefillTrappedRun.al, corpus PR 2008, pinned):
/// :156 "LT PFT Card", whose part is empty at the open and fills itself only from the host: the Demand field's OnValidate calls `SetDemand`, the
/// Demand Date field's `SetDemandDate` and `ShowData`; Propose calls `SetDemand` and `ShowData` and the host's Update of the
/// part, Propose Host Update `SetDemand` and only the host's Update. Its part :72 "LT PFT Lines" reads as `SELECT_CARD_PART`
/// over a table that reads as `SELECT_LINE_TABLE`.
const HEADER_CARD_HOST: &[&str] = &[
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = Administration",
    "group General in - {}",
    "field No. in General = No. {applicationarea=All}",
    "field DemandQty in General = var DemandQty: Decimal {applicationarea=All; caption='Demand'}",
    "  trigger onvalidate: begin CurrPage.Lines.SetDemand(Rec.\"No.\", DemandQty); end",
    "field DemandDate in General = var DemandDate: Date {applicationarea=All; caption='Demand Date'}",
    "  trigger onvalidate: begin CurrPage.Lines.SetDemandDate(DemandDate); CurrPage.Lines.ShowData(); end",
    "part Lines in - page «P» {applicationarea=All}",
    "action Propose in - {applicationarea=All; caption='Propose'}",
    "  trigger onaction: begin CurrPage.Lines.SetDemand(Rec.\"No.\", DemandQty); CurrPage.Lines.ShowData(); \
     CurrPage.Lines.Update(false); end",
    "action ProposeHostUpdate in - {applicationarea=All; caption='Propose Host Update'}",
    "  trigger onaction: begin CurrPage.Lines.SetDemand(Rec.\"No.\", DemandQty); CurrPage.Lines.Update(false); end",
    "area Processing: Propose, ProposeHostUpdate",
];
/// The part's procedures the header card calls, and the `KeepLine` they call: each fill resets Rec and keeps a row it finds
/// again (Round only), `ShowData` filters Rec on the item and asks the part's own Update.
const HEADER_CARD_CALLEES: &[&str] = &[
    "\"«P»\".SetDemand: begin ItemNo := NewItemNo; Demand := NewDemand; Rounds := (Rounds + 1); Rec.Reset(); \
     KeepLine(10000, 'WHEEL'); KeepLine(20000, 'SADDLE'); end",
    "\"«P»\".SetDemandDate: begin DemandDate := NewDemandDate; Rounds := (Rounds + 1); Rec.Reset(); KeepLine(10000, \
     'WHEEL'); KeepLine(20000, 'SADDLE'); end",
    "\"«P»\".ShowData: begin Rec.SetRange(field#0, ItemNo); CurrPage.Update(false); end",
    "\"«P»\".KeepLine: begin if Rec.Get(ItemNo, LineNo) then begin Rec.\"Round\" := Rounds; Rec.Modify(); exit; end; \
     Rec.Init(); Rec.\"Item No.\" := ItemNo; Rec.\"Line No.\" := LineNo; Rec.\"Component No.\" := ComponentNo; Rec.\"Round\" := \
     Rounds; Rec.Insert(); end",
];

/// The measured cells, with the corpus lines of the tests that ran them.
const CELLS: &[Cell] = &[
    // :512, :537 (a read right after the filter), :561 (First, Next, Previous), :590 (Last) (and :615, :643, which never
    // reach the steps).
    Cell {
        host: WORKSHEET_HOST,
        host_table: OP_TABLE,
        part: PLAIN_PART,
        part_table: LINE_TABLE,
        booking_table: Some(BOOKING_TABLE),
        callees: PART_CALLEES,
        task: None,
        filter_field: 0,
        code_filters: &[None],
        routes: None,
        last: true,
        next_previous: true,
        value_reads: &[],
        fact_reads: PROBE_READS,
        read_without_move: true,
        writes: &[None],
    },
    // :671 PartRefill_ListActionThenFilterFirst_FindsRefilledRow.
    Cell {
        host: LIST_HOST,
        host_table: OP_TABLE,
        part: PLAIN_PART,
        part_table: LINE_TABLE,
        booking_table: Some(BOOKING_TABLE),
        callees: PART_CALLEES,
        task: None,
        filter_field: 0,
        code_filters: &[None],
        routes: None,
        last: false,
        next_previous: false,
        value_reads: &[],
        fact_reads: PROBE_READS,
        read_without_move: false,
        writes: &[None],
    },
    // :696 PartRefill_BackgroundTaskActionThenFilterFirst_FindsRefilledRow.
    Cell {
        host: BACKGROUND_HOST,
        host_table: OP_TABLE,
        part: PLAIN_PART,
        part_table: LINE_TABLE,
        booking_table: Some(BOOKING_TABLE),
        callees: PART_CALLEES,
        task: Some(BACKGROUND_TASK),
        filter_field: 0,
        code_filters: &[None],
        routes: None,
        last: false,
        next_previous: false,
        value_reads: &[],
        fact_reads: PROBE_READS,
        read_without_move: false,
        writes: &[None],
    },
    // :723 PartRefill_TriggerPartActionThenFilterFirst_FindsRefilledRow: Value of QtyText and Scope after First.
    Cell {
        host: WORKSHEET_HOST,
        host_table: OP_TABLE,
        part: TRIGGER_PART,
        part_table: LINE_TABLE,
        booking_table: Some(BOOKING_TABLE),
        callees: PART_CALLEES,
        task: None,
        filter_field: 0,
        code_filters: &[None],
        routes: None,
        last: false,
        next_previous: false,
        value_reads: &["QtyText", "Scope"],
        fact_reads: PROBE_READS,
        read_without_move: false,
        writes: &[None],
    },
    // PR 1475 PartRefill_TypedKeyTriggerPartActionThenFilterFirst_FindsRefilledRow: the filter on the key's second field; Value of
    // QtyText and Scope after First.
    Cell {
        host: WORKSHEET_HOST,
        host_table: OP_TABLE,
        part: TRIGGER_PART,
        part_table: TYPED_LINE_TABLE,
        booking_table: Some(BOOKING_TABLE),
        callees: TYPED_PART_CALLEES,
        task: None,
        filter_field: 1,
        code_filters: &[None],
        routes: None,
        last: false,
        next_previous: false,
        value_reads: &["QtyText", "Scope"],
        fact_reads: PROBE_READS,
        read_without_move: false,
        writes: &[None],
    },
    // The reporter's repro (issue 8537, green on Business Central 29.1): only the AsDecimal of Allocated Qty.
    Cell {
        host: REPRO_HOST,
        host_table: REPRO_OP_TABLE,
        part: REPRO_PART,
        part_table: REPRO_LINE_TABLE,
        booking_table: Some(REPRO_BOOKING_TABLE),
        callees: PART_CALLEES,
        task: None,
        filter_field: 0,
        code_filters: &[None],
        routes: None,
        last: false,
        next_previous: false,
        value_reads: &[],
        fact_reads: &[("Allocated Qty.", PageMethod::AsDecimal)],
        read_without_move: false,
        writes: &[None],
    },
    // Corpus PR 1534 PartRefill_StyledPartActionThenFilterFirst_FindsRefilledRow (al-runner issue 8704).
    Cell {
        host: WORKSHEET_HOST,
        host_table: OP_TABLE,
        part: STYLED_PART,
        part_table: LINE_TABLE,
        booking_table: Some(BOOKING_TABLE),
        callees: PART_CALLEES,
        task: None,
        filter_field: 0,
        code_filters: &[None],
        routes: None,
        last: false,
        next_previous: false,
        value_reads: &[],
        fact_reads: PROBE_READS,
        read_without_move: false,
        writes: &[None],
    },
    // The reporter's repro of issue 8704 (green on Business Central 29.1): only the AsDecimal of Allocated Qty.
    Cell {
        host: REPRO_HOST,
        host_table: REPRO_OP_TABLE,
        part: REPRO_STYLED_PART,
        part_table: REPRO_LINE_TABLE,
        booking_table: Some(REPRO_BOOKING_TABLE),
        callees: PART_CALLEES,
        task: None,
        filter_field: 0,
        code_filters: &[None],
        routes: None,
        last: false,
        next_previous: false,
        value_reads: &[],
        fact_reads: &[("Allocated Qty.", PageMethod::AsDecimal)],
        read_without_move: false,
        writes: &[None],
    },
    // Corpus PR 1918 (al-runner issue 10256): the Card host opened with OpenEdit (:488) and OpenView (:511), and the
    // reporter's repro: a Value read of Component No. after First; also when the filtered row is the first of the refilled
    // view (:761), and after the test's SetValue on the held row before the action (:784, :809). Corpus PR 2008
    // (PartRefillTrappedRun.al, al-runner issue 10407): the trapped Page variable Run() (:287, :347 with the other component's
    // filter after it, :414 with the write) and the trapped static Page.Run (:307, :435 with the write), the host's action
    // asking the part's Update. Corpus PR 2031 (PartRefillHostStep.al): on OpenEdit (:85) and OpenView (:108) a host
    // GoToRecord in place of the action.
    Cell {
        host: CARD_HOST,
        host_table: CARD_HOST_TABLE,
        part: CARD_PART,
        part_table: CARD_LINE_TABLE,
        booking_table: None,
        callees: CARD_CALLEES,
        task: None,
        filter_field: 2,
        code_filters: &[Some(0)],
        routes: Some(&[
            (Route::OpenEdit, AskedBy::AnyStep),
            (Route::OpenView, AskedBy::AnyStep),
            (Route::TrappedVariableRun, BY_ACTION),
            (Route::TrappedStaticRun, BY_ACTION),
        ]),
        last: false,
        next_previous: false,
        value_reads: &["Component No."],
        fact_reads: &[],
        read_without_move: false,
        writes: &[None, Some(MeasuredWrite::OutOfTestFilter("Component No."))],
    },
    // Corpus PR 1918: the Round Card opened with OpenEdit (:554) and OpenView (:577): Value reads of Component No. and
    // Round after First, also when the filtered row is the first of the refilled view (:644).
    Cell {
        host: ROUND_CARD_HOST,
        host_table: CARD_HOST_TABLE,
        part: ROUND_CARD_PART,
        part_table: ROUND_LINE_TABLE,
        booking_table: None,
        callees: ROUND_CARD_CALLEES,
        task: None,
        filter_field: 2,
        code_filters: &[Some(0)],
        routes: Some(&[(Route::OpenEdit, AskedBy::AnyStep), (Route::OpenView, AskedBy::AnyStep)]),
        last: false,
        next_previous: false,
        value_reads: &["Component No.", "Round"],
        fact_reads: &[],
        read_without_move: false,
        writes: &[None],
    },
    // Corpus PR 1918: the Select Card (the Round Card's host over a part with an editable Selected that the test sets on the
    // held row before the action), opened with OpenEdit (:713) and OpenView (:738), and in corpus PR 2008 (PartRefillTrappedRun.al)
    // by the trapped Page variable Run() (:370) and the trapped static Page.Run (:391): Value reads of Component No., Round and
    // Selected after First.
    Cell {
        host: ROUND_CARD_HOST,
        host_table: CARD_HOST_TABLE,
        part: SELECT_CARD_PART,
        part_table: SELECT_LINE_TABLE,
        booking_table: None,
        callees: ROUND_CARD_CALLEES,
        task: None,
        filter_field: 2,
        code_filters: &[Some(0)],
        routes: Some(&[
            (Route::OpenEdit, AskedBy::AnyStep),
            (Route::OpenView, AskedBy::AnyStep),
            (Route::TrappedVariableRun, BY_ACTION),
            (Route::TrappedStaticRun, BY_ACTION),
        ]),
        last: false,
        next_previous: false,
        value_reads: &["Component No.", "Round", "Selected"],
        fact_reads: &[],
        read_without_move: false,
        writes: &[Some(MeasuredWrite::True("Selected"))],
    },
    // Corpus PR 2008 (al-runner issue 10407): the header card opened with OpenEdit and by a trapped Page variable Run(), the
    // header's two SetValues before the test's filter, Propose (the part's code filter left) or Propose Host Update (none),
    // without a write or with `true` into Selected on the held row: Value reads of Component No., Round and Selected after First.
    // Propose: OpenEdit :514, :556 (Selected); trapped :535, :581 (Selected). Propose Host Update: OpenEdit :689, :667
    // (Selected); trapped :646, :624 (Selected). Corpus PR 2031 (PartRefillHostStep.al): a second Demand Date SetValue
    // in place of the action, OpenEdit :131, :173 (Selected); trapped :152, :198 (Selected).
    Cell {
        host: HEADER_CARD_HOST,
        host_table: CARD_HOST_TABLE,
        part: SELECT_CARD_PART,
        part_table: SELECT_LINE_TABLE,
        booking_table: None,
        callees: HEADER_CARD_CALLEES,
        task: None,
        filter_field: 2,
        code_filters: &[Some(0), None],
        routes: Some(&[
            (Route::OpenEdit, BY_ACTION_OR_DEMAND_DATE),
            (Route::TrappedVariableRun, BY_ACTION_OR_DEMAND_DATE),
        ]),
        last: false,
        next_previous: false,
        value_reads: &["Component No.", "Round", "Selected"],
        fact_reads: &[],
        read_without_move: false,
        writes: &[None, Some(MeasuredWrite::True("Selected"))],
    },
];

impl Cell {
    /// The Round Card over its Round part: its OnAfterGetRecord counts its calls and refills with that count.
    pub(super) fn is_round_card(&self) -> bool {
        self.host == ROUND_CARD_HOST && self.part == ROUND_CARD_PART
    }
}

impl Session {
    /// The cell of `CELLS` host `host`, part `part`, their tables, the table the calculation reads (when the cell has one) and
    /// every procedure their code calls (and the procedures those call: the Card cells' `Refill` calls `AddLine`) read as, the
    /// host open on a route the cell measured (`Cell::routes`); `None` otherwise.
    pub(super) fn refill_cell(&self, host: &St, part: &St) -> Option<&'static Cell> {
        let engine = self.engine();
        let host_object = host.borrow().object as usize;
        let part_object = part.borrow().object as usize;
        let host_table = self.page_rec(host).borrow().table as usize;
        let part_table = self.page_rec(part).borrow().table as usize;
        // The host shows this part as its one part control.
        let page = page_of(&engine, host);
        let mut parts = page.controls.iter().filter(|c| c.kind == ir::ControlKind::Part);
        let one_part = matches!((parts.next(), parts.next()), (Some(c), None) if c.part_page == Some(part_object));
        if !one_part {
            return None;
        }
        let asked_by = part.borrow().left_view_asked_by;
        let route_measured = |cell: &Cell| {
            let h = host.borrow();
            cell.routes.is_none_or(|routes| {
                routes
                    .iter()
                    .any(|(r, asked)| r.opened(&h) && asked.admits(asked_by, &page.controls))
            })
        };
        CELLS.iter().find(|cell| {
            let mut callees = Callees::new();
            let names = &mut Names::default();
            let read = route_measured(cell)
                && page_is(&engine, host_object, cell.host, &mut callees, names)
                && page_is(&engine, part_object, cell.part, &mut callees, names)
                && names.bound('P') == Some(engine.program.objects[part_object].name.as_str())
                && table_is(&engine, host_table, cell.host_table, &mut callees, names)
                && table_is(&engine, part_table, cell.part_table, &mut callees, names)
                && cell.task.is_none_or(|task| task_is(&engine, task, &mut callees, names))
                && callees_with_calls_are(&engine, &callees, cell.callees, names);
            let Some(booking_table) = cell.booking_table else {
                return read;
            };
            // The table the calculation reads, as `CALCULATE` bound it.
            let booking = read
                .then(|| object_named(&engine.program, names.bound('B')?, ir::ObjKind::Table))
                .flatten();
            booking.is_some_and(|b| table_is(&engine, b, booking_table, &mut Callees::new(), names))
        })
    }
}

/// Whether the codeunit whose id `«K»` holds has one routine, its `OnRun`, reading as `want`, no global and no subscriber; the
/// procedures it calls join `callees`.
fn task_is(engine: &crate::Engine, want: &str, callees: &mut Callees, names: &mut Names) -> bool {
    let Some(id) = names.bound('K').and_then(|k| k.parse::<u32>().ok()) else {
        return false;
    };
    let Some(task) = engine
        .program
        .objects
        .iter()
        .position(|o| o.kind == ir::ObjKind::Codeunit && o.id == Some(id))
    else {
        return false;
    };
    let o = &engine.program.objects[task];
    let [run] = o.routines.as_slice() else {
        return false;
    };
    run.is_trigger
        && run.name.eq_ignore_ascii_case("onrun")
        && o.globals.is_empty()
        && o.properties.is_empty()
        && !engine.events.any_subscriber_of(task)
        && routine_text(&engine.program, task, 0, callees).is_some_and(|text| names.line_is(&text, want))
}
