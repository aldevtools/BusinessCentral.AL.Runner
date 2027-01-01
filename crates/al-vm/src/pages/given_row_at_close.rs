//! The row a Card closes on when the test moved it off the record `SetRecord` gave it and the row it then showed is deleted:
//! the page reads the record it was given by its key again. Entry points: `given_row_rule` (which row, or that the shape is
//! not measured) and `read_given_row` (by `card_closes_itself`, after `rec_after_forced_close`).
//! Cells: corpus-pr3203:"LT GPK Tests" SR_* and g2/g3 of R_*, C_*, X_*, Q_*, QL_*, N_*.

use super::forced_close_events::GoneRowRule;
use super::pinned_shape::TestCall;
use super::state::{ActionRoute, ModalRun};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

/// The test moved the page to its row by `GoToKey` and then invoked the action, and did nothing else on the page or its parts.
fn went_to_row_and_invoked(s: &PageState) -> bool {
    let [moves @ .., invoke] = &s.tree_calls[..] else {
        return false;
    };
    !s.tree_calls_unknown
        && !moves.is_empty()
        && moves
            .iter()
            .all(|c| c.part.is_none() && c.call == TestCall::Page(PageMethod::GoToKey) && !c.no && !c.failed)
        && invoke.part.is_none()
        && invoke.call == TestCall::Other(PageMethod::Invoke)
}

impl Session {
    /// The rule for the close of page `st` (`rule`: what `gone_row_rule` says for a page that stands where it opened), and the
    /// stored row of the record the page was given when it closes on that one. A page that was given a record and moved off it
    /// in a way no cell has gets the answer before the rule.
    pub(super) fn given_row_rule(&mut self, st: &St, rule: GoneRowRule) -> Result<(GoneRowRule, Option<Rec>), Signal> {
        let (given, given_otherwise) = {
            let s = st.borrow();
            let moved = s
                .tree_call_set
                .page_any(|c| !matches!(c, TestCall::Read | TestCall::Other(PageMethod::Invoke)));
            if rule == GoneRowRule::Before || !moved {
                return Ok((rule, None));
            }
            let otherwise =
                s.trapped_set_record.is_some() || s.static_run_record || s.static_run_record_only || s.lookup;
            (s.set_record.clone(), otherwise)
        };
        if given_otherwise {
            return Ok((GoneRowRule::Before, None));
        }
        let Some(given) = given else {
            return Ok((rule, None));
        };
        let rec = self.page_rec(st);
        let opened_on = self.row_key(&given)?;
        if Self::same_values(&opened_on, &self.row_key(&rec)?) {
            return Ok((rule, None));
        }
        if !self.given_row_served(st, &given, rule) {
            return Ok((GoneRowRule::Before, None));
        }
        // The view is the one the action left.
        let row = Rc::new(RefCell::new(rec.borrow().working_copy()));
        row.borrow_mut().fields = given.borrow().fields.clone();
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, &row, &mut [Value::Text("=".into())])?;
        let beside = match rule {
            GoneRowRule::MovesOn => self.neighbor_of_gone_row(&rec)?,
            _ => None,
        };
        if !matches!(found, Value::Boolean(true)) {
            return Ok((GoneRowRule::Before, None));
        }
        // A page that moves on to the given row itself reads it once, by the move (`did;r1;q` of cells 2.1.2, 2.2.1 and 3.3.2
        // of the standalone probe "Beside" of the entry).
        if let Some(beside) = beside
            && Self::same_values(&opened_on, &self.row_key(&beside)?)
        {
            return Ok((rule, None));
        }
        Ok((rule, Some(row)))
    }

    /// The pages the cells have: the `RunModal` of a Card variable given a plain stored record by `SetRecord` alone, no
    /// repeater; with a close event subscriber and no part, or with record triggers, over the database, and at most a ListPart.
    fn given_row_served(&self, st: &St, given: &Rec, rule: GoneRowRule) -> bool {
        let engine = self.engine();
        let page_type = |page: &St| engine.object_facts[page.borrow().object as usize].page_type_lower();
        let run = {
            let s = st.borrow();
            let given = given.borrow();
            s.modal
                && s.modal_run == ModalRun::Variable
                && !s.set_view
                && !given.temporary
                && given.filters.is_empty()
                && s.action_route != ActionRoute::OnActionOtherRow
                && went_to_row_and_invoked(&s)
        };
        let (no_part, list_part) = {
            let s = st.borrow();
            let no_part = s.parts.is_empty() && s.hidden_parts.is_empty();
            (
                no_part,
                matches!(&s.parts[..], [(_, part)] if page_type(part) == "listpart"),
            )
        };
        let heard = self.close_events_heard(st);
        let parts = no_part || !heard && list_part && self.kept_row_parts(st);
        let code = heard || rule == GoneRowRule::MovesOn && self.runs_record_triggers(st);
        run && page_type(st) == "card" && !self.has_own_repeater(st) && parts && code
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
