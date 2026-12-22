//! A save at `TestPage.Close()` that fails with an AL Error, and the pages whose Close saves nothing.
//!
//! A Card answers so, pinned by testpage/lifecycle/Y67CloseSaveError.al:244-433: the Close raises the error's text with the
//! code TestWrapped, OnQueryClosePage and OnClosePage do not run and the row stays as stored (:244, :341, :414); the page
//! still answers a field read and accepts a SetValue (:261); a second Close() runs no trigger and no save (:261); a page left
//! open so runs nothing at test end (:290, :303, :316, :329, :452).
//!
//! The other page types, row states and error codes run under the assumption `close-save-error-page-types` (corpus PR 2066):
//! `MEASURED` is the page type's answer per row, `SOURCES` the error codes of the save. `Error('')` raises nothing and closes
//! the page (`MEASURED_EMPTY`). What the triggers do, where the error is raised and which app it lives in are not facts of
//! the gate: Y67CloseSaveErrorBodies.al measures them as without effect. After the failed Close only the steps above are
//! served; on an assumed page any other call and a new open forget the failure and take `page_close`'s earlier path
//! (`forget_assumed_failed_save`). The pinned Card refuses them.
//!
//! A ConfirmationDialog and an API page with `DelayedInsert = true` save nothing at Close (`saves_nothing_at_close`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

/// How the test opened the page: OpenEdit, OpenView, or OpenView and then the Edit action.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Opened {
    Edit,
    View,
    ViewThenEdit,
}

/// The row the failing save writes: a changed stored row, or the new row of `New()` with its key set.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Row {
    Changed,
    New,
}

const EDIT: (Opened, Row) = (Opened::Edit, Row::Changed);
const VIEW: (Opened, Row) = (Opened::View, Row::Changed);
const VIEW_EDIT: (Opened, Row) = (Opened::ViewThenEdit, Row::Changed);
const NEW: (Opened, Row) = (Opened::Edit, Row::New);

/// The page type ("" states none) and the states measured on it, each with a cell of datatypes/testpage/close/LTY67CSLog.Codeunit.al
/// (corpus PR 2066). The Edit action on the other list types is refused earlier by main.
const MEASURED: &[(&str, &[(Opened, Row)])] = &[
    // Card_ cells; B_Card_TableInsertError_SecondClose; Y67CloseSaveError.al:244 pins the Card's existing row.
    ("card", &[EDIT, VIEW, VIEW_EDIT, NEW]),
    // List_TableModifyError_SecondClose, C_List_ViewMode_*, B_List_*
    ("list", &[EDIT, VIEW, NEW]),
    // Worksheet_*, B_Worksheet_*
    ("worksheet", &[EDIT, VIEW, NEW]),
    // ListPlus_*, B_ListPlus_*
    ("listplus", &[EDIT, VIEW, NEW]),
    // Document_*, B_Document_*, C_Document_EditAction_*
    ("document", &[EDIT, VIEW, VIEW_EDIT, NEW]),
    // ListPart_*, B_ListPart_*
    ("listpart", &[EDIT, VIEW, NEW]),
    // CardPart_*, B_CardPart_*
    ("cardpart", &[EDIT, VIEW, NEW]),
    // Navigate_*, B_Navigate_*
    ("navigatepage", &[EDIT, VIEW, NEW]),
    // StdDialog_*, B_StdDialog_*
    ("standarddialog", &[EDIT, VIEW, NEW]),
    // A_Default_*
    ("", &[EDIT]),
    // A_Headline_*
    ("headlinepart", &[EDIT]),
    // A_ConfigDlg_*
    ("configurationdialog", &[EDIT]),
    // A_Prompt_PageModifyError_LeftOpen and _Read: the row New() started is stored by the time of the Close. A temporary
    // source only, the one the probe's PromptDialog reads.
    ("promptdialog", &[EDIT]),
];

/// The page types on which `Error('')` was measured, an existing row after OpenEdit (Y67CloseSaveErrorBodies.al
/// GE_EmptyError_List_SecondClose and _Card_SecondClose).
const MEASURED_EMPTY: [&str; 2] = ["list", "card"];

