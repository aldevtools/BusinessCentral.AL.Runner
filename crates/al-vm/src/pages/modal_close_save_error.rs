//! The platform's close of a modal page a ModalPageHandler returned from without closing it, when the save of the edited row
//! raises an AL error (al-runner issue 7400).
//!
//! Pinned by corpus:"CEM Modal Handler Tests" (BC 27.5, 28.5, 29.0): on a Card and a List with no parts, run by a
//! static `Page.RunModal` or a Page variable's `RunModal`, whose handler edited an existing row and returned, the save at close
//! raises the error of the page's OnModifyRecord (corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerEditReturns_PageModifyRecordError, corpus:"CEM Modal Handler Tests"/ListStaticRunModal_HandlerEditReturns_PageModifyRecordError
//! ListStaticRunModal_HandlerEditReturns_PageModifyRecordError, corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerTableRefusesReturns_PageModifyRecordError, corpus:"CEM Modal Handler Tests"/ListStaticRunModal_HandlerTableRefusesReturns_PageModifyRecordError _HandlerTableRefusesReturns_PageModifyRecordError)
//! or of the table's OnModify (corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerTableRefusesReturns_NoError, corpus:"CEM Modal Handler Tests"/ListStaticRunModal_HandlerTableRefusesReturns_NoError the List, and the
//! CardVariableRunModal and ListVariableRunModal cells of the same name): RunModal fails with the error's own text and the code
//! TestWrapped; OnQueryClosePage and OnClosePage do not run.
//!
//! Pinned by corpus:"MCS Modal Close Save Tests" (BC 27.5, 28.5, 29.0) on pages without OnQueryClosePage: on a List
//! and a Card run by a static `Page.RunModal(Id, Rec)` whose return value is used (on a List also called as a statement), a TestField error raised in the page's
//! OnModifyRecord (by a codeunit it runs, the al-runner issue 7400 report, or by the page's own code) keeps its text and the code
//! TestField, and the save runs once more first (corpus:"MCS Modal Close Save Tests"/List_CodeunitTestField_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/List_TestField_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/List_CodeunitTestField_LastErrorCode, corpus:"MCS Modal Close Save Tests"/Card_CodeunitTestField_HandlerEditReturns, `log` twice). A TestField error raised in a table trigger
//! (the table's OnModify at the save, or reached by `Modify(true)` in OnModifyRecord), after a Page variable's RunModal or on a
//! page with OnQueryClosePage is not measured and refused, and so is every error after a static `Page.RunModal(Id)` without a record (every pinned static call passes one). An Error()
//! gets the code TestWrapped (corpus:"MCS Modal Close Save Tests"/List_Error_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/Card_Error_HandlerEditReturns), also on a Worksheet (corpus:"MCS Modal Close Save Tests"/Worksheet_Error_HandlerEditReturns) and on a List run by a Page variable in LookupMode (corpus:"MCS Modal Close Save Tests"/ListVariableLookupMode_Error_HandlerEditReturns),
//! where only Error() is measured.
//! A new row's insert at close (corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerEditReturns_QueryCloseError measures one, but the runtime inserts the row at SetValue and no corpus case shows when a
//! List without DelayedInsert inserts it in a TestPage), a Document or any page with parts (corpus:"CEM Document Tests"
//! pins another error there), another error code and every other page type keep the refusal.
//!
//! The platform's close of a modal page a ModalPageHandler returned from without closing, when the
//! save of the edited row raises (al-runner issue 7400; corpus:"CEM Modal Handler Tests"):
//! on a Card or a List without parts saving an existing row RunModal fails with the error's text and
//! the code TestWrapped, a TestField error keeps its code after a second save
//! (corpus:"MCS Modal Close Save Tests"); a Worksheet and a LookupMode Page variable for Error() only; the
//! TestField only when the page's own code or a codeunit raised it (`Session::error_raised_in`), not
//! a table trigger; a static `Page.RunModal` counts only with a record
//! (`PageState::static_run_record`); other shapes are refused. Entry points: `close_modal_left_open`
//! (by `answer_page`).

use super::*;

