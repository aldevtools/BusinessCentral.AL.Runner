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
//! A ConfirmationDialog and an API page with `DelayedInsert = true` save nothing at Close (`saves_nothing_at_close`). A new
//! row started after OpenView is inserted at the Close, not at the next control (`insert_waits_for_close`).

use super::modify_record_xrec::PageSave;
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

/// How the page is asked to close (`close_with`'s caller).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Route {
    /// `TestPage.Close()`.
    TestClose,
    /// A built-in action the test invokes: OK, Cancel, Yes, No.
    Builtin,
    /// Every other close: `CurrPage.Close()`, the platform's close after a handler, a page run.
    Other,
}

const EDIT: (Opened, Row) = (Opened::Edit, Row::Changed);
const VIEW: (Opened, Row) = (Opened::View, Row::Changed);
const VIEW_EDIT: (Opened, Row) = (Opened::ViewThenEdit, Row::Changed);
const NEW: (Opened, Row) = (Opened::Edit, Row::New);
const VIEW_NEW: (Opened, Row) = (Opened::View, Row::New);
const VIEW_EDIT_NEW: (Opened, Row) = (Opened::ViewThenEdit, Row::New);

/// The page type ("" states none) and the states measured on it, each with a cell of datatypes/testpage/close/LTY67CSLog.Codeunit.al
/// (corpus PR 2066). The Edit action on the other list types is refused earlier by main.
const MEASURED: &[(&str, &[(Opened, Row)])] = &[
    // R1_ cells (the Card of codeunit "LT Y67 CS Tests"); B_Card_TableInsertError_SecondClose; Y67CloseSaveError.al:244 pins the Card's existing row.
    // New() after OpenView: corpus PR 2507 TC_Card_N_N_DLG_NONE_V; after OpenView and Edit: TC_Card_N_I_DLG_SET_VE.
    ("card", &[EDIT, VIEW, VIEW_EDIT, NEW, VIEW_NEW, VIEW_EDIT_NEW]),
    // List_TableModifyError_SecondClose, C_List_ViewMode_*, B_List_*; TC_List_N_I_DLG_SET_V. No state after the Edit
    // action: the measured cells (TC_List_N_C_DLG_SET_VE) call Edit on a list without a card opened with OpenView, which
    // `switch_list_without_card` refuses, and a list with a card opens the card. OpenView, View, Edit is refused the same way.
    ("list", &[EDIT, VIEW, NEW, VIEW_NEW]),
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
    // A_Default_*; corpus PR 2507 TC_None_N_C_DLG_SET_V, TC_None_N_I_DLG_NONE_E, TC_None_N_C_DLG_SET_VE
    ("", &[EDIT, VIEW, VIEW_EDIT, NEW]),
    // A_Headline_*; the correction after the failed Close: corpus PR 2507 TC_Headline_N_C_DLG_SET_E, TC_Headline_N_C_TF_SET_E
    ("headlinepart", &[EDIT]),
    // A_ConfigDlg_*; corpus PR 2507 TC_ConfigDlg_N_C_DLG_SET_E, TC_ConfigDlg_N_C_TF_SET_E
    ("configurationdialog", &[EDIT]),
    // A_Prompt_PageModifyError_LeftOpen and _Read: the row New() started is stored by the time of the Close. A temporary
    // source only, the one the probe's PromptDialog reads.
    ("promptdialog", &[EDIT]),
];

/// The page types on which `Error('')` was measured after OpenEdit: an existing row (Y67CloseSaveErrorBodies.al
/// GE_EmptyError_List_SecondClose and _Card_SecondClose) and a new row whose insert is pending (corpus PR 2507
/// TC_Card_N_I_EMPTY_NONE_E, TC_List_N_I_EMPTY_NONE_E).
const MEASURED_EMPTY: [&str; 2] = ["list", "card"];

