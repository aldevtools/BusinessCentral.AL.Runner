//! The xRec of the insert of a new line of a ListPart with a SubPageLink on a Card or Document host: one rule for the page's
//! OnInsertRecord and, handed on by `records/page_insert_xrec.rs`, for the insert triggers of the table's extensions.
//!
//! - Page code saves the line inside a control's validation (`CurrPage.SaveRecord()`, `CurrPage.Update(true)`): Rec as it was
//!   before that control was typed (pages/parts/QjPartPropagation.al:925 `S.INSR(20000 r=5 x=0 x.ln=0)`).
//! - Every other insert: the row the line was started below (corpus:"PG SK Split Key Other Order"/PkAsc_NewAfterLast
//!   `INS 50000 x=40000`), or on a part that shows no row the row it held before (/PkAsc_NewOnEmptyPart `INS 20000 x=10000`).
//! - Else the new line itself, as `insert_draft_row` leaves it.
//!
//! A field whose value differs from the one `insert_draft_row` gives alone is assumed, unless a merged corpus cell measures
//! this insert (`insert_xrec_pinned`).
//!
//! The extension triggers' side is measured by corpus PRs 2769 and 2803 (assumption
//! `xrec-ext-triggers-part-caller`). Another host, a part
//! without SubPageLink and a temporary part keep the rule of `insert_draft_row`. Entry point: `Session::insert_draft`.

use super::pinned_shape::{PartStep, PinnedPart, TestCall};
use super::split_key_view::SPLIT_PAGES;
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// The insert of the new line, with the xRec of the module's rule. A line that stays new gets its xRec back.
    pub(super) fn insert_draft(&mut self, st: &St) -> Result<(), Signal> {
        let Some(xrec) = self.part_insert_xrec(st) else {
            return self.insert_draft_row(st, false);
        };
        let before = self.page_xrec_fields(st);
        // Alone, `insert_draft_row` gives the row above to a line started above the last row.
        let anchor = st.borrow().after_new.clone();
        let earlier = match anchor {
            Some(a) if self.part_line_started_at_view_end(st, &a)? == Some(false) => a,
            _ => before.clone(),
        };
        let differing = Self::differing_fields(&xrec, &earlier);
        let assumed = !differing.is_empty() && !self.insert_xrec_pinned(st)?;
        let x = self.page_xrec_record(st);
        let kept = x.as_ref().and_then(|x| x.borrow().buffer_assumption.clone());
        if assumed {
            self.assume_xrec_fields(st, differing);
        }
        self.set_xrec_fields(st, xrec);
        let inserted = self.insert_draft_row(st, true);
        if inserted.is_err() || st.borrow().draft {
            self.set_xrec_fields(st, before);
            if let Some(x) = x {
                x.borrow_mut().buffer_assumption = kept;
            }
        }
        inserted
    }

    fn part_insert_xrec(&mut self, st: &St) -> Option<Vec<Value>> {
        if !self.linked_list_part(st) {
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

    /// Whether the merged corpus measures the xRec of this insert:
    /// - on a Document host the row a line without AutoSplitKey was started below (pages/parts/QjPartPropagation.al:3236
    ///   `F.INSR(0 a=7 x=3 x.ln=30000)`);
    /// - an AutoSplitKey line of the parts of `auto_split_part_pinned`, saved when it is left, or inserted at the second control
    ///   (`second_control_insert_pinned`).
    fn insert_xrec_pinned(&mut self, st: &St) -> Result<bool, Signal> {
        let (below_row, saved_in_validation) = {
            let s = st.borrow();
            (s.after_new.is_some(), s.rec_before_control.is_some())
        };
        if saved_in_validation {
            return Ok(false);
        }
        if !self.has_auto_split_key(st) {
            return Ok(below_row && self.list_part_on_document_host(st));
        }
        let rec = self.page_rec(st);
        if !self.auto_split_part_pinned(st, &rec)? {
            return Ok(false);
        }
        let typing = Self::part_steps(st).is_some_and(|s| matches!(s[..], [.., PartStep::Own(TestCall::Write(_))]));
        Ok(!typing || self.second_control_insert_pinned(st, &rec)?)
    }

    /// The AutoSplitKey line SetValue inserts at its second control as corpus:"PG ST Insert Timing" does
    /// (tests/al-language/pages/parts/PartSplitKeyInsertTiming.al:530 Timing_Card_Two_DescrSeq `INS 35000 x=20000` :552; :899
    /// Timing_CardPK_Two): on a part without DelayedInsert and SourceTableView read ascending, the test's `GoToKey`, `Last`,
    /// `New` and two typed fields outside the key, below the last row of a view the client holds whole, with no write to the
    /// store since `New()` and the line not numbered yet.
    fn second_control_insert_pinned(&self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        use PageMethod as M;
        use PartStep::{Host, Own};
        use TestCall::{Page, Write};
        const PAGES: PinnedPart = PinnedPart {
            part_properties: &["autosplitkey"],
            ..SPLIT_PAGES
        };
        let Some(steps) = Self::part_steps(st) else {
            return Ok(false);
        };
        let [
            Host(Page(M::GoToKey)),
            Own(Page(M::Last)),
            Own(Page(M::New)),
            Own(Write(a)),
            Own(Write(b)),
        ] = steps[..]
        else {
            return Ok(false);
        };
        let table = self.table(rec)?;
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let outside_key = |i: usize| matches!(controls.get(i).map(|c| &c.binding), Some(ir::Binding::Field(f)) if !table.keys[0].contains(f));
        let (anchor, untouched_store) = {
            let s = st.borrow();
            (s.after_new.clone(), s.new_line_writes == Some(self.write_mark()))
        };
        let Some(anchor) = anchor else {
            return Ok(false);
        };
        let numbered = {
            let r = rec.borrow();
            let number = table.keys[0].last().and_then(|&f| r.fields.get(f));
            !matches!(number, Some(Value::Integer(0)))
        };
        let (root, _) = Self::tree_root(st);
        let opened = root.borrow().test_open_edit() && root.borrow().tree_calls.iter().all(|c| !c.failed);
        Ok(opened
            && rec.borrow().ascending
            && outside_key(a)
            && outside_key(b)
            && untouched_store
            && !numbered
            && self.part_line_started_at_view_end(st, &anchor)? == Some(true)
            && self.part_pages_are(st, &PAGES)?)
    }

    /// The part shape corpus PR 2769 measures: [`Self::linked_list_part`] on a Card host.
    pub(super) fn linked_list_part_on_card(&self, st: &St) -> bool {
        self.list_part_on_host(st, &al_ir::PageType::Card) && self.linked_list_part(st)
    }

    /// A ListPart with a SubPageLink, over a stored table, on a Card host (corpus PR 2769) or on a Document host, which gives
    /// the same insert log (corpus PR 2803).
    pub(super) fn linked_list_part(&self, st: &St) -> bool {
        let Some((host, control)) = st.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c))) else {
            return false;
        };
        let engine = self.engine();
        let linked = (page_of(&engine, &host).controls[control].part_link.as_ref())
            .is_some_and(|l| l.provider.is_none() && !l.entries.is_empty());
        let on_host = self.list_part_on_host(st, &al_ir::PageType::Card) || self.list_part_on_document_host(st);
        linked && on_host && !self.page_rec(st).borrow().temporary
    }
}