/// The error codes the failing save was measured with (Y67CloseSaveErrorBodies.al, the G0 and GE_ cells).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Source {
    /// `Error` with a text or an ErrorInfo, `FieldError`, a failed `Get`: a second Close saves nothing.
    Plain,
    /// `TestField`: a second Close runs the save once more and drops its error (GE_TestField_*_SecondClose). Changed row only.
    TestField,
    /// A duplicate key, on the insert of a new row (GE_InsertDup_*_SecondClose).
    Duplicate,
}

const SOURCES: &[(&str, Source, &[Row])] = &[
    ("Dialog", Source::Plain, &[Row::Changed, Row::New]),
    ("NCLCSRTS:TableErrorStr", Source::Plain, &[Row::Changed, Row::New]),
    ("DB:RecordNotFound", Source::Plain, &[Row::Changed, Row::New]),
    ("TestField", Source::TestField, &[Row::Changed]),
    ("DB:RecordExists", Source::Duplicate, &[Row::New]),
];

impl Session {
    /// The client's save of the row at a close (`close_with`): an AL Error of the save is noted for `page_close` and
    /// `close_modal_left_open`. A page that saves nothing at Close keeps the stored row.
    pub(super) fn close_save_row(&mut self, st: &St) -> Result<(), Signal> {
        if self.saves_nothing_at_close(st).is_some() {
            st.borrow_mut().dirty = false;
            return Ok(());
        }
        st.borrow_mut().close.saving = true;
        let r = self.save_row(st);
        st.borrow_mut().close.saving = false;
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
        let code = std::mem::take(&mut self.pages.close_save_error)?.code;
        let Err(Signal::Error(e)) = r else { return None };
        if !self.top_level(st) {
            return None;
        }
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page_type = engine.object_facts[object].page_type_lower();
        let card = page_type == "card";
        // The pinned Card: main's condition. Everything else is measured by the probe only.
        let pinned = card && code == "Dialog" && !e.message.is_empty() && st.borrow().mode != PageMode::New;
        let state = self.close_state(st);
        if code == "Dialog" && e.message.is_empty() {
            if state != Some(EDIT) || !MEASURED_EMPTY.contains(&page_type) {
                return None;
            }
            assume(Assumption::CloseSaveErrorPageTypes);
            st.borrow_mut().dirty = false;
            self.mark_closed_by_test(st);
            return Some(Ok(Value::Null));
        }
        let mut retries = false;
        if !pinned {
            let (opened, row) = state?;
            let measured = MEASURED
                .iter()
                .any(|(t, states)| *t == page_type && states.contains(&(opened, row)));
            let (_, source, _) = SOURCES.iter().find(|(c, _, rows)| *c == code && rows.contains(&row))?;
            if !measured || (page_type == "promptdialog" && !self.page_rec(st).borrow().temporary) {
                return None;
            }
            retries = *source == Source::TestField;
            assume(Assumption::CloseSaveErrorPageTypes);
        }
        st.borrow_mut().close.save_failed_at_close(!pinned);
        if !pinned {
            // The control the failed Close wrote last: the one correction of it is the measured follow-up.
            let edited = match Self::test_calls_all_succeeded(st).as_deref() {
                Some([.., TestCall::Write(i), TestCall::Page(PageMethod::Close)]) => Some(*i),
                _ => None,
            };
            st.borrow_mut().close.note_assumed_edit(edited, retries);
        }
        let mut wrapped = (**e).clone();
        wrapped.code = "TestWrapped".into();
        Some(Err(Signal::Error(Box::new(wrapped))))
    }

    /// How the test opened the page and which row its save writes, `None` for a state outside `MEASURED`'s.
    fn close_state(&mut self, st: &St) -> Option<(Opened, Row)> {
        let (by_test, opened_in, mode, draft) = {
            let s = st.borrow();
            (s.opened_by_test, s.opened_in(), s.mode, s.draft)
        };
        if !by_test {
            return None;
        }
        let opened = match (opened_in, mode) {
            (PageMode::Edit, PageMode::Edit) => Opened::Edit,
            (PageMode::Edit, PageMode::New) if draft => Opened::Edit,
            (PageMode::View, PageMode::View) => Opened::View,
            (PageMode::View, PageMode::Edit) => Opened::ViewThenEdit,
            _ => return None,
        };
        if !draft {
            return Some((opened, Row::Changed));
        }
        // A DelayedInsert page's failing insert behaves otherwise (the BD_ cells are not served), and a blank key is not a
        // cell.
        let object = st.borrow().object as usize;
        (!self.delayed_insert_true(object) && self.key_is_set(st)).then_some((opened, Row::New))
    }