/// The error codes the failing save was measured with (Y67CloseSaveErrorBodies.al, the G0 and GE_ cells).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Source {
    /// `Error` with a text or an ErrorInfo, `FieldError`, a failed `Get`: a second Close saves nothing.
    Plain,
    /// `TestField`: a second Close runs the save once more and drops its error (GE_TestField_*_SecondClose; a new row,
    /// corpus PR 2507 TC_Card_N_I_TF_NONE_E). A save that succeeds then goes on with the close (TC_Card_N_C_TF_SET_E).
    TestField,
}

const SOURCES: &[(&str, Source, &[Row])] = &[
    ("Dialog", Source::Plain, &[Row::Changed, Row::New]),
    ("NCLCSRTS:TableErrorStr", Source::Plain, &[Row::Changed, Row::New]),
    ("DB:RecordNotFound", Source::Plain, &[Row::Changed, Row::New]),
    ("TestField", Source::TestField, &[Row::Changed, Row::New]),
    // GE_InsertDup_*_SecondClose; a changed row, corpus PR 2507 TC_List_N_C_EXISTS_NONE_E.
    ("DB:RecordExists", Source::Plain, &[Row::Changed, Row::New]),
];

/// The kind of the failing save's error code, if it was measured on this row.
fn measured_source(code: &str, row: Row) -> Option<Source> {
    let (_, source, _) = SOURCES.iter().find(|(c, _, rows)| *c == code && rows.contains(&row))?;
    Some(*source)
}

impl Session {
    /// The client's save of the row at a close (`close_with`): an AL Error of the save is noted for `page_close` and
    /// `close_modal_left_open`. A page that saves nothing at Close keeps the stored row.
    pub(super) fn close_save_row(&mut self, st: &St, route: Route) -> Result<(), Signal> {
        // Before `measured_state` below asks for the stored row: that is no look at the early store.
        self.early_store_ends(st);
        if self.saves_nothing_at_close(st, route).is_some() {
            st.borrow_mut().dirty = false;
            return Ok(());
        }
        // A trigger's DB:RecordNotFound is the save's own error (draft.rs) only where a cell measures the failed save.
        let measured = route == Route::TestClose && self.top_level(st) && self.measured_state(st).is_some();
        st.borrow_mut().close.saving = measured;
        let left = route == Route::TestClose && {
            let s = st.borrow();
            s.save_failed_beside_action || s.close.save_failed()
        };
        let save = left.then(|| PageSave::LeftEdit(Rc::as_ptr(&self.page_rec(st)) as usize));
        let outer = std::mem::replace(&mut self.pages.page_save, save);
        let r = self.save_row(st);
        self.pages.page_save = outer;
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
        // A TestField error held before an action left the edit for this Close: its save fails once more and the error is dropped,
        // as at the second Close after a failed one (`close_after_failed_save`; cells M02CardTestField and M05ListTestField).
        if code == "TestField" && st.borrow().save_failed_beside_action && self.measured_state(st).is_some() {
            assume(Assumption::TestPageRowReread);
            assume(Assumption::CloseSaveErrorPageTypes);
            {
                let mut s = st.borrow_mut();
                (s.dirty, s.save_failed_beside_action) = (false, false);
            }
            self.mark_closed_by_test(st);
            return Some(Ok(Value::Null));
        }
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page_type = engine.object_facts[object].page_type_lower();
        let card = page_type == "card";
        // The pinned Card: main's condition. Everything else is measured by the probe only.
        // The pin's Card has no part; a Card with parts answers the same under the assumption (TC_PartShown_N_C_DLG_SET_E).
        let pinned = card
            && code == "Dialog"
            && !e.message.is_empty()
            && st.borrow().mode != PageMode::New
            && st.borrow().parts.is_empty();
        let state = self.close_state(st);
        if code == "Dialog" && e.message.is_empty() {
            if !matches!(state, Some(s) if s == EDIT || s == NEW) || !MEASURED_EMPTY.contains(&page_type) {
                return None;
            }
            assume(Assumption::CloseSaveErrorPageTypes);
            st.borrow_mut().dirty = false;
            self.mark_closed_by_test(st);
            return Some(Ok(Value::Null));
        }
        let mut retries = false;
        if !pinned {
            let (_, row) = self.measured_state(st)?;
            let source = measured_source(&code, row).or_else(|| {
                // Every other error of the save of a changed row, also a dialog's, is held as Error() is (cells SM_N_C, PM_N_C,
                // RR_N_C, X_C and DM_C).
                let held =
                    row == Row::Changed && self.holds_every_save_error(st) && !self.stopped_before_any_write(&code);
                held.then(|| assume(Assumption::TestPageRowReread))
                    .map(|()| Source::Plain)
            })?;
            retries = source == Source::TestField;
            assume(Assumption::CloseSaveErrorPageTypes);
        }
        st.borrow_mut().close.save_failed_at_close(!pinned);
        // The pinned Card's row is a stored one. A pending new row is inserted once corrected (`note_failed_edit`), under
        // the assumption when the next Close inserts it (corpus PR 2507 TC_Card_N_I_DLG_SET_E).
        if !pinned || st.borrow().draft {
            self.note_failed_edit(st, retries);
        }
        let mut wrapped = (**e).clone();
        wrapped.code = "TestWrapped".into();
        Some(Err(Signal::Error(Box::new(wrapped))))
    }

