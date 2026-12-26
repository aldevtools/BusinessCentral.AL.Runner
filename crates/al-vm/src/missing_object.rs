//! The missing-object error: "You tried to invoke the <kind> object with the ID <id> from the object <caller>. An object
//! with that ID does not exist in the current application compiled with emit version <n>." The one owner of its text, of
//! the object it names as the caller, and of the refusal when the run skipped a dependency app.
//!
//! The caller is a measured rule, served per layout of the call stack: a call the test method makes itself names
//! Microsoft's runner codeunit "Test Runner - Mgt", which calls the test method under runner 130450, the runner
//! al-runner replays; the runs by id of [`RunById`] in the layouts `Session::measured_run_caller` lists name the object of
//! the frame below the calling frame; a trigger of a page, a report or an XmlPort names its own object; one frame above the
//! test method names the test codeunit. A caller no cell measures is not known: the error has its code, and a read of the
//! text refuses. Entry points: `Session::missing_object`, `Session::missing_object_of_run` (a run by id),
//! `Session::missing_object_from`.

use al_ir::ObjKind;

use crate::Session;
use crate::transactions::al_error_code;

/// Microsoft's runner codeunit that calls a test method under runner 130450 (Test Runner app, `RunTests`).
pub(crate) const TEST_RUNNER_MGT: &str = "Test Runner - Mgt";
/// The id of [`TEST_RUNNER_MGT`] in Microsoft's Test Runner app.
const TEST_RUNNER_MGT_ID: u32 = 130_454;
/// Microsoft's runner codeunit 130450 "Test Runner - Isol. Codeunit", under which the direct cells are measured.
const RUNNER_ISOL_CODEUNIT_ID: u32 = 130_450;

/// The runs by object id whose caller is served per measured layout ([`Session::missing_object_of_run`]). Every other
/// raise site keeps [`Session::missing_object`].
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum RunById {
    /// The static `Codeunit.Run`; `guarded`: its result is used.
    CodeunitRun { guarded: bool },
    /// The static `Report.Run`.
    ReportRun,
    /// The static `Page.Run`.
    PageRun,
    /// The static `Xmlport.Run`.
    XmlportRun,
    /// The static `Xmlport.Export`.
    XmlportExport,
    /// The static `Query.SaveAsXml` with its answer dropped (with the answer used it answers false and raises nothing).
    QuerySaveAsXml,
}

impl RunById {
    fn kind(self) -> &'static str {
        match self {
            RunById::CodeunitRun { .. } => "CodeUnit",
            RunById::ReportRun => "Report",
            RunById::PageRun => "Page",
            RunById::XmlportRun | RunById::XmlportExport => "XmlPort",
            RunById::QuerySaveAsXml => "Query",
        }
    }

    /// The argument count of the form the probe and the pins measure: the number only, and the number and the
    /// OutStream for `Xmlport.Export` (corpus:"LT XpT Static And Instance"/Static_ExportNonexistentId) and `Query.SaveAsXml`
    /// (corpus:"MOC Missing Caller Tests"/Direct_Query).
    fn measured_args(self) -> usize {
        match self {
            RunById::XmlportExport | RunById::QuerySaveAsXml => 2,
            RunById::CodeunitRun { .. } | RunById::ReportRun | RunById::PageRun | RunById::XmlportRun => 1,
        }
    }
}

/// The attributes of the event cell, corpus:"MOC Missing Caller Tests"/Subscriber_Codeunit.
const EVENT_ATTRIBUTES: [&str; 2] = ["IntegrationEvent", "EventSubscriber"];

/// The caller a measured layout names.
enum Named {
    /// "Test Runner - Mgt".
    Runner,
    /// The object of the frame at this index.
    Frame(usize),
}

/// Whether an object of `kind` runs in a page, a report or an XmlPort.
fn page_report_or_xmlport(kind: ObjKind) -> bool {
    matches!(
        kind,
        ObjKind::Page | ObjKind::PageExtension | ObjKind::Report | ObjKind::ReportExtension | ObjKind::XmlPort
    )
}

/// Whether the platform enters `r` for an event or a dialog: a subscriber or a handler function.
fn entered_by_an_event_or_handler(r: &al_ir::Routine) -> bool {
    r.attributes
        .iter()
        .any(|a| a.name.eq_ignore_ascii_case("EventSubscriber") || a.name.to_ascii_lowercase().ends_with("handler"))
}

