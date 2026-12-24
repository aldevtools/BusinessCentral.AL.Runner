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
use al_builtins::native::{AlError, ExceptionKind, PageAbort};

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

/// What the page-variable controls of a dialog read.
#[derive(Debug, Clone, Default)]
pub enum HeldControls {
    /// What the variables hold.
    #[default]
    Live,
    /// The dialog holds the error of its landing: these controls show these values, whatever the page and Rec hold.
    Blank(Vec<HeldControl>),
}

/// A control of a dialog that shows what the client held before the failed landing.
#[derive(Debug, Clone)]
pub struct HeldControl {
    idx: usize,
    shown: Value,
    /// A record field: it stays until the test writes this control. A page variable is read again at any write.
    field: bool,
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

/// The last error code of an error the open raises (cells K_MH_*, K_AC_*): a `RunModal` aborts the client page, an
/// action wraps the code.
fn raised_code(route: DialogRoute, code: &str) -> String {
    match route {
        DialogRoute::CreateAction => format!("TestWrapped:{}", code.split(':').next().unwrap_or_default()),
        _ => "ClientPageAbort:FormAbort".into(),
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

    /// Whether a dialog's open asks OnFindRecord `=` before its `=><`: `RunModal` does, an action does not (cells Find_*, `find=2`
    /// and `find=1`); `None`: not a dialog.
    pub(super) fn dialog_asks_find_equals(&self, st: &St) -> Option<bool> {
        self.is_source_dialog(st)
            .then(|| Self::dialog_route(st) == Some(DialogRoute::RunModal))
    }

    /// OnNewRecord of a line `start_draft` starts; `true`: an error is held, and no OnAfterGetCurrRecord follows. When an
    /// action with RunPageMode = Create opens a dialog, the table decides what an error does: a held one leaves the draft on
    /// the page (cells Try_AC_*: `nameE=Yes;set=ok;rows=1`), and its record fields show what they showed before the run.
    pub(super) fn new_record_of_draft(&mut self, st: &St) -> Result<bool, Signal> {
        let create_open = st.borrow().before_first_open_row
            && Self::dialog_route(st) == Some(DialogRoute::CreateAction)
            && self.is_source_dialog(st);
        if !create_open {
            return match self.new_record_staged(st)? {
                Landing::Done => Ok(false),
                Landing::StampFailed(e) | Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) => {
                    Err(Signal::Error(e))
                }
            };
        }
        let shown = self.dialog_controls_when_held(st, true)?;
        let fresh = self.page_rec(st).borrow().fields.clone();
        let mut landing = self.new_record_staged(st)?;
        if let Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) = &landing
            && ErrorClass::of(e) == Some(ErrorClass::RecordNotFound)
        {
            let first = e.clone();
            // The second run starts on the draft as the first one found it (`log=N|N|`, cells AC_*_WrGeDlg).
            self.page_rec(st).borrow_mut().fields = fresh;
            landing = self.second_run_after_failed_get(st, first)?;
        }
        let held = self.dialog_landing_error(st, Cause::Open, landing)?;
        if held {
            st.borrow_mut().held_controls = shown;
        }
        Ok(held)
    }

