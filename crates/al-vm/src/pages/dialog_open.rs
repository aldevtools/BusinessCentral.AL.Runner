//! A StandardDialog or NavigatePage over a source table does not care how it is opened: `TestPage.OpenNew`, `OpenEdit`,
//! `OpenView`, `Page.Run` under a `Trap` and `RunModal` under a handler all show the first row of the view, editable, and over
//! a view without a row one blank record (assumption `open-new-dialog-first-row`; corpus PR 2550 (open), testpage/open-modes/,
//! the Empty_* and Rows_* cells of the Stv, Flt, Tmp, Part, Del, Rep, ErrT, ErrE, Sub, XErr and Tf pages). This module owns
//! what makes a page such a dialog and what its blank landing does with an error; the callers keep their own mechanics:
//! `open_mode.rs` (the mode of the test's open), `blank_record.rs` (the landing and its count), `blank_record_held.rs` (the
//! calls on a held page) and `format.rs` (the caption).
//!
//! The measured exceptions: a dialog with a repeater lands twice and shows the new-row line (main's path, not this
//! module), and a dialog that is not editable as a whole runs no OnNewRecord (`blank_record::bc_runs`).
use super::blank_record::Cause;
use super::open::Landing;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, ExceptionKind};

/// The page types this module owns.
pub(super) const DIALOGS: [al_ir::PageType; 2] = [al_ir::PageType::StandardDialog, al_ir::PageType::NavigatePage];

/// How a dialog was opened, as far as the cells of corpus PR 2602 (open) tell the routes apart
/// (testpage/open-modes/PageOpenModesDialogMatrix.al, the route part of a test's name).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum DialogRoute {
    /// `TestPage.OpenNew`, `OpenEdit`, `OpenView` (cells ON, OE, OV).
    Test,
    /// `Page.Run` that a `Trap` caught (TR).
    Trap,
    /// `Page.Run` that a PageHandler answers (PH).
    PageHandler,
    /// `Page.RunModal` that a ModalPageHandler answers (MH).
    RunModal,
    /// An action's RunObject in edit mode (AN, AL, AV).
    Action,
    /// An action's RunObject with RunPageMode = Create (AC).
    CreateAction,
}

/// The errors of a dialog's OnNewRecord whose fate the cells measure, one class per raiser in the page source.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum ErrorClass {
    /// `Error(text)` and `Error('')` (cells `*Err*`).
    Dialog,
    /// `Get` of a row that is not there (`*Get*`).
    RecordNotFound,
    /// `TestField` of an empty field (`*Tf*`).
    TestField,
    /// A division by zero (`*Div*`).
    DivideByZero,
}

impl ErrorClass {
    fn of(e: &AlError) -> Option<ErrorClass> {
        match (e.code.as_str(), e.exception) {
            ("Dialog", _) => Some(ErrorClass::Dialog),
            ("TestField", _) => Some(ErrorClass::TestField),
            (_, ExceptionKind::RecordNotFound) => Some(ErrorClass::RecordNotFound),
            (_, ExceptionKind::DivideByZero) => Some(ErrorClass::DivideByZero),
            _ => None,
        }
    }
}

/// What BC does with an error of a dialog's OnNewRecord at the open.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Verdict {
    /// The open succeeds without a row and the error is the last error.
    Hold,
    /// The statement that opened the page raises the error.
    Raise,
    /// The page aborts: `Page <caption> has to close.`, which no TryFunction and no `Codeunit.Run` catches.
    Abort,
}

/// The one table of the cells Try_*, Bare_* and Ae_* (corpus PR 2602, open).
fn landing_verdict(class: ErrorClass, route: DialogRoute) -> Verdict {
    match (class, route) {
        (ErrorClass::Dialog | ErrorClass::RecordNotFound, _) => Verdict::Hold,
        (ErrorClass::TestField | ErrorClass::DivideByZero, DialogRoute::RunModal | DialogRoute::CreateAction) => {
            Verdict::Raise
        }
        (
            ErrorClass::TestField | ErrorClass::DivideByZero,
            DialogRoute::Test | DialogRoute::Trap | DialogRoute::PageHandler | DialogRoute::Action,
        ) => Verdict::Abort,
    }
}

impl Session {
    /// The route `st` was opened by; `None`: a route no cell measures.
    fn dialog_route(st: &St) -> Option<DialogRoute> {
        let s = st.borrow();
        let trapped = s.caught_by_trap && s.trapped_run.is_some();
        let modal_run = matches!(s.modal_run, ModalRun::Static | ModalRun::Variable);
        match (s.opened_by_test, trapped, s.page_run.is_some(), s.modal, s.action_run) {
            (true, false, false, false, None) => Some(DialogRoute::Test),
            (false, true, false, false, None) => Some(DialogRoute::Trap),
            (false, false, true, false, None) => Some(DialogRoute::PageHandler),
            (false, false, false, true, None) if modal_run => Some(DialogRoute::RunModal),
            (false, false, false, true, Some(ir::RunMode::Default | ir::RunMode::Edit)) => Some(DialogRoute::Action),
            (false, false, false, true, Some(ir::RunMode::Create)) => Some(DialogRoute::CreateAction),
            _ => None,
        }
    }