impl Session {
    /// The missing-object error for an object of `kind` and `id` that no app declares, naming the caller
    /// ([`Session::missing_object_caller`]).
    pub(crate) fn missing_object(&self, kind: &str, id: i64) -> Signal {
        let caller = self.missing_object_caller(kind);
        self.missing_object_named(kind, id, caller)
    }

    /// The missing-object error of a run by id with `args` arguments: in a layout [`Session::measured_run_caller`] lists,
    /// the caller it measures, and in that layout with another argument count a text a read of which refuses. Every
    /// other layout names what [`Session::missing_object`] names; a query there refuses, as no layout but the measured
    /// ones is known to raise.
    pub(crate) fn missing_object_of_run(&self, run: RunById, id: i64, args: usize) -> Signal {
        let kind = run.kind();
        let caller = match self.measured_run_caller(run) {
            Some(_) if args != run.measured_args() => Err(format!(
                "the caller the missing-object error names for this {kind} run with {args} arguments (measured: the form with {} only)",
                run.measured_args()
            )),
            Some(Ok(Named::Runner)) => Ok(TEST_RUNNER_MGT),
            Some(Ok(Named::Frame(i))) => Ok(self.engine.program.objects[self.frames[i]].name.as_str()),
            Some(Err(why)) => Err(why.to_string()),
            None if run == RunById::QuerySaveAsXml => {
                return Signal::unsupported(
                    "Query.SaveAsXml(Number, OutStream) of an unknown id with the answer dropped, from a caller other than the test method, a helper procedure or a nested one (not pinned)",
                );
            }
            None => self.missing_object_caller(kind),
        };
        self.missing_object_named(kind, id, caller)
    }

    /// The missing-object error of the static report call `id` of the id `n`, with `args` arguments, that no report
    /// declares. Pinned: Run and RunModal from the test method (corpus:"LT P91 Run Tests"/Run_InvalidIds) and from a try
    /// function (corpus:"W5 Missing Object Tests"/MissingReport_Page_XmlPort), Run through [`Session::missing_object_of_run`]; Execute from the test
    /// method only (corpus:"LT P91 Run Tests"/Execute_InvalidIds). Every other call is refused.
    pub(crate) fn missing_report(&self, id: al_ir::BuiltinId, n: i32, args: usize) -> Signal {
        use al_builtins::builtin_id::ids;
        if id == ids::REPORT_RUN_3 {
            return self.missing_object_of_run(RunById::ReportRun, i64::from(n), args);
        }
        if id == ids::REPORT_RUNMODAL_3 || (id == ids::REPORT_EXECUTE_3 && self.in_test_method_itself()) {
            return self.missing_object("Report", i64::from(n));
        }
        Signal::unsupported(format!(
            "{id} of id {n}, which no report declares (error text not pinned)"
        ))
    }

