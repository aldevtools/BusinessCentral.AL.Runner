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

    /// After the close of `page_close`: the error of a failed save of a Card the test opened becomes TestWrapped, and the page
    /// enters the state of this module. `None` leaves the outcome to `page_close`.
    pub(super) fn after_failed_close_save(
        &mut self,
        st: &St,
        r: &Result<Value, Signal>,
    ) -> Option<Result<Value, Signal>> {
        if !std::mem::take(&mut self.pages.close_save_error).is_some_and(|e| e.code == "Dialog") {
            return None;
        }
        let Err(Signal::Error(e)) = r else { return None };
        let pinned = {
            let s = st.borrow();
            !s.modal && s.host.is_none() && s.parts.is_empty() && s.mode != crate::pages::PageMode::New
        } && self.is_card(st)
            && self.ui_state.page_handler_depth == 0;
        if !pinned {
            return None;
        }
        st.borrow_mut().close.save_failed_at_close();
        let mut wrapped = (**e).clone();
        wrapped.code = "TestWrapped".into();
        Some(Err(Signal::Error(Box::new(wrapped))))
    }

    /// `TestPage.Close()` of a page TestPage.OpenNew started on a temporary source whose OnOpenPage inserted the blank-key row (the Guid key `{00000000-0000-0000-0000-000000000000}`, named in the error):
    /// the page's insert of the new row fails on that row and the error comes out as it is, with the code TestWrapped, also
    /// when a SetValue came before (corpus:"PGON OpenNew Temp Test"/CardTemp_OpenNew_SetValue_Close, corpus:"PGON OpenNew Temp Test"/CardTempLogged_OpenNew_SetValue_Close,
    /// corpus:"PGOR Page Facts Test"/DocumentTemp_OpenNew_SetValue_Close, corpus:"PGOR Page Facts Test"/ListTemp_OpenNew_SetValue_Close,
    /// corpus:"PGOR Page Facts Test"/ListPlusTemp_OpenNew_SetValue_Close; OpenNewTempOnOpenPageRow.al:428, OpenNewRowPageFacts.al:1276,
    /// :1514, :1553; BC 27, 28 and 29). `None` for every other page and error, which keep their code (a conflict on another key, or a row from OnNewRecord, is not measured).
    pub(super) fn after_open_new_temp_insert_failed(
        &self,
        st: &St,
        r: &Result<Value, Signal>,
    ) -> Option<Result<Value, Signal>> {
        let Err(Signal::Error(e)) = r else { return None };
        // The measured conflict is the row with the blank Guid key (what OnOpenPage inserted, `Init(); Insert()`): every pin
        // names that key. A conflict on another key keeps its code.
        if e.code != "DB:RecordExists"
            || !e.message.starts_with("The record in table ")
            || !e.message.ends_with("='{00000000-0000-0000-0000-000000000000}'")
        {
            return None;
        }
        let shape = {
            let s = st.borrow();
            s.opened_by_test
                && s.mode == crate::pages::PageMode::New
                && s.draft
                && s.draft_from_open
                && !s.modal
                && s.host.is_none()
                && s.parts.is_empty()
        };
        let plain_type = matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type_lower(),
            "card" | "list" | "document" | "listplus"
        );
        if !(shape && plain_type && self.ui_state.page_handler_depth == 0 && self.page_rec(st).borrow().temporary) {
            return None;
        }
        let mut wrapped = (**e).clone();
        wrapped.code = "TestWrapped".into();
        Some(Err(Signal::Error(Box::new(wrapped))))
    }

    /// A second `Close()` of a page whose save failed at Close: it closes, with no trigger and no save (corpus:"LT Y67 CS Tests"/R1_TableModifyError_SecondClose,
    /// corpus:"LT Y67 CS Tests"/R1_TableModifyError_CorrectedThenClose).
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
    /// SetValue of a control that runs no validate trigger are pinned (corpus:"LT Y67 CS Tests"/R1_TableModifyError_SecondClose, corpus:"LT Y67 CS Tests"/R1_TableModifyError_CorrectedThenClose).
    pub(super) fn refuse_unpinned_control_state(&self, c: &ControlRef, method: PageOp) -> Result<(), Signal> {
        self.refuse_after_part_insert(&c.page, None, self.static_caption_read(c, method.method()))?;
        let field = match c.target {
            ControlTarget::Control(i) => Some(i),
            _ => None,
        };
        self.refuse_after_failed_lookup_store(&c.page, method.method(), field)?;
        self.relation_read_after_goto_raises(c, method.method())?;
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
