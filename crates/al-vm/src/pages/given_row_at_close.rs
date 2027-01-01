//! The row a Card or Document closes on when it was given a record and the row it then showed, another one, is deleted: the
//! page reads the record it was given by its key again. Entry points: `note_given_record` (at the open), `given_row_rule`
//! (which row) and `read_given_row` (by `card_closes_itself`, after `rec_after_forced_close`).
//! Cells: corpus-pr3203:"LT GPK Tests" SR_* and g2/g3 of R_*, C_*, X_*, Q_*, QL_*, N_*, and the 612 cells of the standalone
//! probe "Given" of the entry. What the test called on the page before is no fact there.

use super::forced_close_events::GoneRowRule;
use super::state::{ActionRoute, ModalRun};
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Page `st` opens on `record`. One that is blank in every field counts as no given record, also when such a row is stored
    /// (corpus-pr3220:"GVR_Given Row Close"/BlankGivenRowStored). SetTableView alone, RunPageLink, RunPageView and a relation
    /// lookup hand a blank one beside their view (corpus-pr3199:"EVT GoneOpen Tests" ListActionRunPageLink_*).
    pub(super) fn note_given_record(&mut self, st: &St, record: Option<&Rec>) {
        let fields = record.map(|r| (r.borrow().table as usize, r.borrow().fields.clone()));
        let given = fields.filter(|(table, fields)| !Self::same_stored_images(fields, &self.initial_fields(*table)));
        st.borrow_mut().given_record = given.map(|(_, fields)| fields);
    }

    /// The rule for the close of page `st` (`rule`: what `gone_row_rule` says for a page that was given no record), and the
    /// row it was given when it closes on that one: a row of its source that is still stored, whatever the view, and not the
    /// row the page stands on.
    pub(super) fn given_row_rule(&mut self, st: &St, rule: GoneRowRule) -> Result<(GoneRowRule, Option<Rec>), Signal> {
        let given = st.borrow().given_record.clone();
        let Some(given) = given.filter(|_| rule != GoneRowRule::Before) else {
            return Ok((rule, None));
        };
        let rec = self.page_rec(st);
        let row = Rc::new(RefCell::new(rec.borrow().working_copy()));
        row.borrow_mut().fields = given;
        let key = self.row_key(&row)?;
        if Self::same_values(&key, &self.row_key(&rec)?) {
            return Ok((rule, None));
        }
        if !self.given_row_measured(st) {
            return Ok((GoneRowRule::Before, None));
        }
        let Some(stored) = self.stored_row(&row)? else {
            return Ok((rule, None));
        };
        // A page that moves on to the given row itself reads it once, by the move (`did;r1;q` of cells 2.1.2, 2.2.1 and 3.3.2
        // of the standalone probe "Beside" of the entry).
        if rule == GoneRowRule::MovesOn
            && let Some(beside) = self.neighbor_of_gone_row(&rec)?
            && Self::same_values(&key, &self.row_key(&beside)?)
        {
            return Ok((rule, None));
        }
        row.borrow_mut().fields = stored.into();
        Ok((rule, Some(row)))
    }

    /// The pages the cells have: run by AL code with a record (not by a RunObject action, a list's card or a relation lookup),
    /// without a repeater, with the parts of `kept_row_parts`, closed by an action that left Rec on the shown row.
    fn given_row_measured(&self, st: &St) -> bool {
        let run = {
            let s = st.borrow();
            let by_code = s.modal_run != ModalRun::Other || s.page_run.is_some() || s.trapped_run.is_some();
            by_code && s.action_route != ActionRoute::OnActionOtherRow
        };
        run && !self.has_own_repeater(st) && self.kept_row_parts(st)
    }

    /// The page reads the record it was given: Rec is that stored row, and OnAfterGetRecord runs for it (`r1` of cell
    /// SR_D_none 1.3, after the `r4` of the row it moved on to; only `r1` where it kept the row, SR_T_none and SR_D_r_none).
    /// No read of the row follows the close.
    pub(super) fn read_given_row(&mut self, st: &St, row: &Rec) -> Result<(), Signal> {
        assume(Assumption::ForcedCloseEvents);
        *self.page_rec(st).borrow_mut() = row.borrow().working_copy();
        st.borrow_mut().gone_closed_on_row = true;
        self.populate_current(st)
    }
}
