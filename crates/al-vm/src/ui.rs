//! Dialogs raised by the code under test (`Message`, `Confirm`, `StrMenu`)
//! and the test handler functions that answer them.
//!
//! BC's test runner binds the handler functions named in a test's
//! `[HandlerFunctions]` for the duration of that test method. A UI call goes to
//! the bound handler of its kind (corpus:"Test Message Handler"); with
//! none bound it raises "Unhandled UI" (corpus:"Confirm No Handler Tests"); a
//! declared handler that never fired fails the test
//! (corpus:"QCM Query Close Msg Tests"/NoErrorInQueryClosePage_ClosesNormallyAndKeepsThePagesWrite).
//!
//! Entry points: `UiKind`, `UiHandler`, `dispatch_ui`, `dispatch_ui_returning`.

use crate::Session;
use crate::clientless::NoClientDialog;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::native::{AlError, Signal};
use al_builtins::value::{Instance, RtType, Value};
use std::cell::RefCell;
use std::rc::Rc;

mod shadowed;
pub use shadowed::Unexecuted;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum UiKind {
    Message,
    Confirm,
    StrMenu,
    /// `[PageHandler]`: answers `Page.Run` (ADR-012). Bound by the page of its TestPage parameter.
    Page,
    /// `[ModalPageHandler]`: answers `Page.RunModal`.
    ModalPage,
    /// `[RequestPageHandler]`: answers the request page of a report run. Bound by the report of
    /// its `TestRequestPage` parameter.
    RequestPage,
    /// `[SessionSettingsHandler]`: answers `SessionSettings.RequestSessionUpdate` (corpus
    /// session-system/TestSessionSettings.al:464-545).
    SessionSettings,
    /// `[SendNotificationHandler]`: answers `Notification.Send` (corpus
    /// corpus:"Test Notification Handler"/Notification_Send_WithMessage_HandlerCaptures, corpus:"Test Notification Handler"/NotificationHandler, corpus:"Test Notification Handler"/NotificationHandlerForRecall).
    SendNotification,
    /// `[RecallNotificationHandler]`: runs on `Notification.Recall` of a sent notification (corpus
    /// corpus:"Probe Notification Send"/Recall_RunsTheRecallHandlerWithTheCurrentNotification).
    RecallNotification,
    /// `[ReportHandler]`: answers the run of a report that would show its request page, instead of the page. Bound by the
    /// report of its `var Report` parameter (corpus:"LT AE Report Handler").
    Report,
    /// `[HttpClientHandler]`: answers an `HttpClient` call (ADR-027 section 5; the probe
    /// corpus:"PZ Http Handler" on the corpus staging branch).
    HttpClient,
    /// `[FilterPageHandler]`: answers `FilterPageBuilder.RunModal` (corpus:"W3 FilterPage Probe"/ConfirmHandler, corpus:"W3 FilterPage Probe"/RunModal_WithAFilterPageHandler_Confirmed, corpus:"W3 FilterPage Probe"/RunModal_WithAFilterPageHandler_Cancelled,
    /// metadata/platform-tables/PlTFilterPageBuilder.al:16-44,262-325).
    FilterPage,
    /// `[HyperlinkHandler]`: answers `Hyperlink(Url)` with the URL (corpus:"W3 Hyperlink Probe"/Hyperlink_WithHandler, corpus:"W3 Hyperlink Probe"/Hyperlink_WithHandler_EmptyAndMailtoUrl).
    Hyperlink,
}

impl UiKind {
    /// The attribute that marks a handler function of this kind.
    pub fn from_attribute(name: &str) -> Option<UiKind> {
        match name.to_ascii_lowercase().as_str() {
            "messagehandler" => Some(UiKind::Message),
            "confirmhandler" => Some(UiKind::Confirm),
            "strmenuhandler" => Some(UiKind::StrMenu),
            "pagehandler" => Some(UiKind::Page),
            "modalpagehandler" => Some(UiKind::ModalPage),
            "requestpagehandler" => Some(UiKind::RequestPage),
            "sessionsettingshandler" => Some(UiKind::SessionSettings),
            "sendnotificationhandler" => Some(UiKind::SendNotification),
            "recallnotificationhandler" => Some(UiKind::RecallNotification),
            "httpclienthandler" => Some(UiKind::HttpClient),
            "reporthandler" => Some(UiKind::Report),
            "filterpagehandler" => Some(UiKind::FilterPage),
            "hyperlinkhandler" => Some(UiKind::Hyperlink),
            _ => None,
        }
    }

    pub(crate) fn label(self) -> &'static str {
        match self {
            UiKind::Message => "Message",
            UiKind::Confirm => "Confirm",
            UiKind::StrMenu => "StrMenu",
            UiKind::Page => "Page",
            UiKind::ModalPage => "ModalPage",
            UiKind::RequestPage => "RequestPage",
            UiKind::SessionSettings => "SessionSettings",
            UiKind::SendNotification => "SendNotification",
            UiKind::RecallNotification => "RecallNotification",
            UiKind::HttpClient => "HttpClient",
            UiKind::Report => "Report",
            UiKind::FilterPage => "FilterPage",
            UiKind::Hyperlink => "Hyperlink",
        }
    }
}

/// `ModalPageHandler(var P: Page "X"; var Response: Action)` (corpus:"PS Modal Typed Probe").
fn typed_modal(kind: UiKind, params: usize, by_var: &[bool], p: Option<&RtType>, response: Option<&RtType>) -> bool {
    kind == UiKind::ModalPage
        && params == 2
        && by_var == [true, true]
        && matches!(p, Some(RtType::Page(_)))
        && matches!(response, Some(RtType::Option(_)) | Some(RtType::Enum(_)))
}

/// A page handler whose only parameter is a TestPage or TestRequestPage (both lower to `RtType::TestPage`).
fn page_handler_of_test_page(kind: UiKind, params: usize, p: Option<&RtType>) -> bool {
    matches!(kind, UiKind::Page | UiKind::ModalPage | UiKind::RequestPage)
        && params == 1
        && matches!(p, Some(RtType::TestPage(_)))
}

/// A `[PageHandler]` whose only parameter is `var P: Page X` (corpus:"LT Y14 PG Tests"/PageTypedPageHandler_PageRun, corpus master).
fn typed_page(kind: UiKind, params: usize, by_var: &[bool], p: Option<&RtType>) -> bool {
    kind == UiKind::Page && params == 1 && by_var == [true] && matches!(p, Some(RtType::Page(_)))
}

/// Whether `r` is a handler function: a routine with a handler attribute.
pub(crate) fn is_handler_routine(r: &al_ir::Routine) -> bool {
    r.attributes.iter().any(|a| UiKind::from_attribute(&a.name).is_some())
}

