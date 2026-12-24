//! `CurrPage.Close()` in an action of a list: the row and view the list showed come back into Rec, and the client reads the
//! row once more after the action. Entry points: `restore_shown_row_on_close`, `read_after_close_in_action`.
//!
//! An error in that close leaves the page open (`close_error_queued`, corpus PR 2643).
//!
//! Two paths. The measured path (`close_in_action_measured`; without an assumption where the pinned read back ends the same) puts back what the action started with, whatever the action did
//! to Rec: assumption `close-in-action-restores-row` (corpus PR 2589, "TPG CAM Tests"). Every other page keeps the narrower
//! path of corpus:"LT PnG Refresh", which reads the shown row back with Get and refuses a moved Rec without both row triggers.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

/// A close that left another row in Rec on a page or view no cell measures. It was refused before the restore was served.
pub(super) fn refuse_moved_close<T>() -> Result<T, Signal> {
    unsupported("CurrPage.Close() in an action that left another row in Rec, on this page (not pinned)")
}

impl Session {
    pub(super) fn restore_shown_row_on_close(&mut self, st: &St) -> Result<(), Signal> {
        let Some(shown) = st.borrow().action_shown_row.clone() else {
            return Ok(());
        };
        if !st.borrow().open || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let measured = self.close_in_action_measured(st, &rec, &shown)?;
        let key = self.table(&rec)?.primary_key(&shown.fields);
        st.borrow_mut().close_measured = measured.then_some(key);
        if measured && !self.read_back_is_the_restore(st, &rec, &shown)? {
            return self.restore_row_and_view(st, &rec, &shown);
        }
        self.read_shown_row_back(st, &rec, &shown.fields)
    }

    /// The facts the cells of corpus-pr2589:"TPG CAM Tests" vary or keep fixed: a top-level List or Worksheet, also with a temporary source,
    /// with any of OnAfterGetRecord, OnAfterGetCurrRecord, OnQueryClosePage and OnClosePage, no OnFindRecord or OnNextRecord,
    /// no page extension, subscriber, part or tree, no `SetAscending`, not opened by OpenNew, no filter set by the test, no save in the action, the first close of the action, and a shown row that is still in the table.
    fn close_in_action_measured(&mut self, st: &St, rec: &Rec, shown: &ShownRow) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let page_type = &self.engine.object_facts[object].page_type;
        if !matches!(page_type, Some(al_ir::PageType::List | al_ir::PageType::Worksheet))
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
            // A second close in the same action is not measured.
            || st.borrow().close_rereads_row
            || st.borrow().close_measured.is_some()
            // Nor are OpenNew, a filter the test set, and a save by CurrPage.SaveRecord or Update in the action.
            || st.borrow().mode == PageMode::New
            || !st.borrow().card_set_filter_fields.is_empty()
            || shown.saved
            || !self.unextended_unsubscribed(st)
            || !st.borrow().parts.is_empty()
            || !st.borrow().hidden_parts.is_empty()
            || self.tree_indentation(st).is_some()
            || rec.borrow().field_descending != 0
            || shown.field_descending != 0
        {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().fields = shown.fields.clone().into();
        Ok(self.stored_row(&probe)?.is_some())
    }

    /// Whether the pinned read back (`read_shown_row_back`) ends as the restore would, so the close needs no assumption: the
    /// pinned trigger set, the view and the stored shown row as they were, and a Rec that moved or a page with close triggers
    /// (corpus:"LT PnG Refresh"/QL_RecAssign_OtherChanged_CloseInAction, _OwnRowChanged of QN_CloseQ_List).
    fn read_back_is_the_restore(&mut self, st: &St, rec: &Rec, shown: &ShownRow) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        let moved = !Self::same_key(
            &table.primary_key(&rec.borrow().fields),
            &table.primary_key(&shown.fields),
        );
        // A Rec left as it was on a page without row triggers: main does nothing, and the restore's read is seen by no code
        // (corpus:"LT P82 Page Run"/RunModal_List_CurrPageClose_Action).
        let untouched = !moved
            && !self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord")
            && Self::same_key(&rec.borrow().fields, &shown.fields);
        let read_back = self.read_back_shape(st) && (moved || self.has_close_triggers(st));
        if !(untouched || read_back) || !shown.same_view(&rec.borrow()) {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().fields = shown.fields.clone().into();
        Ok(self
            .stored_row(&probe)?
            .is_some_and(|row| Self::same_key(&row, &shown.fields)))
    }

    /// The trigger set the read back is pinned for.
    fn read_back_shape(&self, st: &St) -> bool {
        self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
    }

    fn has_close_triggers(&self, st: &St) -> bool {
        self.declares(st, "onclosepage") || self.declares(st, "onqueryclosepage")
    }

