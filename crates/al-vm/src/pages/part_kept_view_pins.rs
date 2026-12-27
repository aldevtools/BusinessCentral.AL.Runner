//! The pages of the cells of `part_kept_view.rs`, line for line as `pinned_body.rs` renders them, by what the cells measured
//! (`PartCells`; corpus PR 1924 and corpus PR 1953, pages/parts/PartRefillCurrRec.al; the reporter's repro of al-runner
//! issue 10255 reads as the probe's card and part under other names). Name slots: `«T»` the host's table, `«P»` the part page,
//! `«L»` the part's table, `«V»` the name of the Refill parameter, `«G»` the logging codeunit. Entry point:
//! `Session::part_cell_pages`.

use super::pinned_body::{Callees, Names, callees_with_calls_are, page_is, table_is};
use super::*;

const PART_CONTROL: &str = "part Lines in - page «P» link Item No. = field(No.) link Show Line = const(true) link Show \
     Component Line = const(true) {applicationarea=All; subpagelink=\"Item No.\" = field(\"No.\"),\n                              \
     \"Show Line\" = const(true),\n                              \"Show Component Line\" = const(true)}";

/// Page 91144 "PG PRC Card" (PartRefillCurrRec.al:117) over page 91143 and page 91158 "PG PRC Stored Lines Card" over page
/// 91157 (the reporter's page 51043 "Repro Refill Card" reads the same).
const CARD: [&str; 12] = [
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "InsertAllowed = false",
    "ApplicationArea = All",
    "UsageCategory = Documents",
    "group General in - {}",
    "field No. in General = No. {applicationarea=All}",
    "field RequiredQty in General = var RequiredQty: Decimal {applicationarea=All; caption='Required Quantity'}",
    "  trigger onvalidate: begin CurrPage.Lines.Refill(Rec); end",
    PART_CONTROL,
    "trigger onaftergetrecord: begin if (Rec.\"No.\" <> RefilledItemNo) then begin RefilledItemNo := Rec.\"No.\"; \
     CurrPage.Lines.Refill(Rec); end; end",
    "trigger onaftergetcurrrecord: begin end",
];

/// Page 91146 "PG PRC Quiet Card": the card with one more field, whose OnValidate is empty, before the part.
const QUIET_FIELD: [&str; 2] = [
    "field OtherQty in General = var OtherQty: Decimal {applicationarea=All; caption='Other Quantity'}",
    "  trigger onvalidate: begin end",
];

/// Page 91159 "PG PRC Wide Card": the card with one more field bound to Rec, after "No.".
const WIDE_FIELD: &str = "field Description in General = Description {applicationarea=All}";

/// Page 91154 "PG PRC Action Card": the card without RequiredQty, whose action refills the part.
const ACTION_CARD: [&str; 13] = [
    CARD[0],
    CARD[1],
    CARD[2],
    CARD[3],
    CARD[4],
    CARD[5],
    CARD[6],
    PART_CONTROL,
    "action RefillLines in - {applicationarea=All; caption='Refill Lines'}",
    "  trigger onaction: begin CurrPage.Lines.Refill(Rec); end",
    "area Processing: RefillLines",
    CARD[10],
    CARD[11],
];

/// Page 91150 "PG PRC Log Card" (PartRefillCurrRec.al:436) over page 91149 "PG PRC Log Lines": the card logs its row triggers
/// and the field's OnValidate through codeunit 91151 "PG PRC Log" (slot `«G»`). Without its last line, page 91153 "PG PRC Log
/// Plain Card" (:521), the logging card without OnAfterGetCurrRecord. Pages 91163 "PG PRC Quiet Log Card" (:1051) and 91164
/// "PG PRC Quiet Log Plain Card" (:1114, corpus PR 1953) read the same over page 91162.
const LOG_CARD: [&str; 12] = [
    CARD[0],
    CARD[1],
    CARD[2],
    CARD[3],
    CARD[4],
    CARD[5],
    CARD[6],
    CARD[7],
    "  trigger onvalidate: var PGPRCLog: Codeunit \"«G»\"; begin PGPRCLog.Add((('VAL(' + Rec.\"No.\") + ')')); \
     CurrPage.Lines.Refill(Rec); end",
    PART_CONTROL,
    "trigger onaftergetrecord: var PGPRCLog: Codeunit \"«G»\"; begin PGPRCLog.Add((('AGR(' + Rec.\"No.\") + ')')); if \
     (Rec.\"No.\" <> RefilledItemNo) then begin RefilledItemNo := Rec.\"No.\"; CurrPage.Lines.Refill(Rec); end; end",
    "trigger onaftergetcurrrecord: var PGPRCLog: Codeunit \"«G»\"; begin PGPRCLog.Add((('AGCR(' + Rec.\"No.\") + ')')); end",
];