impl Session {
    /// Closes the modal page `st` its handler left open with the unattended `action` (`answer_page`). In the shape this module
    /// names, an error of the save at close is RunModal's error; elsewhere such an error is refused.
    pub(super) fn close_modal_left_open(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        // A typed entry longer than its field: RunModal fails with its message and no close trigger runs
        // (corpus-pr2633:"LT OVL Tests"; `overlong_entry.rs`).
        if let Err(e) = self.close_pending_entry(st) {
            self.mark_closed(st);
            return Err(e);
        }
        let pinned = self.modal_close_save_pinned(st);
        let page_run = self.page_run_returned(st, action)?;
        let errors_before = st.borrow().errors.len();
        self.pages.close_save_error = None;
        self.pages.failed_trigger = None;
        self.close_with(st, action, true, false)?;
        // The page trigger the save's error came from (the close keeps the error on the page, `PageState::errors`).
        let object = st.borrow().object;
        let origin = self
            .pages
            .failed_trigger
            .take()
            .filter(|(o, _)| *o == object)
            .map(|(_, name)| name);
        let saved = std::mem::take(&mut self.pages.close_save_error);
        // The TestField is pinned raised by the page's own code or by a codeunit it calls (corpus:"MCS Entry Edit"/OnRun the
        // TableNo codeunit's OnRun, corpus:"MCS Cfg"/ModRec a codeunit procedure); one raised in a table trigger the save reaches is not.
        let raised_in = self.pages.close_save_raised_in.take();
        let raised_in_page_or_codeunit = raised_in
            .is_some_and(|o| o == object as usize || self.engine.program.objects[o].kind == al_ir::ObjKind::Codeunit);
        // The save of the edited row raised (OnModifyRecord, OnInsertRecord or the table's trigger), so the page stayed open.
        let raised = st.borrow().open && st.borrow().errors.len() > errors_before;
        if !raised {
            return Ok(());
        }
        // A page run by `Page.Run`, in the cell pages/page_run_close.rs pins: the error is dropped and the page closes.
        if let Some(e) = &saved {
            let failure = super::page_run_close::CloseFailure::Save {
                e,
                trigger: origin.as_deref(),
                raised_in,
            };
            if self.page_run_save_error_dropped(page_run, st, failure, errors_before) {
                return Ok(());
            }
        }
        let Some((e, codes)) = saved.zip(pinned) else {
            return unsupported(
                "an error raised while the page saved its edited row as the platform closed it after the handler returned, on a page other than a Card, List or Worksheet without parts saving an existing row (not pinned)",
            );
        };
        let mut wrapped = e.clone();
        if e.code == "Dialog" {
            wrapped.code = "TestWrapped".into();
        } else if e.code == "TestField"
            && codes == PinnedCodes::DialogAndTestField
            && origin.as_deref() == Some("onmodifyrecord")
            && raised_in_page_or_codeunit
            && !self.query_close_code(st)
        {
            // The save runs once more and raises the TestField error again (corpus:"MCS Modal Close Save Tests"/List_CodeunitTestField_HandlerEditReturns `log` M-list NEW twice).
            match self.save_row(st) {
                Err(Signal::Error(again)) if again.code == "TestField" => wrapped = (*again).clone(),
                Err(Signal::Error(_)) | Ok(_) => {
                    return unsupported(
                        "the second save at a modal page's close after a TestField error, which did not raise the TestField error again (not pinned)",
                    );
                }
                Err(other) => return Err(other),
            }
        } else {
            return unsupported(format!(
                "an error with the code {} raised while a modal page saved its edited row as the platform closed it after the handler returned (not pinned for this page)",
                e.code
            ));
        }
        {
            let mut s = st.borrow_mut();
            s.dirty = false;
            s.errors.truncate(errors_before);
        }
        self.mark_closed(st);
        Err(Signal::Error(Box::new(wrapped)))
    }

