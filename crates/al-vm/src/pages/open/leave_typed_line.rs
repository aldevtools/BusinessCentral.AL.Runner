//! The test moves an edit host off the line its `New()` started, after a key was typed there and the parts ran their passes for
//! it (assumption `host-new-empty-part`; what the parts owe before: `owed_round.rs`).
//!
//! The move stores the host first, and that insert runs no part trigger. Then the parts follow the host to the row it lands on
//! as after any other move, and nothing is owed any more. A Document or ListPlus host lands by key order from the stored row.
//! Cells: corpus PR 3175, codeunit 97964. Its cases for a part with only OnFindRecord are not served (`owed_round_shape`).
//!
//! Entry points: `leave_typed_line` (by `pay_owed_rounds`, before the call) and `typed_line_left` (by `pageops.rs`, after it).
//! A part the call did not refill (the host found no row, stayed, or was not stored) is not measured.
use super::owed_round::{Unmeasured, refuse_unmeasured_call};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

impl Session {
    /// A call of the test that can move the host to another row.
    pub(super) fn moves_host(method: PageOp) -> bool {
        matches!(
            method.method(),
            PageMethod::First
                | PageMethod::Last
                | PageMethod::Next
                | PageMethod::Previous
                | PageMethod::GoToKey
                | PageMethod::GoToRecord
                | PageMethod::SetFilter
        )
    }

    /// Whether `host`, about to be moved, is in the measured state: opened for edit, a key typed, every part of `parts` ran its
    /// pass. GoToKey passes rows on the way, and a part's rounds for a passed row are only right on a Document host. First reads
    /// the line of a part that shows one once too few (cell Doc_FI_T_PA_L).
    pub(super) fn leaves_typed_line(&self, method: PageOp, host: &St, parts: &[(usize, St)]) -> bool {
        let measured_type = match method.method() {
            PageMethod::GoToKey => self.host_page_type(host) == "document",
            PageMethod::GoToRecord => false,
            _ => matches!(
                self.host_page_type(host),
                "document" | "listplus" | "list" | "worksheet"
            ),
        };
        let showed_line = parts.iter().any(|(_, c)| c.borrow().line_before_new.is_some());
        let h = host.borrow();
        measured_type
            && h.mode == PageMode::Edit
            && h.dirty
            && !(showed_line && method.method() == PageMethod::First)
            && parts
                .iter()
                .all(|(_, c)| matches!(c.borrow().owed_round, OwedRound::Ran(_) | OwedRound::RanInAction(_)))
    }

    pub(super) fn leave_typed_line(&mut self, host: &St, parts: &[(usize, St)]) {
        assume(Assumption::HostNewEmptyPart);
        self.pages.insert_keeps_parts = true;
        if !self.is_list(host) {
            // No client rows: Next does not go on below the row `New()` was called on (cell Doc_NX_T_PA_H1).
            host.borrow_mut().after_new = None;
        }
        for (_, part) in parts {
            let mut part = part.borrow_mut();
            part.line_before_new = None;
            if let Some(u) = part.owed_round.unmeasured() {
                part.owed_round = OwedRound::LeftBehind(u);
            }
        }
    }

    /// The end of test call `method` on page `st` or a control of it; `moved` is its result. An action of a part that such a
    /// move left empty is followed by one pass (cells Doc_*_T_PA).
    pub(in crate::pages) fn typed_line_left(
        &mut self,
        method: PageOp,
        st: &St,
        moved: &Result<Value, Signal>,
    ) -> Result<(), Signal> {
        self.pages.insert_keeps_parts = false;
        let empty_part = st.borrow().owed_round == OwedRound::Left && st.borrow().cursor != Cursor::Row;
        if let (true, PageOp::TestActionInvoke, Ok(_), Some((host, control))) =
            (empty_part, method, moved, Self::host_control_of(st))
        {
            assume(Assumption::HostNewEmptyPart);
            // The blank row the part stood on is xRec, not that row with the link value on it.
            let table = self.page_rec(st).borrow().table as usize;
            let blank = self.initial_fields(table).into_vec();
            self.set_xrec_fields(st, blank);
            return self.sync_part(&host, control, st);
        }
        for (control, part) in Self::parts_since_new(st) {
            let OwedRound::LeftBehind(u) = part.borrow().owed_round else {
                continue;
            };
            part.borrow_mut().owed_round = OwedRound::Nothing;
            let (open, stored) = (st.borrow().open, !st.borrow().draft);
            if moved.is_ok() && stored && !self.part_is_linked(st, &part) {
                continue;
            }
            match u {
                Unmeasured::Refused if !matches!(moved, Err(Signal::Unsupported(_))) => {
                    return refuse_unmeasured_call();
                }
                Unmeasured::GoesOn { .. } if open && stored => self.sync_part(st, control, &part)?,
                Unmeasured::GoesOn { .. } if open => part.borrow_mut().owed_round = OwedRound::Ran(u),
                _ => {}
            }
        }
        Ok(())
    }
}
