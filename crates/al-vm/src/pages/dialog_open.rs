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
use super::open::{Landing, StampXRec};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, ErrorOrigin, NOT_CLASSIFIED, PageAbort, RelationShape};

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
    /// Held after a second run of OnNewRecord (`second_run_after_no_row`).
    HeldTwice,
    /// The statement that opened the page raises the error, with this code.
    Fail(&'static str),
    /// The page aborts: `Page <caption> has to close.`, which only an `asserterror` catches. Under RunModal the statement
    /// raises the error with the code `ClientPageAbort:FormAbort`.
    Abort,
    /// An action opens no page and calls no handler, and its Invoke goes on: the error, with this code, is the last error.
    Dropped(&'static str),
    /// The client ends with a NullReferenceException, which no AL code catches.
    ClientCrash,
    /// No cell: main's answer.
    Unmeasured,
}

/// The class of a method that finds no row: Get, FindFirst, FindSet, FindLast, Modify, Delete and Rename (cells *_A, *_AFF,
/// *_AFS, *_AFL, *_AMod, *_ADel, *_ARen), a find on an empty table included (local BC run for runner PR 10778, cells
/// Find_*, SetE_* and LastE_* by route and opener); every other class is its error's code.
const NO_ROW: &str = "NoRow";

/// The classes of a failed TableRelation check, by the code it raises; measured at a TestPage open and a create action only.
const RELATION_BY_FILTER: &str = "Relation:NothingInsideFilter";
const RELATION_OVER_KEY: &str = "Relation:RecordNotFound";

/// The one table of error class by route (corpus PR 2602 (open), cells <catcher>_<route>_A<class> of
/// PageOpenModesDialogMatrix.al, PageOpenModesR6DialogClasses.al, PageOpenModesR6DialogInsert.al and
/// PageOpenModesR7DialogClasses.al): the class; the fate at an open; the fate at a create action; the fate at a create action on a
/// dialog with a repeater (PageOpenModesR6DialogCreate.al; the client's exception ends its test, so it is only in the local BC run for
/// runner PR 10778, cells *_Rep*_Err).
#[rustfmt::skip]
const FATES: &[(&str, Fate, Fate, Fate)] = &[
    ("Dialog", Fate::Held, Fate::Held, Fate::ClientCrash),
    (NO_ROW, Fate::Held, Fate::HeldTwice, Fate::HeldTwice),
    (RELATION_BY_FILTER, Fate::Held, Fate::Fail("TestWrapped:CSideValidateTableRelation"), Fate::Fail("TestWrapped:CSideValidateTableRelation")),
    (RELATION_OVER_KEY, Fate::Held, Fate::ClientCrash, Fate::ClientCrash),
    ("TestField", Fate::Abort, Fate::Fail("TestWrapped:TestField"), Fate::Fail("TestWrapped:TestField")),
    ("AL:DivideByZero", Fate::Abort, Fate::Fail("TestWrapped:AL"), Fate::Unmeasured),
    ("AL:Overflow", Fate::Abort, Fate::Fail("TestWrapped:AL"), Fate::Unmeasured),
    ("DB:PrimRecordNotFound", Fate::Held, Fate::Fail("TestWrapped"), Fate::Unmeasured),
    ("NCLCSRTS:TableErrorStr", Fate::Fail("NCLCSRTS:TableErrorStr"), Fate::Fail("TestWrapped:CSide"), Fate::Unmeasured),
    ("Evaluate", Fate::Fail("Evaluate:TargetInvocation"), Fate::Fail("TestWrapped:Evaluate"), Fate::Unmeasured),
    ("IndexOutOfBounds", Fate::Fail("IndexOutOfBounds:TargetInvocation"), Fate::Fail("TestWrapped:IndexOutOfBounds"), Fate::Unmeasured),
    ("StringLengthExceeded", Fate::Fail("StringLengthExceeded:TargetInvocation"), Fate::Fail("TestWrapped:StringLengthExceeded"), Fate::Unmeasured),
    ("ArgumentOutOfRange", Fate::Fail("ArgumentOutOfRange:TargetInvocation"), Fate::Fail("TestWrapped:ArgumentOutOfRange"), Fate::Unmeasured),
    ("KeyNotFound", Fate::Fail("KeyNotFound:TargetInvocation"), Fate::Fail("TestWrapped:KeyNotFound"), Fate::Unmeasured),
    ("TypeConversion", Fate::Fail("TypeConversion:TargetInvocation"), Fate::Fail("TestWrapped:TypeConversion"), Fate::Unmeasured),
    ("InvalidJsonData", Fate::Fail("InvalidJsonData:TargetInvocation"), Fate::Fail("TestWrapped:InvalidJsonData"), Fate::Unmeasured),
    ("Xml", Fate::Fail("Xml:TargetInvocation"), Fate::Fail("TestWrapped:Xml"), Fate::Unmeasured),
    // A duplicate Insert raises at the next flush, here a read of the same OnNewRecord.
    ("DB:RecordExists", Fate::Fail("DB:RecordExists"), Fate::Fail("TestWrapped:CSideDuplicateKey"), Fate::Unmeasured),
];

fn error_class(e: &AlError) -> &str {
    // A failed TableRelation check raises the codes of a method that finds no row: the raise site tells them apart
    // (`raised_by.relation`). Measured for a field outside the key and a `where()` on one, and for a `where()` that covers
    // the key (local BC run for runner PR 10778, cells Alt_*, Where_* and Cover_*); another relation shape, also several
    // where() or an if(), has no class.
    match (e.code.as_str(), e.raised_by.relation) {
        ("DB:RecordNotFound" | "DB:NothingInsideFilter" | "DB:TableIsEmpty", None) => NO_ROW,
        ("DB:NothingInsideFilter", Some(RelationShape::ByFieldOutsideKey)) => RELATION_BY_FILTER,
        ("DB:RecordNotFound", Some(RelationShape::OverWholeKey)) => RELATION_OVER_KEY,
        ("DB:RecordNotFound" | "DB:NothingInsideFilter", Some(_)) => "",
        ("TypeConversion:Format", _) => "TypeConversion",
        ("Xml:Xml", _) => "Xml",
        (code, _) => code,
    }
}

/// What `GetLastErrorText(true)` answers for an error an open raises, for the classes whose raise site does not say it
/// (PageOpenModesR7DialogClasses.al, the `textx` of cells *_AJson, *_AConv, *_AXmlE and *_AOvC); `None`: as the error says.
fn text_without_data(e: &AlError) -> Option<ErrorOrigin> {
    match error_class(e) {
        "InvalidJsonData" | "TypeConversion" => Some(ErrorOrigin::SameText),
        "Xml" => Some(ErrorOrigin::Redacted(NOT_CLASSIFIED.into())),
        "StringLengthExceeded" => al_builtins::ops::without_value(&e.message).map(ErrorOrigin::Redacted),
        _ => None,
    }
}

fn fate(e: &AlError, route: Option<DialogRoute>, repeater: bool) -> Fate {
    let class = error_class(e);
    let Some((_, open, create, on_repeater)) = FATES.iter().find(|(c, ..)| *c == class) else {
        return Fate::Unmeasured;
    };
    let relation = [RELATION_BY_FILTER, RELATION_OVER_KEY].contains(&class);
    match (route, *open) {
        (None, _) => Fate::Unmeasured,
        (Some(r), _) if relation && !matches!(r, DialogRoute::Test | DialogRoute::CreateAction) => Fate::Unmeasured,
        (Some(DialogRoute::CreateAction), _) if repeater => *on_repeater,
        (Some(DialogRoute::CreateAction), _) => *create,
        // PageOpenModesR7DialogClasses.al, cells Try_EA_A*, and the local BC run for runner PR 10778, cells Seq_EA_A*,
        // UnusedHandler_EA_A* and, for RunPageMode = View, EV_Ferr, EV_List, EV_Eval, EV_Json.
        (Some(DialogRoute::Action), Fate::Fail(code)) => Fate::Dropped(code),
        (Some(_), open) => open,
    }
}

/// The page triggers an error was measured to leave when a dialog they open ends in it (local BC run for runner PR 10778, cells
/// PT_Plain, PT_OnOpen, PT_Drill, PT_Lookup, PT_Assist, PT_AfterGet); `onvalidate`, cell PT_Validate, only on a page without a
/// source table.
const MEASURED_OPENERS: [&str; 6] = [
    "onaction",
    "onopenpage",
    "ondrilldown",
    "onlookup",
    "onassistedit",
    "onaftergetrecord",
];

fn is_on_run(object: &al_ir::Object, routine: &ir::Routine) -> bool {
    object.is_kind(al_ir::ObjKind::Codeunit) && routine.name.eq_ignore_ascii_case("onrun")
}

/// The triggers a held error was measured to leave, besides a codeunit's OnRun, when they open the dialog with `Page.Run`
/// and a PageHandler answers (local BC run for runner PR 10778, cells Err_*, Get_*, Filt_* and Find_*): `MEASURED_OPENERS`, a page's
/// OnValidate with or without a source table, a report's OnPreReport and a table's OnInsert.
fn holds_through(object: &al_ir::Object, routine: &ir::Routine) -> bool {
    let named = |n: &str| routine.name.eq_ignore_ascii_case(n);
    is_on_run(object, routine)
        || object.is_kind(al_ir::ObjKind::Page) && (named("onvalidate") || MEASURED_OPENERS.iter().any(|n| named(n)))
        || object.is_kind(al_ir::ObjKind::Report) && named("onprereport")
        || object.is_kind(al_ir::ObjKind::Table) && named("oninsert")
}

impl Session {
    /// Whether `test` holds for a trigger on the call stack; it gets the trigger's object and routine.
    fn any_running_trigger(&self, test: impl Fn(&al_ir::Object, &ir::Routine) -> bool) -> bool {
        let objects = &self.engine.program.objects;
        (self.call_stack.iter().zip(&self.frames)).any(|(frame, &object)| {
            !frame.event
                && (objects.get(object))
                    .and_then(|o| o.routines.get(frame.routine).map(|r| (o, r)))
                    .is_some_and(|(o, r)| r.is_trigger && test(o, r))
        })
    }

    /// Whether an error may leave the open of a dialog through the code that opened it, every trigger on the call stack being
    /// a codeunit's OnRun (cells PT_RunSame, C_*) or one of `MEASURED_OPENERS`, and every subscriber one of an event that AL
    /// code publishes (cells G0_*, G1_*). Else the landing is taken back, and the open is main's.
    fn opener_is_measured(&self) -> bool {
        let unmeasured_trigger = self.any_running_trigger(|object, routine| {
            let named = |n: &str| routine.name.eq_ignore_ascii_case(n);
            let measured = is_on_run(object, routine)
                || object.is_kind(al_ir::ObjKind::Page)
                    && (MEASURED_OPENERS.iter().any(|n| named(n)) || object.rec_slot.is_none() && named("onvalidate"));
            !measured
        });
        !unmeasured_trigger && !self.platform_subscriber_runs()
    }

    fn platform_subscriber_runs(&self) -> bool {
        (self.call_stack.iter().enumerate()).any(|(i, f)| f.subscriber && (i == 0 || !self.call_stack[i - 1].event))
    }

    /// [`Session::opener_is_measured`] for an error the dialog holds: codeunit code, or for `Error` and a method that finds
    /// no row also the triggers of `holds_through` under `Page.Run` with a PageHandler.
    fn held_opener_is_measured(&self, st: &St, e: &AlError) -> bool {
        if self.platform_subscriber_runs() {
            return false;
        }
        !self.any_running_trigger(|object, routine| !is_on_run(object, routine))
            || self.dialog_route(st) == Some(DialogRoute::PageHandler)
                && ["Dialog", NO_ROW].contains(&error_class(e))
                && !self.any_running_trigger(|object, routine| !holds_through(object, routine))
    }

    /// [`fate`] of an error of the landing of `st`; main's answer where the error would leave the open through code that was
    /// not measured (`opener_is_measured`, and `held_opener_is_measured` for a held error).
    fn landing_fate(&self, st: &St, e: &AlError) -> Fate {
        let fate = fate(e, self.dialog_route(st), self.is_list(st));
        let measured = match fate {
            Fate::Held | Fate::HeldTwice => self.held_opener_is_measured(st, e),
            _ => self.opener_is_measured(),
        };
        if measured { fate } else { Fate::Unmeasured }
    }

    /// The route `st` was opened by; `None`: a route no cell measures. A dialog that OnQueryClosePage or OnClosePage opens keeps
    /// main's open: BC raises no error for one that aborts in OnQueryClosePage (cell PT_QueryClose), and nothing else of it was
    /// measured.
    fn dialog_route(&self, st: &St) -> Option<DialogRoute> {
        let closes = |r: &ir::Routine| {
            ["OnQueryClosePage", "OnClosePage"]
                .iter()
                .any(|n| r.name.eq_ignore_ascii_case(n))
        };
        if self.any_running_trigger(|_, routine| closes(routine)) {
            return None;
        }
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
        mode_lands && !unmeasured && self.dialog_route(st).is_some() && self.is_source_dialog(st)
    }

    /// Whether a dialog's open asks OnFindRecord `=` before its `=><`: `RunModal` does, an action does not (cells Find_*, `find=2`
    /// and `find=1`); `None`: not a dialog, or a route no cell measures.
    pub(super) fn dialog_asks_find_equals(&self, st: &St) -> Option<bool> {
        let route = self.dialog_route(st).filter(|_| self.is_source_dialog(st))?;
        Some(route == DialogRoute::RunModal)
    }

    /// An action's dialog asks OnFindRecord one question: `=` when a row is stored under Rec's key, else `=><` (corpus PR 2602
    /// (open), PageOpenModesR6DialogHeldFind.al, cells E_Rows_*, E_Blank_*, E_Empty_*).
    pub(super) fn action_dialog_asks_equals(&mut self, st: &St) -> Result<bool, Signal> {
        let asks = st.borrow().before_first_open_row
            && self.dialog_route(st) == Some(DialogRoute::Action)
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
            && self.dialog_route(st) == Some(DialogRoute::CreateAction)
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
            landing = self.second_run_after_no_row(st, first)?;
        }
        match landing {
            Landing::Done => Ok(false),
            Landing::StampFailed(e) | Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e) => {
                self.dialog_landing_error(st, e)
            }
        }
    }

    /// A create action runs OnNewRecord once more after a method that found no row (`n0=2`, cells Try_AC_A, Try_AC_AFF, *_AFS,
    /// *_AFL, *_AMod, *_ADel, *_ARen), and `first` stays the last error when that run succeeds. The same error of the second run
    /// is held, a `TestField` of it aborts the page (runner PR 10778, cells AC_*_OnceDlg, *_GetDlg, *_GeTfDlg). Any other error of
    /// it raises `first`, main's answer: an `Error` there left a control not editable (cells AC_*_GeErDlg), which is not served.
    fn second_run_after_no_row(&mut self, st: &St, first: Box<AlError>) -> Result<Landing, Signal> {
        assume(Assumption::OpenNewDialogFirstRow);
        self.hold_landing_error((*first).clone())?;
        let second = self.new_record_staged(st)?;
        let (Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e)) = &second else {
            return Ok(second);
        };
        match error_class(e) {
            NO_ROW => Ok(second),
            "TestField" if self.opener_is_measured() => Err(self.abort_dialog(st, e.clone())),
            _ => Err(Signal::Error(first)),
        }
    }

    /// The one landing of a dialog's blank record: `Some(true)` when an error is held. `None`: the landing met an error without a
    /// cell on a route where main runs no landing at all, and is undone. TestPage.OpenNew raises such an error, as main does.
    pub(super) fn land_blank_dialog_record(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        self.pages.failed_trigger = None;
        let before = self.before_landing(st);
        let e = match self.land_on_new_line_staged(st, StampXRec::OfPage) {
            Ok(Landing::Done) => return Ok(Some(false)),
            Ok(Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e))
                if self.landing_fate(st, &e) != Fate::Unmeasured =>
            {
                return self.dialog_landing_error(st, e).map(Some);
            }
            Ok(Landing::StampFailed(e) | Landing::NewRecordFailed(e) | Landing::NewRecordEventFailed(e))
            | Err(Signal::Error(e)) => e,
            Err(other) => return Err(other),
        };
        if st.borrow().test_opened_new {
            return Err(Signal::Error(e));
        }
        // A row the trigger wrote before its error stays on every route and in every measured class that lets the open go on
        // (local BC run for runner PR 10778, cells EA_W*, EV_WPre_List, OE_W*, MH_WPre_Err, TR_WPre_Err).
        // Marked whatever the trigger touched: a list, a SingleInstance codeunit or the database keeps it, and main ran none.
        self.undo_landing(st, before);
        assume(Assumption::OpenNewDialogFirstRow);
        Ok(None)
    }

    /// What a dialog does with an error of its OnNewRecord; `true`: it is held. `FATES` decides, whoever raised the error: the
    /// page's OnNewRecord, a page extension's (cells `*E`) or a subscriber of OnNewRecordEvent (`*S`).
    fn dialog_landing_error(&mut self, st: &St, mut e: Box<AlError>) -> Result<bool, Signal> {
        let route = self.dialog_route(st);
        let fate = self.landing_fate(st, &e);
        if fate != Fate::Unmeasured {
            assume(Assumption::OpenNewDialogFirstRow);
        }
        match fate {
            Fate::Held | Fate::HeldTwice => {
                self.hold_landing_error(*e)?;
                st.borrow_mut().held_dialog = true;
                Ok(true)
            }
            Fate::Fail(code) | Fate::Dropped(code) => {
                if let Some(origin) = text_without_data(&e) {
                    e.origin = origin;
                }
                e.code = code.into();
                if code == "DB:RecordExists" {
                    crate::records::hide_duplicate_key(&mut e);
                }
                if route == Some(DialogRoute::CreateAction) {
                    e.origin = ErrorOrigin::Redacted(NOT_CLASSIFIED.into());
                }
                if fate == Fate::Dropped(code) {
                    self.hold_error((*e).clone())?;
                    self.mark_closed(st);
                    st.borrow_mut().dropped_at_open = true;
                }
                Err(Signal::Error(e))
            }
            Fate::Abort if route == Some(DialogRoute::RunModal) => {
                self.mark_closed(st);
                e.code = "ClientPageAbort:FormAbort".into();
                // `GetLastErrorText(true)` names the page object with a number that differs per run and grows with each page
                // (cells *_MH_ATf and *_MH_NavTf, `Page POM ATf.361 has to close.`, then `.362`).
                let object = st.borrow().object as usize;
                let name = &self.engine.program.objects.heads()[object].name;
                let number = self.pages.opens_started;
                e.origin = ErrorOrigin::Redacted(format!("Page {name}.{number} has to close."));
                Err(Signal::Error(e))
            }
            Fate::Abort => Err(self.abort_dialog(st, e)),
            Fate::ClientCrash => Err(Signal::Uncatchable(Box::new(AlError {
                message: CLIENT_CRASH.into(),
                ..Default::default()
            }))),
            // A create action, as on main; `land_blank_dialog_record` owns the other routes.
            Fate::Unmeasured => Err(Signal::Error(e)),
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
                class: e.code.split(':').next().unwrap_or_default().to_string(),
                opened_at: self.call_stack.len(),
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
