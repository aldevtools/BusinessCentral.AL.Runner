//! The pages of the cells of `part_kept_view.rs`, line for line as `pinned_body.rs` renders them (corpus PR <PROBE_PR>,
//! pages/parts/PartRefillCurrRec.al, open; the reporter's repro of al-runner issue 10255 reads as the probe's card and part
//! under other names). Name slots: `«T»` the host's table, `«P»` the part page, `«L»` the part's table, `«V»` the name of the
//! Refill parameter, Entry point: `Session::kept_view_pages`.

use super::pinned_body::{Callees, Names, callees_with_calls_are, page_is};
use super::*;

/// The lines every host of the cells starts with.
const HOST_HEAD: [&str; 7] = [
    "PageType = Card",
    "SourceTable = \"«T»\"",
    "InsertAllowed = false",
    "ApplicationArea = All",
    "UsageCategory = Documents",
    "group General in - {}",
    "field No. in General = No. {applicationarea=All}",
];

const REQUIRED_QTY: &str =
    "field RequiredQty in General = var RequiredQty: Decimal {applicationarea=All; caption='Required Quantity'}";
const REFILL_ON_VALIDATE: &str = "  trigger onvalidate: begin CurrPage.Lines.Refill(Rec); end";
const PART_CONTROL: &str = "part Lines in - page «P» link Item No. = field(No.) link Show Line = const(true) link Show \
     Component Line = const(true) {applicationarea=All; subpagelink=\"Item No.\" = field(\"No.\"),\n                              \
     \"Show Line\" = const(true),\n                              \"Show Component Line\" = const(true)}";
const AFTER_GET_RECORD: &str = "trigger onaftergetrecord: begin if (Rec.\"No.\" <> RefilledItemNo) then begin RefilledItemNo \
     := Rec.\"No.\"; CurrPage.Lines.Refill(Rec); end; end";
const EMPTY_AFTER_GET_CURR_RECORD: &str = "trigger onaftergetcurrrecord: begin end";

/// Page 91144 "PG PRC Card" (PartRefillCurrRec.al:88) over page 91143 and page 91158 "PG PRC Stored Lines Card" over page
/// 91157 (the reporter's page 51043 "Repro Refill Card" reads the same).
const CARD: [&str; 12] = [
    HOST_HEAD[0],
    HOST_HEAD[1],
    HOST_HEAD[2],
    HOST_HEAD[3],
    HOST_HEAD[4],
    HOST_HEAD[5],
    HOST_HEAD[6],
    REQUIRED_QTY,
    REFILL_ON_VALIDATE,
    PART_CONTROL,
    AFTER_GET_RECORD,
    EMPTY_AFTER_GET_CURR_RECORD,
];

/// Page 91146 "PG PRC Quiet Card": the card with a field whose OnValidate is empty.
const QUIET_CARD: [&str; 14] = [
    HOST_HEAD[0],
    HOST_HEAD[1],
    HOST_HEAD[2],
    HOST_HEAD[3],
    HOST_HEAD[4],
    HOST_HEAD[5],
    HOST_HEAD[6],
    REQUIRED_QTY,
    REFILL_ON_VALIDATE,
    "field OtherQty in General = var OtherQty: Decimal {applicationarea=All; caption='Other Quantity'}",
    "  trigger onvalidate: begin end",
    PART_CONTROL,
    AFTER_GET_RECORD,
    EMPTY_AFTER_GET_CURR_RECORD,
];

/// The part over a temporary table: page 91143 "PG PRC Lines" (PartRefillCurrRec.al:48).
const TEMPORARY_PART: [&str; 6] = [
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "repeater Rows in - {}",
    "field Item No. in Rows = Item No. {applicationarea=All}",
    "field Line No. in Rows = Line No. {applicationarea=All}",
];

/// Page 91157 "PG PRC Stored Lines": the part over the stored table.
const STORED_PART: [&str; 5] = [
    TEMPORARY_PART[0],
    TEMPORARY_PART[1],
    TEMPORARY_PART[3],
    TEMPORARY_PART[4],
    TEMPORARY_PART[5],
];

/// The refill of the part after it removed its filters, up to its Update.
const REFILL_TAIL: &str = "Rec.SetRange(field#0, «V».\"No.\"); Rec.DeleteAll(); Rec.Init(); Rec.\"Item No.\" := \
     «V».\"No.\"; Rec.\"Line No.\" := 10000; Rec.\"Show Line\" := true; Rec.\"Show Component Line\" := true; Rec.\"Hide Line \
     by Filter\" := false; Rec.Insert(); Rec.SetRange(field#2, true); Rec.SetRange(field#3, true); Rec.SetRange(field#4, \
     false);";

impl Session {
    /// Whether `host` and its part `child` (control `idx`) are the pages of a cell, compared line for line with the part
    /// procedure the host calls and what that calls.
    pub(super) fn kept_view_pages(&self, host: &St, idx: usize, child: &St) -> bool {
        let engine = self.engine();
        let host_object = host.borrow().object as usize;
        let part_object = child.borrow().object as usize;
        if page_of(&engine, host).controls[idx].part_page != Some(part_object) {
            return false;
        }
        let refill = format!("\"«P»\".Refill: begin Rec.Reset(); {REFILL_TAIL} CurrPage.Update(false); end");
        let shapes: [(&[&str], &[&str], Vec<&str>); 3] = [
            (&CARD, &TEMPORARY_PART, vec![refill.as_str()]),
            (&CARD, &STORED_PART, vec![refill.as_str()]),
            (&QUIET_CARD, &TEMPORARY_PART, vec![refill.as_str()]),
        ];
        shapes.iter().any(|(host_lines, part_lines, callees_want)| {
            let mut names = Names::default();
            let mut callees: Callees = Vec::new();
            page_is(&engine, host_object, host_lines, &mut callees, &mut names)
                && page_is(&engine, part_object, part_lines, &mut Vec::new(), &mut names)
                && callees_with_calls_are(&engine, &callees, callees_want, &mut names)
        })
    }
}
