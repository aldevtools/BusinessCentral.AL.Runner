//! The rows a list shows after a page action turned MarkedOnly on (al-runner issue 10550), and what it reads for them: the
//! refresh after the action, and the read of the row the client shows before a server call when the server read another row
//! last. Entry points: `Session::refresh_marked_only_action`, `Session::sync_marked_row`. State: `PageState::marked_action`
//! (`state/marked_action.rs`); the rows held are `PageState::window`.
//!
//! Measured by corpus PR 2634 (open), pages/marked-only-action-matrix/MarkedOnlyActionMatrix.al. The tests named below are of
//! that file: a list with OnAfterGetRecord, opened by the test or run modally by a page variable, 0, 1, 2, 3, 19, 20, 21 and 60
//! marked rows (`B_route_*`, `B_src_*`, `B_prop_*`, `B_cnt*`, `B_op_*`, `B_act_*`, `B_part_*`, `B_cb_*`, `B_trig_*`).

use super::empty_after_action::SettledRow;
use super::part_field_gate::literal_false;
use super::state::{ControlTarget, LookupKind, MarkedView, ModalRun};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};
use al_builtins::record_op::RecordOp;

impl Session {
    /// Whether the refresh after the action that runs now is this module's: a List with a repeater over its own stored rows, no
    /// part of another page, with OnAfterGetRecord and no OnAfterGetCurrRecord, whose action turned MarkedOnly on, or off
    /// again after such an action.
    fn marked_only_action_refresh(&self, st: &St) -> bool {
        if !self.has_source(st) {
            return false;
        }
        let rec = self.page_rec(st);
        let s = st.borrow();
        let turned = match rec.borrow().marked_only {
            true => true,
            false => s.marked_action.on_before && s.marked_action.had_view,
        };
        // OpenEdit and OpenView (`B_route_oe_*`, `B_route_ov_*`), RunModal of a page variable with LookupMode(true) or without
        // (`B_route_vl_*`, `B_route_vm_*`). After Run of a page variable the caller reads a variable without the view
        // (`B_route_vr_m1` `mo=0`), which is not built.
        let route = match s.opened_by_test {
            true => matches!(s.mode, PageMode::Edit | PageMode::View),
            false => {
                s.modal_run == ModalRun::Variable
                    && matches!(s.lookup_kind, LookupKind::None | LookupKind::Variable)
                    && s.page_run.is_none()
            }
        };
        // A lookup in another key than the primary key: its open reads the first row once less here than BC (`B_src_K2_vl_m1`).
        let open_reads_built = !(s.lookup && rec.borrow().key != 0);
        turned
            && route
            && open_reads_built
            && !s.marked_action.at_load_end
            && s.host.is_none()
            && !(s.draft && s.draft_from_new)
            && (s.cursor == Cursor::Row || s.marked_action.had_view)
            && self.is_list_page(st)
            && self.is_list(st)
            && !self.declares_or_ext_declares(st, "onfindrecord")
            && !self.declares_or_ext_declares(st, "onnextrecord")
            && self.declares(st, "onaftergetrecord") == self.declares_or_ext_declares(st, "onaftergetrecord")
            && self.parts_hidden_unlinked(st)
            && !self.has_tree_repeater(st)
    }

