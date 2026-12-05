//! `TestPage.Close()` of a Card whose save of the changed row fails with an AL Error (an error of the table's OnModify or of the
//! page's OnModifyRecord), pinned by testpage/lifecycle/Y67CloseSaveError.al:239-428:
//! - the Close raises the error with its own text and the code TestWrapped; OnQueryClosePage and OnClosePage do not run, and
//!   the row stays as stored (:239 R1_TableModifyError_SecondClose, :336 R1_PageModifyError_SecondClose, :409
//!   R1_NoCloseTriggers_TableModifyError on a Card without close triggers);
//! - the page still answers a field read with the value set, and accepts a SetValue (:256 R1_TableModifyError_CorrectedThenClose);
//! - a second Close() succeeds and runs no trigger and no save, also after a SetValue that removed the cause (:256);
//! - a page left open so ends the test with nothing run again (:285 R1_TableModifyError_LeftOpen and :298 _Read, :311, :324,
//!   :447 R1_NoCloseTriggers_LeftOpen_Read).
//!
//! Only these steps are pinned: any other TestPage call on such a page is refused, and so is a SetValue of a control that
//! runs a validate trigger. Another page type, a page run modally or by a handler, and another error code keep the earlier
//! behavior of `page_close`.

use super::*;
use al_builtins::page_op::{PageMethod, PageOp};
use std::ops::ControlFlow;

impl Session {
    /// The client's save of the row at a close (`close_with`): an AL Error of the save is noted for `page_close` and
    /// `close_modal_left_open`.
    pub(super) fn close_save_row(&mut self, st: &St) -> Result<(), Signal> {
        let r = self.save_row(st);
        if let Err(Signal::Error(e)) = &r {
            self.pages.close_save_error = Some((**e).clone());
            self.pages.close_save_raised_in = self.error_raised_in;
        }
        r
    }

    /// After the close of `page_close`, the code of a failed save's error. `Break`: the result of the Close; `Continue`: the
    /// result goes on through `page_close`.
    /// - code Dialog on a Card the test opened in another mode than New: the error becomes TestWrapped, and the page enters
    ///   the state of this module (Y67CloseSaveError.al:239-428);
    /// - code DB:RecordExists on a Card, Document, List or ListPlus the test opened with OpenNew whose OnOpenPage inserted
    ///   the row the new row hits (`measured_open_new_new_row`): the error keeps its text and gets the code TestWrapped,
    ///   under assumption `open-new-temp-navigate-page-edits-inserted-row` (OpenNewTempOnOpenPageRow.al:407 and :446 at
    ///   corpus 4623dffc; OpenNewRowPageFacts.al DocumentTemp_, ListTemp_ and ListPlusTemp_OpenNew_SetValue_Close, corpus
    ///   PR 1970).
    pub(super) fn after_failed_close_save(
        &mut self,
        st: &St,
        r: Result<Value, Signal>,
    ) -> ControlFlow<Result<Value, Signal>, Result<Value, Signal>> {
        let Some(saved) = std::mem::take(&mut self.pages.close_save_error) else {
            return ControlFlow::Continue(r);
        };
        let Err(Signal::Error(mut e)) = r else {
            return ControlFlow::Continue(r);
        };
        match saved.code.as_str() {
            "Dialog" => {
                let pinned = {
                    let s = st.borrow();
                    !s.modal && s.host.is_none() && s.parts.is_empty() && s.mode != crate::pages::PageMode::New
                } && self.is_card(st)
                    && self.ui_state.page_handler_depth == 0;
                if !pinned {
                    return ControlFlow::Continue(Err(Signal::Error(e)));
                }
                st.borrow_mut().close.save_failed_at_close();
                e.code = "TestWrapped".into();
                ControlFlow::Break(Err(Signal::Error(e)))
            }
            "DB:RecordExists" if e.code == saved.code && e.message == saved.message => {
                use al_ir::PageType::{Card, Document, List, ListPlus};
                match self.measured_open_new_new_row(st, &[Card, Document, List, ListPlus]) {
                    Ok(true) => {
                        al_builtins::assumptions::assume(
                            al_builtins::assumptions::Assumption::OpenNewTempNavigatePageEditsInsertedRow,
                        );
                        e.code = "TestWrapped".into();
                    }
                    Ok(false) => {}
                    Err(signal) => return ControlFlow::Break(Err(signal)),
                }
                ControlFlow::Continue(Err(Signal::Error(e)))
            }
            _ => ControlFlow::Continue(Err(Signal::Error(e))),
        }
    }

    /// A second `Close()` of a page whose save failed at Close: it closes, with no trigger and no save (Y67CloseSaveError.al:239,
    /// :256).
    pub(super) fn close_after_failed_save(&mut self, st: &St) -> Option<Result<Value, Signal>> {
        if !st.borrow().close.save_failed() {
            return None;
        }
        {
            let mut s = st.borrow_mut();
            s.close.save_failure_cleared();
            s.dirty = false;
        }
        self.mark_closed(st);
        Some(Ok(Value::Null))
    }

    /// Refuses a TestPage call on a page whose save failed at Close (only a second Close is pinned).
    pub(super) fn refuse_after_failed_close_save(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().close.save_failed() {
            return unsupported(
                "a TestPage call on a page whose save failed at TestPage.Close(), other than Close (not pinned)",
            );
        }
        Ok(())
    }

    /// The check of `refuse_unpinned_state` for a control call: on a page whose save failed at Close, only a field read and a
    /// SetValue of a control that runs no validate trigger are pinned (Y67CloseSaveError.al:239, :256).
    pub(super) fn refuse_unpinned_control_state(&self, c: &ControlRef, method: PageOp) -> Result<(), Signal> {
        self.refuse_after_swallowed_part_insert(&c.page, None)?;
        if c.page.borrow().close.save_failed() {
            let ControlTarget::Control(idx) = c.target else {
                return self.refuse_after_failed_close_save(&c.page);
            };
            let engine = self.engine();
            let plain = page_of(&engine, &c.page).controls[idx].trigger("onvalidate").is_none()
                && self.control_field(&c.page, idx).is_some_and(|f| {
                    f.on_validate.is_none() && f.ext_before_validate.is_empty() && f.ext_after_validate.is_empty()
                });
            let set_value_pinned = plain && !c.page.borrow().close.save_failed_at_set_value();
            if !(method.method() == PageMethod::Value || method.method() == PageMethod::SetValue && set_value_pinned) {
                return unsupported(format!(
                    "TestField.{} on a page whose save failed at TestPage.Close() (not pinned)",
                    method.method()
                ));
            }
        }
        self.refuse_after_list_edit_back_control(c, method.method())?;
        self.refuse_unpinned_state_only(&c.page)
    }
}
