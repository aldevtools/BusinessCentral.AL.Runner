//! `TestPage.Close()` of a page whose save of the changed row fails with an AL Error (an error of the table's OnModify or
//! OnInsert, or of the page's OnModifyRecord or OnInsertRecord), pinned for a Card by testpage/lifecycle/Y67CloseSaveError.al:239-428:
//! - the Close raises the error with its own text and the code TestWrapped; OnQueryClosePage and OnClosePage do not run, and
//!   the row stays as stored (:239 R1_TableModifyError_SecondClose, :336 R1_PageModifyError_SecondClose, :409
//!   R1_NoCloseTriggers_TableModifyError on a Card without close triggers);
//! - the page still answers a field read with the value set, and accepts a SetValue (:256 R1_TableModifyError_CorrectedThenClose);
//! - a second Close() succeeds and runs no trigger and no save, also after a SetValue that removed the cause (:256);
//! - a page left open so ends the test with nothing run again (:285 R1_TableModifyError_LeftOpen and :298 _Read, :311, :324,
//!   :447 R1_NoCloseTriggers_LeftOpen_Read).
//!
//! The other page types are served in the states the open probe measured (assumption `close-save-error-page-types`), each
//! named by equality on what the test did since the page opened: the mode it opened in and the calls it made, the running
//! Close last (`CloseCell`, `close_cell`). A page type and a cell the probe measured together answer as the Card
//! (`row_at_close`), and the steps after the failed Close run flagged; a ConfirmationDialog and an API page do not save the
//! changed row at the Close at all. Any other cell or page type, a page run modally or by a handler, a page with a host or
//! parts, a page opened with OpenNew, a DelayedInsert page whose insert fails and another error code keep the earlier
//! behavior of `page_close`. Only the steps above are served: any other TestPage call on such a page is refused, and so is a
//! SetValue of a control that runs a validate trigger.

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

/// How sure the steps of this module are on one page type.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Measured {
    Pinned,
    /// Measured by the open probe of assumption `close-save-error-page-types`.
    Assumed,
}

/// What the client does with the changed row at `TestPage.Close()`.
#[derive(Clone, Copy, PartialEq, Eq)]
enum RowAtClose {
    /// It saves the row; a failed save is answered as on the Card.
    Saves(Measured),
    /// It does not save the row (no OnModifyRecord, no table trigger, no error) and asks OnQueryClosePage with `action`.
    DoesNotSave { action: &'static str },
}

/// The states of the probe's cells at the Close (corpus PR 2066, Y67CloseSaveError.al, codeunit "LT Y67 CS Tests 2",
/// `Failing<Type>` modes): the mode the page opened in, its mode now and the calls the test made on it since it opened.
#[derive(Clone, Copy, PartialEq, Eq)]
enum CloseCell {
    /// OpenEdit, GoToRecord, SetValue of a field outside the key, Close (mode 1).
    Modify,
    /// The same on OpenView (mode 3).
    ViewModify,
    /// OpenView, GoToRecord, the Edit action, SetValue of a field outside the key, Close (mode 4).
    ViewEditModify,
    /// OpenEdit, New(), SetValue of a field of the key, Close: the save is an insert (mode 5).
    Insert,
    /// OpenEdit, New(), SetValue of a field of the key, SetValue of a field outside it, Close (mode 7).
    InsertThenModify,
}

/// The page types the probe measured in the cells `Modify`, `ViewModify` and `Insert`.
const EIGHT: [&str; 8] = [
    "list",
    "worksheet",
    "listplus",
    "document",
    "listpart",
    "cardpart",
    "navigatepage",
    "standarddialog",
];

impl Session {
    /// The client's save of the row at a close (`close_with`): an AL Error of the save is noted for `page_close` and
    /// `close_modal_left_open`. A page that does not save a changed row at its Close saves nothing.
    pub(super) fn close_save_row(&mut self, st: &St) -> Result<(), Signal> {
        if matches!(self.row_at_close(st), Some(RowAtClose::DoesNotSave { .. })) && st.borrow().dirty {
            assume(Assumption::CloseSaveErrorPageTypes);
            st.borrow_mut().dirty = false;
            return Ok(());
        }
        let r = self.save_row(st);
        if let Err(Signal::Error(e)) = &r {
            self.pages.close_save_error = Some((**e).clone());
            self.pages.close_save_raised_in = self.error_raised_in;
        }
        r
    }