    /// The row the action left is dropped and the shown row is back: its values, the filters of group 0, the sort key and the
    /// direction (corpus-pr2589:"TPG CAM Tests"/Page_CloseInAction_Agr_SameChanged_ShownRowBack, Agr_FilterOnly, Filtered_Reset,
    /// Filtered_Key). Marks, MarkedOnly, the filter
    /// group and the filters of other groups stay as the action left them (Agr_Mark, Agr_Group). A moved Rec reads the
    /// shown row first, so OnAfterGetRecord sees the stored values and Rec keeps the ones the action started with
    /// (Agr_ModifyShownMoved); an unmoved one reads nothing (Agr_ModifyShown).
    fn restore_row_and_view(&mut self, st: &St, rec: &Rec, shown: &ShownRow) -> Result<(), Signal> {
        assume(Assumption::CloseInActionRestoresRow);
        let table = self.table(rec)?;
        let mut key = table.primary_key(&shown.fields);
        let moved = !Self::same_key(&table.primary_key(&rec.borrow().fields), &key);
        {
            let mut r = rec.borrow_mut();
            r.filters.retain(|f| f.group != 0);
            r.filters.extend(shown.filters.iter().filter(|f| f.group == 0).cloned());
            r.decimal_cut_filters.retain(|f| f.group != 0);
            r.decimal_cut_filters
                .extend(shown.decimal_cut_filters.iter().filter(|f| f.group == 0).cloned());
            r.key = shown.key;
            r.adhoc.clone_from(&shown.adhoc);
            r.ascending = shown.ascending;
        }
        if moved {
            self.ret_used = true;
            self.record_op(RecordOp::Get, rec, &mut key)?;
            self.populate_current(st)?;
        }
        rec.borrow_mut().fields = shown.fields.clone().into();
        if moved {
            // xRec is the restored row too, not the stored one the read above saw (AgrCl_ModifyShownMoved
            // `Q(A.a x=A.a a=OK)`).
            self.set_xrec(st);
        }
        let main_did = match self.read_back_shape(st) {
            false if moved => MainClose::Refused,
            true if moved || self.has_close_triggers(st) => MainClose::Read,
            _ => MainClose::Nothing,
        };
        let mut s = st.borrow_mut();
        s.close_restored_row = true;
        s.close_rereads_row = true;
        s.close_main_did = main_did;
        Ok(())
    }

    /// The path for a page the probe does not cover. Rec left on the shown row is left as it is, except with both row
    /// triggers and a close trigger. A moved Rec gets the shown row read back, with OnAfterGetRecord
    /// (corpus:"LT PnG Refresh"/QL_RecAssign_OtherChanged_CloseInAction
    /// `P.AGR(A,orig A);ACT.end(A,orig A x=A,orig A)`).
    ///
    /// With OnQueryClosePage or OnClosePage the read back comes before them, so both see the shown row as Rec and xRec; a change
    /// the action made to its own row is dropped without a read (corpus:"LT PnG Refresh"/QN_CloseQ_Sheet_OtherChanged_CloseInAction,
    /// _OtherUnchanged, _TempChanged, _OwnRowChanged, _NoChange, _RunModal_OtherChanged and the QN_CloseQ_List cases).
    fn read_shown_row_back(&mut self, st: &St, rec: &Rec, shown: &[Value]) -> Result<(), Signal> {
        let table = self.table(rec)?;
        let mut key = table.primary_key(shown);
        let shape = self.read_back_shape(st);
        let close_triggers = self.has_close_triggers(st);
        if Self::same_key(&table.primary_key(&rec.borrow().fields), &key) {
            if shape && close_triggers && self.stored_row(rec)?.is_some() {
                rec.borrow_mut().fields = shown.to_vec().into();
                st.borrow_mut().close_restored_row = true;
            }
            return Ok(());
        }
        if !shape {
            return refuse_moved_close();
        }
        self.ret_used = true;
        self.record_op(RecordOp::Get, rec, &mut key)?;
        self.populate_current(st)?;
        st.borrow_mut().close_restored_row = true;
        Ok(())
    }

    /// The routes the after-call and error cells open the page by: the test's own OpenView or OpenEdit (also OpenEdit switched
    /// with the View action) and Page.RunModal; not OpenNew, a lookup, a Page.Run or a part
    /// (corpus-pr2679:"TPG CAM More Tests"/Page_CloseInAction_EdErr_Walk_Modal_PageStaysOpen, EdErr_Walk_Switch_PageStaysOpen, WsErr_Walk_Edit_PageStaysOpen).
    fn close_route_measured(st: &St) -> bool {
        let s = st.borrow();
        let opened = s.opened_in();
        let test_opened =
            s.opened_by_test && (opened == PageMode::Edit || (opened == PageMode::View && !s.mode_switched_since_open));
        !s.lookup && s.host.is_none() && (s.modal || test_opened)
    }

    /// An error in OnQueryClosePage of a measured close on a measured route. Temporary source, row triggers and OnClosePage
    /// make no difference (corpus-pr2679:"TPG CAM More Tests"/Page_CloseInAction_TmpErr_Walk_PageStaysOpen,
    /// CurrErr_Walk_PageStaysOpen, CloseErr_Walk_PageStaysOpen).
    pub(super) fn close_error_measured(st: &St) -> bool {
        st.borrow().close_measured.is_some() && Self::close_route_measured(st)
    }

