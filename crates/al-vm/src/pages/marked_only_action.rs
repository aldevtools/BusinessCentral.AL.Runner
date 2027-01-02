//! The rows a list shows after a page action turned MarkedOnly on (al-runner issue 10550), and what it reads for them: the
//! refresh after the action, and the read of the row the client shows before a server call when the server read another row
//! last. Entry points: `Session::refresh_marked_only_action`, `Session::sync_marked_row`. State: `PageState::marked_action`
//! (`state/marked_action.rs`); the rows held are `PageState::window`.
//!
//! Measured by two open corpus pull requests. The short cell names below (`B_*`) are tests of corpus pull request 2655,
//! pages/marked-only-action-matrix/MarkedOnlyActionMatrix.al: a list with OnAfterGetRecord, opened by the test or run modally
//! by a page variable, 0, 1, 2, 3, 19, 20, 21 and 60 marked rows. The `Cell_*` names are tests of corpus pull request 2675,
//! pages/marked-only-action-rows/MarkedOnlyActionRows.al.
//!
//! What the last save of an action decides, on the list of `Session::save_measured_on` (`Run_*`, `Full_*` of 2675):
//!
//! | last save | Rec at the save | stored | after the action |
//! |---|---|---|---|
//! | none | any | as without a save | the refresh |
//! | Update(true) or SaveRecord | on another row | nothing | Rec gets the shown key back, the refresh |
//! | Update(true) | on the row shown | that row, once | the refresh, from the stored values |
//! | SaveRecord | on the row shown | that row, once | no refresh: the client keeps its rows and reads that row once |
//!
//! The table applies only where `Session::marked_rows_in_play` holds; every other page is saved and refreshed as on any list.
//! There, what code assigns to the marked rows after the save is not stored, while the stored row is still the one the save
//! left (`MarkedAction::stored_at_save`).
//! On a marked view CurrPage.Update(false) stores nothing and Rec is the stored row again. A row deleted after SaveRecord there
//! is not built: the calls that follow are refused.

use super::empty_after_action::SettledRow;
use super::part_field_gate::literal_false;
use super::state::{ControlTarget, LastSave, LookupKind, ModalRun};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};
use al_builtins::record_op::RecordOp;

/// The side of the rows held a load adds rows to.
#[derive(Clone, Copy)]
enum Side {
    Above,
    Below,
}