    /// The close action `TestPage.Close()` asks OnQueryClosePage with on a page that does not save its changed row.
    pub(super) fn close_action_without_save(&self, st: &St) -> Option<&'static str> {
        match self.row_at_close(st) {
            Some(RowAtClose::DoesNotSave { action }) => Some(action),
            Some(RowAtClose::Saves(_)) | None => None,
        }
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
        let Some(RowAtClose::Saves(measured)) = self.row_at_close(st) else {
            return None;
        };
        let assumed = measured == Measured::Assumed;
        if assumed {
            assume(Assumption::CloseSaveErrorPageTypes);
        }
        st.borrow_mut().close.save_failed_at_close(assumed);
        let mut wrapped = (**e).clone();
        wrapped.code = "TestWrapped".into();
        Some(Err(Signal::Error(Box::new(wrapped))))
    }

    /// What the client does with the changed row of `st` at the `TestPage.Close()` that runs now, where it is measured; `None`
    /// keeps the earlier behavior of `page_close`. A Card at the top level is pinned in every state it was not opened new in
    /// (testpage/lifecycle/Y67CloseSaveError.al:239-428); the other page types only in the cells the probe measured on them.
    fn row_at_close(&self, st: &St) -> Option<RowAtClose> {
        let top = {
            let s = st.borrow();
            !s.modal && s.host.is_none() && s.parts.is_empty() && self.ui_state.page_handler_depth == 0
        };
        if !top {
            return None;
        }
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type.as_ref();
        if page_type == Some(&al_ir::PageType::Card) {
            return (st.borrow().mode != PageMode::New).then_some(RowAtClose::Saves(Measured::Pinned));
        }
        let cell = self.close_cell(st)?;
        let page_type = page_type.map(al_ir::PageType::lower);
        let saves = RowAtClose::Saves(Measured::Assumed);
        match (page_type, cell) {
            // The eight types: Y67CloseSaveError.al:2883 "LT Y67 CS Tests 2" List_, Worksheet_, ListPlus_, Document_,
            // ListPart_, CardPart_, Navigate_ and StdDialog_ cells (the tests of the rounds before are in codeunit 93648).
            (Some(t), CloseCell::Modify | CloseCell::ViewModify) if EIGHT.contains(&t) => Some(saves),
            (Some(t), CloseCell::Insert) if EIGHT.contains(&t) && !self.states_delayed_insert(object) => Some(saves),
            // Edit action on a list: refused by main (TestAction.Invoke of the built-in Edit of a list without a card).
            (Some("document"), CloseCell::ViewEditModify) => Some(saves),
            // A page without a PageType, a HeadlinePart and a ConfigurationDialog: the Modify cell only.
            (None | Some("headlinepart" | "configurationdialog"), CloseCell::Modify) => Some(saves),
            (Some("promptdialog"), CloseCell::InsertThenModify) if self.prompt_layout_measured(object) => Some(saves),
            (Some("confirmationdialog"), CloseCell::Modify) => Some(RowAtClose::DoesNotSave { action: "Cancel" }),
            (Some("api"), CloseCell::Modify) => Some(RowAtClose::DoesNotSave { action: "OK" }),
            _ => None,
        }
    }