    /// The control the failed close wrote last: the one correction of it is the measured follow-up. A changed row's
    /// change is dropped by then; a new row whose insert is pending is inserted at the next Close once corrected
    /// (corpus PR 2507 TC_Card_N_C_DLG_SET_E, TC_List_N_I_DLG_SET_E).
    fn note_failed_edit(&mut self, st: &St, retries: bool) {
        let edited = match Self::test_calls_all_succeeded(st).as_deref() {
            // `Close()`, or a built-in action's `OK().Invoke()`.
            Some([.., TestCall::Write(i), TestCall::Page(PageMethod::Close)])
            | Some(
                [
                    ..,
                    TestCall::Write(i),
                    TestCall::Page(PageMethod::OK | PageMethod::Cancel | PageMethod::Yes),
                    TestCall::Other(PageMethod::Invoke),
                ],
            ) => Some(*i),
            _ => None,
        };
        // A pending insert runs again after its key is corrected (TC_List_N_I_DLG_SET_E), not after another field
        // (TC_Card_N_N_DLG_SET_V).
        let pending_key = st.borrow().draft && edited.is_some_and(|i| !self.control_outside_key(st, i));
        st.borrow_mut().close.note_assumed_edit(edited, retries, pending_key);
    }

    /// The failed save of a built-in action (`close_with`'s swallowed error) on a page the test opened: nothing is
    /// raised and the page stays open, and the next `TestPage.Close()` answers as after a failed Close (corpus PR 2507
    /// OK_Card_N_C_DLG_NONE_E, OK_List_N_C_DLG_NONE_E, OK_None_N_I_DLG_NONE_E, OK_Std_N_C_DLG_NONE_E,
    /// CANCEL_Std_N_C_DLG_NONE_E, OK_Prompt_S_C_DLG_NONE_E, OK_PartShown_N_C_DLG_NONE_E). After a TestField error and
    /// `Error('')` the action runs the save a second time (OK_Card_N_C_TF_NONE_E, OK_Card_N_C_EMPTY_NONE_E). A
    /// ConfirmationDialog's next Close is its own (`saves_nothing_at_close`).
    pub(super) fn after_failed_builtin_save(
        &mut self,
        st: &St,
        e: &al_builtins::native::AlError,
    ) -> Result<(), Signal> {
        const TYPES: [&str; 5] = ["card", "list", "", "standarddialog", "promptdialog"];
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page_type = engine.object_facts[object].page_type_lower();
        if !self.top_level(st) || !TYPES.contains(&page_type) {
            return Ok(());
        }
        let Some((_, row)) = self.measured_state(st) else {
            return Ok(());
        };
        let empty = e.code == "Dialog" && e.message.is_empty();
        let Some(source) = measured_source(&e.code, row) else {
            return Ok(());
        };
        if empty && !(page_type == "card" && row == Row::Changed) {
            return Ok(());
        }
        // The action itself answers as on main (and as corpus Y45SaveBeforeAction.al Card_ModifyError_OK pins on a Card), so
        // it is not flagged: the mark below flags the later steps it changes. Only the second save is a step of its own.
        let retries = empty || source == Source::TestField;
        if retries {
            assume(Assumption::CloseSaveErrorPageTypes);
            if let Err(again) = self.save_row(st)
                && !matches!(again, Signal::Error(_))
            {
                return Err(again);
            }
        }
        st.borrow_mut().close.save_failed_at_close(true);
        self.note_failed_edit(st, retries);
        Ok(())
    }

