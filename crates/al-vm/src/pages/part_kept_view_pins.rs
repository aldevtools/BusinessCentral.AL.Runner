//! The pages of the cells of `part_kept_view.rs`, line for line as `pinned_body.rs` renders them (corpus PR 1924,
//! pages/parts/PartRefillCurrRec.al, open; the reporter's repro of al-runner issue 10255 reads as the probe's card and part
//! under other names). Name slots: `«T»` the host's table, `«P»` the part page, `«L»` the part's table, `«V»` the name of the
//! Refill parameter. Entry point: `Session::kept_view_pages`.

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

/// A measured cell's pages: the host's lines, the part's lines, the end of the part's `REFILL`, and the host's and the
/// part's table lines.
type Shape<'a> = (&'a [&'a str], &'a [&'a str], &'a str, (&'a [&'a str], &'a [&'a str]));

impl Session {
    /// Whether `host` and its part `child` (control `idx`) are the pages of a cell over its tables, compared line for line
    /// with the part procedure the host calls.
    pub(super) fn kept_view_pages(&self, host: &St, idx: usize, child: &St) -> bool {
        let engine = self.engine();
        let host_object = host.borrow().object as usize;
        let part_object = child.borrow().object as usize;
        if page_of(&engine, host).controls[idx].part_page != Some(part_object) {
            return false;
        }
        let host_table = self.page_rec(host).borrow().table as usize;
        let part_table = self.page_rec(child).borrow().table as usize;
        let mut quiet_card = CARD.to_vec();
        quiet_card.splice(9..9, QUIET_FIELD);
        let mut wide_card = CARD.to_vec();
        wide_card.insert(7, WIDE_FIELD);
        let stored_part: Vec<&str> = TEMPORARY_PART.into_iter().filter(|l| *l != TEMPORARY_PART[2]).collect();
        let mut reporter_host = HOST_TABLE;
        reporter_host[0] = REPORTER_CLASS;
        let mut reporter_row = ROW_TABLE;
        reporter_row[0] = REPORTER_CLASS;
        let probe_tables = (&HOST_TABLE[..], &ROW_TABLE[..]);
        // One row per measured page pair, each with its refill's end and its tables.
        let shapes: [Shape; 7] = [
            (&CARD, &TEMPORARY_PART, UPDATE_FALSE, probe_tables),
            (&CARD, &stored_part, UPDATE_FALSE, probe_tables),
            (&quiet_card, &TEMPORARY_PART, UPDATE_FALSE, probe_tables),
            (&wide_card, &TEMPORARY_PART, UPDATE_FALSE, probe_tables),
            (&ACTION_CARD, &TEMPORARY_PART, UPDATE_FALSE, probe_tables),
            (&CARD, &TEMPORARY_PART, UPDATE_TRUE, probe_tables),
            (&CARD, &TEMPORARY_PART, UPDATE_FALSE, (&reporter_host, &reporter_row)),
        ];
        shapes.iter().any(
            |&(host_lines, part_lines, update, (host_table_lines, part_table_lines))| {
                let refill = format!("{REFILL}{update}");
                let mut names = Names::default();
                let mut callees: Callees = Vec::new();
                page_is(&engine, host_object, host_lines, &mut callees, &mut names)
                    && page_is(&engine, part_object, part_lines, &mut Vec::new(), &mut names)
                    && table_is(&engine, host_table, host_table_lines, &mut Vec::new(), &mut names)
                    && table_is(&engine, part_table, part_table_lines, &mut Vec::new(), &mut names)
                    && callees_with_calls_are(&engine, &callees, &[refill.as_str()], &mut names)
            },
        )
    }
}