/// The Refill of page 91149 "PG PRC Log Lines": `REFILL` with the part's filter groups 4 and 0 logged before and after its
/// Reset, and its row count, up to its closing `CurrPage.Update(false)` (`UPDATE_FALSE`).
const LOG_REFILL: &str = "\"«P»\".Refill: var PGPRCLog: Codeunit \"«G»\"; begin PGPRCLog.Add(((('RF(' + «V».\"No.\") + ')') + \
     LinkFilters())); Rec.Reset(); PGPRCLog.Add(('reset' + LinkFilters())); Rec.SetRange(field#0, «V».\"No.\"); \
     Rec.DeleteAll(); Rec.Init(); Rec.\"Item No.\" := «V».\"No.\"; Rec.\"Line No.\" := 10000; Rec.\"Show Line\" := true; \
     Rec.\"Show Component Line\" := true; Rec.\"Hide Line by Filter\" := false; Rec.Insert(); Rec.SetRange(field#2, true); \
     Rec.SetRange(field#3, true); Rec.SetRange(field#4, false); PGPRCLog.Add(('n=' + Format(Rec.Count()))); ";

/// The end of `LOG_REFILL` in page 91162 "PG PRC Quiet Log Lines" (PartRefillCurrRec.al:995, corpus PR 1953): no
/// `CurrPage.Update`.
const NO_UPDATE: &str = "end";

/// The log part's LinkFilters, which reads the filter of groups 4 and 0 on "Item No.", and the log codeunit's Add.
const LOG_CALLEES: [&str; 2] = [
    "\"«P»\".LinkFilters: var Group4: Text; Group0: Text; begin Rec.FilterGroup(4); Group4 := Rec.GetFilter(field#0); \
     Rec.FilterGroup(0); Group0 := Rec.GetFilter(field#0); exit((((('[g4=' + Group4) + ',g0=') + Group0) + ']')); end",
    "\"«G»\".Add: begin Entries := (Entries + (Entry + ';')); end",
];

/// Table 91141 "PG PRC Host", the hosts' table.
const HOST_TABLE: [&str; 4] = [
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Description\": Text[30]",
    "key \"No.\" {Clustered=true}",
];

/// Table 91142 "PG PRC Row", the parts' table: the field order behind `field#0` to `field#4` of `REFILL`.
const ROW_TABLE: [&str; 7] = [
    "DataClassification = SystemMetadata",
    "field 1 \"Item No.\": Code[20]",
    "field 2 \"Line No.\": Integer",
    "field 3 \"Show Line\": Boolean",
    "field 4 \"Show Component Line\": Boolean",
    "field 5 \"Hide Line by Filter\": Boolean",
    "key \"Item No.\", \"Line No.\" {Clustered=true}",
];

/// The part over a temporary table: page 91143 "PG PRC Lines" (PartRefillCurrRec.al:77). Without its
/// `SourceTableTemporary` line, page 91157 "PG PRC Stored Lines" over the stored table.
const TEMPORARY_PART: [&str; 6] = [
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "repeater Rows in - {}",
    "field Item No. in Rows = Item No. {applicationarea=All}",
    "field Line No. in Rows = Line No. {applicationarea=All}",
];

/// The part's Refill, the one procedure the host calls, up to its closing `CurrPage.Update`.
const REFILL: &str = "\"«P»\".Refill: begin Rec.Reset(); Rec.SetRange(field#0, «V».\"No.\"); Rec.DeleteAll(); Rec.Init(); \
     Rec.\"Item No.\" := «V».\"No.\"; Rec.\"Line No.\" := 10000; Rec.\"Show Line\" := true; Rec.\"Show Component Line\" := \
     true; Rec.\"Hide Line by Filter\" := false; Rec.Insert(); Rec.SetRange(field#2, true); Rec.SetRange(field#3, true); \
     Rec.SetRange(field#4, false); ";

/// The end of `REFILL` in page 91143 "PG PRC Lines".
const UPDATE_FALSE: &str = "CurrPage.Update(false); end";

/// The end of `REFILL` in page 91160 "PG PRC Save Lines" (the save card, page 91161, is `CARD` over it).
const UPDATE_TRUE: &str = "CurrPage.Update(true); end";

/// The reporter's tables "Repro Refill Host" and "Repro Refill Row" of al-runner issue 10255 read as the probe's, classified
/// as CustomerContent.
const REPORTER_CLASS: &str = "DataClassification = CustomerContent";

/// The pages a cell measured, by what it measured (`Session::part_cell_pages`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum PartCells {
    /// A host move that sets a kept view back (`kept_view_at_host_move`): every card with OnAfterGetCurrRecord of the probe but
    /// the logging card, whose cells measure fewer routes and moves.
    KeptView,
    /// The logging card with OnAfterGetCurrRecord (page 91150 over 91149): its open, which sets the part's filters back to
    /// the view it opened with (`opened_view_at_host_open`), a GoToRecord that sets back the opened or the kept view
    /// (`kept_view_at_host_move`), and the link after its field's OnValidate (`relink_parts_after_validate`).
    LogCard,
    /// The logging card without OnAfterGetCurrRecord (page 91153 over 91149): the link after its field's OnValidate.
    LogPlainCard,
    /// The logging card with OnAfterGetCurrRecord over the part whose refill runs no `CurrPage.Update` (page 91163 over
    /// 91162): the view it opened with at the open (`opened_view_at_host_open`), and that view and the link after its field's
    /// OnValidate (`relink_parts_after_validate`).
    QuietLogCard,
    /// The same without OnAfterGetCurrRecord (page 91164 over 91162).
    QuietLogPlainCard,
    /// The plain card over the temporary part (page 91144 over 91143): the GoToRecord that walks to a later row and its
    /// repeat (`goto_walk_reads_parts`).
    CurrRecCard,
}