    /// The shape whose save error is pinned, and the error codes pinned on it: a modal Card, List or Worksheet with no parts,
    /// holding an edited row that exists (no new row, no pending insert). A Card or List in lookup mode as a static
    /// `Page.RunModal(Id, Rec)` puts it there, and a List that call opened as a statement: Dialog and TestField (the TestField only from OnModifyRecord without
    /// OnQueryClosePage, `close_modal_left_open`). A Card or List not in lookup mode (corpus:"CEM Modal Handler Tests" CardVariableRunModal,
    /// ListVariableRunModal cells), a Worksheet in lookup mode as a static `Page.RunModal(Id, Rec)` puts it there, and a List in
    /// lookup mode by `LookupMode(true)` on its Page variable: Dialog.
    fn modal_close_save_pinned(&self, st: &St) -> Option<PinnedCodes> {
        let s = st.borrow();
        let row_shape = s.modal
            && s.parts.is_empty()
            && s.hidden_parts.is_empty()
            && s.host.is_none()
            && s.dirty
            && !s.draft
            && s.pending.is_none()
            && s.cursor == Cursor::Row
            && s.mode != PageMode::New
            && s.errors.is_empty();
        if !row_shape {
            return None;
        }
        let page_type = self.engine.object_facts[s.object as usize].page_type.clone();
        // How the page was run. Every pinned static `Page.RunModal` passes a record (corpus:"MCS Modal Close Save Tests"/List_CodeunitTestField_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/List_CodeunitTestField_LastErrorCode,
        // corpus:"MCS Modal Close Save Tests"/Card_CodeunitTestField_HandlerEditReturns, corpus:"MCS Modal Close Save Tests"/Worksheet_Error_HandlerEditReturns; corpus:"CEM Modal Handler Tests": all 66 calls are `Page.RunModal(Id, Row)`); one without a record is no pinned
        // shape and keeps the refusal.
        let run = match (s.modal_run, s.static_run_record, s.lookup.then_some(s.lookup_kind)) {
            (ModalRun::Static, true, Some(LookupKind::StaticRunModal)) => Run::StaticRecordUsed,
            (ModalRun::Static, true, None) => Run::StaticRecordStatement,
            (ModalRun::Static, ..) => return None,
            (_, _, None) => Run::NoLookup,
            (_, _, Some(LookupKind::Variable)) => Run::VariableLookup,
            _ => return None,
        };
        match (page_type?, run) {
            (al_ir::PageType::Card | al_ir::PageType::List, Run::StaticRecordUsed) => {
                Some(PinnedCodes::DialogAndTestField)
            }
            // corpus:"MCS Modal Close Save Tests"/List_CodeunitTestField_LastErrorCode: `asserterror Page.RunModal(Id, Rec)`.
            (al_ir::PageType::List, Run::StaticRecordStatement) => Some(PinnedCodes::DialogAndTestField),
            // corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerEditReturns_PageModifyRecordError, corpus:"CEM Modal Handler Tests"/ListStaticRunModal_HandlerEditReturns_PageModifyRecordError (`Page.RunModal(Id, Row)` as a statement) and the CardVariableRunModal and
            // ListVariableRunModal cells; corpus:"MCS Modal Close Save Tests"/Worksheet_Error_HandlerEditReturns the Worksheet, corpus:"MCS Modal Close Save Tests"/ListVariableLookupMode_Error_HandlerEditReturns the List in LookupMode.
            (al_ir::PageType::Card, Run::StaticRecordStatement)
            | (al_ir::PageType::Card | al_ir::PageType::List, Run::NoLookup)
            | (al_ir::PageType::Worksheet, Run::StaticRecordUsed)
            | (al_ir::PageType::List, Run::VariableLookup) => Some(PinnedCodes::Dialog),
            _ => None,
        }
    }
}

/// How a modal page whose save error at close is pinned was run.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Run {
    /// A static `Page.RunModal(Id, Rec)` whose return value is used (the page is a lookup).
    StaticRecordUsed,
    /// A static `Page.RunModal(Id, Rec)` called as a statement.
    StaticRecordStatement,
    /// Not a static RunModal and not in lookup mode (a Page variable's RunModal).
    NoLookup,
    /// A Page variable in lookup mode by `LookupMode(true)`.
    VariableLookup,
}

impl Session {
    /// Whether the page, a page extension or a subscriber has OnQueryClosePage code.
    fn query_close_code(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.declares_or_ext_declares(st, "onqueryclosepage")
            || self.engine().events.is_subscribed(object, "onqueryclosepageevent")
    }
}

/// The error codes of a save at close that the corpus pins on a page shape.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum PinnedCodes {
    Dialog,
    DialogAndTestField,
}