    /// `No()` on a ConfirmationDialog closes it although the save of its changed row failed with an `Error` text: the row
    /// keeps the stored values, then OnQueryClosePage and OnClosePage run (corpus PR 2507 NO_Dlg_N_C_DLG_NONE_E).
    pub(super) fn closes_despite_failed_save(
        &mut self,
        st: &St,
        action: &str,
        e: &al_builtins::native::AlError,
    ) -> bool {
        let object = st.borrow().object as usize;
        let measured = action == "No"
            && self.engine.object_facts[object].page_type_lower() == "confirmationdialog"
            && e.code == "Dialog"
            && !e.message.is_empty()
            && self.top_level(st)
            && self.close_state(st) == Some(EDIT);
        if measured {
            assume(Assumption::CloseSaveErrorPageTypes);
            st.borrow_mut().dirty = false;
        }
        measured
    }

    /// `close_state` when `MEASURED` holds it for the page's type.
    fn measured_state(&mut self, st: &St) -> Option<(Opened, Row)> {
        let state = self.close_state(st)?;
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page_type = engine.object_facts[object].page_type_lower();
        let measured = MEASURED
            .iter()
            .any(|(t, states)| *t == page_type && states.contains(&state));
        (measured && (page_type != "promptdialog" || self.page_rec(st).borrow().temporary)).then_some(state)
    }

