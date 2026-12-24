//! The rows a list shows after a page action turned MarkedOnly on (al-runner issue 10550), and what it reads for them: the
//! refresh after the action, and the read of the row the client shows before a server call when the server read another row
//! last. Entry points: `Session::refresh_marked_only_action`, `Session::sync_marked_row`. State: `PageState::marked_action`
//! (`state/marked_action.rs`); the rows held are `PageState::window`.
//!
//! Measured by the 198 cells of corpus PR 2634 (BC 28.5): a list with OnAfterGetRecord, opened or in a lookup, 1, 2, 19, 20, 21
//! and 60 marked rows.

use super::empty_after_action::SettledRow;
use super::state::MarkedView;
use super::*;
use al_builtins::page_op::{PageMethod, PageOp};
use al_builtins::record_op::RecordOp;

impl Session {
    /// Whether the refresh after the action that runs now is this module's: a List with a repeater over its own stored rows, no
    /// part of another page, with OnAfterGetRecord and no OnAfterGetCurrRecord, whose action turned MarkedOnly on, or off
    /// again after such an action.
    fn marked_only_action_refresh(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let s = st.borrow();
        let turned = match rec.borrow().marked_only {
            true => !s.marked_action.on_before,
            false => s.marked_action.on_before && s.marked_action.had_view,
        };
        // `Page.Run` of a page variable (the caller then reads a variable without the view, which is not built), another route or
        // OpenNew keep the refusal.
        let route = (s.opened_by_test && !s.test_opened_new) || (s.modal && s.page_run.is_none());
        // A lookup in another key than the primary key: its open reads one row less here than BC.
        let open_reads_built = !(s.lookup && rec.borrow().key != 0);
        turned
            && route
            && open_reads_built
            && !s.marked_action.at_load_end
            && s.host.is_none()
            && !s.draft
            && (s.cursor == Cursor::Row || s.marked_action.had_view)
            && self.is_list_page(st)
            && self.is_list(st)
            && !self.declares_or_ext_declares(st, "onfindrecord")
            && !self.declares_or_ext_declares(st, "onnextrecord")
    }

    /// An action starts: what the refresh after it asks about the rows shown before it.
    pub(super) fn marked_only_action_starts(&mut self, st: &St, marked_only_before: bool) -> Result<(), Signal> {
        let at_load_end = self.has_source(st)
            && st.borrow().cursor == Cursor::Row
            && {
                let key = self.row_key(&self.page_rec(st))?;
                let s = st.borrow();
                let last = s.window.iter().next_back().is_some_and(|last| Self::same_key(&last.key, &key));
                last && !s.window.eof && is_a_load(s.window.len())
            };
        let mut s = st.borrow_mut();
        s.marked_action.at_load_end = at_load_end;
        s.marked_action.had_view = s.marked_action.view.is_some();
        s.marked_action.on_before = marked_only_before;
        s.marked_action.refreshed = false;
        Ok(())
    }

    /// The list shows the marked rows an action left (`MarkedAction::view`).
    pub(super) fn shows_marked_view(st: &St) -> bool {
        st.borrow().marked_action.view.is_some()
    }

    /// Whether TestPage call `method` is measured on such a list; any other one is refused. New on a page that shows no row and
    /// lets the user insert opens a new row, which is not built.
    pub(super) fn marked_view_call_measured(&self, st: &St, method: PageOp) -> Result<bool, Signal> {
        if method == PageOp::TestPageNew && st.borrow().cursor != Cursor::Row {
            return flag_denied(&self.engine(), st.borrow().object as usize, "InsertAllowed");
        }
        Ok(matches!(
            method,
            PageOp::TestFieldValue
                | PageOp::TestFieldSetValue
                | PageOp::TestActionInvoke
                | PageOp::TestPageOK
                | PageOp::TestPageCancel
                | PageOp::TestPageNew
                | PageOp::TestPageFirst
                | PageOp::TestPageNext
                | PageOp::TestPageLast
                | PageOp::TestPageGoToKey
                | PageOp::TestPageClose
        ))
    }