/// A page handler found for a page: (object, routine, instance).
pub(crate) type BoundHandler = (usize, usize, Rc<RefCell<Instance>>);

/// A handler function bound to the running test method.
pub struct UiHandler {
    kind: UiKind,
    /// For page handlers: the page object of the `TestPage` parameter.
    pub page: Option<u32>,
    name: String,
    object: usize,
    routine: usize,
    instance: Rc<RefCell<Instance>>,
    fired: bool,
    /// How many times the handler ran (`Session::ui_handler_runs`).
    runs: u64,
    /// A `[ModalPageHandler]` whose first parameter is a `Page` and whose second is `var Response: Action`.
    typed: bool,
}

impl UiHandler {
    /// Marks the handler as used and counts the run.
    fn run(&mut self) {
        self.fired = true;
        self.runs += 1;
    }
}

/// The handlers bound while a test method runs.
#[derive(Default)]
pub(crate) struct UiScope {
    handlers: Vec<UiHandler>,
    /// A handler is running: a UI call from inside it is not pinned by the corpus.
    pub(crate) in_handler: bool,
    /// The kind the running handler took, while `in_handler`.
    pub(crate) handling: Option<UiKind>,
    /// The kind and the error text of the last dialog no handler took (`dispatch_ui_returning`): which UI call an error with
    /// the code MissingUIHandler came from, for a rule pinned for one kind (`pages/page_run_close.rs`).
    last_unhandled: Option<(UiKind, String)>,
    /// The kind of the test's two bound handlers of one kind, the first of which takes every call (`ui/shadowed.rs`).
    pub(crate) shadowed: Option<UiKind>,
}

impl UiScope {
    /// The object and instance of the first bound handler of `kind`.
    pub(crate) fn first_of(&self, kind: UiKind) -> Option<(usize, *const RefCell<Instance>)> {
        self.handlers
            .iter()
            .find(|h| h.kind == kind)
            .map(|h| (h.object, Rc::as_ptr(&h.instance)))
    }
}

impl Session {
    /// Whether the running test method bound `routine` of `object` as a handler function.
    pub(crate) fn is_bound_handler(&self, object: usize, routine: usize) -> bool {
        (self.ui_state.scope.as_ref())
            .is_some_and(|s| s.handlers.iter().any(|h| h.object == object && h.routine == routine))
    }

    /// The (object, routine) of each handler of `kind` bound to the running test method.
    pub(crate) fn bound_handlers(&self, kind: UiKind) -> Vec<(usize, usize)> {
        self.ui_state.scope.as_ref().map_or_else(Vec::new, |s| {
            s.handlers
                .iter()
                .filter(|h| h.kind == kind)
                .map(|h| (h.object, h.routine))
                .collect()
        })
    }

    /// How many times a handler of the running test method ran so far (a dialog, a message, a page: each runs one).
    pub(crate) fn ui_handler_runs(&self) -> u64 {
        self.ui_state
            .scope
            .as_ref()
            .map_or(0, |s| s.handlers.iter().map(|h| h.runs).sum())
    }

    /// The (object, routine) of the first handler of `kind` the test bound for `page`, without marking it as used: the one
    /// `bind_page_handler` hands the page to. `None` for no handler, or one whose parameter is a `Page` variable.
    pub(crate) fn bound_test_page_handler(&self, kind: UiKind, page: u32) -> Option<(usize, usize)> {
        let scope = self.ui_state.scope.as_ref()?;
        let h = scope.handlers.iter().find(|h| h.kind == kind && h.page == Some(page))?;
        (!h.typed).then_some((h.object, h.routine))
    }

    /// Whether the running test method has no handler function.
    pub(crate) fn no_handler_bound(&self) -> bool {
        (self.ui_state.scope.as_ref()).is_none_or(|s| s.handlers.is_empty())
    }

    /// Whether a test method runs and has no handler function. [`Self::no_handler_bound`] also holds outside a test method.
    pub(crate) fn in_test_without_handlers(&self) -> bool {
        (self.ui_state.scope.as_ref()).is_some_and(|s| s.handlers.is_empty())
    }

    /// The state of the running test method's handler functions, for a comparison around a run of code: which fired, whether one runs,
    /// the last dialog none took, and the page handlers running (al-vm `setup_ask_left.rs`).
    pub(crate) fn handlers_line(&self) -> String {
        let scope = self.ui_state.scope.as_ref().map(|s| {
            let fired: Vec<bool> = s.handlers.iter().map(|h| h.fired).collect();
            (fired, s.in_handler, s.last_unhandled.clone())
        });
        let answered = &self.ui_state.dev_endpoint.answered;
        crate::state_render::content(&(scope, self.ui_state.page_handler_depth, answered.len()))
    }