    /// Some field of the new row's primary key holds a value.
    fn key_is_set(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let rec = rec.borrow();
        let keys = &self.engine.program.objects[rec.table as usize].table;
        keys.as_ref().is_some_and(|t| {
            t.keys[0]
                .iter()
                .any(|&f| !matches!(&rec.fields[f], Value::Code(s) | Value::Text(s) if s.as_str().is_empty()))
        })
    }

    /// The page is at the top level (not modal, not run by a handler, no host) and no part holds an unsaved row.
    fn top_level(&self, st: &St) -> bool {
        let s = st.borrow();
        !s.modal
            && s.host.is_none()
            && self.ui_state.page_handler_depth == 0
            && s.parts.iter().all(|(_, p)| !p.borrow().dirty)
    }

    fn delayed_insert_true(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("DelayedInsert") && v.trim().eq_ignore_ascii_case("true"))
    }

    /// The close action of a page that saves nothing of its changed row at Close, clean or failing: a ConfirmationDialog
    /// (Cancel) and an API page with `DelayedInsert = true` (OK), opened with OpenEdit (Y67CloseSaveErrorCleanSave.al
    /// E_ConfirmDlg_CleanEdit_Close, _CleanInsert_Close, E_Api_CleanEdit_Close; with DelayedInsert on a ConfirmationDialog,
    /// Y67CloseSaveErrorDelayed.al:394-505; the failing saves, LTY67CSLog A_ConfirmDlg_* and A_Api_*). `None` keeps
    /// `page_close`'s earlier path, also for a page with nothing to save. After a denied `New()` the API page asks OK too.
    pub(super) fn saves_nothing_at_close(&self, st: &St) -> Option<&'static str> {
        let (object, pending) = {
            let s = st.borrow();
            let by_edit = s.opened_by_test && s.opened_in() == PageMode::Edit;
            (s.object as usize, by_edit && (s.dirty || s.new_denied_by_rule))
        };
        if !pending || !self.top_level(st) {
            return None;
        }
        let action = match self.engine.object_facts[object].page_type_lower() {
            "confirmationdialog" => "Cancel",
            "api" if self.delayed_insert_true(object) => "OK",
            _ => return None,
        };
        assume(Assumption::CloseSaveErrorPageTypes);
        Some(action)
    }

    /// `TestPage.New()` on an API page with `DelayedInsert = true` opened with OpenEdit fails with the code
    /// DB:ClientInsertDenied; the text is language dependent in the probe (Y67CloseSaveErrorCleanSave.al
    /// E_Api_CleanInsert_Close observes the code only), so it is not pinned.
    pub(super) fn api_new_denied(&self, st: &St) -> Option<Signal> {
        let denied = {
            let s = st.borrow();
            let object = s.object as usize;
            s.opened_by_test
                && s.opened_in() == PageMode::Edit
                && self.engine.object_facts[object].page_type_lower() == "api"
                && self.delayed_insert_true(object)
        } && self.top_level(st);
        denied.then(|| {
            // The failure of this New() is this rule's (`saves_nothing_at_close`), not an error of main's own checks.
            st.borrow_mut().new_denied_by_rule = true;
            assume(Assumption::CloseSaveErrorPageTypes);
            Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
                "DB:ClientInsertDenied",
                "the text of TestPage.New() on an API page (language dependent in the probe)",
            )))
        })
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
    /// corpus:"LT Y67 CS Tests"/R1_TableModifyError_CorrectedThenClose; on a page type the probe measured, the cells of
    /// codeunit "LT Y67 CS Tests 2", flagged).
    pub(super) fn close_after_failed_save(&mut self, st: &St) -> Option<Result<Value, Signal>> {
        if !st.borrow().close.save_failed() {
            return None;
        }
        // A TestField failure saves once more here and drops the error (`Source::TestField`).
        if st.borrow().close.retries_save()
            && let Err(e) = self.close_save_row(st)
            && !matches!(e, Signal::Error(_))
        {
            return Some(Err(e));
        }
        self.pages.close_save_error = None;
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

    /// A page whose failed save at Close was on a page type only the probe measured forgets the failure: a later call the
    /// probe did not measure, and a new open, are as on a page that never failed. `true` when it did.
    pub(super) fn forget_assumed_failed_save(&self, st: &St) -> bool {
        let assumed = {
            let s = st.borrow();
            s.close.save_failed() && s.close.save_failed_assumed()
        };
        if assumed {
            st.borrow_mut().close.save_failure_cleared();
        }
        assumed
    }

    /// Whether a SetValue of control `idx` runs no validate trigger: the control has none, nor its field, nor an extension.
    fn control_runs_no_validate(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        page_of(&engine, st).controls[idx].trigger("onvalidate").is_none()
            && self.control_field(st, idx).is_some_and(|f| {
                f.on_validate.is_none() && f.ext_before_validate.is_empty() && f.ext_after_validate.is_empty()
            })
    }

    /// Refuses a TestPage call on a page whose save failed at Close (only a second Close is pinned).
    pub(super) fn refuse_after_failed_close_save(&self, st: &St) -> Result<(), Signal> {
        // A page type only the probe measured: a call it did not measure takes the earlier path, as on a page without the mark.
        if self.forget_assumed_failed_save(st) {
            return Ok(());
        }
        if st.borrow().close.save_failed() {
            return unsupported(
                "a TestPage call on a page whose save failed at TestPage.Close(), other than Close (not pinned)",
            );
        }
        Ok(())
    }

    /// The check of `refuse_unpinned_state` for a control call: on a page whose save failed at Close, only a field read and a
    /// SetValue of a control that runs no validate trigger are pinned (corpus:"LT Y67 CS Tests"/R1_TableModifyError_SecondClose, corpus:"LT Y67 CS Tests"/R1_TableModifyError_CorrectedThenClose).
    pub(super) fn refuse_unpinned_control_state(
        &self,
        c: &ControlRef,
        method: PageOp,
        assigns: bool,
    ) -> Result<(), Signal> {
        self.refuse_after_part_insert(&c.page, None, self.static_caption_read(c, method.method()))?;
        // After a failed Close of a page the probe measured: a field read, the one correction of the edited control and, as it
        // changes nothing, an Editable read keep the failure; any other call forgets it and takes main's path.
        let measured_call = match (method.method(), &c.target) {
            (PageMethod::Value, ControlTarget::Control(idx)) if !assigns => {
                self.control_runs_no_validate(&c.page, *idx)
            }
            (PageMethod::Editable, _) => true,
            // `Ctl.Value := x` is a SetValue (controls.rs: the setter form of the property).
            (PageMethod::SetValue | PageMethod::Value, ControlTarget::Control(idx)) => {
                self.control_runs_no_validate(&c.page, *idx)
                    && (!c.page.borrow().close.save_failed_assumed()
                        || c.page.borrow_mut().close.take_assumed_correction(*idx))
            }
            _ => false,
        };
        if !measured_call {
            self.forget_assumed_failed_save(&c.page);
        }
        if c.page.borrow().close.save_failed() {
            let ControlTarget::Control(idx) = c.target else {
                return self.refuse_after_failed_close_save(&c.page);
            };
            let set_value_pinned =
                self.control_runs_no_validate(&c.page, idx) && !c.page.borrow().close.save_failed_at_set_value();
            let assumed_assign = assigns && c.page.borrow().close.save_failed_assumed() && measured_call;
            let assumed_read = method.method() == PageMethod::Editable && c.page.borrow().close.save_failed_assumed();
            if !(method.method() == PageMethod::Value && (!assigns || assumed_assign)
                || method.method() == PageMethod::SetValue && set_value_pinned
                || assumed_read)
            {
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