/// A measured cell's pages: the host's lines, the part's lines, the lines of the part procedures the host calls (with what
/// they call), and the host's and the part's table lines.
struct Shape {
    host: Vec<&'static str>,
    part: Vec<&'static str>,
    procedures: Vec<String>,
    tables: (Vec<&'static str>, Vec<&'static str>),
}

impl Shape {
    fn new(host: &[&'static str], part: &[&'static str], procedures: Vec<String>) -> Self {
        Shape {
            host: host.to_vec(),
            part: part.to_vec(),
            procedures,
            tables: (HOST_TABLE.to_vec(), ROW_TABLE.to_vec()),
        }
    }
}

impl Session {
    /// Whether `host` and its part `child` (control `idx`) are the pages of a cell of kind `cells` over its tables, compared
    /// line for line with the part procedures the host calls.
    pub(super) fn part_cell_pages(&self, host: &St, idx: usize, child: &St, cells: PartCells) -> bool {
        let engine = self.engine();
        let host_object = host.borrow().object as usize;
        let part_object = child.borrow().object as usize;
        if page_of(&engine, host).controls[idx].part_page != Some(part_object)
            || !self.has_source(host)
            || !self.has_source(child)
        {
            return false;
        }
        let host_table = self.page_rec(host).borrow().table as usize;
        let part_table = self.page_rec(child).borrow().table as usize;
        cell_shapes(cells).iter().any(|shape| {
            let want: Vec<&str> = shape.procedures.iter().map(String::as_str).collect();
            let mut names = Names::default();
            let mut callees: Callees = Vec::new();
            page_is(&engine, host_object, &shape.host, &mut callees, &mut names)
                && page_is(&engine, part_object, &shape.part, &mut Vec::new(), &mut names)
                && table_is(&engine, host_table, &shape.tables.0, &mut Vec::new(), &mut names)
                && table_is(&engine, part_table, &shape.tables.1, &mut Vec::new(), &mut names)
                && callees_with_calls_are(&engine, &callees, &want, &mut names)
        })
    }
}

/// One row per measured page pair of `cells`, each with its part procedures and its tables.
fn cell_shapes(cells: PartCells) -> Vec<Shape> {
    let refill = |update: &str| vec![format!("{REFILL}{update}")];
    let logs = |update: &str| {
        let mut v = vec![format!("{LOG_REFILL}{update}")];
        v.extend(LOG_CALLEES.iter().map(|l| l.to_string()));
        v
    };
    match cells {
        PartCells::KeptView => {
            let mut quiet_card = CARD.to_vec();
            quiet_card.splice(9..9, QUIET_FIELD);
            let mut wide_card = CARD.to_vec();
            wide_card.insert(7, WIDE_FIELD);
            let stored_part: Vec<&str> = TEMPORARY_PART.into_iter().filter(|l| *l != TEMPORARY_PART[2]).collect();
            let mut reporter = Shape::new(&CARD, &TEMPORARY_PART, refill(UPDATE_FALSE));
            reporter.tables.0[0] = REPORTER_CLASS;
            reporter.tables.1[0] = REPORTER_CLASS;
            vec![
                Shape::new(&CARD, &TEMPORARY_PART, refill(UPDATE_FALSE)),
                Shape::new(&CARD, &stored_part, refill(UPDATE_FALSE)),
                Shape::new(&quiet_card, &TEMPORARY_PART, refill(UPDATE_FALSE)),
                Shape::new(&wide_card, &TEMPORARY_PART, refill(UPDATE_FALSE)),
                Shape::new(&ACTION_CARD, &TEMPORARY_PART, refill(UPDATE_FALSE)),
                Shape::new(&CARD, &TEMPORARY_PART, refill(UPDATE_TRUE)),
                reporter,
            ]
        }
        PartCells::CurrRecCard => vec![Shape::new(&CARD, &TEMPORARY_PART, refill(UPDATE_FALSE))],
        PartCells::LogCard => vec![Shape::new(&LOG_CARD, &TEMPORARY_PART, logs(UPDATE_FALSE))],
        PartCells::LogPlainCard => vec![Shape::new(&LOG_CARD[..11], &TEMPORARY_PART, logs(UPDATE_FALSE))],
        PartCells::QuietLogCard => vec![Shape::new(&LOG_CARD, &TEMPORARY_PART, logs(NO_UPDATE))],
        PartCells::QuietLogPlainCard => vec![Shape::new(&LOG_CARD[..11], &TEMPORARY_PART, logs(NO_UPDATE))],
    }
}
