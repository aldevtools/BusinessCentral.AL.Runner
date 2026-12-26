//! A page `RunModal` runs reads its view again after an action: where the row it stood on left the view, a List or Worksheet moves
//! to the next row of the view (else the one before), or shows no row; a Card moves too, and closes itself when the view is empty or
//! its row was deleted. Entry points: `modal_page_left_its_row` (by `action_invoke_body`), `card_closes_itself` (also by
//! `settle_after_action`).

use super::empty_after_action::SettledRow;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// After an action, whether modal page `st` left the row it stood on here. Measured (matrix `record-after-close`, corpus PR 2804)
    /// for a List and a Worksheet with a repeater, a Card and a Document without one, and a ListPlus and a page without PageType
    /// with and without one, that have no parts and no row triggers and whose filters the action left alone; any other page, and a
    /// deleted row with rows left beside it, goes on to `settle_after_action`. A page without a repeater does as the Card.
    ///
    /// `CurrPage.SaveRecord()` without an Update leaves a List or Worksheet on its row while the view has another one.
    pub(super) fn modal_page_left_its_row(&mut self, st: &St) -> Result<bool, Signal> {
        let on_row = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft && s.parts.is_empty()
        };
        let own_rows = self.declares(st, "onfindrecord") || self.declares(st, "onnextrecord");
        if !on_row
            || own_rows
            || !self.modal_record_rule(st)
            || self.has_row_trigger(st)
            || Self::shows_marked_view(st)
            || self.view_changed_by_action(st)
        {
            return Ok(false);
        }
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        let card = !self.has_own_repeater(st);
        let measured = match page_type {
            "" | "listplus" => true,
            "card" | "document" => card,
            _ => !card,
        };
        if !measured {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let stored = self.stored_row(&rec)?.is_some();
        let view = self.view_at_close(st, &rec);
        view.borrow_mut().position = None;
        let saved = st.borrow().save_record_called && !st.borrow().refresh.asked();
        match self.settled_row(&view)? {
            SettledRow::InView => return Ok(false),
            SettledRow::Moved(_) if !stored || (saved && !card) => return Ok(false),
            SettledRow::Moved(fields) => {
                rec.borrow_mut().fields = fields;
                st.borrow_mut().window.clear();
                self.arrive(st)?;
            }
            SettledRow::NoRow if card => self.card_closes_itself(st)?,
            SettledRow::NoRow => {
                let blank = match (saved, self.line_to_type_in(st, page_type)?) {
                    (true, None) => return Ok(false),
                    (true, Some(typable)) => Some(self.blank_in_view(&view, typable)),
                    _ => None,
                };
                self.show_no_row(st, &rec);
                if let Some(blank) = blank {
                    rec.borrow_mut().fields = blank;
                }
                st.borrow_mut().refresh.cancel();
            }
        }
        assume(Assumption::ModalBuiltinOkCancelShapes);
        Ok(true)
    }

    /// The close of a Card whose row an action deleted, or whose view it left empty. The caller of a modal Card gets what a Cancel
    /// hands back there, or the row the Card moved to, and the action of a page that closes itself.
    pub(super) fn card_closes_itself(&mut self, st: &St) -> Result<(), Signal> {
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
        if parts
            .iter()
            .any(|c| self.declares(c, "onclosepage") || self.declares(c, "onqueryclosepage"))
        {
            return unsupported("a card closed by a deleted row whose parts declare close triggers (not pinned)");
        }
        let engine = self.engine();
        let measured = self.modal_record_rule(st)
            && !st.borrow().statement_run
            && Self::reads_one_record(engine.object_facts[st.borrow().object as usize].page_type_lower());
        let mut left = None;
        if measured && !self.page_view_has_rows(st) {
            let row = self.page_rec(st).borrow().fields.clone();
            left = Some(self.record_after_close(st, "LookupCancel", true)?.map_or(row, |(fields, _)| fields));
        }
        self.card_query_close_before_forced_close(st)?;
        self.page_trigger(st, "onclosepage", vec![])?;
        if measured {
            let shown = self.page_rec(st).borrow().fields.clone();
            let used = Self::static_run_modal(&st.borrow());
            let action = self.close_action(st, "Close");
            let mut s = st.borrow_mut();
            if let Some(fields) = left.or_else(|| used.then(|| shown.clone())) {
                s.selection_assumed = used || !Self::same_stored_images(&shown, &fields);
                s.selection = Some(fields.into_vec());
            }
            s.result = Some(action);
        }
        self.mark_closed(st);
        // The close is left as the last error, code PageCloseRequest with no text; Invoke itself returns (corpus master
        // 97c29f86, corpus:"LT Y17 SR Tests"/PgSave_ActionDeletesEditedRow_Card `invoke|code`).
        self.last_error = al_builtins::native::AlError {
            message: String::new(),
            code: "PageCloseRequest".into(),
            ..Default::default()
        };
        Ok(())
    }
}
