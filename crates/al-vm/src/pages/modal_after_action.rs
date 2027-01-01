//! A page `RunModal` runs reads its view again after an action: where the row it stood on left the view, a List or Worksheet moves
//! to the next row of the view (else the one before), or shows no row; a Card moves too, and closes itself when the view is empty or
//! its row was deleted. Entry points: `modal_page_left_its_row` (by `action_invoke_body`), `card_closes_itself` (also by
//! `settle_after_action`).

use super::empty_after_action::SettledRow;
use super::forced_close_events::{ForcedClose, GoneRowRule};
use super::state::ActionRoute;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::value_codec;

impl Session {
    /// Whether page `st` is of a shape the matrix `record-after-close` (corpus PR 2804) measured after an action that took its row out
    /// of the view: a List or Worksheet with a repeater, a Card or Document without one, a ListPlus or a page without PageType with
    /// or without one, that has no part, finds its rows by its view and runs no code per row.
    fn left_row_page(&self, st: &St) -> bool {
        let (page_type, no_parts) = {
            let s = st.borrow();
            let page_type = self.engine.object_facts[s.object as usize].page_type_lower();
            (page_type, s.parts.is_empty() && s.hidden_parts.is_empty())
        };
        let repeater = self.has_own_repeater(st);
        let type_measured = match page_type {
            "" | "listplus" => true,
            "card" | "document" => !repeater,
            "list" | "worksheet" => repeater,
            _ => false,
        };
        type_measured
            && no_parts
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && !self.runs_record_triggers(st)
    }

    /// Whether the rule for the row a modal page left by an action covers page `st` after the running action: a measured page
    /// whose filters and marks the action left alone. Every other one keeps `settle_after_action` and the close before the rule.
    fn left_row_rule(&self, st: &St) -> bool {
        self.left_row_page(st) && self.modal_record_rule(st) && self.view_left_alone(st)
    }

    /// Whether page `st` shows no marked view and the running action changed neither its filters nor its marks.
    fn view_left_alone(&self, st: &St) -> bool {
        !Self::shows_marked_view(st) && !self.view_changed_by_action(st)
    }

    /// Whether `Page.RunModal(Id, Rec)` as a value hands back the row its Card closed on, where `left_row_rule` does not cover the
    /// page because it has a part: the OnAction deleted the shown row of the database, left Rec on it, and the page closed on
    /// another row, with the parts of `kept_row_parts`. With a close event subscriber: a ListPart by
    /// corpus-pr3248:"GVR_Given Row Close"/CardWithListPart, a CardPart by corpus-pr3220:"GVR_Given Row Close"/CardWithCardPart.
    /// Without one: corpus-pr3248:"GVR_Given Row Close"/CardWithListPartWithoutSubscribers and
    /// corpus-pr3248:"GVR_Given Row Close"/CardWithCardPartWithoutSubscribers.
    /// A page that reads rows in triggers, or whose action changed the view, is not measured here and leaves the caller's record.
    fn hands_back_row_closed_on(&self, st: &St, rule: GoneRowRule) -> bool {
        let run = {
            let s = st.borrow();
            Self::static_run_modal(&s)
                && !s.statement_run
                && !s.parts.is_empty()
                && s.action_route == ActionRoute::OnAction
                && s.gone_closed_on_row
        };
        run && rule == GoneRowRule::MovesOn
            && self.modal_rule(st)
            && self.kept_row_parts(st)
            && !self.has_own_repeater(st)
            && !self.runs_record_triggers(st)
            && self.view_left_alone(st)
    }

    /// The running action called `CurrPage.SaveRecord()` and asked for no Update.
    fn saved_alone(st: &St) -> bool {
        let s = st.borrow();
        s.save_record_called && !s.refresh.asked()
    }