    /// A StandardDialog or NavigatePage over a source table.
    pub(super) fn is_source_dialog(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.has_source(st)
            && self.engine.object_facts[object]
                .page_type
                .as_ref()
                .is_some_and(|t| DIALOGS.contains(t))
    }

    /// Whether the open of dialog `st` in `mode` lands on a blank record when its view holds no row: every route in edit
    /// mode, and the test's OpenView (which reads editable, `view_opens_editable`), whatever filters Rec holds, whether the
    /// source is temporary, and whatever parts or DelayedInsert the page has. Marks on Rec, a record the caller handed over and a
    /// route without a cell are not measured: main's path. The caller checks top level, not a lookup and the repeater.
    pub(super) fn dialog_lands(&self, st: &St, mode: PageMode) -> bool {
        let unmeasured = {
            let rec = self.page_rec(st);
            let marked = rec.borrow().marked_only;
            marked || st.borrow().set_record.is_some()
        };
        let mode_lands = mode == PageMode::Edit || (mode == PageMode::View && self.view_opens_editable(st));
        mode_lands && !unmeasured && Self::dialog_route(st).is_some() && self.is_source_dialog(st)
    }

    /// The landing of a dialog is measured unless the page declares OnFindRecord and runs modally (BC asks OnFindRecord twice
    /// there on the other page types, `blank_row_measured`; no dialog cell declares it).
    pub(super) fn dialog_landing_measured(&self, st: &St) -> bool {
        !(st.borrow().modal && self.declares_or_ext_declares(st, "onfindrecord"))
    }

    /// What the blank landing of a dialog does with what it met; `true`: an error is held. `landing_verdict` decides by the class
    /// of the error and the route, whoever raised it: the page's OnNewRecord, a page extension's (cells `*E`) or a subscriber
    /// of OnNewRecordEvent (`*S`). An error of another class is raised as the open's error, as main's OpenNew raised it.
    pub(super) fn dialog_landing_error(&mut self, st: &St, cause: Cause, landing: Landing) -> Result<bool, Signal> {
        let e = match landing {
            Landing::Done => return Ok(false),
            Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) => e,
            Landing::StampFailed(e) => {
                return Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false);
            }
        };
        let (Some(class), Some(route)) = (ErrorClass::of(&e), Self::dialog_route(st)) else {
            return Err(Signal::Error(e));
        };
        match landing_verdict(class, route) {
            Verdict::Hold => {
                assume(Assumption::OpenNewDialogFirstRow);
                self.hold_landing_error(*e).map(|()| true)
            }
            Verdict::Raise if class == ErrorClass::TestField && self.own_new_record_failed(st) => {
                self.hold_or_abort(st, cause, true, e)
            }
            Verdict::Raise | Verdict::Abort => Err(Signal::Error(e)),
        }
    }

    /// What the page-variable controls of `st` show now, taken before the landing runs.
    pub(super) fn dialog_controls_before_landing(&mut self, st: &St) -> Result<Vec<(usize, Value)>, Signal> {
        let engine = self.engine();
        let vars: Vec<usize> = (0..page_of(&engine, st).controls.len())
            .filter(|i| Self::control_var(page_of(&engine, st), *i).is_some())
            .collect();
        vars.into_iter().map(|i| Ok((i, self.control_value(st, i)?))).collect()
    }

    /// A dialog that holds the error of its landing does not show its controls again: a page variable the failed OnNewRecord
    /// assigned still reads as before the landing (`note=` blank in the Empty_*_ErrT*, ErrE*, Sub* and XErr* cells).
    pub(super) fn held_dialog_control(&self, st: &St, idx: usize) -> Option<Value> {
        let s = st.borrow();
        if s.no_row() != super::blank_record::NoRow::Held {
            return None;
        }
        s.held_dialog_controls
            .iter()
            .find(|(i, _)| *i == idx)
            .map(|(_, v)| v.clone())
    }

    /// A StandardDialog with a repeater on a stored row shows `<caption> - <data caption>` as one without a repeater does
    /// (Rows_*_RepDlg cells); a NavigatePage never shows the data caption (`caption_by_page_type`).
    pub(super) fn repeater_dialog_shows_data_caption(&self, st: &St) -> bool {
        let (object, on_row, top) = {
            let s = st.borrow();
            (
                s.object as usize,
                s.cursor == Cursor::Row && !s.draft,
                s.host.is_none() && !s.lookup,
            )
        };
        on_row
            && top
            && self.engine.object_facts[object].page_type == Some(al_ir::PageType::StandardDialog)
            && self.is_list(st)
            && self.page_rec(st).borrow().filters.is_empty()
    }
}
