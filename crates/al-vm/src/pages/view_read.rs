//! The reads of a view by a host: after an action that refilled the rows of a temporary Worksheet or List and left Rec on the first
//! row (`reread_after_refill_by_action`, called by `action_invoke_body`), and after a filter text that sets no filter or a real filter
//! on a Worksheet with OnFindRecord and OnNextRecord (`filter_changed`, `land_from_view_start`): one rule for every set of the
//! host's record triggers (probe 8230, WorksheetLandingTriggers.al Cell_*_drop `fill`, 6 rows, and Cell_*_drop_r3, 3 rows;
//! assumption `testfilter-eq-text-open-edit`). Phase 1 of the redesign: hosts without a shown part (`host_shows_part`); a host with
//! one keeps main's answer until the part cells are measured. With f, n, a, c = OnFindRecord, OnNextRecord, OnAfterGetRecord,
//! OnAfterGetCurrRecord:
//! - start: AGR on Rec if a; then OnFindRecord(`=>`) if f (`=><` on a List opened for view);
//! - walk: AGR on the first row if a; for each next row OnNextRecord(1) if n, then AGR on it if a; at the end OnNextRecord(1)
//!   answering 0 if n;
//! - back: AGR on the first row if a, then OnNextRecord(-1) answering 0 if n;
//! - arrival, only with c: OnFindRecord(`=`) if f, AGR on the first row if a, OnAfterGetCurrRecord.
//!
//! The pinned shape (a and c, neither f nor n, the client standing on a row: RmTempRefill.al:323) reads the same way.
//! Not built yet (redesign section 3): the field `at` (the row the server record stands on) that would replace the flags
//! `landed_from_view_start` and `landing_holds_view`.

use super::shown::shown_tree;
use super::*;
use crate::pages::WindowRow;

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
            && !self.host_shows_part(st)
            && matches!(page_type, Some(al_ir::PageType::Worksheet | al_ir::PageType::List))
            && self.has_source(st)
            && self.is_list(st)
            && st.borrow().host.is_none()
            && st.borrow().open
            && st.borrow().window.is_empty()
            && st.borrow().cursor != Cursor::Row
            && self.temp_unfiltered_rec(st)
    }

    /// Whether the page shows a part (a visible one at any depth, or one hidden by a `Visible` that is no literal). The reads of a landing or a fill walk are measured on hosts
    /// without one (phase 1 of the redesign, WorksheetLandingTriggers.al); on a host with one, main's answer stays until the part
    /// cells are measured (phase 3).
    pub(super) fn host_shows_part(&self, st: &St) -> bool {
        if shown_tree(st).len() > 1 {
            return true;
        }
        // A part hidden by a `Visible` that is no literal can show later: it counts as shown. One hidden by `Visible = false`
        // reads no row (WorksheetLandingParts.al Cell_hsW_*: the host's lines only).
        let engine = self.engine();
        let page = page_of(&engine, st);
        let hidden = st.borrow().hidden_parts.iter().map(|(i, _)| *i).collect::<Vec<_>>();
        hidden
            .iter()
            .any(|i| !matches!(page.controls[*i].prop("visible"), Some(al_ir::PropVal::Lit(_))))
    }

    /// Whether the landing after a dropped filter text is measured on this host: no shown part (`host_shows_part`), and not a
    /// Worksheet over a database table opened for edit. The cells of that shape are pairs of an Edit and a View run; the View
    /// run's new-row line and blank record are not built (R-NEWROW and R-BLANK of the redesign, phase 2: WorksheetLandingTriggers.al
    /// Cell_Df____drop `ids`, WorksheetEnumSizes.al Cell_WD_F4_f_second_plain `s2` fail on head), and main refused the Edit run.
    /// A Worksheet opened for view over a database table keeps the corpus-pinned drops (WorksheetEnumEqFilter.al PhysWorksheet_Texts).
    pub(super) fn landing_measured(&self, st: &St) -> bool {
        let database_edit =
            self.is_worksheet(st) && st.borrow().test_open_edit() && !self.page_rec(st).borrow().temporary;
        !self.host_shows_part(st) && !database_edit
    }

    /// Whether a real filter reads like a landing: a Worksheet the test opened, without a shown part, whose host declares
    /// OnFindRecord and OnNextRecord (the sets measured: Wfn___ and Wfnac). The sets with OnFindRecord and no OnNextRecord, and
    /// the Lists, keep main's `=><`.
    pub(super) fn real_filter_lands(&self, st: &St) -> bool {
        self.is_worksheet(st)
            && st.borrow().host.is_none()
            && self.declares(st, "onfindrecord")
            && self.declares(st, "onnextrecord")
            && !self.host_shows_part(st)
    }

    /// Notes the assumption `testfilter-eq-text-open-edit` for a landing or a walk the test can see: through one of the host's four
    /// record triggers. A page with none reads nothing observable there, and its pass stays clean.
    pub(super) fn assume_landing_reads(&self, st: &St) {
        let seen = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ]
        .iter()
        .any(|t| self.declares(st, t));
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