    /// The refresh after an action that turned MarkedOnly on or off: the server reads the row Rec stands on when the view holds
    /// it, else the first row after it, then the rows from there on, one load, that row again, and the rows before it, one load.
    /// With CurrPage.Update or without. False when the refresh is not this module's: nothing was read then.
    pub(super) fn refresh_marked_only_action(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.marked_only_action_refresh(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        // Rec is blank after a view without rows: no row was shown, so none is read before the load.
        let was_empty = st.borrow().cursor != Cursor::Row;
        match self.settled_row(&rec)? {
            SettledRow::NoRow => return self.refresh_empty_marked_view(st, &rec),
            _ if !self.declares_or_ext_declares(st, "onaftergetrecord")
                || self.declares_or_ext_declares(st, "onaftergetcurrrecord")
                || !self.settle_forward(&rec)? =>
            {
                return Ok(false);
            }
            _ => {}
        }
        {
            let mut s = st.borrow_mut();
            s.refresh.cancel();
            s.after_goto.take();
            s.rec_moved_other = false;
            s.marked_action.refreshed = true;
            s.marked_action.view = None;
            s.cursor = Cursor::Row;
            s.empty_after_action = false;
        }
        if !was_empty {
            self.populate_current(st)?;
        }
        // The read ran the page's OnAfterGetRecord, which can unmark the row or filter it out.
        if !self.settle_forward(&rec)? {
            st.borrow_mut().marked_action.unbuilt = true;
            return Ok(true);
        }
        if rec.borrow().key != 0 {
            self.populate_current(st)?;
        }
        let from = rec.borrow().fields.clone();
        let mut held = vec![self.read_row_held(st, &rec)?];
        let end_known = self.read_rows_held(st, &rec, 1, load_size() - 1, &mut held)?;
        rec.borrow_mut().fields = from.clone();
        if held.len() > 1 {
            held[0] = self.read_row_held(st, &rec)?;
        }
        let shown = held[0].shown.clone();
        rec.borrow_mut().fields = from;
        let mut before = Vec::new();
        let start_known = self.read_rows_held(st, &rec, -1, load_size(), &mut before)?;
        before.reverse();
        before.extend(held);
        rec.borrow_mut().fields = shown.into();
        let mut s = st.borrow_mut();
        s.cursor = Cursor::Row;
        s.window.set_rows(before);
        s.window.from_start = start_known;
        s.window.eof = end_known;
        s.window.whole = start_known && end_known;
        s.marked_action.unbuilt = false;
        s.marked_action.view = Some(MarkedView {
            start_known,
            end_known,
            end_reread_open: false,
        });
        Ok(true)
    }

    /// The action left the view without rows: the page shows no row and reads none; OnAfterGetCurrRecord runs once on the blank
    /// Rec. False for the two shapes that read a row of the old view (one more read of the row left on a temporary source of an
    /// editable page, the row after it in another key): which fact decides is not measured.
    fn refresh_empty_marked_view(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        if rec.borrow().key != 0 || (rec.borrow().temporary && !st.borrow().lookup && self.page_editable(st)) {
            return Ok(false);
        }
        self.show_no_row(st, rec);
        {
            let mut s = st.borrow_mut();
            s.refresh.cancel();
            s.after_goto.take();
            s.rec_moved_other = false;
            s.marked_action.refreshed = true;
            s.marked_action.unbuilt = false;
            s.marked_action.view = Some(MarkedView {
                start_known: true,
                end_known: true,
                end_reread_open: false,
            });
        }
        self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
        self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        Ok(true)
    }

    /// Puts Rec on the row the refresh starts from: the row it stands on when the view holds it, else the next row of the view.
    /// False when no row of the view follows it, and Rec stays where it is.
    fn settle_forward(&mut self, rec: &Rec) -> Result<bool, Signal> {
        match self.settled_row(rec)? {
            SettledRow::InView => Ok(true),
            SettledRow::NoRow => Ok(false),
            // `settled_row` goes back when no row follows.
            SettledRow::Moved(fields) => {
                let follows = self.row_beside(rec, 1)?;
                if follows {
                    rec.borrow_mut().fields = fields;
                }
                Ok(follows)
            }
        }
    }

    /// Whether the view Rec holds has a row `step` rows from it. Rec stays where it is.
    fn row_beside(&mut self, rec: &Rec, step: i32) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        Ok(matches!(self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(step)])?, Value::Integer(n) if n != 0))
    }

    /// Reads up to `count` rows of the view from the row Rec stands on, in direction `step`, into `rows`. True when no row of the
    /// view follows the last one read.
    fn read_rows_held(
        &mut self,
        st: &St,
        rec: &Rec,
        step: i32,
        count: usize,
        rows: &mut Vec<WindowRow>,
    ) -> Result<bool, Signal> {
        for _ in 0..count {
            if !self.nav_next(st, step)? {
                return Ok(true);
            }
            rows.push(self.read_row_held(st, rec)?);
        }
        Ok(!self.row_beside(rec, step)?)
    }

    /// Notes the row the server reads now on a List with its own source table (`MarkedAction::read_last`).
    pub(super) fn note_row_read(&mut self, st: &St) -> Result<(), Signal> {
        if self.is_list_page(st) && self.has_source(st) {
            let key = self.row_key(&self.page_rec(st))?;
            st.borrow_mut().marked_action.read_last = Some(key);
        }
        Ok(())
    }

    /// Before a server call on such a list (an action, OK, Cancel, a SetValue): the server reads the row the client shows when it
    /// read another row last (`2/Yes row2..3 enumdone r3=3/Yes agr3`).
    pub(super) fn sync_marked_row(&mut self, st: &St) -> Result<(), Signal> {
        let Some(view) = st.borrow().marked_action.view else {
            return Ok(());
        };
        if st.borrow().cursor != Cursor::Row {
            return Ok(());
        }
        if view.end_reread_open {
            return unsupported(
                "a call after a move onto the last marked row whose load brought no new row (whether the row is read once more is \
                 not decided)",
            );
        }
        self.read_shown_row(st)
    }

    /// Cancel of a lookup on marked rows reads the row shown once more (`agr3 agr3 qc:LookupCancel`), as an action does.
    pub(super) fn marked_view_cancel_reads(&mut self, st: &St) -> Result<(), Signal> {
        if Self::shows_marked_view(st) && st.borrow().cursor == Cursor::Row {
            self.populate_current(st)?;
        }
        Ok(())
    }

    /// SetValue on a marked view without rows: the control's OnValidate ran on the blank Rec, then the call raises.
    pub(super) fn set_value_on_no_marked_row(&mut self, st: &St) -> Result<(), Signal> {
        if Self::shows_marked_view(st) && st.borrow().cursor == Cursor::None {
            return Err(error_code("The row does not exist on the TestPage.", "TestRowNotFound"));
        }
        Ok(())
    }

    /// Reads the row the client shows when the server read another row last.
    fn read_shown_row(&mut self, st: &St) -> Result<(), Signal> {
        let key = self.row_key(&self.page_rec(st))?;
        let read_last = matches!(&st.borrow().marked_action.read_last, Some(last) if Self::same_key(last, &key));
        if !read_last {
            self.populate_current(st)?;
        }
        Ok(())
    }

    /// SetValue on control `idx`, a field bound to a page variable with an OnValidate, on a List with OnAfterGetRecord and no
    /// OnAfterGetCurrRecord: the server first reads the row the client shows when it read another row last, after a GoToKey
    /// (`goto2 agr2 val21`) and on marked rows. The action after it then reads the row once. A field bound to the source table
    /// without an OnValidate reads nothing (corpus:"LT QG GoToKey Next Call"/Plain_GoToKey_ThenSetValue_ThenAction).
    pub(super) fn sync_row_at_set_value(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let doubt = {
            let s = st.borrow();
            let mut left = s.after_goto.clone();
            if !(left.active() || s.marked_action.view.is_some())
                || s.host.is_some()
                || s.draft
                || s.cursor != Cursor::Row
            {
                return Ok(());
            }
            left.take().is_some_and(|l| l.doubt())
        };
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        let variable = control.kind == ir::ControlKind::Field
            && control.owner.is_none()
            && matches!(control.binding, ir::Binding::Var(_))
            && control.trigger("onvalidate").is_some();
        if doubt
            || !variable
            || !self.is_list_page(st)
            || !self.is_list(st)
            || !self.declares(st, "onaftergetrecord")
            || self.declares_or_ext_declares(st, "onaftergetcurrrecord")
            || self.declares_or_ext_declares(st, "onfindrecord")
            || self.declares_or_ext_declares(st, "onnextrecord")
        {
            return Ok(());
        }
        self.read_shown_row(st)?;
        st.borrow_mut().after_goto.take();
        Ok(())
    }

    /// First, Next and Last on the marked rows: a move onto a row the client holds reads nothing. `None` when the page shows no
    /// such rows or the call is no move.
    pub(super) fn marked_view_move(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let Some(view) = st.borrow().marked_action.view else {
            return Ok(None);
        };
        if !matches!(how, PageMethod::First | PageMethod::Next | PageMethod::Last) {
            return Ok(None);
        }
        if st.borrow().cursor != Cursor::Row {
            return Ok(Some(false));
        }
        let key = self.row_key(&self.page_rec(st))?;
        let at = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key));
        let len = st.borrow().window.len();
        let to = match (how, at) {
            (PageMethod::First, _) => {
                if !view.start_known {
                    self.load_marked_to_start(st)?;
                }
                0
            }
            (PageMethod::Next, Some(at)) if at + 1 < len => at + 1,
            (PageMethod::Next, Some(_)) if view.end_known => return Ok(Some(false)),
            (PageMethod::Last, _) if view.end_known => len - 1,
            _ => {
                return unsupported(format!(
                    "{how} past the marked rows a list holds after an action turned MarkedOnly on (not measured)"
                ));
            }
        };
        self.land_on_marked_row(st, to)?;
        Ok(Some(true))
    }

    /// GoToKey on the marked rows: a row the client holds, or no row when the client holds the whole view.
    pub(super) fn marked_view_go_to_key(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let Some(view) = st.borrow().marked_action.view else {
            return Ok(None);
        };
        let at = st.borrow().window.iter().position(|w| Self::same_key(&w.key, want));
        match at {
            Some(at) => {
                self.land_on_marked_row(st, at)?;
                Ok(Some(true))
            }
            None if view.start_known && view.end_known => Ok(Some(false)),
            None => unsupported(
                "GoToKey for a row outside the marked rows a list holds after an action turned MarkedOnly on (not measured)",
            ),
        }
    }

    /// The client shows row `at` of the rows it holds. On the last one, with the end of the view not known, it loads on: the row
    /// before it, that row and up to one load of new rows (`row2..20 agr20..22`, `row21..40 agr40..61`).
    fn land_on_marked_row(&mut self, st: &St, at: usize) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let view = st.borrow().marked_action.view.unwrap_or_default();
        let len = st.borrow().window.len();
        if at + 1 == len && !view.end_known {
            let first = at.saturating_sub(1);
            let stored = st.borrow().window[first].stored.clone();
            rec.borrow_mut().fields = stored.into();
            let mut rows = vec![self.read_row_held(st, &rec)?];
            let ended = self.read_rows_held(st, &rec, 1, at - first + load_size(), &mut rows)?;
            let new_rows = rows.len() - (at - first) - 1;
            let mut s = st.borrow_mut();
            let mut held: Vec<WindowRow> = s.window.iter().take(first).cloned().collect();
            held.extend(rows);
            s.window.set_rows(held);
            let end_known = ended && !is_a_load(new_rows);
            s.window.eof = end_known;
            s.window.whole = end_known && view.start_known;
            s.marked_action.view = Some(MarkedView {
                end_known,
                end_reread_open: new_rows == 0,
                ..view
            });
        }
        let shown = st.borrow().window[at].shown.clone();
        rec.borrow_mut().fields = shown.into();
        self.set_xrec(st);
        Ok(())
    }

    /// First with rows of the view before the first one held: the server reads the row shown, then the first row held and every
    /// row before it (`agr61 agr41 agr40 ... agr2`).
    fn load_marked_to_start(&mut self, st: &St) -> Result<(), Signal> {
        self.read_shown_row(st)?;
        let rec = self.page_rec(st);
        let stored = st.borrow().window[0].stored.clone();
        rec.borrow_mut().fields = stored.into();
        let mut rows = vec![self.read_row_held(st, &rec)?];
        self.read_rows_held(st, &rec, -1, usize::MAX, &mut rows)?;
        rows.reverse();
        let mut s = st.borrow_mut();
        rows.extend(s.window.iter().skip(1).cloned());
        s.window.set_rows(rows);
        s.window.from_start = true;
        if let Some(view) = &mut s.marked_action.view {
            view.start_known = true;
        }
        Ok(())
    }
}