    /// How the test opened the page and which row its save writes, `None` for a state outside `MEASURED`'s.
    fn close_state(&mut self, st: &St) -> Option<(Opened, Row)> {
        let (by_test, opened_in, mode, draft) = {
            let s = st.borrow();
            (s.opened_by_test, s.opened_in(), s.mode, s.draft)
        };
        if !by_test || !self.has_source(st) {
            return None;
        }
        let opened = match (opened_in, mode) {
            (PageMode::Edit, PageMode::Edit) => Opened::Edit,
            (PageMode::Edit, PageMode::New) if draft => Opened::Edit,
            (PageMode::View, PageMode::View) => Opened::View,
            (PageMode::View, PageMode::New) if draft => Opened::View,
            (PageMode::View, PageMode::Edit) => Opened::ViewThenEdit,
            _ => return None,
        };
        // A changed row of a cell is a stored one. A row the page's insert left unstored (an extension's OnInsertRecord
        // answered false) keeps the platform's own error code (corpus:"LT UE Trigger Tests"/NewRow_FirstExtensionAnswersFalse).
        if !draft {
            let rec = self.page_rec(st);
            let stored = matches!(self.gate_read(|s| s.stored_row(&rec)), Ok(Some(_)));
            return stored.then_some((opened, Row::Changed));
        }
        // A DelayedInsert page's failing insert behaves otherwise (the BD_ cells are not served), and a blank key is not a
        // cell.
        (!self.page_property_true(st, "DelayedInsert") && self.key_is_set(st)).then_some((opened, Row::New))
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

    /// The close action of a page that saves nothing of its changed row at Close, clean or failing: a
    /// ConfirmationDialog (Cancel) and an API page with `DelayedInsert = true` (OK), opened by the test with OpenEdit
    /// (Y67CloseSaveErrorCleanSave.al E_ConfirmDlg_CleanEdit_Close, _CleanInsert_Close, E_Api_CleanEdit_Close; with
    /// DelayedInsert on a ConfirmationDialog, Y67CloseSaveErrorDelayed.al:394-505; the failing saves, LTY67CSLog
    /// A_ConfirmDlg_* and A_Api_*). `None` keeps `page_close`'s earlier path, also for a page with nothing to save.
    /// After a denied `New()` the API page asks OK too.  The route decides on a ConfirmationDialog: only
    /// `TestPage.Close()` saves nothing, Yes and No save (corpus PR 2507 YES_Dlg_N_C_OK_NONE_E, NO_Dlg_N_C_OK_NONE_E).
    /// Opened with OpenView, a changed stored row answers the same (TC_Dlg_N_C_DLG_NONE_V, TC_Dlg_N_C_TF_NONE_V). An
    /// API page saves nothing at OK either (OK_Api_N_C_OK_NONE_E), also run by RunModal on a changed row and confirmed
    /// in its handler (MOK_Api_N_C_OK_NONE_E). A temporary source answers the same (TC_Dlg_S_C_OK_NONE_E,
    /// TC_Dlg_T_C_OK_NONE_E, TC_Api_S_C_OK_NONE_E, TC_Api_T_C_OK_NONE_E).
    pub(super) fn saves_nothing_at_close(&self, st: &St, route: Route) -> Option<&'static str> {
        let (object, by_edit, by_view, run_modal, pending) = {
            let s = st.borrow();
            let edit = s.opened_in() == PageMode::Edit;
            (
                s.object as usize,
                s.opened_by_test && edit,
                s.opened_by_test && s.opened_in() == PageMode::View && s.mode == PageMode::View && !s.draft && s.dirty,
                !s.opened_by_test && edit && s.modal && !s.lookup && s.host.is_none() && s.dirty && !s.draft,
                s.dirty || s.new_denied_by_rule,
            )
        };
        let top = pending && self.top_level(st);
        let action = match (self.engine.object_facts[object].page_type_lower(), route) {
            ("confirmationdialog", Route::TestClose) if top && (by_edit || by_view) => "Cancel",
            ("api", Route::TestClose | Route::Builtin)
                if top && by_edit && self.page_property_true(st, "DelayedInsert") =>
            {
                "OK"
            }
            ("api", Route::Builtin) if run_modal && self.page_property_true(st, "DelayedInsert") => "OK",
            _ => return None,
        };
        assume(Assumption::CloseSaveErrorPageTypes);
        Some(action)
    }

    /// A new row of a Card or List the test opened with OpenView is not inserted when the test moves to its next control:
    /// the insert is still pending at Close (corpus PR 2507 TC_Card_N_N_DLG_NONE_V, TC_List_N_N_DLG_SET_V). After the Edit
    /// action it is inserted at that control, as after OpenEdit (TC_Card_N_N_DLG_NONE_VE, TC_List_N_N_DLG_SET_VE). After the
    /// View action, also following the Edit action, it waits for the Close again (close-save-error-page-types, corpus PR
    /// 2507; BC 28.5 standalone run, Card: TC_Card_N_N_DLG_NONE_VV and _VEV), so the mode alone decides.
    pub(super) fn insert_waits_for_close(&self, st: &St) -> bool {
        let (object, by_view) = {
            let s = st.borrow();
            let by_view = s.opened_by_test && s.opened_in() == PageMode::View && s.mode == PageMode::View && s.draft;
            (s.object as usize, by_view)
        };
        let waits = by_view
            && self.top_level(st)
            && matches!(self.engine.object_facts[object].page_type_lower(), "card" | "list");
        if waits {
            assume(Assumption::CloseSaveErrorPageTypes);
        }
        waits
    }