    /// Every part of the page is a page part without a link whose Visible is the literal false, the only part measured
    /// (`B_part_*`).
    fn parts_hidden_unlinked(&self, st: &St) -> bool {
        let engine = self.engine();
        let mut parts = page_of(&engine, st)
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Part);
        parts.all(|c| {
            c.part_page.is_some()
                && c.part_link.as_ref().is_none_or(|l| *l == ir::PartLink::default())
                && literal_false(c.props.iter().find(|(name, _)| name == "visible").map(|(_, v)| v))
        })
    }

    /// An action starts: what the refresh after it asks about the rows shown before it.
    pub(super) fn marked_only_action_starts(&mut self, st: &St, marked_only_before: bool) -> Result<(), Signal> {
        let at_load_end = self.has_source(st) && st.borrow().cursor == Cursor::Row && {
            let key = self.row_key(&self.page_rec(st))?;
            let s = st.borrow();
            let last = s
                .window
                .iter()
                .next_back()
                .is_some_and(|last| Self::same_key(&last.key, &key));
            last && !s.window.eof && is_a_load(s.window.len())
        };
        let mut s = st.borrow_mut();
        if s.draft && s.draft_from_new && s.marked_action.view.is_some() {
            return unsupported("an action on a row New opened on the marked rows an action left (not measured)");
        }
        s.marked_action.at_load_end = at_load_end;
        s.marked_action.had_view = s.marked_action.view.is_some();
        s.marked_action.on_before = marked_only_before;
        s.marked_action.refreshed = false;
        Ok(())
    }

    /// An action ends: whether the refresh after it read the marked rows. A view shown before it and not refreshed is not built.
    pub(super) fn marked_only_action_ends(st: &St) -> bool {
        let mut s = st.borrow_mut();
        if s.marked_action.had_view && !s.marked_action.refreshed && s.open {
            s.marked_action.unbuilt = true;
        }
        s.marked_action.refreshed
    }

    /// The list shows the marked rows an action left (`MarkedAction::view`).
    pub(super) fn shows_marked_view(st: &St) -> bool {
        st.borrow().marked_action.view.is_some()
    }

    /// Whether the page declares a row trigger: only on such a list main refuses the calls after an action turned MarkedOnly on.
    pub(super) fn has_row_trigger(&self, st: &St) -> bool {
        self.declares(st, "onaftergetrecord") || self.declares(st, "onaftergetcurrrecord")
    }

    /// Whether TestPage call `method` is measured on such a list; any other one is refused. New on a page that shows no row and
    /// lets the user insert opens a new row, which is not built. On a row New opened only the calls of `B_op_new_ins_m1` and
    /// `B_op_newset_ins_m1` are measured.
    pub(super) fn marked_view_call_measured(&self, st: &St, method: PageOp) -> Result<bool, Signal> {
        let on_new = {
            let s = st.borrow();
            s.draft && s.draft_from_new
        };
        if on_new {
            return Ok(matches!(
                method,
                PageOp::TestFieldValue
                    | PageOp::TestFieldSetValue
                    // `OK().Invoke()`; an action of the page is refused where it starts (`marked_only_action_starts`).
                    | PageOp::TestActionInvoke
                    | PageOp::TestPageOK
                    | PageOp::TestPageCancel
                    | PageOp::TestPageClose
            ));
        }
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
                | PageOp::TestPagePrevious
                | PageOp::TestPageLast
                | PageOp::TestPageGoToKey
                | PageOp::TestPageClose
        ) || method == PageOp::PageUpdate && st.borrow().running_action.is_some())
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
            _ if !self.declares(st, "onaftergetrecord")
                || self.declares_or_ext_declares(st, "onaftergetcurrrecord")
                || !self.settle_in_view(&rec)? =>
            {
                return Ok(false);
            }
            _ => {}
        }
        assume(Assumption::MarkedOnlyActionRows);
        {
            let mut s = st.borrow_mut();
            s.take_over_marked_refresh();
            s.marked_action.view = None;
            s.cursor = Cursor::Row;
            s.empty_after_action = false;
        }
        if !was_empty {
            self.populate_current(st)?;
        }
        // The read ran the page's OnAfterGetRecord, which can unmark the row or filter it out.
        if !self.settle_in_view(&rec)? {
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
    /// Rec. A list without a row trigger holds no view then: main answers every call after it, and they stay so. False for the two shapes that read a row of the old view (one more read of the row left on a temporary source of an
    /// editable page, the row after it in another key): which fact decides is not measured.
    fn refresh_empty_marked_view(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        if rec.borrow().key != 0 || (rec.borrow().temporary && !st.borrow().lookup && self.page_editable(st)) {
            return Ok(false);
        }
        assume(Assumption::MarkedOnlyActionRows);
        // The client shows a new line on a page that allows insert (`h1_db_m0_first_next` `>next:1`, `l1_Keep_m0_next` `b=0/0/No`).
        let new_line = st.borrow().opened_by_test && self.new_line_below_rows(st)?;
        if new_line {
            st.borrow_mut().window.set_rows(Vec::new());
            self.start_draft(st, false)?;
        } else {
            self.show_no_row(st, rec);
        }
        let holds_view = self.has_row_trigger(st);
        {
            let mut s = st.borrow_mut();
            s.take_over_marked_refresh();
            s.marked_action.unbuilt = false;
            s.marked_action.view = holds_view.then_some(MarkedView {
                start_known: true,
                end_known: true,
                end_reread_open: false,
            });
        }
        self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
        self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        Ok(true)
    }

    /// Puts Rec on the row the refresh starts from: the row it stands on when the view holds it, else the next row of the view,
    /// else its last row (`h3_Loop_s4` `act:7/1 agr6`). False when the view holds no row.
    fn settle_in_view(&mut self, rec: &Rec) -> Result<bool, Signal> {
        match self.settled_row(rec)? {
            SettledRow::InView => {}
            SettledRow::NoRow => return Ok(false),
            SettledRow::Moved(fields) => rec.borrow_mut().fields = fields,
        }
        Ok(true)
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

    /// Notes the row the server reads now on a List with its own source table (`MarkedAction::read_last`), when code of an action
    /// or of a page variable's field can run before a rule asks for it: any other page never does, and pays nothing.
    pub(super) fn note_row_read(&mut self, st: &St) -> Result<(), Signal> {
        let noted = st.borrow().marked_action.notes_reads;
        let notes = noted.unwrap_or_else(|| {
            let engine = self.engine();
            let asks = |c: &ir::Control| match c.kind {
                ir::ControlKind::Action => c.trigger("onaction").is_some(),
                ir::ControlKind::Field => Self::field_with_on_validate(c),
                _ => false,
            };
            self.is_list_page(st) && self.has_source(st) && page_of(&engine, st).controls.iter().any(asks)
        });
        if noted.is_none() {
            st.borrow_mut().marked_action.notes_reads = Some(notes);
        }
        if notes {
            let key = self.row_key(&self.page_rec(st))?;
            st.borrow_mut().marked_action.read_last = Some(key);
        }
        Ok(())
    }

    /// Before a server call on such a list (an action, OK, Cancel, a SetValue): the server reads the row the client shows when it
    /// read another row last (`B_cnt2_later_enum` `enumdone r3=3/Yes agr3`).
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

    /// Cancel of a lookup on marked rows reads the row shown once more (`B_op_cancel_m3` `agr3 agr3 qc:LookupCancel`), as an action does.
    pub(super) fn marked_view_cancel_reads(&mut self, st: &St) -> Result<(), Signal> {
        if Self::shows_marked_view(st) && st.borrow().cursor == Cursor::Row {
            self.save_row(st)?;
            self.populate_current(st)?;
        }
        Ok(())
    }

    /// SetValue on a marked view without rows: the control's OnValidate ran on the blank Rec, then the call raises
    /// (`B_op_setmark_m0`).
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

    /// Whether `control` is a field bound to a page variable or a field of Rec, with an OnValidate.
    fn field_with_on_validate(control: &ir::Control) -> bool {
        control.kind == ir::ControlKind::Field
            && matches!(control.binding, ir::Binding::Var(_) | ir::Binding::Field(_))
            && control.trigger("onvalidate").is_some()
    }

    /// SetValue on control `idx`, a field bound to a page variable with an OnValidate, on a List with OnAfterGetRecord and no
    /// OnAfterGetCurrRecord: the server first reads the row the client shows when it read another row last, after a GoToKey
    /// (`B_ctl_agr_m3` `agr2 val21`) and on marked rows. The action after it then reads the row once. A field bound to the source table
    /// without an OnValidate reads nothing (corpus:"LT QG GoToKey Next Call"/Plain_GoToKey_ThenSetValue_ThenAction).
    pub(super) fn sync_row_at_set_value(
        &mut self,
        st: &St,
        method: PageMethod,
        target: &ControlTarget,
    ) -> Result<(), Signal> {
        let (PageMethod::SetValue, &ControlTarget::Control(idx)) = (method, target) else {
            return Ok(());
        };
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
        let variable = control.owner.is_none() && Self::field_with_on_validate(control);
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
        assume(Assumption::GoToKeyThenVariableSetValue);
        self.read_shown_row(st)?;
        st.borrow_mut().after_goto.take();
        Ok(())
    }

    /// First on the first row of the view, and Previous there: the test client stays on the row, so nothing is saved or read
    /// (`h1_db_m3_first_first`, `h1_db_m3_first_prev`). `None` for every other call: the list moves over the rows it holds as any list.
    pub(super) fn marked_view_stays(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let first_known = st.borrow().marked_action.view.is_some_and(|v| v.start_known);
        if !first_known || !matches!(how, PageMethod::First | PageMethod::Previous) || !Self::on_view_row(st) {
            return Ok(None);
        }
        let key = self.row_key(&self.page_rec(st))?;
        let on_first = matches!(st.borrow().window.first(), Some(w) if Self::same_key(&w.key, &key));
        Ok(on_first.then_some(how == PageMethod::First))
    }

    /// GoToKey for the row the marked view already shows: nothing is saved or read (`h1_db_m3_first_first` `>goto2:1`).
    pub(super) fn marked_view_go_to_shown(&mut self, st: &St, key: &[Value]) -> Result<bool, Signal> {
        if !Self::shows_marked_view(st) || !Self::on_view_row(st) {
            return Ok(false);
        }
        let shown = self.row_key(&self.page_rec(st))?;
        Ok(shown.len() == key.len() && Self::same_key(&shown, key))
    }

    /// The page shows a stored row, not a new line.
    fn on_view_row(st: &St) -> bool {
        let s = st.borrow();
        s.cursor == Cursor::Row && !s.draft
    }

    /// A move on the marked rows ended with `answer`. Last, and a GoToKey that finds no row, go over the new line below the
    /// rows of a page that allows insert (`h2_agcr_last_n7_246_s5` `agcr0 agr6 agr6 agcr6`): the server then stands on no stored
    /// row, and the next call to it reads the row shown (`l1_Keep_m1_last` `agr2 qc:OK`).
    pub(super) fn marked_view_moved(&mut self, st: &St, how: PageMethod, answer: bool) -> Result<(), Signal> {
        let over_new_line = matches!((how, answer), (PageMethod::Last, true) | (PageMethod::GoToKey, false))
            || how == PageMethod::Next && st.borrow().draft;
        if Self::shows_marked_view(st) && over_new_line && self.new_line_below_rows(st)? {
            st.borrow_mut().marked_action.read_last = None;
        }
        Ok(())
    }

    /// Whether the client shows a new line below the rows: an editable page of the test that allows insert.
    fn new_line_below_rows(&self, st: &St) -> Result<bool, Signal> {
        Ok(self.page_editable(st) && !flag_denied(&self.engine(), st.borrow().object as usize, "InsertAllowed")?)
    }

    /// The page saved the row it shows: the client holds it as saved (`h1_db_m3_first_next_prev` `b=2/500/Yes`).
    pub(super) fn marked_row_saved(&mut self, st: &St, rec: &Rec) -> Result<(), Signal> {
        if !Self::shows_marked_view(st) {
            return Ok(());
        }
        let key = self.row_key(rec)?;
        let fields = rec.borrow().fields.to_vec();
        let mut rows = st.borrow().window.iter().cloned().collect::<Vec<_>>();
        if let Some(row) = rows.iter_mut().find(|w| Self::same_key(&w.key, &key)) {
            row.stored = fields.clone();
            row.shown = fields;
            st.borrow_mut().window.set_rows(rows);
        }
        Ok(())
    }
}

impl PageState {
    /// This module's refresh replaces the refresh the page had pending.
    fn take_over_marked_refresh(&mut self) {
        self.refresh.cancel();
        self.after_goto.take();
        self.rec_moved_other = false;
        self.marked_action.refreshed = true;
    }
}
