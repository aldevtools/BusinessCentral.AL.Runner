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
use super::open::Landing;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, ErrorOrigin, ExceptionKind, NOT_CLASSIFIED, PageAbort};

/// The client's exception (local BC run for runner PR 10778, cells *_Rep*_Err).
const CLIENT_CRASH: &str = "Unexpected CLR exception thrown.: System.NullReferenceException: Object reference not set to an instance of an object.";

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
    /// An action's RunObject whose RunPageMode is not Create: View and Edit answer as none (AN, AL, AV, E_*).
    Action,
    /// An action's RunObject with RunPageMode = Create (AC).
    CreateAction,
}

/// What BC does with an error of a dialog's OnNewRecord.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Fate {
    /// The open succeeds without a row and the error is the last error.
    Held,
    /// Held after a second run of OnNewRecord (`second_run_after_failed_get`).
    HeldTwice,
    /// The statement that opened the page raises the error, with this code.
    Fail(&'static str),
    /// The page aborts: `Page <caption> has to close.`, which only an `asserterror` catches. Under RunModal the statement
    /// raises the error with the code `ClientPageAbort:FormAbort`.
    Abort,
    /// The client ends with a NullReferenceException, which no AL code catches.
    ClientCrash,
    /// No cell: main's answer or refusal.
    Unmeasured,
}

/// The class of a `Get` of a row that is not there; every other class is its error's code.
const FAILED_GET: &str = "Get";

/// The one table of error class by route: the class; whether the cells of Page.Run with a PageHandler and of an edit action
/// exist (corpus PR 2602 (open), PageOpenModesDialogMatrix.al, Try_*, Bare_*, Ae_*); the fate at an open, at a create action and
/// at a create action on a dialog with a repeater (the same PR, PageOpenModesR6DialogClasses.al, PageOpenModesR6DialogInsert.al
/// and PageOpenModesR6DialogCreate.al, cells <catcher>_<route>_A<class>; the client's exception ends its test, so it is only in
/// the local BC run for runner PR 10778, cells *_Rep*_Err).
#[rustfmt::skip]
const FATES: &[(&str, bool, Fate, Fate, Fate)] = &[
    ("Dialog", true, Fate::Held, Fate::Held, Fate::ClientCrash),
    (FAILED_GET, true, Fate::Held, Fate::HeldTwice, Fate::HeldTwice),
    ("TestField", true, Fate::Abort, Fate::Fail("TestWrapped:TestField"), Fate::Fail("TestWrapped:TestField")),
    ("AL:DivideByZero", true, Fate::Abort, Fate::Fail("TestWrapped:AL"), Fate::Unmeasured),
    ("AL:Overflow", false, Fate::Abort, Fate::Fail("TestWrapped:AL"), Fate::Unmeasured),
    ("DB:PrimRecordNotFound", false, Fate::Held, Fate::Fail("TestWrapped"), Fate::Unmeasured),
    ("NCLCSRTS:TableErrorStr", false, Fate::Fail("NCLCSRTS:TableErrorStr"), Fate::Fail("TestWrapped:CSide"), Fate::Unmeasured),
    ("Evaluate", false, Fate::Fail("Evaluate:TargetInvocation"), Fate::Fail("TestWrapped:Evaluate"), Fate::Unmeasured),
    ("IndexOutOfBounds", false, Fate::Fail("IndexOutOfBounds:TargetInvocation"), Fate::Fail("TestWrapped:IndexOutOfBounds"), Fate::Unmeasured),
    // A duplicate Insert raises at the next flush, here a read of the same OnNewRecord.
    ("DB:RecordExists", false, Fate::Fail("DB:RecordExists"), Fate::Fail("TestWrapped:CSideDuplicateKey"), Fate::Unmeasured),
];

fn error_class(e: &AlError) -> &str {
    match e.exception {
        ExceptionKind::RecordNotFound => FAILED_GET,
        _ => &e.code,
    }
}

