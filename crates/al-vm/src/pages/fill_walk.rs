//! The reads of a temporary Worksheet or List after an action that refilled its rows and left Rec on the first row of the view
//! (`reread_after_refill_by_action`, called by `action_invoke_body`), one rule for every set of the host's record triggers
//! (probe 8230, WorksheetLandingTriggers.al Cell_*_drop `fill`, 6 rows, and Cell_*_drop_r3, 3 rows; assumption
//! `testfilter-eq-text-open-edit`). With f, n, a, c = OnFindRecord, OnNextRecord, OnAfterGetRecord, OnAfterGetCurrRecord:
//! - start: AGR on Rec if a; then OnFindRecord(`=>`) if f (`=><` on a List opened for view);
//! - walk: AGR on the first row if a; for each next row OnNextRecord(1) if n, then AGR on it if a; at the end OnNextRecord(1)
//!   answering 0 if n;
//! - back: AGR on the first row if a, then OnNextRecord(-1) answering 0 if n;
//! - arrival, only with c: OnFindRecord(`=`) if f, AGR on the first row if a, OnAfterGetCurrRecord.
//!
//! The pinned shape (a and c, neither f nor n, the client standing on a row: RmTempRefill.al:323) reads the same way.

use super::*;
use crate::pages::WindowRow;
use super::shown::shown_tree;

impl Session {
    /// The shapes of `reread_after_refill_by_action` beside the pinned one: a Worksheet or a List over an unfiltered temporary
    /// source in its primary key, opened by the test and not a part, that held no row when the action ran (`held` none; an
    /// empty view, on its new-row line when opened for edit).
    pub(super) fn fill_walk_shape(&mut self, st: &St, held: Option<&[Value]>) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page_type = engine.object_facts[object].page_type.clone();
        drop(engine);
        held.is_none()
            && matches!(page_type, Some(al_ir::PageType::Worksheet | al_ir::PageType::List))
            && self.has_source(st)
            && self.is_list(st)
            && st.borrow().host.is_none()
            && st.borrow().open
            && st.borrow().window.is_empty()
            && st.borrow().cursor != Cursor::Row
            && self.temp_unfiltered_rec(st)
    }

    /// Notes the assumption `testfilter-eq-text-open-edit` for a landing or a walk the test can see: through one of the host's four
    /// record triggers or through a part. A page with neither reads nothing observable there, and its pass stays clean.
    pub(super) fn assume_landing_reads(&self, st: &St) {
        let seen = ["onfindrecord", "onnextrecord", "onaftergetrecord", "onaftergetcurrrecord"]
            .iter()
            .any(|t| self.declares(st, t))
            || shown_tree(st).len() > 1;
        if seen {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextOpenEdit);
        }
    }

    /// The reads above over `rows` (the view from its first row, up to a window, Rec on the first), then the client holds them.
    pub(super) fn read_view_from_first_row(&mut self, st: &St, rows: &[Vec<Value>]) -> Result<(), Signal> {
        st.borrow_mut().reread_at_close = false;
        let rec = self.page_rec(st);
        let before = self.xrec_before_move(st);
        let (f, n, a, c) = (
            self.declares(st, "onfindrecord"),
            self.declares(st, "onnextrecord"),
            self.declares(st, "onaftergetrecord"),
            self.declares(st, "onaftergetcurrrecord"),
        );
        if a {
            self.read_refilled_row(st, &rec, &rows[0])?;
        }
        if f {
            let list_view = st.borrow().mode == PageMode::View
                && self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::List);
            self.find_in_fill_walk(st, if list_view { "=><" } else { "=>" })?;
        }
        let mut held = vec![self.read_refilled_row(st, &rec, &rows[0])?];
        while self.nav_next(st, 1)? {
            let fields = rec.borrow().fields.to_vec();
            if held.len() >= rows.len() {
                break;
            }
            held.push(self.read_refilled_row(st, &rec, &fields)?);
        }
        if held.len() != rows.len() {
            return unsupported(
                "a page whose OnNextRecord does not walk the rows of its view from the first to the last after an action refilled it (not pinned)",
            );
        }
        rec.borrow_mut().fields = rows[0].clone().into();
        if a {
            self.read_refilled_row(st, &rec, &rows[0])?;
        }
        if n && self.nav_next(st, -1)? {
            return unsupported(
                "a page whose OnNextRecord moves up from the first row of its view after an action refilled it (not pinned)",
            );
        }
        rec.borrow_mut().fields = rows[0].clone().into();
        let mut shown = held[0].shown.clone();
        if c {
            if f {
                self.find_eq_before_current_record(st)?;
            }
            if a {
                shown = self.read_refilled_row(st, &rec, &rows[0])?.shown;
            }
        }
        self.settle_after_walk(st, held, 0, shown, true);
        {
            // The client held no row when the action ran: it stands on the first row now, not on a new-row line.
            let mut s = st.borrow_mut();
            s.draft = false;
            s.dirty = false;
            s.blank_on_open = false;
        }
        if c {
            self.current_record_trigger(st, before)?;
        }
        Ok(())
    }

    /// OnFindRecord(`which`) of the page, which answers true for the row Rec stands on.
    fn find_in_fill_walk(&mut self, st: &St, which: &str) -> Result<(), Signal> {
        if !self.nav_find(st, which)? {
            return unsupported(
                "a page whose OnFindRecord does not find the first row of its view after an action refilled it (not pinned)",
            );
        }
        Ok(())
    }
}

impl Session {
    /// The client holds `held`, the rows it read, and shows `shown` on row `at`.
    pub(super) fn settle_after_walk(
        &mut self,
        st: &St,
        mut held: Vec<WindowRow>,
        at: usize,
        shown: Vec<Value>,
        whole: bool,
    ) {
        if let Some(w) = held.get_mut(at) {
            w.shown = shown;
        }
        let mut s = st.borrow_mut();
        s.window = held;
        s.window_from_start = true;
        s.window_eof = whole;
        s.window_whole = whole;
        s.view_read_to_end = false;
        s.window_read_up = false;
        s.window_top_unread = false;
        s.read_up_from_last = ReadUpFromLast::Off;
        s.opened_on_moved_rec = false;
        s.settled_first_row = false;
        s.refresh.cancel();
        s.cursor = Cursor::Row;
    }
}
