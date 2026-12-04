//! The pages of the cells of `part_kept_view.rs`, line for line as `pinned_body.rs` renders them (corpus PR <PROBE_PR>,
//! pages/parts/PartRefillCurrRec.al, open; the reporter's repro of al-runner issue 10255 reads as the probe's card and part
//! under other names). Name slots: `«T»` the host's table, `«P»` the part page, `«L»` the part's table, `«V»` the name of the
//! Refill parameter. Entry point: `Session::kept_view_pages`.

use super::pinned_body::{Callees, Names, callees_with_calls_are, page_is};
use super::*;

const PART_CONTROL: &str = "part Lines in - page «P» link Item No. = field(No.) link Show Line = const(true) link Show \
     Component Line = const(true) {applicationarea=All; subpagelink=\"Item No.\" = field(\"No.\"),\n                              \
     \"Show Line\" = const(true),\n                              \"Show Component Line\" = const(true)}";

/// Page 91144 "PG PRC Card" (PartRefillCurrRec.al:88) over page 91143 and page 91158 "PG PRC Stored Lines Card" over page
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

/// The part over a temporary table: page 91143 "PG PRC Lines" (PartRefillCurrRec.al:48). Without its
/// `SourceTableTemporary` line, page 91157 "PG PRC Stored Lines" over the stored table.
const TEMPORARY_PART: [&str; 6] = [
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "SourceTableTemporary = true",
    "repeater Rows in - {}",
    "field Item No. in Rows = Item No. {applicationarea=All}",
    "field Line No. in Rows = Line No. {applicationarea=All}",
];

/// The part's Refill, the one procedure the host calls.
const REFILL: &str = "\"«P»\".Refill: begin Rec.Reset(); Rec.SetRange(field#0, «V».\"No.\"); Rec.DeleteAll(); Rec.Init(); \
     Rec.\"Item No.\" := «V».\"No.\"; Rec.\"Line No.\" := 10000; Rec.\"Show Line\" := true; Rec.\"Show Component Line\" := \
     true; Rec.\"Hide Line by Filter\" := false; Rec.Insert(); Rec.SetRange(field#2, true); Rec.SetRange(field#3, true); \
     Rec.SetRange(field#4, false); CurrPage.Update(false); end";

impl Session {
    /// Whether `host` and its part `child` (control `idx`) are the pages of a cell, compared line for line with the part
    /// procedure the host calls.
    pub(super) fn kept_view_pages(&self, host: &St, idx: usize, child: &St) -> bool {
        let engine = self.engine();
        let host_object = host.borrow().object as usize;
        let part_object = child.borrow().object as usize;
        if page_of(&engine, host).controls[idx].part_page != Some(part_object) {
            return false;
        }
        let mut quiet_card = CARD.to_vec();
        quiet_card.splice(9..9, QUIET_FIELD);
        let stored_part: Vec<&str> = TEMPORARY_PART.into_iter().filter(|l| *l != TEMPORARY_PART[2]).collect();
        let shapes: [(&[&str], &[&str]); 3] = [
            (&CARD, &TEMPORARY_PART),
            (&CARD, &stored_part),
            (&quiet_card, &TEMPORARY_PART),
        ];
        shapes.iter().any(|(host_lines, part_lines)| {
            let mut names = Names::default();
            let mut callees: Callees = Vec::new();
            page_is(&engine, host_object, host_lines, &mut callees, &mut names)
                && page_is(&engine, part_object, part_lines, &mut Vec::new(), &mut names)
                && callees_with_calls_are(&engine, &callees, &[REFILL], &mut names)
        })
    }
}