    /// Notes that the running action took the row of page `st` out of its view where no cell measures the record its caller gets
    /// then: `modal_record_rule` is off until the next open. Measured beside `left_row_page` is a StandardDialog without a repeater whose
    /// action saves what the handler typed (cells D_*_SetOutSave_* of the matrix).
    fn note_left_row_unmeasured(&mut self, st: &St) -> Result<(), Signal> {
        let dialog_measured = {
            let engine = self.engine();
            engine.object_facts[st.borrow().object as usize].page_type_lower() == "standarddialog"
                && !self.has_own_repeater(st)
                && Self::saved_alone(st)
        };
        if dialog_measured || self.left_row_page(st) || !self.modal_record_rule(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let view = self.view_at_close(st, &rec);
        view.borrow_mut().position = None;
        let left = !matches!(self.settled_row(&view)?, SettledRow::InView);
        st.borrow_mut().left_row_unmeasured = left;
        Ok(())
    }

    /// After an action, whether modal page `st` left the row it stood on here, by `left_row_rule`. Any other page, and a deleted row
    /// with rows left beside it, goes on to `settle_after_action`. A page without a repeater does as the Card.
    ///
    /// `CurrPage.SaveRecord()` without an Update leaves a List or Worksheet on its row while the view has another one.
    pub(super) fn modal_page_left_its_row(&mut self, st: &St) -> Result<bool, Signal> {
        let on_row = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft
        };
        if !on_row {
            return Ok(false);
        }
        if !self.left_row_rule(st) {
            self.note_left_row_unmeasured(st)?;
            return Ok(false);
        }
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        let card = !self.has_own_repeater(st);
        let rec = self.page_rec(st);
        let stored = self.stored_row(&rec)?;
        // The page stayed on the stored row and read it again; a deleted one it left by `settle_after_action`.
        let before = match &stored {
            Some(row) => EarlierRecord::Row(self.with_page_flowfields(st, &rec, row.clone().into())?.into_vec()),
            None => EarlierRecord::Unknown,
        };
        let stored = stored.is_some();
        let view = self.view_at_close(st, &rec);
        view.borrow_mut().position = None;
        let saved = Self::saved_alone(st);
        match self.settled_row(&view)? {
            SettledRow::InView => return Ok(false),
            SettledRow::Moved(_) if !stored || (saved && !card) => return Ok(false),
            SettledRow::Moved(fields) => {
                rec.borrow_mut().fields = fields;
                st.borrow_mut().window.clear();
                self.arrive(st)?;
            }
            SettledRow::NoRow if card => {
                st.borrow_mut().row_before_action = stored.then(|| before.clone());
                self.card_closes_itself(st)?;
            }
            SettledRow::NoRow => {
                // The page answers after an action the rule before the assumption refused.
                if !stored && self.gone_only_row_refused(st)? {
                    assume(Assumption::ModalBuiltinOkCancelShapes);
                }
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
        // A Card whose row was deleted closed itself before the rule too.
        st.borrow_mut().row_before_action = (stored || !card).then_some(before);
        Ok(true)
    }

    /// The test calls `method` on page `st`, on its control `target`: the read an earlier action left pending, then the
    /// assumption where the call shows that the page is off the row an earlier action found it on. It does not show it where:
    ///
    /// - a control reads a field both rows hold the same value of;
    /// - Cancel or Close is offered or missing whatever row the page shows, and so is OK outside a lookup, where the page shows a
    ///   row, and where a lookup without one was refused nowhere (`lookup_ok_on_no_row`). `note_left_record` marks the record.
    pub(super) fn client_call_after_action(
        &mut self,
        st: &St,
        method: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        self.pending_add_in_reread(st, method)?;
        let Some(before) = st.borrow().row_before_action.clone() else {
            return Ok(());
        };
        let (open, on_row, ok_was_refused) = {
            let s = st.borrow();
            let refused = s.lookup && s.lookup_kind == LookupKind::StaticRunModal;
            (s.open, s.cursor == Cursor::Row, refused)
        };
        let ok_as_before = || match st.borrow().lookup_kind {
            LookupKind::Relation => !on_row,
            _ => on_row || !ok_was_refused,
        };
        let as_before = match (target, &before) {
            (None, _) if matches!(method, PageMethod::Cancel | PageMethod::Close) => true,
            (None, _) if method == PageMethod::OK => ok_as_before(),
            (Some(ControlTarget::BuiltIn(name)), _) if method == PageMethod::Invoke => match name.as_str() {
                "Cancel" => true,
                "OK" => ok_as_before(),
                _ => false,
            },
            (Some(ControlTarget::Control(idx)), EarlierRecord::Row(row)) if on_row && method == PageMethod::Value => {
                let rec = self.page_rec(st);
                let shown = rec.borrow();
                match page_of(&self.engine(), st).controls[*idx].binding {
                    ir::Binding::Field(pos) => value_codec::same_stored(&row[pos], &shown.fields[pos]),
                    _ => false,
                }
            }
            _ => false,
        };
        if !(open && as_before) {
            assume(Assumption::ModalBuiltinOkCancelShapes);
        }
        Ok(())
    }

    /// A use of closed page `st` through its variable that can read the row an action left it on.
    pub(super) fn note_left_row_read(&self, st: &St) {
        if st.borrow().row_before_action.is_some() && !st.borrow().open {
            assume(Assumption::ModalBuiltinOkCancelShapes);
        }
    }

    /// The close of a Card whose row an action deleted, or whose view it left empty. The caller of a modal Card gets what a Cancel
    /// hands back there, or the row the Card moved to, and the action of a page that closes itself, where `left_row_rule` covers it.
    pub(super) fn card_closes_itself(&mut self, st: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        let one_record = Self::reads_one_record(page_type) && self.left_row_rule(st);
        let mut left = None;
        let mut closes_on = None;
        let rec = self.page_rec(st);
        let stored = self.stored_row(&rec)?;
        let still_stored = stored.is_some();
        let rule = self.gone_row_rule(st, still_stored);
        let (rule, given) = self.given_row_rule(st, rule)?;
        let keeps_row = rule == GoneRowRule::KeepsRow;
        // `Page.RunModal(Id, Rec)` as a statement hands nothing back; its page reads the record by its key all the same. A modal
        // page that keeps the deleted row hands it back, also one over a temporary table (cells M_BT_*, G_NT_*, L_CT_*).
        let measured = (one_record || keeps_row && st.borrow().modal) && !st.borrow().statement_run;
        if keeps_row {
            left = measured.then(|| given.as_ref().unwrap_or(&rec).borrow().fields.clone());
        } else if given.is_none() && one_record && !self.page_view_has_rows(st) {
            let own_record = std::mem::take(&mut st.borrow_mut().own_set_record);
            let typable = self.line_to_type_in(st, page_type)?;
            closes_on = match stored.filter(|_| self.reads_by_key(st, page_type, typable)) {
                _ if matches!(own_record, OwnSetRecord::BeforeClose) => {
                    still_stored.then(|| rec.borrow().fields.clone())
                }
                Some(stored) => Some(self.with_page_flowfields(st, &rec, stored.into())?),
                None => typable.map(|typable| self.blank_in_view(&self.view_at_close(st, &rec), typable)),
            };
            left = measured.then(|| closes_on.clone().unwrap_or_else(|| rec.borrow().fields.clone()));
        }
        // Before the rule a Card whose row was deleted closed on a blank record when its view was empty.
        let table = rec.borrow().table as usize;
        let blank = self.initial_fields(table);
        let not_blank = closes_on
            .as_ref()
            .is_some_and(|fields| !Self::same_stored_images(&blank, fields));
        match closes_on {
            // The close triggers see the record the caller gets (matrix `record-after-close`, codeunits CQ).
            Some(fields) => rec.borrow_mut().fields = fields,
            None => self.rec_after_forced_close(st, rule)?,
        }
        if let Some(given) = &given {
            self.read_given_row(st, given)?;
        }
        // Before the rule a Card whose row is still stored stayed open, so its close code ran when the handler had ended.
        if (still_stored || not_blank) && self.runs_close_code(st) {
            assume(Assumption::ModalBuiltinOkCancelShapes);
        }
        let raised = match self.run_forced_close_code(st, rule)? {
            ForcedClose::Stays => return Ok(()),
            ForcedClose::Closes => None,
            ForcedClose::Raised(error) => {
                // The error ends the action: no read follows that would use the mark.
                st.borrow_mut().gone_closed_on_row = false;
                Some(error)
            }
        };
        let by_part = !measured && self.hands_back_row_closed_on(st, rule);
        // A page without a subscriber raises no event, so the hand-back carries the id itself.
        if by_part {
            assume(Assumption::ForcedCloseEvents);
        }
        if measured || by_part {
            let shown = rec.borrow().fields.clone();
            let used = Self::static_run_modal(&st.borrow());
            let action = self.close_action(st, "Close");
            // Before the rule the caller of a Card whose row was deleted got Cancel outside a lookup too.
            if !still_stored && action == "OK" && self.action_seen(st) {
                assume(Assumption::ModalBuiltinOkCancelShapes);
            }
            let mut s = st.borrow_mut();
            if let Some(fields) = left.or_else(|| used.then(|| shown.clone())) {
                // A page that stayed open left the caller's record alone when its handler had ended.
                let earlier = match s.row_before_action.clone() {
                    _ if used => EarlierRecord::Callers,
                    Some(row) => row,
                    None => EarlierRecord::Row(blank.into_vec()),
                };
                let moved = not_blank || !Self::same_stored_images(&shown, &fields);
                let assumed = used || s.row_before_action.is_some() || moved;
                s.selection_assumed = assumed.then_some(earlier);
                s.selection = Some(fields.into_vec());
            }
            s.result = Some(action);
        } else if self.answers_after_moving_on(st, rule) {
            let action = self.close_action(st, "Close");
            if self.action_seen(st) {
                assume(Assumption::ForcedCloseEvents);
            }
            st.borrow_mut().result = Some(action);
        }
        self.mark_closed(st);
        self.note_page_close_request();
        raised.map_or(Ok(()), Err)
    }
}
