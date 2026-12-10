//! A page whose open cannot tell which row it opens on (al-runner issue 10012): the open goes on, and the refusal waits for
//! the first call that can observe that row. The open sites that do not pin the row (`pages/open/page_open.rs`
//! `rec_moved_by_onopenpage`, `read_rec_in_its_key`, `open_on_rec_moved_by_onopenpage`, `pages/open/temp_list_key.rs`) call `leave_opening_row_unmeasured` with the refusal they raised before, and open on the
//! first row of the view, which nothing reads while the mark stands. A Rec on a start no stored row matches (a request page,
//! a Card or List in a key outside a modal run, a flat temporary Worksheet) goes the same way through
//! `leave_opening_row_without_stored_row` and the assumption `opening-row-no-stored-row` (corpus PR 1902): only First and Last
//! may leave that mark. Every other such start keeps its refusal at the open.
//!
//! What observes the opening row, each refused with that reason (`refuse_unmeasured_opening_row`):
//! - page code: every routine of the page or of a part of it run by the test client (`Session::page_call`: triggers,
//!   property expressions, actions), a procedure called on the page variable, directly or through an interface
//!   (`Session::call_site` in `interp.rs`), and a subscriber of a page event (`Session::page_event`; OnOpenPageEvent is
//!   raised before the open chooses its row, events/ClEventLeads.al:530, so its subscriber reads the Rec OnOpenPage left);
//!   a page whose row triggers or row events would run at the open refuses there, as before;
//! - every TestPage, TestPart, TestRequestPage, TestField and Page variable call on it or on a part of it
//!   (`opening_row_call`), but First, Last, GoToKey and GoToRecord on the page itself when it shows no part: their row does
//!   not depend on the row they start from, and when they answer true the mark ends; a false answer or an error keeps it
//!   (a start without a stored row: First and Last only);
//! - its close (`close_with`): OnQueryClosePage and OnClosePage read Rec, and the record goes back to the caller and to
//!   the page variable; the close after its page handler raised an error (`close_modal_after_handler_error`: BC runs the close triggers and subscribers there on the row the page opened on, the runner does not);
//! - a TestPage a test leaves open at its end (`test_end.rs`): nothing reads its row, but no corpus case tells that a page
//!   without a close trigger stays unobserved there, so it keeps main's refusal;
//! - any read after a close: the mark outlives the close until the next open.
//!
//! Entry points: `leave_opening_row_unmeasured`, `opening_row_call`, `refuse_unmeasured_opening_row`. State:
//! `PageState::opening_row` (`pages/state/opening_row.rs`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageOp, PageRecv};

/// The page triggers that run on the row the page opens on.
const ROW_TRIGGERS: [&str; 4] = [
    "onfindrecord",
    "onnextrecord",
    "onaftergetrecord",
    "onaftergetcurrrecord",
];
/// The page events raised on the row the page opens on.
const ROW_EVENTS: [&str; 2] = ["onaftergetrecordevent", "onaftergetcurrrecordevent"];

impl Session {
    /// The open of `st` cannot tell which row it opens on; `why` is the refusal it raised before. A page whose row triggers
    /// (its own or an extension's) or row event subscribers run at the open observes the row there: refused now. So is a Rec
    /// that is not a stored row (its primary key no row has, or values its row does not hold) unless the caller serves it
    /// (`leave_opening_row_of_a_modal_list`). Otherwise the page records `why` and the caller opens it on the first row of its
    /// view.
    pub(super) fn leave_opening_row_unmeasured(&mut self, st: &St, why: &str) -> Result<(), Signal> {
        self.refuse_row_observed_at_open(st, why)?;
        if !self.rec_is_its_stored_row(st)? {
            return unsupported(why.to_string());
        }
        st.borrow_mut().opening_row.left_unmeasured(why.to_string());
        Ok(())
    }

    /// A List run modally outside lookup mode, over a database or temporary source, in a key other than the primary key: a Rec
    /// that is a stored row leaves it as `leave_opening_row_unmeasured` does, any other Rec goes through
    /// `opening-row-no-stored-row` (corpus PR 1902 ListDbKey_Modal_*, ListTempKey_Modal_*: First and Last only).
    pub(super) fn leave_opening_row_of_a_modal_list(&mut self, st: &St, why: &str) -> Result<(), Signal> {
        if self.rec_is_its_stored_row(st)? {
            self.leave_opening_row_unmeasured(st, why)
        } else if self.page_rec(st).borrow().filters.is_empty() {
            self.leave_opening_row_without_stored_row(st, why)
        } else {
            unsupported(why.to_string())
        }
    }