    /// `TestPage.New()` on an API page with `DelayedInsert = true` opened with OpenEdit fails with the code
    /// DB:ClientInsertDenied; the text is language dependent in the probe (Y67CloseSaveErrorCleanSave.al
    /// E_Api_CleanInsert_Close observes the code only), so it is not pinned. Corpus PR 2507: TC_Api_N_N_NEW_DENIED_E,
    /// TC_Api_S_N_NEW_DENIED_E, TC_Api_T_N_NEW_DENIED_E.
    pub(super) fn api_new_denied(&self, st: &St) -> Option<Signal> {
        let denied = {
            let s = st.borrow();
            let object = s.object as usize;
            s.opened_by_test
                && s.opened_in() == PageMode::Edit
                && self.engine.object_facts[object].page_type_lower() == "api"
                && self.page_property_true(st, "DelayedInsert")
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
        // A save that succeeds now goes on with the close: OnQueryClosePage and OnClosePage run (corpus PR 2507
        // TC_Card_N_C_TF_SET_E, TC_List_N_I_DLG_SET_E).
        if st.borrow().close.retries_save() {
            // Also the pinned Card's pending new row: a retry is not what Y67CloseSaveError.al pins.
            assume(Assumption::CloseSaveErrorPageTypes);
            match self.close_save_row(st, Route::TestClose) {
                Ok(()) => {
                    st.borrow_mut().close.save_failure_cleared();
                    return None;
                }
                Err(Signal::Error(_)) => {}
                Err(e) => return Some(Err(e)),
            }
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

    /// `ValidationErrorCount()` right after a `Close()` whose save of a changed row failed: 1, and the failure stays (assumption
    /// `testpage-row-reread`, cells SM_N_C, ERS_C, DT_C and TFS_C). `None` for every other state.
    pub(super) fn error_count_after_failed_close(&self, st: &St) -> Option<Value> {
        let s = st.borrow();
        let held = s.close.save_failed_and_uncorrected() && !s.draft && self.holds_every_save_error(st);
        held.then(|| {
            assume(Assumption::TestPageRowReread);
            Value::Integer(1)
        })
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
        // `Ctl.Value := x` is a SetValue.
        let call = match method.method() {
            PageMethod::Value if assigns => PageMethod::SetValue,
            m => m,
        };
        self.refuse_after_swallowed_part_save(&c.page, call, Some(&c.target))?;
        self.refuse_action_while_insert_waits(&c.page, call)?;
        // After a failed Close of a page the probe measured: a field read, the one correction of the edited control and, as it
        // changes nothing, an Editable read keep the failure; any other call forgets it and takes main's path.
        let measured_call = match (method.method(), &c.target) {
            (PageMethod::Value, ControlTarget::Control(idx)) if !assigns => {
                self.control_runs_no_validate(&c.page, *idx)
            }
            (PageMethod::Editable, _) => true,
            // `Ctl.Value := x` is a SetValue (controls.rs: the setter form of the property).
            (PageMethod::SetValue | PageMethod::Value, ControlTarget::Control(idx)) => {
                self.control_runs_no_validate(&c.page, *idx) && {
                    let corrected = c.page.borrow_mut().close.take_assumed_correction(*idx);
                    corrected || !c.page.borrow().close.save_failed_assumed()
                }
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
            let assumed_read = method.method() == PageMethod::Editable && c.page.borrow().close.save_failed_assumed();
            // A page the probe measured reaches here only with a measured call; the pinned Card takes `Value`, read or
            // assigned, as main did.
            if !(method.method() == PageMethod::Value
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
        if !assigns && super::runobject::reads_outside_view(&c.page, method.method()) {
            return Ok(());
        }
        self.refuse_unpinned_state_only(&c.page)
    }
}
