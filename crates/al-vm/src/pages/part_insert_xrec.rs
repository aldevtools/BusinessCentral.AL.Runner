//! The xRec of the insert of a new line of a ListPart with a SubPageLink on a Card host: one rule for the page's OnInsertRecord
//! and, handed on by `records/page_insert_xrec.rs`, for the insert triggers of the table's extensions.
//!
//! - Page code saves the line inside a control's validation (`CurrPage.SaveRecord()`, `CurrPage.Update(true)`): Rec as it was
//!   before that control was typed (pages/parts/QjPartPropagation.al:925 `S.INSR(20000 r=5 x=0 x.ln=0)`).
//! - Every other insert: the row the line was started below (corpus:"PG SK Split Key Other Order"/PkAsc_NewAfterLast
//!   `INS 50000 x=40000`), or on a part that shows no row the row it held before (/PkAsc_NewOnEmptyPart `INS 20000 x=10000`).
//! - Else the new line itself, as `insert_draft_row` leaves it.
//!
//! The extension triggers' side is measured by corpus PR 2769 (assumption `xrec-ext-triggers-part-caller`). Another host, a part
//! without SubPageLink and a temporary part keep the rule of `insert_draft_row`. Entry point: `Session::insert_draft`.

use super::*;
use al_builtins::assumptions::Assumption;

impl Session {
    /// The insert of the new line, with the xRec of the module's rule. A line that stays new gets its xRec back.
    pub(super) fn insert_draft(&mut self, st: &St) -> Result<(), Signal> {
        let Some(xrec) = self.part_insert_xrec(st) else {
            return self.insert_draft_row(st, false);
        };
        let before = self.page_xrec_fields(st);
        // The pins above are parts with AutoSplitKey or lines started above the last row: another value the page's own code reads
        // is measured by corpus PR 2769 alone.
        let page_reads_under = (!self.has_auto_split_key(st) && !Self::same_values(&xrec, &before))
            .then_some(Assumption::XRecExtTriggersPartCaller);
        self.set_xrec_fields(st, xrec);
        let x = self.page_xrec_record(st);
        let mark = |a: Option<Assumption>| {
            x.as_ref()
                .and_then(|x| std::mem::replace(&mut x.borrow_mut().buffer_assumption, a))
        };
        let kept = mark(page_reads_under);
        let inserted = self.insert_draft_row(st, true);
        mark(kept);
        if inserted.is_err() || st.borrow().draft {
            self.set_xrec_fields(st, before);
        }
        inserted
    }

    fn part_insert_xrec(&mut self, st: &St) -> Option<Vec<Value>> {
        if !self.linked_list_part_on_card(st) {
            return None;
        }
        let s = st.borrow();
        if let Some(typed_from) = &s.rec_before_control {
            return Some(typed_from.clone());
        }
        if s.after_new.is_some() {
            return s.after_new.clone();
        }
        let held = s.empty_part_xrec.clone().filter(|_| s.window.is_empty())?;
        drop(s);
        // A part that never held a row holds the blank record: the insert sees the new line with its link value.
        let blank = self.initial_fields(self.page_rec(st).borrow().table as usize);
        (!Self::same_values(&held, &blank)).then_some(held)
    }

    /// The part shape corpus PR 2769 measures: a ListPart with a SubPageLink, over a stored table, on a Card host.
    pub(super) fn linked_list_part_on_card(&self, st: &St) -> bool {
        let Some((host, control)) = st.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c))) else {
            return false;
        };
        let engine = self.engine();
        let linked = (page_of(&engine, &host).controls[control].part_link.as_ref())
            .is_some_and(|l| l.provider.is_none() && !l.entries.is_empty());
        linked && self.list_part_on_host(st, &al_ir::PageType::Card) && !self.page_rec(st).borrow().temporary
    }
}