    /// The second query's `true` and `false` are measured on fewer pages than its error: a List on a table that is not
    /// temporary, with OnAfterGetRecord and without OnAfterGetCurrRecord or OnClosePage, opened with OpenView
    /// (corpus-pr2679:"TPG CAM More Tests"/Page_CloseInAction_OnceTrue_Walk_ClosedBySecondQuery, OnceFalse_Walk_PageStaysOpen).
    pub(super) fn second_answer_measured(&mut self, st: &St) -> bool {
        let (object, opened) = {
            let s = st.borrow();
            (s.object as usize, s.test_open_view() && !s.mode_switched_since_open)
        };
        opened
            && matches!(self.engine.object_facts[object].page_type, Some(al_ir::PageType::List))
            && !self.page_rec(st).borrow().temporary
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onclosepage")
    }

    /// An error in OnQueryClosePage whose second query is queued kept the page open: the client reads the shown row and asks
    /// to close again, without the refresh an action gets
    /// (corpus-pr2643:"TPG CAM More Tests"/Page_CloseInAction_MoreErr_CloseOnly_PageStaysOpen).
    pub(super) fn close_error_queued(&self, st: &St) -> bool {
        let open = st.borrow().open;
        open && self.pages.code_close_vetoes.iter().any(|v| v.of_error(st))
    }

    /// The read that follows an action whose CurrPage.Close() put the shown row back. On the measured path it reads the row
    /// from the table, so it sees what the action stored (corpus-pr2589:"TPG CAM Tests"/Page_CloseInAction_Agr_ModifyShown_ShownRowBack `E(A.a x=A.a f=);R(A.mod)`).
    pub(super) fn read_after_close_in_action(&mut self, st: &St) -> Result<(), Signal> {
        let rereads = std::mem::take(&mut st.borrow_mut().close_rereads_row);
        if rereads || st.borrow().close_measured.is_some() {
            let rec = self.page_rec(st);
            if self.stored_row(&rec)?.is_none() {
                let measured = match Self::close_route_measured(st) && Self::unfiltered_in_key_order(&rec) {
                    true => self.read_when_rec_is_gone(st, &rec)?,
                    false => None,
                };
                // Unmeasured: keep what main did.
                let main_did = st.borrow().close_main_did;
                let skip = match measured {
                    Some(skip) => skip,
                    None if main_did == MainClose::Refused => return refuse_moved_close(),
                    None => rereads && main_did != MainClose::Read,
                };
                if skip {
                    return Ok(());
                }
            } else if rereads {
                let mut key = self.row_key(&rec)?;
                self.ret_used = true;
                self.record_op(RecordOp::Get, &rec, &mut key)?;
            }
        }
        self.populate_current(st)
    }

    /// The view every gone-Rec cell stands in: no filter, not MarkedOnly, the primary key, ascending.
    fn unfiltered_in_key_order(rec: &Rec) -> bool {
        let r = rec.borrow();
        r.filters.is_empty()
            && r.decimal_cut_filters.is_empty()
            && !r.marked_only
            && r.key == 0
            && r.adhoc.is_none()
            && r.ascending
            && r.field_descending == 0
    }

    /// Rec is in no row after the action: deleted, cleared or given another key after the close. A temporary source and a
    /// cleared Rec read no row (`true`). Otherwise the client finds the row at Rec's key or after it, else before it, and
    /// none when the table is empty (corpus-pr2679:"TPG CAM More Tests"/Page_CloseInAction_MoreAgr_NewKey_LastRowRead,
    /// MoreAgr_DeleteShown_Last_PreviousRowRead, MoreAgr_DeleteShown_Only_NoRowRead, TmpAfter_AfterDelete_NoRowRead,
    /// MoreAgr_Cleared_NoRowRead; corpus-pr2643:"TPG CAM More Tests"/Page_CloseInAction_MoreAgr_AfterDelete_LaterRecKept).
    /// Returns whether nothing more is read; `None` for the shapes no cell measures: a blank key with other fields set, and a
    /// cleared or temporary Rec on a page with OnAfterGetCurrRecord.
    fn read_when_rec_is_gone(&mut self, st: &St, rec: &Rec) -> Result<Option<bool>, Signal> {
        let current = self.declares(st, "onaftergetcurrrecord");
        if rec.borrow().temporary {
            return Ok((!current).then_some(true));
        }
        let table = self.table(rec)?;
        let fields = rec.borrow().fields.clone();
        let mut blank_key = true;
        for v in table.primary_key(&fields) {
            blank_key &= crate::recmeta::is_blank(&v)?;
        }
        if blank_key {
            let mut cleared = true;
            for v in fields.iter() {
                cleared &= crate::recmeta::is_blank(v).unwrap_or(true);
            }
            return Ok((cleared && !current).then_some(true));
        }
        assume(Assumption::CloseInActionRestoresRow);
        // With no row left there is nothing to read (MoreAgr_DeleteShown_Only_NoRowRead).
        Ok(Some(!self.nav_find(st, "=><")?))
    }
}