    /// The Rec of `st` holds the values of the row its primary key names.
    fn rec_is_its_stored_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        Ok(self
            .stored_row(&rec)?
            .is_some_and(|row| Self::same_values(&row, &rec.borrow().fields)))
    }

    /// The same for a Rec with no stored row, served through `opening-row-no-stored-row` (corpus PR 1902): the page opens on
    /// the first row of its view and only First and Last may leave it. A page with a part or a hidden part keeps `why`. The
    /// assumption is marked when such a move answers true (`opening_row_call`): a test that refuses at a read is not flagged.
    pub(super) fn leave_opening_row_without_stored_row(&mut self, st: &St, why: &str) -> Result<(), Signal> {
        if !Self::without_parts(st) {
            return unsupported(why.to_string());
        }
        self.refuse_row_observed_at_open(st, why)?;
        st.borrow_mut().opening_row.left_without_stored_row(why.to_string());
        Ok(())
    }

    /// A page whose row triggers (its own or an extension's) or row event subscribers run at the open observes the row there.
    fn refuse_row_observed_at_open(&self, st: &St, why: &str) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        if ROW_TRIGGERS.iter().any(|t| self.declares_or_ext_declares(st, t))
            || ROW_EVENTS.iter().any(|e| engine.events.is_subscribed(object, e))
        {
            return unsupported(why.to_string());
        }
        Ok(())
    }

    /// The reason the row `st`, or the page it is a part of, opened on is not pinned, until the page opens again or a move
    /// leaves it. A close, also the close after a handler error, does not end it: Rec still holds the guessed first row.
    fn unmeasured_opening_row(st: &St) -> Option<String> {
        let mut page = Some(st.clone());
        while let Some(p) = page {
            let s = p.borrow();
            if let Some(why) = s.opening_row.unmeasured() {
                return Some(why.to_string());
            }
            page = s.host.as_ref().and_then(|(h, _)| h.upgrade());
        }
        None
    }

    /// Refuses a read of the row `st` (or the page it is a part of) opened on while that row is not pinned.
    pub(crate) fn refuse_unmeasured_opening_row(&self, st: &St) -> Result<(), Signal> {
        match Self::unmeasured_opening_row(st) {
            Some(why) => unsupported(why),
            None => Ok(()),
        }
    }

    /// A TestPage, TestPart, TestRequestPage, TestField or Page variable call `f` on a page whose opening row is not pinned:
    /// refused, but a First, Last, GoToKey or GoToRecord on that page itself, which runs and ends the mark when it answers true.
    /// `page` is the page of the receiver (`opening_row_page`), held weakly: the call must not see one more reference to it.
    pub(super) fn opening_row_call(
        &mut self,
        method: PageOp,
        page: Option<std::rc::Weak<RefCell<PageState>>>,
        f: impl FnOnce(&mut Self) -> Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let leaves = method.recv() == PageRecv::TestPage;
        // The upgraded page is dropped before `f` runs.
        let taken = match page.as_ref().and_then(std::rc::Weak::upgrade) {
            None => None,
            Some(st) => match Self::unmeasured_opening_row(&st) {
                None => None,
                Some(why) => match (leaves && Self::without_parts(&st))
                    .then(|| st.borrow_mut().opening_row.move_started(method.method()))
                    .flatten()
                {
                    Some(taken) => Some(taken),
                    None => return unsupported(why),
                },
            },
        };
        let Some(taken) = taken else {
            return f(self);
        };
        let r = f(self);
        if matches!(r, Ok(Value::Boolean(true))) {
            if taken.without_stored_row() {
                assume(Assumption::OpeningRowNoStoredRow);
            }
        } else if let Some(st) = page.as_ref().and_then(std::rc::Weak::upgrade) {
            st.borrow_mut().opening_row.restore(taken);
        }
        r
    }

    /// `st` shows no part, shown or hidden. A move from the first row onto the first row stays on its row, from another row it
    /// leaves it, and the parts refresh in another way for the two (`Sync::Stayed`, `Sync::Move` in `parts.rs`): which one BC
    /// takes from the row it opened on is not measured, so a page with parts keeps the refusal.
    fn without_parts(st: &St) -> bool {
        let s = st.borrow();
        s.parts.is_empty() && s.hidden_parts.is_empty()
    }

    /// The page a TestPage, TestPart, TestRequestPage, Page variable or TestField receiver stands for.
    pub(super) fn opening_row_page(recv: Option<&Value>) -> Option<std::rc::Weak<RefCell<PageState>>> {
        match recv {
            Some(Value::TestPage(st)) => Some(Rc::downgrade(st_of(st))),
            Some(Value::TestControl(c)) => Some(Rc::downgrade(&control_of(c).page)),
            _ => None,
        }
    }
}
