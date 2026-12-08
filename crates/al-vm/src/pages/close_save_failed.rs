//! `TestPage.Close()` of a page whose save of the changed row fails with an AL Error (an error of the table's OnModify or of the
//! page's OnModifyRecord), pinned for a Card by testpage/lifecycle/Y67CloseSaveError.al:239-428:
//! - the Close raises the error with its own text and the code TestWrapped; OnQueryClosePage and OnClosePage do not run, and
//!   the row stays as stored (:239 R1_TableModifyError_SecondClose, :336 R1_PageModifyError_SecondClose, :409
//!   R1_NoCloseTriggers_TableModifyError on a Card without close triggers);
//! - the page still answers a field read with the value set, and accepts a SetValue (:256 R1_TableModifyError_CorrectedThenClose);
//! - a second Close() succeeds and runs no trigger and no save, also after a SetValue that removed the cause (:256);
//! - a page left open so ends the test with nothing run again (:285 R1_TableModifyError_LeftOpen and :298 _Read, :311, :324,
//!   :447 R1_NoCloseTriggers_LeftOpen_Read).
//!
//! The same steps on a List, Worksheet, ListPlus, Document, ListPart, CardPart, NavigatePage and StandardDialog, and an
//! error raised through `Codeunit.Run` in OnModifyRecord or by a TestPage local to a procedure that ends after the failed
//! Close, are measured by the open probe (assumption `close-save-error-page-types`). On a List the Close itself (the text,
//! TestWrapped, no close trigger, the row as stored) is also pinned by pages/close-errors/CemTestPageCloseTests.al:522
//! (List_Close_AfterEdit_PageModifyRecordError) and :580 (List_Close_AfterEditTableRefuses). Only these steps are pinned:
//! any other TestPage call on such a page is refused, and so is a SetValue of a control that runs a validate trigger. Any
//! other page type refuses at the Close. A page run modally or by a handler, a page with a host or parts, a page opened
//! with OpenNew, and another error code keep the earlier behavior of `page_close`.

use super::*;
use al_builtins::page_op::{PageMethod, PageOp};

/// What the corpus measured of the steps of this module on one page type.
enum MeasuredPageType {
    Pinned,
    /// Measured by the open probe of assumption `close-save-error-page-types`.
    Assumed,
    /// Not measured: the page, for the refusal ("a page of type confirmationdialog", "a page without a PageType").
    No(String),
}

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

    /// After the close of `page_close`: the error of a failed save of a page the test opened becomes TestWrapped, and the page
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
        let shape = {
            let s = st.borrow();
            !s.modal && s.host.is_none() && s.parts.is_empty() && s.mode != crate::pages::PageMode::New
        } && self.ui_state.page_handler_depth == 0;
        if !shape {
            return None;
        }
        match self.close_save_error_page_type(st) {
            MeasuredPageType::Pinned => {}
            MeasuredPageType::Assumed => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CloseSaveErrorPageTypes)
            }
            MeasuredPageType::No(page) => {
                return Some(unsupported(format!(
                    "an AL error of the save of the row at TestPage.Close() of {page} (not pinned)"
                )));
            }
        }
        st.borrow_mut().close.save_failed_at_close();
        let mut wrapped = (**e).clone();
        wrapped.code = "TestWrapped".into();
        Some(Err(Signal::Error(Box::new(wrapped))))
    }

    /// Whether the steps of this module are measured on the type of page `st`: pinned for a Card (testpage/lifecycle/
    /// Y67CloseSaveError.al:239-428); measured by the open probe for a List, Worksheet, ListPlus, Document, ListPart,
    /// CardPart, NavigatePage and StandardDialog, each with the same answers as the Card (assumption
    /// `close-save-error-page-types`); not measured for any other type.
    fn close_save_error_page_type(&self, st: &St) -> MeasuredPageType {
        let facts = &self.engine.object_facts[st.borrow().object as usize];
        match &facts.page_type {
            Some(al_ir::PageType::Card) => MeasuredPageType::Pinned,
            Some(
                al_ir::PageType::List
                | al_ir::PageType::Worksheet
                | al_ir::PageType::ListPlus
                | al_ir::PageType::Document
                | al_ir::PageType::NavigatePage
                | al_ir::PageType::StandardDialog,
            ) => MeasuredPageType::Assumed,
            Some(al_ir::PageType::Other(t)) if t == "listpart" || t == "cardpart" => MeasuredPageType::Assumed,
            Some(t) => MeasuredPageType::No(format!("a page of type {}", t.lower())),
            None => MeasuredPageType::No("a page without a PageType".into()),
        }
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