impl Session {
    /// The one gate of this module, asked first by every entry point that changes what an action's save, put-back, delete or
    /// refresh does: a list with OnAfterGetRecord or OnAfterGetCurrRecord, whose client holds the marked view of an action, or
    /// whose action turned MarkedOnly on where the list refresh does not hold the marked rows itself. Every other page takes
    /// main's path, without the assumption: also a list that had MarkedOnly on before the action without such a view
    /// (OnOpenPage, OnDrillDown, OnValidate).
    fn marked_rows_in_play(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) || !self.is_list(st) || !self.has_row_trigger(st) {
            return Ok(false);
        }
        let marked_only = self.page_rec(st).borrow().marked_only;
        let (had_view, on_before) = {
            let s = st.borrow();
            (s.marked_action.had_view, s.marked_action.on_before)
        };
        Ok(had_view
            || marked_only
                && !on_before
                && !self.marked_rows_past_load_on_short_list(st)?
                && !self.list_refresh_holds_marked_rows(st)?)
    }

    /// Whether a list that held all its rows in less than a load has more marked rows than one load now: the action also took a
    /// filter off. BC reads on past the load there (corpus pull request 2675, `G_Range_21_Close` `...R21;R2;R21;R22;call;R2`),
    /// which is not built.
    fn marked_rows_past_load_on_short_list(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().window.short_from_start() {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        Ok(exceeds_a_load(self.view_rows(&rec, load_size() + 1)?.len()))
    }

    /// Whether the list refresh after CurrPage.Update(false) reads the marked rows and holds them
    /// (`read_list_again_from_row_in_view`, `PageState::marked_rows_held`): the row the list stands on after the action is in
    /// the view, the marked rows fit in one load, and with OnAfterGetRecord alone it is not the first row held.
    fn list_refresh_holds_marked_rows(&mut self, st: &St) -> Result<bool, Signal> {
        let asked = {
            let s = st.borrow();
            s.refresh.asked_by_update_false()
                && s.host.is_none()
                && s.open
                && s.cursor == Cursor::Row
                && !s.draft
                && !s.gone_row_settled
        };
        if !asked
            || !self.declares(st, "onaftergetrecord")
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
        {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let shown = Rc::new(RefCell::new(rec.borrow().working_copy()));
        match self.settled_row(&rec)? {
            SettledRow::InView => {}
            // `settle_after_action` leaves a deleted row for this one.
            SettledRow::Moved(fields) if self.stored_row(&rec)?.is_none() => shown.borrow_mut().fields = fields,
            _ => return Ok(false),
        }
        let key = self.row_key(&shown)?;
        if !self.declares(st, "onaftergetcurrrecord") && self.stands_on_first_of_view(st, &shown, &key)? {
            return Ok(false);
        }
        let marked_rows = self.view_rows(&shown, load_size() + 1)?.len();
        Ok(!exceeds_a_load(marked_rows) && self.reads_again_from_row_held(st, &shown, &key)?)
    }

    /// Whether the refresh after the action that runs now is this module's (`marked_rows_in_play`): a List with a repeater over
    /// its own stored rows, no part of another page, whose action turned MarkedOnly on, or off again after such an action.
    fn marked_only_action_refresh(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.marked_rows_in_play(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let s = st.borrow();
        let turned = match rec.borrow().marked_only {
            // The client kept its rows after a SaveRecord: only an action that turns MarkedOnly off is measured
            // (Run_SaveRecord_StayOnSave_ThenOff).
            true => !s.marked_action.kept,
            false => s.marked_action.on_before,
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
        Ok(turned
            && route
            && open_reads_built
            && !s.marked_action.reads_unbuilt
            && s.host.is_none()
            && !(s.draft && s.draft_from_new)
            && (s.cursor == Cursor::Row || s.marked_action.had_view)
            && self.is_list_page(st)
            && !self.declares_or_ext_declares(st, "onfindrecord")
            && !self.declares_or_ext_declares(st, "onnextrecord")
            && self.declares(st, "onaftergetrecord") == self.declares_or_ext_declares(st, "onaftergetrecord")
            && self.parts_hidden_unlinked(st)
            && !self.has_tree_repeater(st))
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
        if s.draft && s.draft_from_new && s.marked_action.view {
            return unsupported("an action on a row New opened on the marked rows an action left (not measured)");
        }
        s.marked_action.reads_unbuilt = at_load_end || s.after_goto.reads_shown_row_twice();
        s.marked_action.end_read_done = false;
        s.marked_action.had_view = s.marked_action.view;
        s.marked_action.on_before = marked_only_before;
        s.marked_action.refreshed = false;
        s.marked_action.last_save = LastSave::None;
        s.marked_action.stored_at_save = None;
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
        st.borrow().marked_action.view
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
        // Marked rows on a list with OnAfterGetCurrRecord: only the calls of the `Full_*` cells.
        if !st.borrow().window.is_empty() && self.declares_or_ext_declares(st, "onaftergetcurrrecord") {
            let moves = matches!(method, PageOp::TestPageFirst | PageOp::TestPageNext);
            let reads = matches!(
                method,
                PageOp::TestFieldValue | PageOp::TestActionInvoke | PageOp::TestPageOK
            );
            let saves = matches!(method, PageOp::PageUpdate | PageOp::PageSaveRecord);
            return Ok(moves
                || reads
                || method == PageOp::TestPageClose
                || saves && st.borrow().running_action.is_some());
        }
        // The new line of a view without rows: BC inserts what the test types there when the line is left, without OnModifyRecord
        // (`Cell_h1_db_m0_first_next`), which is not built.
        if method == PageOp::TestFieldSetValue && st.borrow().draft {
            return Ok(false);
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
        ) || matches!(method, PageOp::PageUpdate | PageOp::PageSaveRecord) && st.borrow().running_action.is_some())
    }

    /// CurrPage.SaveRecord and CurrPage.Update(true) in an action of a list. True: nothing is saved. Code that moved Rec to
    /// another row: Rec gets the primary key of the row shown back, keeps its other fields, and no row is written
    /// (`Cell_save_MoveChangeSave`, `Cell_save_MoveChangeUpdate`, `Cell_save_GetUnchangedSave`, `Cell_save_MoveChangeUpdateOff`).
    /// On the row shown the save writes, and `MarkedAction::last_save` holds which call it was: what the client reads is decided
    /// when the action ends (`refresh_marked_only_action`), from it and from the MarkedOnly Rec has then.
    pub(super) fn marked_action_update_back_to_row(&mut self, st: &St, method: PageOp) -> Result<bool, Signal> {
        if !(self.has_source(st) && st.borrow().running_action.is_some() && Self::on_view_row(st)) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let shown = self.page_xrec_fields(st);
        let same_key = Self::same_key(&self.table(&rec)?.primary_key(&shown), &self.row_key(&rec)?);
        let on_view = self.marked_rows_in_play(st)?;
        {
            let mut s = st.borrow_mut();
            // Not measured, so the refresh after it is not built: a save with a moved Rec before the action turns MarkedOnly on,
            // and a SaveRecord after a save that wrote no row.
            let unmeasured = match same_key {
                true => method != PageOp::PageUpdate && s.marked_action.last_save == LastSave::WroteNoRow,
                false => !on_view,
            };
            if unmeasured {
                s.marked_action.reads_unbuilt = true;
            }
            if same_key {
                s.marked_action.last_save = match (method, unmeasured) {
                    (_, true) => LastSave::None,
                    (PageOp::PageUpdate, _) => LastSave::StoredByUpdate,
                    _ => LastSave::StoredBySaveRecord,
                };
                return Ok(false);
            }
        }
        if !self.marked_only_action_refresh(st)? {
            return Ok(false);
        }
        assume(Assumption::MarkedOnlyActionRows);
        st.borrow_mut().marked_action.last_save = LastSave::WroteNoRow;
        let table = self.table(&rec)?;
        for &field in &table.keys[0] {
            rec.borrow_mut().fields[field] = shown[field].clone();
        }
        Ok(true)
    }

    /// The save stored the row shown: what the stored row is now (`MarkedAction::stored_at_save`).
    pub(super) fn note_row_stored_by_save(&mut self, st: &St) -> Result<(), Signal> {
        let last_save = st.borrow().marked_action.last_save;
        if matches!(last_save, LastSave::StoredByUpdate | LastSave::StoredBySaveRecord) {
            let rec = self.page_rec(st);
            let row = self.stored_row(&rec)?;
            st.borrow_mut().marked_action.stored_at_save = row;
        }
        Ok(())
    }

    /// The stored row of Rec, when it is still the one the action's save left: code that changed or deleted it afterwards,
    /// through another record variable, did more than assign to Rec, so the list reads the stored row as after any action.
    fn stored_row_as_saved(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let row = self.stored_row(&rec)?;
        let s = st.borrow();
        Ok(match (row, &s.marked_action.stored_at_save) {
            (Some(row), Some(saved)) if Self::same_values(&row, saved) => Some(row),
            _ => None,
        })
    }

    /// The action deleted the row shown and `settle_after_action` moved Rec: with OnAfterGetCurrRecord BC reads other rows before
    /// the refresh (`C_2m_NnDn` `R4;R1;R3;R4;R4;C4`), which is not built, so a list that held every row keeps the refresh of any
    /// action.
    pub(super) fn note_shown_row_gone(&self, st: &St) {
        if self.declares_or_ext_declares(st, "onaftergetcurrrecord") {
            let mut s = st.borrow_mut();
            s.marked_action.reads_unbuilt |= !s.marked_action.had_view;
        }
    }

    /// Whether the row the action's save stored is gone; Rec may stand on another row by now.
    fn saved_row_deleted(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(saved) = st.borrow().marked_action.stored_at_save.clone() else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let at = std::mem::replace(&mut rec.borrow_mut().fields, saved.into());
        let row = self.stored_row(&rec);
        rec.borrow_mut().fields = at;
        Ok(row?.is_none())
    }

    /// The list the cells save on and then change (`Run_*`, `Full_*`): OpenEdit, no part, its rows in one load, a stored table in
    /// its primary key, and OnAfterGetRecord of its own.
    fn save_measured_on(&self, st: &St) -> bool {
        if !self.has_source(st) || !Self::on_view_row(st) {
            return false;
        }
        let engine = self.engine();
        let rec = self.page_rec(st);
        let (rec, s) = (rec.borrow(), st.borrow());
        s.opened_by_test
            && s.mode == PageMode::Edit
            && s.host.is_none()
            && s.window.from_start
            && !fills_a_load(s.window.len())
            && rec.key == 0
            && !rec.temporary
            && self.is_list_page(st)
            && self.is_list(st)
            && self.declares(st, "onaftergetrecord")
            && !self.declares_or_ext_declares(st, "onfindrecord")
            && !self.declares_or_ext_declares(st, "onnextrecord")
            && page_of(&engine, st)
                .controls
                .iter()
                .all(|c| c.kind != ir::ControlKind::Part)
            && !self.has_tree_repeater(st)
    }

    /// Whether the refresh of a list with OnAfterGetCurrRecord is measured: the page's own trigger, on the list of the `Full_*`
    /// cells. CurrPage.Update(false) has its own pinned refresh (corpus:"LT SU Refill Key Tests"/Name_Action_Mark).
    fn current_row_refresh_measured(&self, st: &St) -> bool {
        self.save_measured_on(st)
            && self.declares(st, "onaftergetcurrrecord")
            && !st.borrow().refresh.asked_by_update_false()
    }

    /// Whether Rec still stands on the row shown when the action started.
    fn rec_on_row_shown(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let shown = self.page_xrec_fields(st);
        Ok(Self::same_key(
            &self.table(&rec)?.primary_key(&shown),
            &self.row_key(&rec)?,
        ))
    }

    /// The action's SaveRecord stored the row shown of a list with marked rows (`marked_rows_in_play`), and what code assigned to
    /// Rec after it is never stored (Run_SaveRecord_StayOnSaveAssign).
    fn save_record_was_last(&mut self, st: &St) -> Result<bool, Signal> {
        let stored = st.borrow().marked_action.last_save == LastSave::StoredBySaveRecord;
        if !(stored && self.marked_rows_in_play(st)? && self.save_measured_on(st) && self.rec_on_row_shown(st)?)
            || self.declares_or_ext_declares(st, "onaftergetcurrrecord") && !st.borrow().marked_action.had_view
            || self.stored_row_as_saved(st)?.is_none()
        {
            return Ok(false);
        }
        assume(Assumption::MarkedOnlyActionRows);
        Ok(true)
    }

    /// Whether the action saved Rec itself, so it is not saved again: it holds the stored values, or a SaveRecord stored the
    /// row shown (`save_record_was_last`).
    pub(super) fn saved_by_action(&mut self, st: &St, rec: &Rec, stored: Option<&[Value]>) -> Result<bool, Signal> {
        let kept = self.holds_kept_row(rec, stored)?;
        let holds_stored = stored.is_some_and(|stored| Self::same_values(&rec.borrow().fields, stored));
        Ok(kept || holds_stored || self.save_record_was_last(st)?)
    }

    /// The action ended after a save that wrote no row (`marked_action_update_back_to_row`): Rec is the stored row again, so
    /// nothing is saved for the fields the code left in it (`Cell_save_MoveChangeSave`: the list then reads the stored values).
    /// The same after an Update(true) that stored the row of a list with marked rows, for what code assigned to Rec later
    /// (Run_UpdateTrue_StayOnSaveAssign).
    pub(super) fn reload_put_back_row(&mut self, st: &St) -> Result<(), Signal> {
        let last_save = st.borrow().marked_action.last_save;
        let had_view = st.borrow().marked_action.had_view;
        let by_update = last_save == LastSave::StoredByUpdate
            && self.marked_rows_in_play(st)?
            && self.save_measured_on(st)
            && self.rec_on_row_shown(st)?;
        // On a marked view CurrPage.Update(false) stores nothing, and the list reads the stored row again (corpus pull request
        // 2675, codeunit 76421: `V_UF_None_Nx` `r=4.t4`, `V_UF_Mod_Nx` `r=4.mod`).
        let by_update_false = had_view
            && self.marked_rows_in_play(st)?
            && st.borrow().refresh.asked_by_update_false()
            && self.save_measured_on(st)
            && self.rec_on_row_shown(st)?;
        if last_save != LastSave::WroteNoRow && !by_update && !by_update_false {
            return Ok(());
        }
        st.borrow_mut().marked_action.last_save = LastSave::None;
        // Without a marked view, a row code changed after the save reads as after any action.
        if by_update && !had_view && self.stored_row_as_saved(st)?.is_none() {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if let Some(row) = self.stored_row(&rec)? {
            if by_update || by_update_false {
                if Self::same_values(&rec.borrow().fields, &row) {
                    return Ok(());
                }
                assume(Assumption::MarkedOnlyActionRows);
            }
            rec.borrow_mut().fields = row.into();
        }
        Ok(())
    }

    /// The action's SaveRecord stored the row shown and no CurrPage.Update asked for a refresh: the client keeps the rows it
    /// held, every row (Run_SaveRecord_StayOnThenSave) or the marked ones of an earlier action (Run_SaveRecord_ViewStaySave), and
    /// the server reads one row, with OnAfterGetRecord alone. That is the row shown, with what code assigned after the save
    /// (Run_SaveRecord_StayOnSaveAssign `a=2/555/Yes`). False when the shape is not built.
    fn keep_rows_after_save_record(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let had_view = st.borrow().marked_action.had_view;
        let measured = {
            let s = st.borrow();
            !s.refresh.asked() && !s.marked_action.kept && !s.marked_action.reads_unbuilt
        };
        if !measured || !self.save_measured_on(st) || !self.rec_on_row_shown(st)? {
            return Ok(false);
        }
        // With OnAfterGetCurrRecord a move reads the row again, which is measured only where the client held the marked rows and
        // the stored row is the one shown (Full_SaveRecord_ViewStaySave, Full_SaveRecord_ViewStaySaveOff).
        if self.declares_or_ext_declares(st, "onaftergetcurrrecord") {
            let unchanged = match self.stored_row(&rec)? {
                Some(row) => Self::same_values(&rec.borrow().fields, &row),
                None => false,
            };
            if !had_view || !unchanged {
                return Ok(false);
            }
        }
        // A row Rec's view does not hold is measured, not built: the page shows its old values with the page variables of the next
        // row of the view (Run_SaveRecord_UnmarkedOnThenSave `act:3/999/1 agr4` `a=3/30/Yes`).
        if !matches!(self.settled_row(&rec)?, SettledRow::InView) {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        let Some(at) = st.borrow().window.at(&key) else {
            return Ok(false);
        };
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        // Code changed the stored row after the save, through another record variable: the row read is the stored one (corpus
        // pull request 2675, codeunit 76421: `V_SR_Mod_Nx`, `V_SR_All_Nx` `r=4.mod N1 n=6.t6`).
        let as_saved = self.stored_row_as_saved(st)?.is_some();
        if !as_saved {
            rec.borrow_mut().fields = stored.clone().into();
        }
        // The one read of the row the save stored is that of any list; the calls after it are marked where they start.
        if had_view || !as_saved || !Self::same_values(&rec.borrow().fields, &stored) {
            assume(Assumption::MarkedOnlyActionRows);
        }
        {
            let mut s = st.borrow_mut();
            s.take_over_marked_refresh();
            s.save_record_called = false;
            s.marked_action.kept = true;
            s.marked_action.view = true;
        }
        let mut row = self.read_row_held(st, &rec)?;
        row.stored = stored;
        st.borrow_mut().window.replace(at, row);
        Ok(true)
    }

    /// The stored row of Rec where an action ends, after `reload_put_back_row`.
    pub(super) fn stored_row_after_action(&mut self, st: &St, rec: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        self.reload_put_back_row(st)?;
        self.stored_row(rec)
    }

    /// The refresh after an action that turned MarkedOnly on or off: the server reads the row Rec stands on when the view holds
    /// it, else the first row after it, then the rows from there on, one load, that row again, and the rows before it, one load.
    /// With CurrPage.Update or without. False when the refresh is not this module's: nothing was read then. An action that changed
    /// the row shown is not: the refresh of any list saves that row after its first read.
    pub(super) fn refresh_marked_only_action(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().refresh.saves_after_first_read() || !self.marked_rows_in_play(st)? {
            return Ok(false);
        }
        if st.borrow().marked_action.last_save == LastSave::StoredBySaveRecord {
            // Code deleted the row the save stored. On marked rows of an earlier action the client stands on the row before it
            // (`V_SR_Del_Nx` `r=2.t2`), which is not built, so the calls that follow on the marked rows are refused. A list that
            // held every row keeps the refresh of any action.
            if self.saved_row_deleted(st)? {
                if !st.borrow().marked_action.had_view {
                    return Ok(false);
                }
                assume(Assumption::MarkedOnlyActionRows);
                st.borrow_mut().marked_action.unbuilt = true;
                return Ok(true);
            }
            if self.keep_rows_after_save_record(st)? {
                return Ok(true);
            }
            st.borrow_mut().marked_action.reads_unbuilt = true;
        }
        self.reload_put_back_row(st)?;
        if !self.marked_only_action_refresh(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        // Rec is blank after a view without rows: no row was shown, so none is read before the load.
        let was_empty = st.borrow().cursor != Cursor::Row;
        let with_current = self.declares_or_ext_declares(st, "onaftergetcurrrecord");
        let had_view = st.borrow().marked_action.had_view;
        let settled = self.settled_row(&rec)?;
        let same_first_read = had_view || self.first_read_is_any_lists(st, &settled)?;
        match settled {
            SettledRow::NoRow => return self.refresh_empty_marked_view(st, &rec),
            _ if !self.declares(st, "onaftergetrecord")
                || with_current && !self.current_row_refresh_measured(st)
                || !same_first_read && self.row_triggers_may_change_view(st)
                || !self.settle_in_view(&rec)? =>
            {
                return Ok(false);
            }
            _ => {}
        }
        let any_list = self.reads_as_any_list(st, &rec, with_current)?;
        if !was_empty {
            self.populate_current(st)?;
        }
        // The read ran the page's OnAfterGetRecord, which can unmark the row or filter it out: the refresh of any list stays on
        // that row.
        let stays = matches!(self.settled_row(&rec)?, SettledRow::InView);
        let shown = stays || self.settle_in_view(&rec)?;
        // No row is left and no action before built the view: BC ends on a blank Rec, which is not built (al-runner issue 11929),
        // so the refresh of any list answers. The read above is the one it starts with.
        if !shown && !had_view && same_first_read {
            // With OnAfterGetCurrRecord the action's end reads the row twice.
            if with_current {
                self.populate_current(st)?;
            }
            st.borrow_mut().marked_action.end_read_done = true;
            return Ok(false);
        }
        if !any_list || !stays {
            assume(Assumption::MarkedOnlyActionRows);
        }
        if !shown {
            st.borrow_mut().marked_action.unbuilt = true;
            return Ok(true);
        }
        {
            let mut s = st.borrow_mut();
            s.take_over_marked_refresh();
            s.marked_action.view = false;
            s.marked_action.kept = false;
            s.cursor = Cursor::Row;
            s.empty_after_action = false;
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
        let mut shown = held[0].shown.clone();
        rec.borrow_mut().fields = from.clone();
        let mut before = Vec::new();
        let start_known = self.read_rows_held(st, &rec, -1, load_size(), &mut before)?;
        if with_current {
            // `Full_*`: `agr2 agr2 agr4 agr6 agr2 agr2 agcr2`, and one read more after rows above (`agr2 agr1 agr2 agr2 agcr2`).
            for _ in 0..if before.is_empty() { 1 } else { 2 } {
                rec.borrow_mut().fields = from.clone();
                self.populate_current(st)?;
            }
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
            shown = rec.borrow().fields.to_vec();
        }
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
        s.marked_action.view = true;
        // Back on every row, a page the test opened loads once more on each side (`Cell_h4_n60_mid_first`); on marked rows the
        // client loads when it moves (`B_cnt60_first_enum`).
        let loads_on = s.opened_by_test && !rec.borrow().marked_only;
        drop(s);
        if loads_on && !start_known {
            self.load_marked_rows(st, Side::Above, LoadRows::ALoad, self.shown_row(st))?;
        }
        if loads_on && !end_known {
            self.load_marked_rows(st, Side::Below, LoadRows::ALoad, self.shown_row(st))?;
        }
        Ok(true)
    }

    /// Whether the first read of this refresh is also the one the refresh of any list starts with: Rec is in the view, the action
    /// did not move it, and the list holds its rows from the first one. A row trigger can take the last marked row out of the view
    /// while that read runs, and then the refresh of any list answers. It can take over only after such a read (review round 9 of
    /// al-runner pull request 11487: from every other start it reads the row once more, or refuses). So where the row triggers may
    /// do that (`row_triggers_may_change_view`), this refresh runs only from here. A list that showed a marked view before the
    /// action is not asked: the refresh of any list never takes over there (`B_op_toggle_m0`).
    fn first_read_is_any_lists(&mut self, st: &St, settled: &SettledRow) -> Result<bool, Signal> {
        Ok(matches!(settled, SettledRow::InView) && st.borrow().window.from_start && self.rec_on_row_shown(st)?)
    }

    /// Whether the code that runs when the list reads a row may change the marks, MarkedOnly or the filters of Rec: the row
    /// triggers of the page and its extensions, the procedures of those objects they call, and the subscribers of their events,
    /// which get Rec by `var`.
    fn row_triggers_may_change_view(&mut self, st: &St) -> bool {
        const TRIGGERS: [&str; 2] = ["onaftergetrecord", "onaftergetcurrrecord"];
        let engine = self.engine();
        let object = st.borrow().object as usize;
        if TRIGGERS
            .iter()
            .any(|t| self.event_reaches_any(object, &format!("{t}event")))
        {
            return true;
        }
        let page = page_of(&engine, st);
        let rec = engine.program.objects[object].rec_slot;
        let own = page.triggers.iter().map(|(name, r)| (name, object, *r));
        let mut follow: Vec<(usize, usize)> = own
            .chain(page.ext_triggers.iter().map(|(name, ext, r)| (name, *ext, *r)))
            .filter(|(name, ..)| TRIGGERS.contains(&name.as_str()))
            .map(|(_, o, r)| (o, r))
            .collect();
        let mut seen = std::collections::HashSet::new();
        while let Some(at) = follow.pop() {
            if !seen.insert(at) {
                continue;
            }
            let Some(routine) = engine.program.objects.get(at.0).and_then(|o| o.routines.get(at.1)) else {
                return true;
            };
            let is_rec = |p: &ir::Place| match p {
                ir::Place::Global(g) => at.0 == object && Some(*g) == rec,
                ir::Place::BaseGlobal(g) => Some(*g) == rec,
                _ => false,
            };
            if crate::effects::call_may_change_view(routine.body.stmts(), &is_rec) {
                return true;
            }
            ir::types::for_each_expr_post(routine.body.stmts(), &mut |e| {
                if let ir::Expr::Call { object: o, routine, .. } = e {
                    if *o == object || page.extensions.contains(o) {
                        follow.push((*o, *routine));
                    }
                }
            });
        }
        false
    }

    /// Whether the refresh of any list after an action reads the same rows in the same order, so that a test that only closes the
    /// list sees nothing of this module: the first refresh with marked rows on the list of `save_measured_on`, Rec on the row the
    /// refresh starts from; with OnAfterGetRecord alone that row is not the first one held, which is read twice here and there in
    /// another order, and the marked rows do not fill a load, whose last row is read twice there (`read_start_after_full_window`).
    /// The calls on the marked rows are marked where they start (`marked_only_unshown_call`).
    fn reads_as_any_list(&mut self, st: &St, rec: &Rec, with_current: bool) -> Result<bool, Signal> {
        if st.borrow().marked_action.had_view || !self.save_measured_on(st) {
            return Ok(false);
        }
        let key = self.row_key(rec)?;
        Ok(with_current
            || !fills_a_load(self.view_rows(rec, load_size())?.len())
                && !self.stands_on_first_of_view(st, rec, &key)?)
    }

    /// The action left the view without rows: the page shows no row and reads none; OnAfterGetCurrRecord runs once on the blank
    /// Rec. False for the two shapes that read a row of the old view (one more read of the row left on a temporary source of an
    /// editable page, the row after it in another key): which fact decides is not measured.
    fn refresh_empty_marked_view(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        if rec.borrow().key != 0 || (rec.borrow().temporary && !st.borrow().lookup && self.page_editable(st)) {
            return Ok(false);
        }
        assume(Assumption::MarkedOnlyActionRows);
        // The client shows a new line on a page that allows insert (`Cell_h1_db_m0_first_next` `>next:1`, `Cell_l1_Keep_m0_next` `b=0/0/No`).
        let new_line = st.borrow().opened_by_test && self.new_line_below_rows(st)?;
        if new_line {
            st.borrow_mut().window.set_rows(Vec::new());
            self.start_draft(st, false)?;
        } else {
            self.show_no_row(st, rec);
        }
        {
            let mut s = st.borrow_mut();
            s.take_over_marked_refresh();
            s.marked_action.unbuilt = false;
            s.marked_action.view = true;
        }
        self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
        self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        Ok(true)
    }

    /// Puts Rec on the row the refresh starts from: the row it stands on when the view holds it, else the next row of the view,
    /// else its last row (`Cell_h3_LoopUpdT_s5` `act:7/1 agr6`). False when the view holds no row.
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
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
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
    /// or of a page variable's field can run before a rule asks for it (`plain_list_reads.rs` reads the note too): any other page never does, and pays nothing.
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
            let writes = self.source_table_writes(st);
            let mut s = st.borrow_mut();
            s.marked_action.read_last = Some(key);
            s.read_unknown = false;
            s.read_writes = writes;
        }
        Ok(())
    }

    /// Before a server call on such a list (an action, OK, Cancel, a SetValue, Close): the server reads the row the client shows
    /// when it read another row last (`B_cnt2_later_enum` `enumdone r3=3/Yes agr3`; Close `G_3u_Nnnn` `R4;R2;call;R4;X4r4`).
    pub(super) fn sync_marked_row(&mut self, st: &St) -> Result<(), Signal> {
        if Self::shows_marked_view(st) && st.borrow().cursor == Cursor::Row && self.read_shown_row(st)? {
            assume(Assumption::MarkedOnlyActionRows);
        }
        Ok(())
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

    /// Reads the row the client shows when the server read another row last. True when it did.
    fn read_shown_row(&mut self, st: &St) -> Result<bool, Signal> {
        let key = self.row_key(&self.page_rec(st))?;
        let read_last = matches!(&st.borrow().marked_action.read_last, Some(last) if Self::same_key(last, &key));
        if !read_last {
            self.populate_current(st)?;
        }
        Ok(!read_last)
    }

    /// Whether `control` is a field bound to a page variable or a field of Rec, with an OnValidate.
    fn field_with_on_validate(control: &ir::Control) -> bool {
        control.kind == ir::ControlKind::Field
            && matches!(control.binding, ir::Binding::Var(_) | ir::Binding::Field(_))
            && control.trigger("onvalidate").is_some()
    }

    /// SetValue on control `idx`, a field `field_with_on_validate` takes, on a List with OnAfterGetRecord and no
    /// OnAfterGetCurrRecord: the server first reads the row the client shows when it read another row last, after a GoToKey
    /// (`B_ctl_agr_m3` `agr2 val21`) and on marked rows. The action after it then reads the row once. A field of Rec is served
    /// on marked rows only: BC reads on a plain list too (`Cell_h5_none_Show_Val`, corpus pull request 2675), but no pinned case
    /// measures it, so the plain list keeps one read fewer. A field bound to the source table without an OnValidate reads
    /// nothing (corpus:"LT QG GoToKey Next Call"/Plain_GoToKey_ThenSetValue_ThenAction).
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
            if !(left.active() || s.marked_action.view) || s.host.is_some() || s.draft || s.cursor != Cursor::Row {
                return Ok(());
            }
            left.take().is_some_and(|l| l.doubt())
        };
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        let measured = control.owner.is_none()
            && Self::field_with_on_validate(control)
            && (matches!(control.binding, ir::Binding::Var(_)) || Self::shows_marked_view(st));
        if doubt
            || !measured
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
        st.borrow_mut().after_goto.read_at_set_value();
        Ok(())
    }

    /// First on the first row of the view, and Previous there: the test client stays on the row, so nothing is saved or read
    /// (`Cell_h1_db_m3_first_first`, `Cell_h1_db_m3_first_prev`). `None` for every other call: the list moves over the rows it holds as any list.
    pub(super) fn marked_view_stays(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        // First on the untouched new line of a view without rows answers No (`Cell_h3_ClearAfter_s5` `>first:0`).
        let on_empty_view = st.borrow().draft && !st.borrow().draft_from_new && st.borrow().window.is_empty();
        if Self::shows_marked_view(st) && on_empty_view && how == PageMethod::First {
            return Ok(Some(false));
        }
        let first_known = st.borrow().window.from_start;
        if !Self::shows_marked_view(st)
            || !first_known
            || !matches!(how, PageMethod::First | PageMethod::Previous)
            || !Self::on_view_row(st)
        {
            return Ok(None);
        }
        let key = self.row_key(&self.page_rec(st))?;
        let on_first = matches!(st.borrow().window.first(), Some(w) if Self::same_key(&w.key, &key));
        Ok(on_first.then_some(how == PageMethod::First))
    }

    /// GoToKey for the row the marked view already shows: nothing is saved or read (`Cell_h1_db_m3_first_first` `>goto2:1`).
    pub(super) fn marked_view_go_to_shown(&mut self, st: &St, key: &[Value]) -> Result<bool, Signal> {
        if !Self::shows_marked_view(st) || !Self::on_view_row(st) {
            return Ok(false);
        }
        let shown = self.row_key(&self.page_rec(st))?;
        Ok(shown.len() == key.len() && Self::same_key(&shown, key))
    }

    /// The key of the row shown before a GoToKey; `None` for any other call and off a row.
    pub(super) fn row_before_go_to_key(&self, st: &St, name: PageMethod) -> Result<Option<Vec<Value>>, Signal> {
        if name != PageMethod::GoToKey || !self.has_source(st) || st.borrow().cursor != Cursor::Row {
            return Ok(None);
        }
        Ok(Some(self.row_key(&self.page_rec(st))?))
    }

    /// Sets the GoToKey's mark, and notes on it whether the GoToKey was for the row already shown (`from`). It was quiet when no
    /// page trigger ran since `triggers_before`.
    pub(super) fn note_go_to_key_moved(
        &self,
        st: &St,
        triggers_before: u64,
        from: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        let stayed = match from {
            Some(from) => Self::same_key(&self.row_key(&self.page_rec(st))?, &from),
            None => false,
        };
        let mut s = st.borrow_mut();
        let quiet = s.triggers_run == triggers_before;
        s.after_goto.moved(quiet);
        s.after_goto.stayed_on_row(stayed);
        Ok(())
    }

    /// The page shows a stored row, not a new line.
    fn on_view_row(st: &St) -> bool {
        let s = st.borrow();
        s.cursor == Cursor::Row && !s.draft
    }

    /// A move on the marked rows ended with `answer`. Last, and a GoToKey that finds no row, go over the new line below the
    /// rows of a page that allows insert (`Cell_h2_agcr_last_n7_246_s5` `agcr0 agr6 agr6 agcr6`): the server then stands on no stored
    /// row, and the next call to it reads the row shown (`Cell_l1_Keep_m1_last` `agr2 qc:OK`).
    pub(super) fn marked_view_moved(&mut self, st: &St, how: PageMethod, answer: bool) -> Result<(), Signal> {
        let over_new_line = matches!((how, answer), (PageMethod::Last, true) | (PageMethod::GoToKey, false))
            || how == PageMethod::Next && st.borrow().draft;
        if Self::shows_marked_view(st) && over_new_line && self.new_line_below_rows(st)? {
            // `Cell_h4_n60_last_last` `agr20..1`. Next onto the new line loads them too, after the client got the line's page variables
            // (`Cell_h4_n60_last_next` `o=0/0/No`), which is not built.
            if how == PageMethod::Next && !st.borrow().window.from_start {
                return Self::unshown_marked_rows(PageOp::TestPageNext);
            }
            if how == PageMethod::Last && !st.borrow().window.from_start {
                self.load_marked_rows(st, Side::Above, LoadRows::ToEnd, None)?;
            }
            st.borrow_mut().marked_action.read_last = None;
        }
        Ok(())
    }

    /// Before a move leaves the row shown: First and Last load the rest of the view on their side (`B_cnt60_later_enum` `agr61
    /// agr41 agr40`), Next onto the last row held loads on (`B_cnt21_unm_enum` `agr20 agr21 agr22`).
    pub(super) fn marked_view_loads_for_move(&mut self, st: &St, how: PageMethod) -> Result<(), Signal> {
        if !Self::shows_marked_view(st) || !Self::on_view_row(st) {
            return Ok(());
        }
        let key = self.row_key(&self.page_rec(st))?;
        let (from_start, eof, onto_last) = {
            let w = &st.borrow().window;
            (w.from_start, w.eof, w.at(&key).is_some_and(|at| at + 2 == w.len()))
        };
        let shown = self.shown_row(st);
        match how {
            PageMethod::First if !from_start => self.load_marked_rows(st, Side::Above, LoadRows::ToEnd, shown),
            PageMethod::Last if !eof => self.load_marked_rows(st, Side::Below, LoadRows::ToEnd, shown),
            PageMethod::Next if !eof && onto_last => self.load_marked_rows(st, Side::Below, LoadRows::ALoad, shown),
            _ => Ok(()),
        }
    }

    /// GoToKey walks down the rows held and loads on at the last one (`Cell_h4_n60_first_gotofar` `agr39..60`); a key it does not
    /// find there loads the rows above (`Cell_h4_n60_last_gotofar` `agr60 agr20..1`).
    pub(super) fn marked_view_loads_for_key(&mut self, st: &St, want: &[Value]) -> Result<(), Signal> {
        if !Self::shows_marked_view(st) || st.borrow().window.is_empty() {
            return Ok(());
        }
        loop {
            let (at, last, eof) = {
                let w = &st.borrow().window;
                (w.at(want), w.len() - 1, w.eof)
            };
            if eof || at.is_some_and(|at| at < last) {
                break;
            }
            let walked = st.borrow().window[last.saturating_sub(1)].shown.clone();
            self.load_marked_rows(st, Side::Below, LoadRows::ALoad, Some(walked))?;
        }
        let above = { !st.borrow().window.from_start && st.borrow().window.at(want).is_none() };
        if above {
            self.load_marked_rows(st, Side::Above, LoadRows::ToEnd, self.shown_row(st))?;
        }
        Ok(())
    }

    /// The values of the row the client shows; `None` on the new line.
    fn shown_row(&self, st: &St) -> Option<Vec<Value>> {
        Self::on_view_row(st).then(|| self.page_rec(st).borrow().fields.to_vec())
    }

    /// One load of rows of the view beside the rows held: the server reads the row the client shows when it read another row last,
    /// then the held row on that side again, then the new rows. Rec stays where it is.
    fn load_marked_rows(
        &mut self,
        st: &St,
        side: Side,
        rows: LoadRows,
        shown: Option<Vec<Value>>,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let before = rec.borrow().fields.clone();
        if let Some(shown) = shown {
            rec.borrow_mut().fields = shown.into();
            self.read_shown_row(st)?;
        }
        let edge = match side {
            Side::Above => 0,
            Side::Below => st.borrow().window.len() - 1,
        };
        let stored = st.borrow().window[edge].stored.clone();
        rec.borrow_mut().fields = stored.into();
        let again = self.read_row_held(st, &rec)?;
        st.borrow_mut().window[edge] = again;
        match side {
            Side::Below => {
                // A load without a new row leaves the server behind the last row: the next call reads the row shown again
                // (`B_cnt60_first_enum` `r3=61/Yes agr61 qc:LookupOK`).
                if self.load_past_last_held(st, rows)? == 0 {
                    st.borrow_mut().marked_action.read_last = None;
                }
            }
            Side::Above => {
                let stored = st.borrow().window[edge].stored.clone();
                rec.borrow_mut().fields = stored.into();
                let mut above = Vec::new();
                while rows.reads_on(above.len()) && self.nav_next(st, -1)? {
                    above.push(self.read_row_held(st, &rec)?);
                }
                let mut s = st.borrow_mut();
                s.window.from_start = rows.shows_the_end(above.len());
                above.reverse();
                above.extend(s.window.iter().cloned());
                s.window.set_rows(above);
            }
        }
        let mut s = st.borrow_mut();
        s.window.whole = s.window.from_start && s.window.eof;
        rec.borrow_mut().fields = before;
        Ok(())
    }

    /// Whether the client shows a new line below the rows: an editable page of the test that allows insert.
    fn new_line_below_rows(&self, st: &St) -> Result<bool, Signal> {
        Ok(self.page_editable(st) && !flag_denied(&self.engine(), st.borrow().object as usize, "InsertAllowed")?)
    }

    /// The page saved the row it shows: the client holds it as saved (`Cell_h1_db_m3_first_next_prev` `b=2/500/Yes`).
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