    /// Checks that routine `routine` of `object` has the signature BC requires
    /// of a handler of `kind`, and binds it to `instance` (the test codeunit's).
    pub fn ui_handler(
        &self,
        kind: UiKind,
        object: usize,
        routine: usize,
        instance: Rc<RefCell<Instance>>,
    ) -> Result<UiHandler, String> {
        let r = &self.engine.program.objects[object].routines[routine];
        let ty = |i: usize| r.locals.get(i).map(|s| &s.ty);
        let ok = match kind {
            UiKind::Message => r.params == 1 && r.by_var == [false],
            // HyperlinkHandler(Link: Text[1024]) (corpus:"W3 Hyperlink Probe"/LinkHandler).
            UiKind::Hyperlink => r.params == 1 && r.by_var == [false],
            UiKind::Confirm => r.params == 2 && r.by_var == [false, true] && matches!(ty(1), Some(RtType::Boolean)),
            UiKind::StrMenu => {
                r.params == 3 && r.by_var == [false, true, false] && matches!(ty(1), Some(RtType::Integer))
            }
            UiKind::Page | UiKind::ModalPage | UiKind::RequestPage => {
                (r.params == 1 && r.by_var == [true] && matches!(ty(0), Some(RtType::TestPage(_))))
                    || (typed_modal(kind, r.params, &r.by_var, ty(0), ty(1)))
                    || typed_page(kind, r.params, &r.by_var, ty(0))
            }
            // ReportHandler(var R: Report "X") (reports/reporthandler/AeReportHandler.al:43; must-not-compile 0985 rejects
            // any other shape).
            UiKind::Report => r.params == 1 && r.by_var == [true] && self.is_report_type(ty(0)),
            // SessionSettingsHandler(var SessionSettings: SessionSettings): Boolean
            // (corpus:"Test SessionSettings"/SessionSettingsHandler, error AL0244 names the shape).
            UiKind::SessionSettings => {
                r.params == 1
                    && r.by_var == [true]
                    && matches!(
                        ty(0),
                        Some(RtType::Library(al_builtins::library_kind::LibraryKind::SessionSettings))
                    )
            }
            // SendNotificationHandler(var Notification: Notification): Boolean
            // (corpus:"Test Notification Handler"/NotificationHandler, corpus:"Test Notification Handler"/NotificationHandlerForRecall).
            UiKind::SendNotification | UiKind::RecallNotification => {
                r.params == 1
                    && r.by_var == [true]
                    && matches!(
                        ty(0),
                        Some(RtType::Library(al_builtins::library_kind::LibraryKind::Notification))
                    )
            }
            // FilterPageHandler(var Rec: RecordRef): Boolean (corpus:"W3 FilterPage Probe"/ConfirmHandler,
            // corpus:"LT PlT FilterPageBuilder"/AcceptAndObserve).
            UiKind::FilterPage => {
                r.params == 1
                    && r.by_var == [true]
                    && matches!(
                        ty(0),
                        Some(RtType::Library(al_builtins::library_kind::LibraryKind::RecordRef))
                    )
            }
            // HttpClientHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
            // (corpus:"PZ Http Handler").
            UiKind::HttpClient => {
                r.params == 2
                    && r.by_var == [false, true]
                    && matches!(
                        ty(0),
                        Some(RtType::Library(
                            al_builtins::library_kind::LibraryKind::TestHttpRequestMessage
                        ))
                    )
                    && matches!(
                        ty(1),
                        Some(RtType::Library(
                            al_builtins::library_kind::LibraryKind::TestHttpResponseMessage
                        ))
                    )
            }
        };
        let page = match ty(0) {
            Some(RtType::TestPage(p)) if matches!(kind, UiKind::Page | UiKind::ModalPage | UiKind::RequestPage) => {
                Some(*p)
            }
            Some(RtType::Page(p))
                if typed_modal(kind, r.params, &r.by_var, ty(0), ty(1))
                    || typed_page(kind, r.params, &r.by_var, ty(0)) =>
            {
                Some(*p)
            }
            Some(RtType::Codeunit(p)) if kind == UiKind::Report => Some(*p),
            _ => None,
        };
        // A ModalPageHandler whose parameter is a `Page` and a `var Response: Action` is pinned by
        // corpus:"PS Modal Typed Probe", a PageHandler with only `var P: Page` by corpus:"LT Y14 PG Tests"/PageTypedPageHandler_PageRun.
        // Any other page handler of a `Page` is a shape BC accepts that no corpus test has, so what it is handed is not pinned
        // (docs/probes-needed.md, "Page handlers").
        if !ok && matches!(kind, UiKind::Page | UiKind::ModalPage) && matches!(ty(0), Some(RtType::Page(_))) {
            return Err(format!(
                "{} takes a Page instead of a TestPage: what a {} handler of that shape is handed and how its Response: Action is read are not pinned (docs/probes-needed.md)",
                r.name,
                kind.label()
            ));
        }
        if !ok {
            return Err(format!(
                "{} is not shaped like a {} handler function",
                r.name,
                kind.label()
            ));
        }
        // Under `--no-client` a handler whose only parameter is a TestPage or TestRequestPage may be refused before the test
        // starts (`clientless_refuses_test_page_handler`).
        if self.clientless_refuses_test_page_handler(kind) && page_handler_of_test_page(kind, r.params, ty(0)) {
            let handler = format!("the {}Handler {}", kind.label(), r.name);
            return Err(Self::clientless_test_page_handler_reason(&handler));
        }
        // `[SendNotificationHandler(true)]` and `[RecallNotificationHandler(true)]` are optional: one that never runs does not fail
        // the test (corpus:"LT CA Notification Tests"/Ca14_OptionalSendHandler_NothingSent, corpus:"LT CA Notification Tests"/Ca14_OptionalRecallHandler_NothingRecalled, handlers at corpus:"LT CA Notification Tests"/OptionalSend, corpus:"LT CA Notification Tests"/OptionalRecall).
        let optional = matches!(kind, UiKind::SendNotification | UiKind::RecallNotification)
            && r.attributes.iter().any(|a| {
                UiKind::from_attribute(&a.name) == Some(kind) && a.args.as_slice() == [al_ir::Const::Boolean(true)]
            });
        Ok(UiHandler {
            kind,
            page,
            name: r.name.clone(),
            object,
            routine,
            instance,
            fired: optional,
            runs: 0,
            typed: typed_modal(kind, r.params, &r.by_var, ty(0), ty(1)) || typed_page(kind, r.params, &r.by_var, ty(0)),
        })
    }

    /// Whether `ty` is a `Report` variable's type (an instance of a report object).
    fn is_report_type(&self, ty: Option<&RtType>) -> bool {
        matches!(ty, Some(RtType::Codeunit(o)) if self.engine.program.objects.get(*o as usize).is_some_and(|o| o.report.is_some()))
    }

    /// Starts a test method: from here until `end_ui_scope`, UI calls go to
    /// `handlers`, and any other UI call is "Unhandled UI". `shadowed`: the kind of which the test binds two handlers, the
    /// first listed taking every call (`ui/shadowed.rs`); measured in a session with a client only, so refused with
    /// `--no-client`.
    pub fn begin_ui_scope(&mut self, handlers: Vec<UiHandler>, shadowed: Option<UiKind>) -> Result<(), String> {
        if let Some(kind) = shadowed
            && self.ui_state.clientless
        {
            return Err(format!(
                "two {} handlers bound in a session without a client (--no-client): which one BC binds there is not measured",
                kind.label()
            ));
        }
        self.ui_state.scope = Some(UiScope {
            handlers,
            in_handler: false,
            handling: None,
            last_unhandled: None,
            shadowed,
        });
        Ok(())
    }