    /// The cell the page is in at the `TestPage.Close()` that runs now (`CloseCell`), `None` when the test did anything else
    /// on the page since it opened.
    fn close_cell(&self, st: &St) -> Option<CloseCell> {
        let (by_test, opened_in, mode) = {
            let s = st.borrow();
            (s.opened_by_test, s.opened_in, s.mode)
        };
        if !by_test {
            return None;
        }
        let calls = Self::test_calls_all_succeeded(st)?;
        let outside = |c: &TestCall| matches!(c, TestCall::Write(i) if self.control_outside_key(st, *i));
        let in_key = |c: &TestCall| matches!(c, TestCall::Write(i) if self.control_in_key(st, *i));
        let page = |m: PageMethod| TestCall::Page(m);
        use PageMode::{Edit, View};
        match (opened_in, mode, calls.as_slice()) {
            (Edit, Edit, [g, w, c])
                if *g == page(PageMethod::GoToRecord) && outside(w) && *c == page(PageMethod::Close) =>
            {
                Some(CloseCell::Modify)
            }
            (View, View, [g, w, c])
                if *g == page(PageMethod::GoToRecord) && outside(w) && *c == page(PageMethod::Close) =>
            {
                Some(CloseCell::ViewModify)
            }
            (View, Edit, [g, e, i, w, c])
                if *g == page(PageMethod::GoToRecord)
                    && *e == page(PageMethod::Edit)
                    && *i == TestCall::Other(PageMethod::Invoke)
                    && outside(w)
                    && *c == page(PageMethod::Close) =>
            {
                Some(CloseCell::ViewEditModify)
            }
            (Edit, Edit, [n, k, c]) if *n == page(PageMethod::New) && in_key(k) && *c == page(PageMethod::Close) => {
                Some(CloseCell::Insert)
            }
            (Edit, Edit, [n, k, w, c])
                if *n == page(PageMethod::New) && in_key(k) && outside(w) && *c == page(PageMethod::Close) =>
            {
                Some(CloseCell::InsertThenModify)
            }
            _ => None,
        }
    }

    /// The page states `DelayedInsert` (the probe's pages of the cells `Insert` state none: Y67CloseSaveError.al:7689-8327;
    /// the ones that state it behave otherwise, Y67CloseSaveError.al:5920 BD_*_TableInsertError_SecondClose).
    fn states_delayed_insert(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("DelayedInsert"))
    }

    /// The page is the PromptDialog the probe measured (Y67CloseSaveError.al:9117 page "LT Y67 CS R2 Prompt"): a temporary
    /// source table and one field in `area(Prompt)`, no page extension. Another layout fails in BC with an exception of the client.
    fn prompt_layout_measured(&self, object: usize) -> bool {
        let temporary = self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("SourceTableTemporary") && v.trim().eq_ignore_ascii_case("true"));
        let engine = self.engine();
        let page = engine.program.objects[object].page.as_ref();
        temporary
            && page.is_some_and(|p| {
                p.extensions.is_empty()
                    && matches!(p.prompt_controls.as_slice(), [n]
                        if p.controls.iter().any(|c| c.name == *n && c.kind == ir::ControlKind::Field))
            })
    }

    /// A second `Close()` of a page whose save failed at Close: it closes, with no trigger and no save (corpus:"LT Y67 CS Tests"/R1_TableModifyError_SecondClose,
    /// corpus:"LT Y67 CS Tests"/R1_TableModifyError_CorrectedThenClose; on a page type the probe measured, the cells of
    /// codeunit "LT Y67 CS Tests 2", flagged).
    pub(super) fn close_after_failed_save(&mut self, st: &St) -> Option<Result<Value, Signal>> {
        if !st.borrow().close.save_failed() {
            return None;
        }
        {
            let mut s = st.borrow_mut();
            if s.close.save_failed_assumed() {
                assume(Assumption::CloseSaveErrorPageTypes);
            }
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
            if c.page.borrow().close.save_failed_assumed() {
                assume(Assumption::CloseSaveErrorPageTypes);
            }
        }
        self.refuse_after_list_edit_back_control(c, method.method())?;
        self.refuse_unpinned_state_only(&c.page)
    }
}