    /// A create action runs OnNewRecord once more after a failed `Get` (`n0=2`), and `first` stays the last error when that
    /// run succeeds. A failed `Get` of the second run is held, a `TestField` of it aborts the page (runner PR 10778, cells
    /// AC_*_OnceDlg, *_GetDlg, *_GeTfDlg). Any other error of it raises `first`, main's answer: an `Error` there left a
    /// control not editable (cells AC_*_GeErDlg), which is not served.
    fn second_run_after_failed_get(&mut self, st: &St, first: Box<AlError>) -> Result<Landing, Signal> {
        assume(Assumption::OpenNewDialogFirstRow);
        self.hold_landing_error((*first).clone())?;
        let second = self.new_record_staged(st)?;
        let (Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e)) = &second else {
            return Ok(second);
        };
        match ErrorClass::of(e) {
            Some(ErrorClass::RecordNotFound) => Ok(second),
            Some(ErrorClass::TestField) => Err(self.abort_dialog(st, e.clone())),
            _ => Err(Signal::Error(first)),
        }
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
        let mut e = e;
        let (Some(class), Some(route)) = (ErrorClass::of(&e), Self::dialog_route(st)) else {
            return Err(Signal::Error(e));
        };
        match landing_verdict(class, route) {
            Verdict::Hold => {
                assume(Assumption::OpenNewDialogFirstRow);
                self.hold_landing_error(*e).map(|()| true)
            }
            Verdict::Raise
                if (class, route) == (ErrorClass::TestField, DialogRoute::RunModal)
                    && self.own_new_record_failed(st) =>
            {
                self.hold_or_abort(st, cause, true, e)
            }
            Verdict::Raise => {
                assume(Assumption::OpenNewDialogFirstRow);
                e.code = raised_code(route, &e.code);
                Err(Signal::Error(e))
            }
            Verdict::Abort => Err(self.abort_dialog(st, e)),
        }
    }

    /// The page is gone, no close trigger runs, and `e` leaves the open as a page abort (`AlError::page_abort`). A dialog with a
    /// CaptionML and no Caption raises `e` as main did: the text of its abort is not known.
    fn abort_dialog(&mut self, st: &St, mut e: Box<AlError>) -> Signal {
        let object = st.borrow().object as usize;
        if let Some(text) = self.page_close_text(object) {
            assume(Assumption::OpenNewDialogFirstRow);
            self.mark_closed(st);
            e.page_abort = Some(Box::new(PageAbort {
                text,
                past_catcher: false,
            }));
        }
        Signal::Error(e)
    }

    /// What the controls of `st` show should the landing's error be held; taken before the landing runs. A page variable of
    /// a measured type reads blank (cells V_*: Integer, Decimal, Boolean, Date, Code, Option, BigInteger, Text); another one
    /// keeps what it showed at the open, main's answer. `draft`: the page holds a new row, whose Text record fields keep what
    /// they showed too (cells AC_*_Wr*Dlg).
    pub(super) fn dialog_controls_when_held(&mut self, st: &St, draft: bool) -> Result<HeldControls, Signal> {
        let engine = self.engine();
        let mut held = Vec::new();
        for idx in 0..page_of(&engine, st).controls.len() {
            let field = if Self::control_var(page_of(&engine, st), idx).is_some() {
                false
            } else if draft && self.control_field(st, idx).is_some() {
                true
            } else {
                continue;
            };
            let shown = match self.control_value(st, idx)? {
                value @ Value::Text(_) if field => value,
                _ if field => continue,
                Value::Text(_)
                | Value::Code(_)
                | Value::Integer(_)
                | Value::BigInteger(_)
                | Value::Decimal(_)
                | Value::Boolean(_)
                | Value::Date(..)
                | Value::Option(..) => Value::Text("".into()),
                other => other,
            };
            held.push(HeldControl { idx, shown, field });
        }
        Ok(HeldControls::Blank(held))
    }

    /// What control `idx` shows on a dialog that holds the error of its landing.
    pub(super) fn held_dialog_control(st: &St, idx: usize) -> Option<Value> {
        match &st.borrow().held_controls {
            HeldControls::Live => None,
            HeldControls::Blank(held) => held.iter().find(|h| h.idx == idx).map(|h| h.shown.clone()),
        }
    }

    /// The test's SetValue on control `idx` ended without an error: the client reads the page variables again (Var_*Err*
    /// cells: `setnote=ok;note=x;oth=V:x`), and the written control; the other record fields of a held draft stay.
    pub(super) fn dialog_control_written(st: &St, idx: usize) {
        if let HeldControls::Blank(held) = &mut st.borrow_mut().held_controls {
            held.retain(|h| h.field && h.idx != idx);
        }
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