    /// The object the missing-object error of `kind` names as the caller, when no measured layout of a run by id applies.
    /// `Err`: not known, and a read of the text refuses.
    ///
    /// - Below no `[Test]` codeunit (install, upgrade, a job): the outermost object, main's answer, not measured.
    /// - The test method itself: "Test Runner - Mgt" under runner 130450 ([`Session::under_runner_130450`]), for a codeunit or a
    ///   report (corpus:"LT AZ Error Texts"/CodeunitRun_MissingId_RawText, corpus:"LT AZ Error Texts"/PYD_MissingReport_OutsideTry;
    ///   corpus:"LT P91 Run Tests"/Run_InvalidIds, corpus:"LT P91 Run Tests"/Execute_Parameters, corpus:"LT P91 Run Tests"/Execute_InvalidIds) and
    ///   a page (corpus:"LT P70 RunModal Field"/RunModal_UnknownPageId, corpus:"LT AZ Error Texts"/PYD_MissingPage_OutsideTry).
    ///   A table or an XmlPort (`RecordRef.Open`, `FilterPageBuilder.AddTable`, `Xmlport.Export`, `Xmlport.Import`): the same,
    ///   assumption `missing-object-direct-caller` (corpus PR 2875). Not known under another test runner.
    /// - A page at no try depth from any other frame: not known. corpus:"MOC Missing Caller Tests" measures `Page.Run(Number)`
    ///   from a helper (Helper_All) and from a nested procedure (Nested_All) only, served as runs by id.
    /// - A trigger of a page, a report or an XmlPort: [`Session::missing_object_trigger_caller`].
    /// - A frame that another object than the test codeunit called: not known, as the cells of
    ///   corpus:"MOC Missing Caller Tests" name the calling object there.
    /// - Any other frame: the test codeunit (corpus:"W5 Missing Object Tests"/MissingCodeunit_FromHelperCodeunit a
    ///   helper codeunit, corpus:"W5 Missing Object Tests"/MissingReport_Page_XmlPort a try function; errors/error-texts/AzErrorTexts.al:552 a local procedure, :606 the OnRun of
    ///   a codeunit the test runs). A table, and code below a handler function or a subscriber of the test codeunit's own
    ///   event ([`Session::measured_entered_frame`]): assumption `missing-object-one-frame-caller` (corpus PR 2875).
    fn missing_object_caller(&self, kind: &str) -> Result<&str, String> {
        use al_builtins::assumptions::{Assumption, assume};
        let base = self.test_frame_base();
        let objects = &self.engine.program.objects;
        let outermost = self.frames.get(base).map(|&o| &objects[o]);
        let direct = self.in_test_method_itself();
        if kind == "Page" && self.tx.try_depth == 0 && !direct {
            return Err("the caller the missing-object error names for a page opened at no try depth by a frame other than the test method (measured: Page.Run(Number) from the test method, a helper and a nested procedure only)".to_string());
        }
        let Some(test) = outermost.filter(|o| Self::is_test_codeunit(o)) else {
            return Ok(outermost.map(|o| o.name.as_str()).unwrap_or_default());
        };
        if direct {
            if !self.under_runner_130450(base) {
                return Err(format!(
                    "the caller the missing-object error names for a {kind} the test method itself asks for under a test runner other than codeunit 130450"
                ));
            }
            if matches!(kind, "Table" | "XmlPort") {
                assume(Assumption::MissingObjectDirectCaller);
            }
            return Ok(TEST_RUNNER_MGT);
        }
        let calling = self.frames.len().saturating_sub(1);
        if page_report_or_xmlport(objects[self.frames[calling]].kind) {
            return self.missing_object_trigger_caller(kind, base, calling);
        }
        if calling > base && self.frames[calling - 1] != self.frames[base] {
            return Err("the caller the missing-object error names for a call another object made below the test codeunit's own (measured: the layouts of the runs by id)".to_string());
        }
        match (base + 1..=calling).find(|&i| self.routine_of(i).is_some_and(entered_by_an_event_or_handler)) {
            Some(entered) if !self.measured_entered_frame(kind, entered, calling) => {
                return Err(format!(
                    "the caller the missing-object error names for a {kind} below a handler function or a subscriber of the test codeunit's own event (measured: a codeunit in a MessageHandler, its local procedure, a ConfirmHandler and a subscriber, and a table in a MessageHandler and a subscriber)"
                ));
            }
            Some(_) => assume(Assumption::MissingObjectOneFrameCaller),
            None if kind == "Table" => assume(Assumption::MissingObjectOneFrameCaller),
            None => {}
        }
        Ok(test.name.as_str())
    }

    /// Whether frames `base + 1` and `calling` are two procedures of two codeunits other than the test codeunit, the second
    /// a `[TryFunction]` (corpus PR 2875, Nested_ReportTryFunction), below a `[Test]` method.
    fn in_nested_try_procedure(&self, base: usize, calling: usize) -> bool {
        calling == base + 2
            && self.tx.try_depth == 1
            && self.is_test_method(self.frames[base], self.call_stack[base].routine)
            && (base + 1..=calling).all(|i| self.plain_codeunit_procedure(i) && self.frames[i] != self.frames[base])
            && self.frames[calling] != self.frames[calling - 1]
            && self.only_attributes(base + 1..=base + 1, &[])
            && self.only_attributes(calling..=calling, &["TryFunction"])
    }

    /// Whether corpus PR 2875 measures a missing object of `kind` at frame `calling` below the handler function or
    /// subscriber at frame `entered`: in it a codeunit (Handler_Codeunit, Handler_CodeunitConfirm, OwnSubscriber_Codeunit)
    /// and, but for a ConfirmHandler, a table (Handler_RecordRefOpen, OwnSubscriber_RecordRefOpen), and a codeunit in a
    /// procedure of the test codeunit that a MessageHandler calls (Handler_LocalProcedure).
    fn measured_entered_frame(&self, kind: &str, entered: usize, calling: usize) -> bool {
        let has = |name| self.routine_of(entered).is_some_and(|r| Self::has_attribute(r, name));
        // The frame below the subscriber is the event frame of an event the test codeunit publishes, not a table or page event.
        let base = self.test_frame_base();
        let own_event = entered == base + 2
            && self.call_stack[entered - 1].event
            && self.frames[entered - 1] == self.frames[base]
            && self
                .routine_of(entered - 1)
                .is_some_and(Self::integration_event_measured);
        match (kind, calling - entered) {
            ("CodeUnit", 0) => has("MessageHandler") || has("ConfirmHandler") || own_event,
            ("Table", 0) => has("MessageHandler") || own_event,
            ("CodeUnit", 1) => {
                has("MessageHandler") && self.frames[calling] == self.frames[entered] && self.tx.try_depth == 0
            }
            _ => false,
        }
    }