    /// Ends the test method; returns the declared handlers that never fired.
    pub fn end_ui_scope(&mut self) -> Unexecuted {
        let scope = self.ui_state.scope.take();
        let shadowed = scope.as_ref().is_some_and(|s| s.shadowed.is_some());
        let unfired: Vec<UiHandler> = scope
            .map(|s| s.handlers.into_iter().filter(|h| !h.fired).collect())
            .unwrap_or_default();
        // A RequestPageHandler bound under `--no-client` is never called: that it ends in "not executed" there is the reporter's
        // measurement (al-runner issue 8154), not a pin.
        if self.ui_state.clientless && unfired.iter().any(|h| h.kind == UiKind::RequestPage) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NoClientSession);
        }
        Unexecuted::new(unfired.into_iter().map(|h| h.name).collect(), shadowed)
    }

    /// Runs the handler of `kind` with `args`; returns the handler's final
    /// parameter values.
    fn dispatch_ui(&mut self, kind: UiKind, shown: &str, args: Vec<Value>) -> Result<Vec<Value>, Signal> {
        self.dispatch_ui_returning(kind, shown, args).map(|(_, finals)| finals)
    }

    /// Like `dispatch_ui`, with the handler's return value too.
    fn dispatch_ui_returning(
        &mut self,
        kind: UiKind,
        shown: &str,
        args: Vec<Value>,
    ) -> Result<(Value, Vec<Value>), Signal> {
        self.note_dialog_call(kind);
        // A dialog of a CaptionClass run is measured only where `CaptionDialogs` lets it run (record/captions/
        // corpus:"CCF State Free Tests"/StateFree_BranchTaken_Card_RowTakesMessageBranch, al-runner issue 7391).
        if let Some(why) = self.caption_dialog_refusal(kind.label(), kind == UiKind::Message) {
            return Err(Signal::unsupported(why));
        }
        self.check_shadowed_caller(kind)?;
        let Some(scope) = self.ui_state.scope.as_mut() else {
            return Err(self.unhandled_ui_outside_a_test_method(kind, shown));
        };
        if scope.in_handler {
            return Err(Signal::unsupported(format!(
                "{} raised from inside a handler function (not pinned)",
                kind.label()
            )));
        }
        let Some(h) = scope.handlers.iter_mut().find(|h| h.kind == kind) else {
            if let Some(finals) = self.dev_endpoint_answer(kind, shown, &args) {
                return Ok((Value::Boolean(true), finals));
            }
            // Text and code: corpus:"Probe Unhandled Ui" (ONE space
            // after the kind; Confirm quotes the question, StrMenu the options only).
            let message = format!("Unhandled UI: {} {shown}", kind.label());
            if let Some(scope) = self.ui_state.scope.as_mut() {
                scope.last_unhandled = Some((kind, message.clone()));
            }
            return Err(Signal::Error(Box::new(AlError {
                message,
                code: "MissingUIHandler".into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        };
        h.run();
        let (object, routine, instance) = (h.object, h.routine, h.instance.clone());
        scope.in_handler = true;
        scope.handling = Some(kind);
        self.note_dialog_handled();
        // A value too long for the handler's parameter fails before the handler runs, with the error of the conversion and no
        // prefix (handlers/... corpus:"LT SyT Message"/Message_Long `af235`).
        let bound: Result<Vec<Value>, Signal> = {
            let r = &self.engine.program.objects[object].routines[routine];
            args.into_iter()
                .enumerate()
                .map(|(i, a)| match (&a, r.locals.get(i)) {
                    (Value::Text(_) | Value::Code(_), Some(slot)) if i < r.params => {
                        al_builtins::ops::convert(a.clone(), &slot.ty)
                    }
                    _ => Ok(a),
                })
                .collect()
        };
        let args = match bound {
            Ok(a) => a,
            Err(mut e) => {
                if let Some(scope) = self.ui_state.scope.as_mut() {
                    scope.in_handler = false;
                }
                if let Signal::Error(e) = &mut e {
                    e.raised_by.handler = true;
                }
                return Err(e);
            }
        };
        let result = self.call_as(crate::EffectRole::Handler, object, routine, instance, args);
        if let Some(scope) = self.ui_state.scope.as_mut() {
            scope.in_handler = false;
        }
        // An error raised inside a Message or Confirm handler comes out of the dialog call with the test framework's prefix
        // on its code (corpus:"Probe Unhandled Ui"/ErrorInsideHandler_ComesOutOfTheMessageCall_AsTestWrappedDialog: text as raised, code TestWrapped:Dialog). A StrMenu
        // handler's error keeps its own code (corpus:"LT PnC Unhandled Ui"/Handler_Error_StrMenu `Dialog`).
        // The missing transaction of a write below a request page handler keeps its code too (corpus PR 2504, B1, B2, B4 and B5), as does
        // a TryFunctionWrite there (corpus PR 2523, S6).
        match result {
            Err(Signal::Error(e))
                if matches!(
                    e.code.as_str(),
                    "DB:BWTMissing" | crate::transactions::TRY_FUNCTION_WRITE
                ) && self.in_request_handler() =>
            {
                assume(Assumption::RequestPageHandlerNoTransaction);
                Err(Signal::Error(e))
            }
            // The TryFunctionWrite keeps it without a request page handler too (corpus PR 2532, C2 and C3; C4, a plain Error, is wrapped).
            Err(Signal::Error(mut e))
                if matches!(kind, UiKind::Message | UiKind::Confirm)
                    && e.code == crate::transactions::TRY_FUNCTION_WRITE =>
            {
                e.read_hits = e.read_hits.with(Assumption::TryFunctionWriteCallerName);
                Err(Signal::Error(e))
            }
            // So does a Commit that AutoRollback refuses, marked where it is raised (`TxO_AutoRollback_Commit_MessageHandler_TextAndCode`
            // and `_ConfirmHandler_` of corpus pull request 2891).
            Err(Signal::Error(e))
                if matches!(kind, UiKind::Message | UiKind::Confirm)
                    && e.code == crate::transactions::TEST_EXPLICIT_COMMIT_NOT_ALLOWED =>
            {
                Err(Signal::Error(e))
            }
            Err(Signal::Error(mut e))
                if matches!(kind, UiKind::Message | UiKind::Confirm) && !e.code.starts_with("TestWrapped") =>
            {
                e.code = format!("TestWrapped:{}", e.code);
                Err(Signal::Error(e))
            }
            other => other,
        }
    }

    /// Runs `f`, the OnRun trigger of a test codeunit that the bc-linux websocket runner runs, with
    /// [`Session::unhandled_ui_outside_a_test_method`] allowed to answer a dialog (assumption `unhandled-ui-in-test-onrun`).
    pub fn in_test_onrun<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> T {
        let before = std::mem::replace(&mut self.ui_state.in_test_onrun, true);
        let r = f(self);
        self.ui_state.in_test_onrun = before;
        r
    }

    /// The error of a `Message` or `Confirm` that no test method's handler scope is there to take. The one measured
    /// shape (assumption `unhandled-ui-in-test-onrun`; local reading in the file header of
    /// corpus:"LT DO Msg" / corpus:"LT DO Confirm", `codeunits/run-onrun/DiscoveryOnRun.al`:62-65, three majors): raised
    /// while a test codeunit's OnRun runs, inside a `Codeunit.Run` whose result the caller uses. That run returns false with
    /// the error "Unhandled UI: <Message|Confirm> <text>", the code `MissingUIHandler` (the text of a test method's
    /// unhandled dialog, corpus:"Probe Unhandled Ui"). Every other dialog outside a test method is refused. (StrMenu: corpus PR 2115, OnRun_StrMenu_Guarded: the options only.)
    fn unhandled_ui_outside_a_test_method(&mut self, kind: UiKind, shown: &str) -> Signal {
        if self.ui_state.in_test_onrun
            && matches!(kind, UiKind::Message | UiKind::Confirm | UiKind::StrMenu)
            && !self.tx.guarded_runs.is_empty()
        {
            assume(Assumption::UnhandledUiInTestOnrun);
            return Signal::Error(Box::new(AlError {
                message: format!("Unhandled UI: {} {shown}", kind.label()),
                code: "MissingUIHandler".into(),
                call_stack: String::new(),
                code_read_hit: Some(Assumption::UnhandledUiInTestOnrun),
                ..Default::default()
            }));
        }
        Signal::unsupported(format!(
            "{} outside a test method (what the runner does then is not pinned)",
            kind.label()
        ))
    }

    /// `FilterPageBuilder.RunModal` of a builder with one filter control whose record is `record`.
    ///
    /// With a bound `[FilterPageHandler]`, the handler gets a RecordRef on the control's record: the view it sees is the
    /// builder's, the filters it sets are the builder's view afterwards whatever it answers, and its answer is the result
    /// (corpus:"W3 FilterPage Probe"/ConfirmHandler, corpus:"W3 FilterPage Probe"/RunModal_WithAFilterPageHandler_Confirmed, corpus:"W3 FilterPage Probe"/RunModal_WithAFilterPageHandler_Cancelled: FieldRef.SetFilter, answers true and false;
    /// corpus:"LT PlT FilterPageBuilder"/RunModal_Accept, corpus:"LT PlT FilterPageBuilder"/RunModal_CancelKeepsSetView, corpus:"LT PlT FilterPageBuilder"/RunModal_HandlerSetsView: the view handed over, SetView kept on cancel).
    ///
    /// Without one, in a test method, nothing is raised: the result is false and the last error is "Unhandled UI:
    /// FilterPage 9598" with code MissingUIHandler (corpus:"LT AZ Handler Tests"/FilterPageBuilder_NoHandler,
    /// corpus:"LT CB Handler Tests"/FilterPageBuilder_RunModal_NoHandler, both a TryFunction that answers true).
    pub(crate) fn ui_filter_page(&mut self, record: &crate::records::Rec) -> Result<bool, Signal> {
        let Some(scope) = self.ui_state.scope.as_ref() else {
            return Err(Signal::Unsupported(
                "FilterPageBuilder.RunModal outside a test method (what the runner does then is not pinned)".into(),
            ));
        };
        if scope.in_handler {
            return Err(Signal::Unsupported(
                "FilterPageBuilder.RunModal from inside a handler function (not pinned)".into(),
            ));
        }
        if !scope.handlers.iter().any(|h| h.kind == UiKind::FilterPage) {
            self.replace_last_error(AlError {
                message: "Unhandled UI: FilterPage 9598".into(),
                code: "MissingUIHandler".into(),
                call_stack: String::new(),
                ..Default::default()
            });
            return Ok(false);
        }
        let handed = crate::refs::record_ref_shared(record);
        let (answer, finals) = self.dispatch_ui_returning(UiKind::FilterPage, "9598", vec![handed])?;
        // A handler that opens its RecordRef on another table or record leaves the builder's record behind: what the
        // builder keeps then is not pinned.
        let same = match finals.first() {
            Some(Value::Library(_, lib)) => {
                matches!(&*lib.borrow(), al_builtins::value::LibraryValue::RecordRef(r) if Rc::ptr_eq(r, record))
            }
            _ => false,
        };
        if !same {
            return Err(Signal::Unsupported(
                "a [FilterPageHandler] that points its RecordRef at another record (what the builder keeps is not pinned)"
                    .into(),
            ));
        }
        match answer {
            Value::Boolean(b) => Ok(b),
            other => Err(Signal::unsupported(format!(
                "a [FilterPageHandler] that answers {}",
                other.describe()
            ))),
        }
    }

    /// Whether an `[HttpClientHandler]` is bound to the running test.
    pub(crate) fn has_http_handler(&self) -> bool {
        self.has_ui_handler(UiKind::HttpClient)
    }

    /// Whether `e` is the error of a dialog of `kind` that no handler took (`UiScope::last_unhandled`).
    pub(crate) fn unhandled_ui_is(&self, e: &AlError, kind: UiKind) -> bool {
        e.code == "MissingUIHandler"
            && self
                .ui_state
                .scope
                .as_ref()
                .is_some_and(|s| matches!(&s.last_unhandled, Some((k, m)) if *k == kind && *m == e.message))
    }

    /// Whether every handler bound to the running test is of `kind`.
    pub(crate) fn every_ui_handler_is(&self, kind: UiKind) -> bool {
        self.ui_state
            .scope
            .as_ref()
            .is_some_and(|s| s.handlers.iter().all(|h| h.kind == kind))
    }

    /// Whether any handler is bound to the running test.
    pub(crate) fn has_any_ui_handler(&self) -> bool {
        self.ui_state.scope.as_ref().is_some_and(|s| !s.handlers.is_empty())
    }

    /// Whether a handler of `kind` is bound to the running test.
    pub(crate) fn has_ui_handler(&self, kind: UiKind) -> bool {
        self.ui_state
            .scope
            .as_ref()
            .is_some_and(|s| s.handlers.iter().any(|h| h.kind == kind))
    }

    /// Counts the bound `[HttpClientHandler]`s as run, so the end of the test does not report them unexecuted: a relative path
    /// with no base address raises before the handler runs and the test still passes
    /// (corpus:"LT AY Http Handler"/NoBaseAddress_RelativePaths_1, corpus:"LT AY Http Handler"/NoBaseAddress_RelativePaths_2, BC 29).
    pub(crate) fn http_handlers_count_as_run(&mut self) {
        if let Some(scope) = self.ui_state.scope.as_mut() {
            for h in scope.handlers.iter_mut().filter(|h| h.kind == UiKind::HttpClient) {
                h.fired = true;
            }
        }
    }

    /// Runs the bound `[HttpClientHandler]` with the request and a fresh response; `None` when the test has none.
    /// Returns the handler's answer and the response as it left it.
    pub(crate) fn dispatch_http_handler(
        &mut self,
        request: Value,
        response: Value,
    ) -> Result<Option<(Value, Value)>, Signal> {
        let bound = self
            .ui_state
            .scope
            .as_ref()
            .is_some_and(|s| s.handlers.iter().any(|h| h.kind == UiKind::HttpClient));
        if !bound {
            return Ok(None);
        }
        let (answer, mut finals) =
            self.in_http_handler(|s| s.dispatch_ui_returning(UiKind::HttpClient, "", vec![request, response]))?;
        let response = finals.pop().unwrap_or(Value::Null);
        Ok(Some((answer, response)))
    }

    /// `SessionSettings.RequestSessionUpdate(false)`: the bound `[SessionSettingsHandler]` gets the
    /// settings and must answer true. Without a handler the platform raises "Unhandled UI:
    /// SessionSettings " (see below).
    pub(crate) fn ui_session_settings(&mut self, settings: Value) -> Result<Option<Value>, Signal> {
        let bound = self
            .ui_state
            .scope
            .as_ref()
            .is_some_and(|s| s.handlers.iter().any(|h| h.kind == UiKind::SessionSettings));
        // In a test method without a handler: "Unhandled UI: SessionSettings " (one space, nothing after it) with the
        // code MissingUIHandler (corpus:"LT PlT SessionSettings"/RequestSessionUpdate_False, the
        // same text and code as the other kinds). Outside a test method it is not pinned.
        if !bound && self.ui_state.scope.is_none() {
            return Err(Signal::Unsupported(
                "SessionSettings.RequestSessionUpdate without a [SessionSettingsHandler] outside a test method (not pinned)"
                    .into(),
            ));
        }
        self.global_language.update_requested = true;
        let (answer, mut finals) = self.dispatch_ui_returning(UiKind::SessionSettings, "", vec![settings])?;
        match answer {
            // A handler that answers false is called once and nothing is raised (session/
            // corpus:"PA Misc Contracts"/SessionSettings_RequestUpdateFalse_Handler).
            Value::Boolean(_) => Ok(finals.pop()),
            other => Err(Signal::unsupported(format!(
                "a [SessionSettingsHandler] that answers {other}",
                other = other.describe()
            ))),
        }
    }

    /// `Notification.Send()`: the bound `[SendNotificationHandler]` gets a copy; with none bound
    /// nothing is shown and nothing is raised. `Send` answers true in every case, also when the
    /// handler answers false, and the sender sees what the handler changed in its `var Notification`
    /// (corpus:"Probe Notification Send"/Notification_NothingSet_HasEmptyDefaults_AndSendGivesAnId, corpus:"Probe Notification Send"/Send_HandlerAnsweringFalse_StillReturnsTrue_AndTheSenderSeesTheChange, BC 27.5). Returns the notification
    /// as the handler left it.
    ///
    /// An error the handler raises reaches an unchecked `Send` (al-runner issue 8341, reporter's
    /// HandlerErrorInsideUncheckedSend, BC 29.1). With the result used it does not reach the caller there, and what `Send`
    /// then answers is not measured: that shape is refused.
    pub(crate) fn ui_send_notification(&mut self, notification: Value, id: [u8; 16]) -> Result<Option<Value>, Signal> {
        let checked = self.ret_used;
        self.no_client_dialog(NoClientDialog::SendNotification)?;
        if !self.ui_state.sent_notifications.contains(&id) {
            self.ui_state.sent_notifications.push(id);
        }
        let bound = self
            .ui_state
            .scope
            .as_ref()
            .is_some_and(|s| s.handlers.iter().any(|h| h.kind == UiKind::SendNotification));
        if !bound {
            return Ok(None);
        }
        let (_, mut finals) = match self.dispatch_ui_returning(UiKind::SendNotification, "", vec![notification]) {
            Err(Signal::Error(_)) if checked => {
                return Err(Signal::unsupported(
                    "an error raised in a [SendNotificationHandler] while the result of Notification.Send is used (what Send answers is not pinned)",
                ));
            }
            other => other?,
        };
        Ok(finals.pop())
    }

    /// `Notification.Recall()`: true for a notification that was sent. A bound `[RecallNotificationHandler]` runs with the sender's current
    /// notification, at every Recall, and what it answers does not matter; with none bound nothing happens
    /// (corpus:"Probe Notification Send"/Recall_RunsTheRecallHandlerWithTheCurrentNotification, corpus:"Probe Notification Send"/Recall_AfterSendWithNoRecallHandler_ReturnsTrue, corpus:"Probe Notification Send"/Recall_NeverSent_ReturnsFalse, corpus:"Probe Notification Edges",
    /// BC 27.5).
    ///
    /// A notification never sent (al-runner issue 6924 item 3.3; corpus:"LT RN Recall Never Sent",
    /// BC 27.5): one given an Id answers true and runs the bound handler at every Recall
    /// (Recall_IdSetNeverSent_HandlerBound corpus:"LT RN Recall Never Sent"/Recall_IdSetNeverSent_HandlerBound, _IdOnlyNeverSent_HandlerBound corpus:"LT RN Recall Never Sent"/Recall_IdOnlyNeverSent_HandlerBound, _IdSetNeverSent_NoHandler corpus:"LT RN Recall Never Sent"/Recall_IdSetNeverSent_NoHandler); one with no Id
    /// answers false and does not run it (Recall_NoIdNeverSent_HandlerBound). Microsoft's Tests-SCM "SCM Orders IV"
    /// PurchaseLineBlankTypeDifferentPayToVendorNo relies on it (Purchase Header.RecallModifyAddressNotification).
    pub(crate) fn ui_recall_notification(&mut self, notification: Value, id: [u8; 16]) -> Result<bool, Signal> {
        let bound = self
            .ui_state
            .scope
            .as_ref()
            .is_some_and(|s| s.handlers.iter().any(|h| h.kind == UiKind::RecallNotification));
        if id == [0; 16] && !self.ui_state.sent_notifications.contains(&id) {
            return Ok(false);
        }
        if bound {
            self.dispatch_ui_returning(UiKind::RecallNotification, "", vec![notification])?;
        }
        Ok(true)
    }

    /// The bound handler of `kind` for `page`, marked as used: `Unhandled UI` when there is none
    /// (corpus:"Test Page Modal Handler Tests"/ModalPageWithoutAHandlerIsRefused, corpus:"Test Page Run Handler Tests":
    /// NonModalPageRunWithoutAHandlerIsRefused). BC looks the handler up before the page opens, so
    /// a refused page never ran its OnOpenPage (corpus:"TPARONH Tests") and a
    /// handler whose page then fails to open still counts as executed
    /// (corpus:"AFT Expression Timing Tests", FailingFormat_RunModal_RaisesBeforeAnyHandler).
    pub(crate) fn bind_page_handler(
        &mut self,
        kind: UiKind,
        page: u32,
    ) -> Result<(usize, usize, Rc<RefCell<Instance>>), Signal> {
        let shown_id = self.object_id_of(page)?;
        let Some(scope) = self.ui_state.scope.as_mut() else {
            return Err(Signal::unsupported(format!(
                "{} outside a test method (what the runner does then is not pinned)",
                kind.label()
            )));
        };
        let Some(h) = scope
            .handlers
            .iter_mut()
            .find(|h| h.kind == kind && h.page == Some(page))
        else {
            // corpus:"Probe Unhandled Ui"/Pages_NoHandler_FullTextAndCode ("ModalPage 68124", "Page 68124");
            // RequestPage names the report's request page id (reports/TestReportRuntimeContracts.al:425).
            return Err(Signal::Error(Box::new(AlError {
                message: format!("Unhandled UI: {} {}", kind.label(), shown_id),
                code: "MissingUIHandler".into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        };
        h.run();
        Ok((h.object, h.routine, h.instance.clone()))
    }

    /// The bound `Page`-typed `[ModalPageHandler]` of `page`, marked as used, when the test bound one.
    pub(crate) fn take_typed_modal_handler(&mut self, page: u32) -> Option<BoundHandler> {
        self.take_typed_handler(UiKind::ModalPage, page)
    }

    /// The bound `Page`-typed handler of `kind` for `page`, marked as used, when the test bound one.
    pub(crate) fn take_typed_handler(&mut self, kind: UiKind, page: u32) -> Option<BoundHandler> {
        let h = self
            .ui_state
            .scope
            .as_mut()?
            .handlers
            .iter_mut()
            .find(|h| h.kind == kind && h.typed && h.page == Some(page))?;
        h.run();
        Some((h.object, h.routine, h.instance.clone()))
    }

    /// Whether the test bound a handler of `kind` for `page`.
    /// The refusal for a page of `kind` that the test bound no handler for. Code and text:
    /// corpus:"Probe Unhandled Ui"/Pages_NoHandler_FullTextAndCode, reports/TestReportRuntimeContracts.al:425-426.
    pub(crate) fn unhandled_page(&self, kind: UiKind, object: u32) -> Signal {
        let id = match self.object_id_of(object) {
            Ok(id) => id,
            Err(refusal) => return refusal,
        };
        Signal::Error(Box::new(AlError {
            message: format!("Unhandled UI: {} {id}", kind.label()),
            code: "MissingUIHandler".into(),
            call_stack: String::new(),
            ..Default::default()
        }))
    }

    /// Whether the test bound a `Page`-typed `[PageHandler]` for `page`.
    pub(crate) fn has_typed_page_handler(&self, page: u32) -> bool {
        self.ui_state.scope.as_ref().is_some_and(|s| {
            s.handlers
                .iter()
                .any(|h| h.kind == UiKind::Page && h.typed && h.page == Some(page))
        })
    }

    pub(crate) fn has_page_handler(&self, kind: UiKind, page: u32) -> bool {
        self.ui_state
            .scope
            .as_ref()
            .is_some_and(|s| s.handlers.iter().any(|h| h.kind == kind && h.page == Some(page)))
    }

    /// The bound handler of `kind` for `page`, marked as used, or `None` when the test bound
    /// none. A `RunObject` action looks the handler up after the page opened and treats a missing
    /// one differently from `Page.Run` (corpus:"TPARONH Tests").
    pub(crate) fn try_bind_page_handler(&mut self, kind: UiKind, page: u32) -> Result<Option<BoundHandler>, Signal> {
        let Some(scope) = self.ui_state.scope.as_mut() else {
            return Err(Signal::unsupported(format!(
                "{} outside a test method (what the runner does then is not pinned)",
                kind.label()
            )));
        };
        Ok(scope
            .handlers
            .iter_mut()
            .find(|h| h.kind == kind && h.page == Some(page))
            .map(|h| {
                h.run();
                (h.object, h.routine, h.instance.clone())
            }))
    }

    /// Keeps the text of every `Message` raised outside a test method, for a scratch run
    /// ([`Session::take_messages`]). Without this such a call is refused.
    pub fn capture_messages(&mut self) {
        self.scratch_messages.get_or_insert_with(Vec::new);
    }

    /// The texts kept since [`Session::capture_messages`] (or the last call), in order.
    pub fn take_messages(&mut self) -> Vec<String> {
        self.scratch_messages.as_mut().map(std::mem::take).unwrap_or_default()
    }

    /// Ends [`Session::capture_messages`]: a `Message` outside a test method is refused again. Returns the texts kept.
    pub fn stop_capturing_messages(&mut self) -> Vec<String> {
        self.scratch_messages.take().unwrap_or_default()
    }

    /// The error BC raises when code without a client asks the client for `what`: the innermost routine's codeunit is named
    /// after the text (corpus:"LT RL Install Ui Tests"/InstallSubscriber_PlainMessageAndOtherUi; corpus:"LT CM Install Leads"/Item41_InstallCode_CallsInATryFunction). Only a codeunit with no
    /// Caption is pinned there; any other caller is refused.
    /// A page background task worker has no client either; its texts name the `Server` instead of `Data Services`
    /// (corpus:"LT BJ NoGui Tests"/EnqueueBackgroundTask_WithHandlers#'completion log', EnqueueBackgroundTask_WithHandlers `completion log`).
    pub(crate) fn callback_not_allowed(&self, what: &str, named: bool) -> Signal {
        let product = if self.pages.bg_worker.is_some() {
            "Microsoft Dynamics 365 Business Central Server"
        } else {
            "Microsoft Dynamics 365 Business Central Data Services"
        };
        let mut text = format!("{product} attempted to issue a client callback to {what}");
        if named {
            let Some(o) = self.frames.last().and_then(|&o| self.engine.program.objects.get(o)) else {
                return Signal::unsupported(format!("a client callback ({what}) outside any routine (not pinned)"));
            };
            let captioned = o.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("Caption"));
            let (al_ir::ObjKind::Codeunit, false, Some(id)) = (o.kind, captioned, o.id) else {
                return Signal::unsupported(format!(
                    "a client callback ({what}) from install code in {}: only the text for a codeunit without a Caption is pinned",
                    o.name
                ));
            };
            text.push_str(&format!(" (CodeUnit {id} {})", o.name));
        }
        text.push_str(&format!(". Client callbacks are not supported on {product}."));
        Signal::Error(Box::new(AlError {
            message: text,
            code: "CallbackNotAllowed".into(),
            call_stack: String::new(),
            ..Default::default()
        }))
    }

    /// `Page.Run` or `Page.RunModal` of `page` in install code. `Page.Run` raises CallbackNotAllowed
    /// (corpus:"LT RL Install Ui Tests"/InstallSubscriber_PlainMessageAndOtherUi); `Page.RunModal` with a write open raises the generic DB:Ok error
    /// (corpus:"LT CM Install Leads"/Item41_InstallCode_CallsInATryFunction, the rows written before it at corpus:"LT CM Install"/OnInstallAppPerCompany). Both are
    /// pinned for a page with no triggers and no extensions; whether a page's own triggers run before the error, and what
    /// RunModal does with no write open, are not: refused. `None`: not install code, the page runs as elsewhere.
    pub(crate) fn install_page_run(&self, page: usize, modal: bool) -> Option<Signal> {
        if !self.install_without_client || self.ui_state.scope.is_some() {
            return None;
        }
        let o = &self.engine.program.objects[page];
        let p = o.page.as_ref()?;
        let captioned = o.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("Caption"));
        if !p.triggers.is_empty() || !p.extensions.is_empty() || captioned || o.id.is_none() {
            return Some(Signal::unsupported(format!(
                "Page.Run or RunModal of {} in install code: the error is pinned only for a page without triggers, extensions or Caption",
                o.name
            )));
        }
        if modal {
            return Some(match self.in_write_transaction() {
                Ok(true) => self.transaction_stopped(),
                Ok(false) => Signal::Unsupported(
                    "Page.RunModal in install code with no write open: what BC raises then is not pinned".into(),
                ),
                Err(e) => e,
            });
        }
        let id = match crate::object_ids::declared_id(o.id) {
            Ok(id) => id,
            Err(refusal) => return Some(refusal),
        };
        Some(self.callback_not_allowed(&format!("run page {id} {}", o.name), false))
    }

    pub(crate) fn ui_message(&mut self, text: String) -> Result<(), Signal> {
        // Install code has no client: a Message does not stop it, and leaves no last error
        // (corpus:"LT RL Install Ui Tests"/InstallSubscriber_PlainMessageAndOtherUi, corpus:"LT RL Install Ui Tests"/InstallSubscriberPerDatabase_PlainMessage).
        if self.ui_state.scope.is_none() && self.install_without_client {
            return Ok(());
        }
        // Nor does it stop a page background task worker, and no MessageHandler of the test sees it
        // (corpus:"LT BJ NoGui Tests"/EnqueueBackgroundTask_WithHandlers, `message=returned` and the handler log).
        if self.pages.bg_worker.is_some() {
            return Ok(());
        }
        // `--no-client`: a web-service session hands it to the test's MessageHandler, and without one the test fails with
        // "Unhandled UI", as with a client (al-runner issue 8154, the reporter's measurement; `no_client_dialog`).
        self.no_client_dialog(NoClientDialog::Message)?;
        if self.ui_state.scope.is_none() && self.scratch_messages.is_some() {
            self.cap_message(&text);
            if let Some(log) = self.scratch_messages.as_mut() {
                log.push(text);
            }
            return Ok(());
        }
        // A capture (ADR-030) lists the Message calls of a test method too, the ones a handler takes and the ones that
        // fail as Unhandled UI alike (al-runner issue 9984). Tooling output: AL code does not see it.
        if self.ui_state.scope.is_some() {
            self.cap_message(&text);
        }
        self.dispatch_ui(UiKind::Message, &text.clone(), vec![Value::Text(text.into())])
            .map(|_| ())
    }

    /// `Hyperlink(url)`: a bound `[HyperlinkHandler]` gets the URL (corpus:"W3 Hyperlink Probe"/Hyperlink_WithHandler, corpus:"W3 Hyperlink Probe"/Hyperlink_WithHandler_EmptyAndMailtoUrl). False when no such
    /// handler is bound, for the caller's `Unhandled UI` error.
    pub(crate) fn ui_hyperlink(&mut self, url: String) -> Result<bool, Signal> {
        self.no_client_dialog(NoClientDialog::Hyperlink)?;
        let bound = self
            .ui_state
            .scope
            .as_ref()
            .is_some_and(|s| s.handlers.iter().any(|h| h.kind == UiKind::Hyperlink));
        if !bound {
            return Ok(self.dev_endpoint_hyperlink(&url));
        }
        self.dispatch_ui(UiKind::Hyperlink, &url.clone(), vec![Value::Text(url.into())])
            .map(|_| true)
    }

    pub(crate) fn ui_confirm(&mut self, question: String, default: bool) -> Result<bool, Signal> {
        // A page background task worker raises it too, whatever the default, and no ConfirmHandler sees it
        // (corpus:"LT BJ NoGui Tests"/EnqueueBackgroundTask_WithHandlers).
        if (self.ui_state.scope.is_none() && self.install_without_client) || self.pages.bg_worker.is_some() {
            return Err(self.callback_not_allowed(&format!("show a confirmation dialog box: {question}"), true));
        }
        self.no_client_dialog(NoClientDialog::Confirm)?;
        let finals = self.dispatch_ui(
            UiKind::Confirm,
            &question.clone(),
            vec![Value::Text(question.into()), Value::Boolean(default)],
        )?;
        match finals.get(1) {
            Some(Value::Boolean(b)) => Ok(*b),
            other => Err(Signal::unsupported(format!(
                "Confirm handler returned {}",
                other.describe()
            ))),
        }
    }

    pub(crate) fn ui_str_menu(&mut self, options: String, default: i32, instruction: String) -> Result<i32, Signal> {
        // A page background task worker raises CallbackNotAllowed with and without an instruction, and no StrMenuHandler sees
        // the call (corpus:"LT BJ NoClient Tests"/RunPageBackgroundTask_Dialogs `01 StrMenu with instruction`, `02 StrMenu without
        // instruction`, corpus:"LT BJ NoClient Tests Handlers"/RunPageBackgroundTask_Dialogs_WithHandlers `handlers after the task` empty).
        if self.pages.bg_worker.is_some() {
            return Err(self.callback_not_allowed(&format!("show a selection menu: {instruction}"), true));
        }
        self.no_client_dialog(NoClientDialog::StrMenu)?;
        if self.ui_state.scope.is_none() && self.install_without_client {
            // Pinned with an instruction (corpus:"LT RL Install Ui Tests"/InstallSubscriber_PlainMessageAndOtherUi); what the text shows without one is not.
            if instruction.is_empty() {
                return Err(Signal::Unsupported(
                    "StrMenu without an instruction in install code: the client callback text is not pinned".into(),
                ));
            }
            return Err(self.callback_not_allowed(&format!("show a selection menu: {instruction}"), true));
        }
        let finals = self.dispatch_ui(
            UiKind::StrMenu,
            &options.clone(),
            vec![
                Value::Text(options.into()),
                Value::Integer(default),
                Value::Text(instruction.into()),
            ],
        )?;
        match finals.get(1) {
            Some(Value::Integer(n)) => Ok(*n),
            other => Err(Signal::unsupported(format!(
                "StrMenu handler returned {}",
                other.describe()
            ))),
        }
    }
}