fn fate(e: &AlError, route: Option<DialogRoute>, repeater: bool) -> Fate {
    let class = error_class(e);
    let Some((_, all_routes, open, create, on_repeater)) = FATES.iter().find(|(c, ..)| *c == class) else {
        return Fate::Unmeasured;
    };
    match route {
        Some(DialogRoute::CreateAction) if repeater => *on_repeater,
        Some(DialogRoute::CreateAction) => *create,
        Some(DialogRoute::Test | DialogRoute::Trap | DialogRoute::RunModal) => *open,
        Some(DialogRoute::PageHandler | DialogRoute::Action) if *all_routes => *open,
        _ => Fate::Unmeasured,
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
            (false, false, false, true, Some(ir::RunMode::Default | ir::RunMode::Edit | ir::RunMode::View)) => {
                Some(DialogRoute::Action)
            }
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
    /// and `find=1`); `None`: not a dialog, or a route no cell measures.
    pub(super) fn dialog_asks_find_equals(&self, st: &St) -> Option<bool> {
        let route = Self::dialog_route(st).filter(|_| self.is_source_dialog(st))?;
        Some(route == DialogRoute::RunModal)
    }

    /// An action's dialog asks OnFindRecord one question: `=` when a row is stored under Rec's key, else `=><` (corpus PR 2602
    /// (open), PageOpenModesR6DialogHeldFind.al, cells E_Rows_*, E_Blank_*, E_Empty_*).
    pub(super) fn action_dialog_asks_equals(&mut self, st: &St) -> Result<bool, Signal> {
        let asks = st.borrow().before_first_open_row
            && Self::dialog_route(st) == Some(DialogRoute::Action)
            && self.is_source_dialog(st)
            && !self.is_list(st)
            && self.declares(st, "onfindrecord")
            && self.stored_row(&self.page_rec(st))?.is_some();
        if asks {
            assume(Assumption::OpenNewDialogFirstRow);
        }
        Ok(asks)
    }

    /// OnNewRecord of a line `start_draft` starts; `true`: an error is held, and no OnAfterGetCurrRecord follows. `FATES` decides
    /// at a dialog's create action; everywhere else the error is raised.
    pub(super) fn new_record_of_draft(&mut self, st: &St) -> Result<bool, Signal> {
        let create_open = st.borrow().before_first_open_row
            && Self::dialog_route(st) == Some(DialogRoute::CreateAction)
            && self.is_source_dialog(st);
        let fresh = self.page_rec(st).borrow().fields.clone();
        let mut landing = self.new_record_staged(st)?;
        if !create_open {
            return match landing {
                Landing::Done => Ok(false),
                Landing::StampFailed(e) | Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) => {
                    Err(Signal::Error(e))
                }
            };
        }
        if let Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) = &landing
            && fate(e, Some(DialogRoute::CreateAction), self.is_list(st)) == Fate::HeldTwice
        {
            let first = e.clone();
            // The second run starts on the draft as the first one found it (`log=N|N|`, cells AC_*_WrGeDlg).
            self.page_rec(st).borrow_mut().fields = fresh;
            landing = self.second_run_after_failed_get(st, first)?;
        }
        self.dialog_landing_error(st, landing)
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
        match error_class(e) {
            FAILED_GET => Ok(second),
            "TestField" => Err(self.abort_dialog(st, e.clone())),
            _ => Err(Signal::Error(first)),
        }
    }

    /// What a dialog's landing does with what it met; `true`: an error is held. `FATES` decides, whoever raised the error: the
    /// page's OnNewRecord, a page extension's (cells `*E`) or a subscriber of OnNewRecordEvent (`*S`).
    pub(super) fn dialog_landing_error(&mut self, st: &St, landing: Landing) -> Result<bool, Signal> {
        let mut e = match landing {
            Landing::Done => return Ok(false),
            Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) => e,
            Landing::StampFailed(e) => {
                return Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false);
            }
        };
        let route = Self::dialog_route(st);
        let fate = fate(&e, route, self.is_list(st));
        // The test's OpenNew raised a FieldError on main too, with the same code: that pass stays clean.
        let as_main = st.borrow().test_opened_new && matches!(fate, Fate::Fail(code) if e.code == code);
        if fate != Fate::Unmeasured && !as_main {
            assume(Assumption::OpenNewDialogFirstRow);
        }
        match fate {
            Fate::Held | Fate::HeldTwice => {
                self.hold_landing_error(*e)?;
                st.borrow_mut().held_dialog = true;
                Ok(true)
            }
            Fate::Fail(code) => {
                e.code = code.into();
                if code == "DB:RecordExists" {
                    crate::records::hide_duplicate_key(&mut e);
                }
                if route == Some(DialogRoute::CreateAction) {
                    e.origin = ErrorOrigin::Redacted(NOT_CLASSIFIED.into());
                }
                Err(Signal::Error(e))
            }
            Fate::Abort if route == Some(DialogRoute::RunModal) => {
                self.mark_closed(st);
                e.code = "ClientPageAbort:FormAbort".into();
                // `GetLastErrorText(true)` names the page with a number that differs per run.
                e.origin = ErrorOrigin::Unknown;
                Err(Signal::Error(e))
            }
            Fate::Abort => Err(self.abort_dialog(st, e)),
            Fate::ClientCrash => Err(Signal::Uncatchable(Box::new(AlError {
                message: CLIENT_CRASH.into(),
                ..Default::default()
            }))),
            // The test's OpenNew and a create action raised it on main; the other routes ran no OnNewRecord there.
            Fate::Unmeasured if st.borrow().test_opened_new || route == Some(DialogRoute::CreateAction) => {
                Err(Signal::Error(e))
            }
            Fate::Unmeasured => Self::refuse_empty_view_landing_error(Err(Signal::Error(e))).map(|()| false),
        }
    }

    /// The page is gone, no close trigger runs, and `e` leaves the open as a page abort (`AlError::page_abort`).
    fn abort_dialog(&mut self, st: &St, mut e: Box<AlError>) -> Signal {
        let object = st.borrow().object as usize;
        if let Some(text) = self.page_close_text(object, true) {
            assume(Assumption::OpenNewDialogFirstRow);
            self.mark_closed(st);
            if e.code == "AL:Overflow" {
                // Cells Ae_*_AOvf: `GetLastErrorText(true)` answers the text itself.
                e.origin = ErrorOrigin::SameText;
            }
            e.page_abort = Some(Box::new(PageAbort {
                text,
                past_catcher: false,
            }));
        }
        Signal::Error(e)
    }

    /// What control `idx` shows on a dialog that holds the error of its landing: blank, for a record field and a page variable
    /// of each measured type, until a SetValue ends without an error (corpus PR 2602 (open), PageOpenModesR6DialogHeldFind.al,
    /// cells D_*_Keep and D_*_New). `None`: what it shows otherwise.
    pub(super) fn held_dialog_control(&mut self, st: &St, idx: usize) -> Result<Option<Value>, Signal> {
        if !st.borrow().held_dialog {
            return Ok(None);
        }
        let engine = self.engine();
        if Self::control_var(page_of(&engine, st), idx).is_none() && self.control_field(st, idx).is_none() {
            return Ok(None);
        }
        st.borrow_mut().held_dialog = false;
        let live = self.control_value(st, idx);
        st.borrow_mut().held_dialog = true;
        let measured = matches!(
            live?,
            Value::Text(_)
                | Value::Code(_)
                | Value::Integer(_)
                | Value::BigInteger(_)
                | Value::Decimal(_)
                | Value::Boolean(_)
                | Value::Date(..)
                | Value::Time(..)
                | Value::DateTime(..)
                | Value::Option(..)
                | Value::Enum(..)
                | Value::Guid(..)
        );
        Ok(measured.then(|| Value::Text("".into())))
    }

    /// A StandardDialog with a repeater on a stored row shows `<caption> - <data caption>` as one without a repeater does
    /// (Rows_*_RepDlg cells), and on the new record of a create action (Try_LinkRep_None); a NavigatePage never shows the data caption (`caption_by_page_type`).
    pub(super) fn repeater_dialog_shows_data_caption(&self, st: &St) -> bool {
        let (object, on_row, create_draft, top) = {
            let s = st.borrow();
            (
                s.object as usize,
                s.cursor == Cursor::Row && !s.draft,
                s.draft && s.action_run == Some(ir::RunMode::Create),
                s.host.is_none() && !s.lookup,
            )
        };
        top && self.engine.object_facts[object].page_type == Some(al_ir::PageType::StandardDialog)
            && self.is_list(st)
            && (create_draft || on_row && self.page_rec(st).borrow().filters.is_empty())
    }
}