    /// The caller the missing-object error names for `kind` in a routine of a page, a report or an XmlPort (frame
    /// `calling`): that object itself, although the test method is the frame below it. Measured for a codeunit in OnOpenPage
    /// (also of a part), a page action's OnAction and a procedure of the page it calls, OnPreReport, OnPostReport and
    /// OnPreXmlPort, and for a report in OnAction, each entered from the test method (frame `base`): assumption `missing-object-one-frame-caller` (corpus PR 2875). `Err`: every other shape.
    fn missing_object_trigger_caller(&self, kind: &str, base: usize, calling: usize) -> Result<&str, String> {
        let object = &self.engine.program.objects[self.frames[calling]];
        let triggers = match (object.kind, kind) {
            (ObjKind::Page, "CodeUnit") => &["OnOpenPage", "OnAction"][..],
            (ObjKind::Page, "Report") => &["OnAction"],
            (ObjKind::Report, "CodeUnit") => &["OnPreReport", "OnPostReport"],
            (ObjKind::XmlPort, "CodeUnit") => &["OnPreXmlPort"],
            _ => &[],
        };
        let trigger = |i: usize, names: &[&str]| {
            self.routine_of(i)
                .is_some_and(|r| r.is_trigger && names.iter().any(|n| r.name.eq_ignore_ascii_case(n)))
        };
        let page_procedure = calling == base + 2
            && (object.kind, kind) == (ObjKind::Page, "CodeUnit")
            && self.frames[calling] == self.frames[calling - 1]
            && trigger(calling - 1, &["OnAction"])
            && self
                .routine_of(calling)
                .is_some_and(|r| !r.is_trigger && r.attributes.is_empty());
        if self.tx.try_depth == 0 && (page_procedure || calling == base + 1 && trigger(calling, triggers)) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MissingObjectOneFrameCaller);
            return Ok(object.name.as_str());
        }
        Err(format!(
            "the caller the missing-object error names for a {kind} in code of a page, a report or an XmlPort (measured: a codeunit in OnOpenPage, OnAction, OnPreReport, OnPostReport and OnPreXmlPort, and a report in OnAction)"
        ))
    }

    /// The missing-object error of `RecordRef.Get(R)` as a statement, where R is a RecordId of table `n` that no table has
    /// (0: the blank RecordId). `open_no_table`: the ref is open and `n` is not 0, the form main refused. The caller the
    /// text names, in the shapes corpus PR 1906 measures (al-language-onprem-dotnet/dotnet/dotnet-interop/
    /// RecordRefGetCallerName.al, assumption `recordref-get-record-id-no-table-error`), from a test codeunit with
    /// `TestPermissions = Disabled` and a test method without a `TestPermissions` attribute:
    ///
    /// - The statement in the test method itself: the test method's caller, which the test runner decides. Runner 130450,
    ///   whose frames the call stack shows (al-runner's own runner replays them in `Session::runner_frames`; Microsoft's
    ///   codeunit 130450 itself runs below the test codeunit, [`Session::under_runner_130450`]), names "Test Runner -
    ///   Mgt" (codeunit 95319 on every version, :2098-2452: `_Text` :2111, the blank RecordId :2349; codeunit 95318 on
    ///   BC 27, :121, :403); the TestRunnerHub, which adds no frame, names the test codeunit (95318 from BC 28, :105-525:
    ///   :118, the blank RecordId :400).
    /// - The statement in a local procedure of the test codeunit (:527-864, :2454-2809), a procedure of another codeunit
    ///   (:866-1221, :2811-3184) or the OnRun of a codeunit the test runs (:1223-1614, :3186-3595): the test codeunit, on
    ///   every version and runner.
    ///
    /// Every other shape keeps main's answer: a refusal for `open_no_table`, else [`Session::missing_object`].
    ///
    /// The error has no call stack (`AlError::stackless`) and the same text for `GetLastErrorText(true)`
    /// (format-evaluate/RecordRefGetNoTableForms.al:216-276, corpus PR 1877; RecordRefGetCallerName.al `_TextTrue` :138,
    /// :2127). Its `GetLastErrorObject` is a NavALException whose Message is the text (`ExceptionKind::MissingObject`;
    /// `_Message` :160-161, :2150-2151, the blank RecordId :2388-2389)
    /// in the measured shapes, and keeps main's refusal in every other one. Main gave the same text: the readers of
    /// `stackless` mark the assumption, so a read of the text alone stays as main's.
    pub(crate) fn missing_table_of_record_ref_get(&self, n: i64, open_no_table: bool) -> Signal {
        use al_builtins::native::ExceptionKind;
        let (mut sig, exception) = match self.record_ref_get_caller() {
            Some(caller) => {
                al_builtins::assumptions::assume(
                    al_builtins::assumptions::Assumption::RecordRefGetRecordIdNoTableError,
                );
                (
                    self.missing_object_from("Table", n, caller),
                    ExceptionKind::MissingObject,
                )
            }
            None if open_no_table => {
                return Signal::unsupported(
                    "RecordRef.Get of a RecordId of a table number no table has, as a statement on an open ref, from a caller corpus PR 1906 does not measure",
                );
            }
            None if self.in_test_method_itself() => (
                self.missing_object_named(
                    "Table",
                    n,
                    Err("the caller the missing-object error names for RecordRef.Get in the test method itself, in a shape corpus PR 1906 does not measure".to_string()),
                ),
                ExceptionKind::Unknown,
            ),
            None => (self.missing_object("Table", n), ExceptionKind::Unknown),
        };
        if let Signal::Error(e) = &mut sig {
            e.stackless = true;
            e.origin = al_builtins::native::ErrorOrigin::SameText;
            e.exception = exception;
        }
        sig
    }

    /// The caller of [`Session::missing_table_of_record_ref_get`] in a measured shape; `None`: every other shape.
    fn record_ref_get_caller(&self) -> Option<&str> {
        let base = self.test_frame_base();
        let test = *self.frames.get(base)?;
        let objects = &self.engine.program.objects;
        let method = objects[test].routines.get(self.call_stack.get(base)?.routine)?;
        let measured = self.is_test_method(test, self.call_stack[base].routine)
            && self.test_permissions_disabled()
            && !method
                .attributes
                .iter()
                .any(|a| a.name.eq_ignore_ascii_case("TestPermissions"));
        if !measured {
            return None;
        }
        let test_codeunit = objects[test].name.as_str();
        if self.frames.len() == base + 1 {
            if self.tx.try_depth != 0 {
                return None;
            }
            // al-runner's own runner on the TestRunnerHub leg: no frame below the test codeunit and none replayed.
            if base == 0 && self.runner_frames.is_empty() {
                return Some(test_codeunit);
            }
            return self.under_runner_130450(base).then_some(TEST_RUNNER_MGT);
        }
        (base + 1..self.frames.len())
            .all(|i| self.plain_codeunit_procedure(i) || self.codeunit_on_run(i))
            .then_some(test_codeunit)
    }

    /// Whether frame `i` runs the OnRun trigger of a codeunit, which only a run of the codeunit enters.
    fn codeunit_on_run(&self, i: usize) -> bool {
        let object = &self.engine.program.objects[self.frames[i]];
        let frame = &self.call_stack[i];
        object.kind == ObjKind::Codeunit
            && !frame.event
            && object
                .routines
                .get(frame.routine)
                .is_some_and(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"))
    }

    /// The caller of a run by id in a layout measured for `run`, at no try depth above a `[Test]` method; `None`: every
    /// other call. "Plain" frames are procedures of codeunits other than the test codeunit that a procedure called by
    /// name ([`Session::plain_codeunit_procedure`]). The layouts, by the frames above the test method:
    ///
    /// - None (the test method runs it), under runner 130450 ([`Session::under_runner_130450`]): the runner, for `Xmlport.Run`
    ///   (corpus:"LT AZ Error Texts"/PYD_MissingXmlPort_OutsideTry) and `Query.SaveAsXml`
    ///   (corpus:"MOC Missing Caller Tests"/Direct_Query).
    /// - One plain frame: the test codeunit, for `Page.Run` and `Query.SaveAsXml`
    ///   (corpus:"MOC Missing Caller Tests"/Helper_All).
    /// - Two plain frames of two codeunits: the first of them, for `Codeunit.Run`
    ///   (corpus:"LT AZ Error Texts"/PYD_MissingCodeunit_TwoHelpersDeep names "LT PYD Missing Outer"), `Report.Run`,
    ///   `Page.Run`, `Xmlport.Run` and `Query.SaveAsXml` (corpus:"MOC Missing Caller Tests"/Nested_All).
    /// - Two plain frames of one codeunit: the codeunit, for `Xmlport.Export`
    ///   (corpus:"LT XpT Static And Instance"/Static_ExportNonexistentId names "LT XpT Helper") and `Codeunit.Run` as a
    ///   statement (corpus:"MOC Missing Caller Tests"/HelperLocal_Codeunit).
    /// - Three plain frames of three codeunits: the second of them, for `Codeunit.Run` as a statement and `Report.Run`
    ///   (corpus:"MOC Missing Caller Tests"/Deep_All).
    /// - A subscriber below its publisher: [`Session::publisher_below_subscriber`], for `Codeunit.Run` as a statement
    ///   (corpus:"MOC Missing Caller Tests"/Subscriber_Codeunit).
    ///
    /// Of these layouts, `Codeunit.Run` with its result used is served in two plain frames of two codeunits only
    /// (corpus:"MOC Missing Caller Tests"/Nested_All, corpus:"LT AZ Error Texts"/PYD_MissingCodeunit_TwoHelpersDeep).
    ///
    /// Assumption `missing-object-one-frame-caller` (corpus PR 2875): `Report.Run` in two plain frames of one codeunit
    /// (HelperLocal_Report), and a procedure with `[Obsolete]` that makes the nested `Report.Run` (Nested_ReportObsolete), that
    /// makes the `Codeunit.Run` three codeunits deep (Deep_CodeunitObsolete), and at the publisher
    /// (Subscriber_CodeunitObsolete).
    ///
    /// `Err`: a layout of corpus:"MOC Missing Caller Tests" in which a procedure has another attribute, or `[Obsolete]` in
    /// another layout. The other two pins' layouts are not asked for attributes.
    fn measured_run_caller(&self, run: RunById) -> Option<Result<Named, &'static str>> {
        use RunById::{CodeunitRun, PageRun, QuerySaveAsXml, ReportRun, XmlportExport, XmlportRun};
        let base = self.test_frame_base();
        let test = *self.frames.get(base)?;
        let calling = self.frames.len().checked_sub(1)?;
        if run == ReportRun && self.in_nested_try_procedure(base, calling) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MissingObjectOneFrameCaller);
            return Some(Ok(Named::Frame(calling - 1)));
        }
        let in_test_method = self.tx.try_depth == 0 && self.is_test_method(test, self.call_stack.get(base)?.routine);
        if !in_test_method {
            return None;
        }
        let publisher = self.publisher_below_subscriber(base, calling);
        let (named, any_attribute) = if let Some(publisher) = publisher {
            (run == CodeunitRun { guarded: false }).then_some((Named::Frame(publisher), false))?
        } else {
            let above = base + 1..=calling;
            if !above
                .clone()
                .all(|i| self.plain_codeunit_procedure(i) && self.frames[i] != test)
            {
                return None;
            }
            let mut codeunits: Vec<usize> = above.map(|i| self.frames[i]).collect();
            codeunits.sort_unstable();
            codeunits.dedup();
            match (calling - base, codeunits.len(), run) {
                (0, 0, XmlportRun) if self.under_runner_130450(base) => (Named::Runner, true),
                (0, 0, QuerySaveAsXml) if self.under_runner_130450(base) => (Named::Runner, false),
                (1, 1, PageRun | QuerySaveAsXml) => (Named::Frame(base), false),
                (2, 2, CodeunitRun { .. }) | (2, 1, XmlportExport) => (Named::Frame(calling - 1), true),
                (2, 2, ReportRun | PageRun | XmlportRun | QuerySaveAsXml)
                | (2, 1, CodeunitRun { guarded: false } | ReportRun)
                | (3, 3, CodeunitRun { guarded: false } | ReportRun) => (Named::Frame(calling - 1), false),
                _ => return None,
            }
        };
        let local_report = run == ReportRun && calling == base + 2 && self.frames[calling] == self.frames[calling - 1];
        let obsolete = !any_attribute && !self.only_attributes(base + 1..=calling, &EVENT_ATTRIBUTES);
        if obsolete {
            // The one frame a cell has the attribute at: the raising procedure, or the nested one that makes the run.
            let at = match publisher {
                Some(_) => Some(base + 1),
                None => match (calling - base, run) {
                    (2, ReportRun) if !local_report => Some(calling),
                    (3, CodeunitRun { guarded: false }) => Some(calling),
                    _ => None,
                },
            };
            let measured = |at: usize| {
                self.only_attributes(at..=at, &["Obsolete"])
                    && (base + 1..=calling)
                        .filter(|&i| i != at)
                        .all(|i| self.only_attributes(i..=i, &EVENT_ATTRIBUTES))
            };
            if !at.is_some_and(measured) {
                return Some(Err(
                    "the caller the missing-object error names below a procedure with an attribute (not measured)",
                ));
            }
        }
        if obsolete || local_report {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MissingObjectOneFrameCaller);
        }
        Some(Ok(named))
    }

    /// Whether the routines of `frames` have no attribute but the ones `names` lists.
    fn only_attributes(&self, frames: std::ops::RangeInclusive<usize>, names: &[&str]) -> bool {
        frames.into_iter().all(|i| {
            self.routine_of(i).is_some_and(|r| {
                r.attributes
                    .iter()
                    .all(|a| names.iter().any(|n| a.name.eq_ignore_ascii_case(n)))
            })
        })
    }

    /// The routine frame `i` runs.
    fn routine_of(&self, i: usize) -> Option<&al_ir::Routine> {
        self.engine.program.objects[*self.frames.get(i)?]
            .routines
            .get(self.call_stack.get(i)?.routine)
    }

    /// Whether the test method at `base` runs as runner 130450 runs it, the runner the direct cells are measured under
    /// (corpus:"LT AZ Error Texts"/PYD_MissingXmlPort_OutsideTry, corpus:"MOC Missing Caller Tests"/Direct_Query): al-runner's own runner, which replays it (no frame below
    /// the test codeunit), or Microsoft's codeunit 130450 itself (ADR-066), whose "Test Runner - Mgt" (codeunit 130454,
    /// `RunTests`) runs the test codeunit. Every other test runner codeunit: `false`.
    fn under_runner_130450(&self, base: usize) -> bool {
        let Some(below) = base.checked_sub(1) else {
            return true;
        };
        let objects = &self.engine.program.objects;
        let codeunit = |o: usize, id: u32| objects[o].kind == ObjKind::Codeunit && objects[o].id == Some(id);
        let mgt = self.frames[below];
        self.running_test_runner()
            .is_some_and(|r| codeunit(r, RUNNER_ISOL_CODEUNIT_ID))
            && codeunit(mgt, TEST_RUNNER_MGT_ID)
            && objects[mgt].name == TEST_RUNNER_MGT
    }

    /// The index of the publisher's event frame in the layout corpus:"MOC Missing Caller Tests"/Subscriber_Codeunit measures: above the test method
    /// at `base`, a plain procedure of codeunit P ([`Session::plain_codeunit_procedure`]), the event frame of an
    /// `[IntegrationEvent(false, false)]` of P (the cell's publisher: no sender, not global, not isolated), and at
    /// `calling` its `[EventSubscriber]` in a codeunit other than P and the test codeunit.
    /// `None`: every other layout.
    fn publisher_below_subscriber(&self, base: usize, calling: usize) -> Option<usize> {
        let objects = &self.engine.program.objects;
        let (test, procedure, event, subscriber) = (base, base + 1, base + 2, base + 3);
        let routine = |i: usize| objects[self.frames[i]].routines.get(self.call_stack[i].routine);
        let publisher = self.frames.get(procedure).copied()?;
        let layout = calling == subscriber
            && self.plain_codeunit_procedure(procedure)
            && publisher != self.frames[test]
            && self.call_stack[event].event
            && self.frames[event] == publisher
            && routine(event).is_some_and(Self::integration_event_measured)
            && !self.call_stack[subscriber].event
            && objects[self.frames[subscriber]].kind == ObjKind::Codeunit
            && routine(subscriber).is_some_and(|r| Self::has_attribute(r, "EventSubscriber"))
            && self.frames[subscriber] != publisher
            && self.frames[subscriber] != self.frames[test]
            && !self.iface_frames.contains(&subscriber);
        layout.then_some(event)
    }

    /// Whether frame `i` runs a procedure of a codeunit that a procedure called by name: no trigger, no event
    /// publisher's frame, no subscriber an event called and no method an interface call entered.
    fn plain_codeunit_procedure(&self, i: usize) -> bool {
        let object = &self.engine.program.objects[self.frames[i]];
        let (Some(frame), Some(caller)) = (
            self.call_stack.get(i),
            i.checked_sub(1).and_then(|c| self.call_stack.get(c)),
        ) else {
            return false;
        };
        object.kind == ObjKind::Codeunit
            && object.routines.get(frame.routine).is_some_and(|r| !r.is_trigger)
            && !frame.event
            && !caller.event
            && !self.iface_frames.contains(&i)
    }

    /// Whether the running code is the test method itself, outside a try function: the call stack holds only a
    /// test codeunit.
    pub(crate) fn in_test_method_itself(&self) -> bool {
        let base = self.test_frame_base();
        self.tx.try_depth == 0
            && self.frames.len() == base + 1
            && (self.frames.get(base)).is_some_and(|&o| Self::is_test_codeunit(&self.engine.program.objects[o]))
    }

    /// Whether a page, a report or an XmlPort is on the call stack above the test codeunit. The code of the error is then not
    /// known where the caller is not: a codeunit missing in a page's OnAfterGetCurrRecord comes out as `AL:TargetInvocation`
    /// on a local BC of the major 28 (no cell yet). Below no test codeunit: false, the code stays as it was.
    fn below_a_page_report_or_xmlport(&self) -> bool {
        let objects = &self.engine.program.objects;
        let base = self.test_frame_base();
        self.frames
            .get(base)
            .is_some_and(|&o| Self::is_test_codeunit(&objects[o]))
            && self.frames[base + 1..]
                .iter()
                .any(|&o| page_report_or_xmlport(objects[o].kind))
    }

    /// The missing-object error naming `caller`; `Err`: the caller is not known, and the error is raised with its pinned
    /// code (but [`Session::below_a_page_report_or_xmlport`]) and a text a read of which refuses, naming why.
    fn missing_object_named(&self, kind: &str, id: i64, caller: Result<&str, String>) -> Signal {
        match caller {
            Ok(caller) => self.missing_object_from(kind, id, caller),
            Err(why) => match self.missing_may_be_skipped(kind, id) {
                Some(skipped) => Signal::unsupported(skipped),
                None => Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
                    if self.below_a_page_report_or_xmlport() {
                        al_builtins::native::UNPINNED_ERROR
                    } else {
                        "AL:MetadataNotFound"
                    },
                    &why,
                ))),
            },
        }
    }

    /// The missing-object error with the object it names as the caller. The text ends in the emit version of the run's
    /// build, read from its platform artifact (`Engine::emit_version`): corpus:"LT P160 Emit Version"/MissingCodeunit_InTestMethod
    /// for a codeunit, corpus:"LT P160 Emit Version"/MissingTablePageReport_SameNumber for a table, a page and a report, and
    /// corpus:"LT P160 Emit Version"/MissingCodeunit_FromHelper below a helper. For an XmlPort and a query the corpus masks the
    /// number (corpus:"MOC Missing Caller Tests"/Nested_All): assumption `missing-object-emit-version-from-artifact`.
    /// When the number is not known the error is raised with its pinned code and no text, so only a read of the text is
    /// refused.
    pub(crate) fn missing_object_from(&self, kind: &str, id: i64, caller: &str) -> Signal {
        if let Some(why) = self.missing_may_be_skipped(kind, id) {
            return Signal::unsupported(why);
        }
        let emit_version = match self.engine.emit_version.get() {
            Ok(n) => n,
            Err(why) => {
                return Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
                    "AL:MetadataNotFound",
                    &format!(
                        "the missing-object text: it ends with the emit version of the run's BC build, which is not known ({why})"
                    ),
                )));
            }
        };
        if matches!(kind, "XmlPort" | "Query") {
            al_builtins::assumptions::assume(
                al_builtins::assumptions::Assumption::MissingObjectEmitVersionFromArtifact,
            );
        }
        al_error_code(
            &format!(
                "You tried to invoke the {kind} object with the ID {id} from the object {caller}. \
                 An object with that ID does not exist in the current application compiled with emit version {emit_version}."
            ),
            "AL:MetadataNotFound",
        )
    }

    /// Why an object of `kind` and `id` that no loaded app declares may still exist on BC: the run skipped a dependency
    /// app, and the object may be one of its own (al-runner issue 5749). `None`: no app was skipped, or the id is none an
    /// app can declare (0, or the platform's range from 2 000 000 000).
    pub(crate) fn missing_may_be_skipped(&self, kind: &str, id: i64) -> Option<String> {
        let skipped = &self.engine.skipped_apps;
        ((1..2_000_000_000).contains(&id) && !skipped.is_empty()).then(|| {
            format!(
                "{kind} object {id} is in no app that was loaded, and the run skipped the dependency {} (no package with its AL source was found): the object may be one of its own, which BC would find",
                skipped.join(", ")
            )
        })
    }
}

use crate::Signal;
