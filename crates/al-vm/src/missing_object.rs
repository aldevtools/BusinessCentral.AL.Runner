//! The missing-object error: "You tried to invoke the <kind> object with the ID <id> from the object <caller>. An object
//! with that ID does not exist in the current application compiled with emit version <n>." The one owner of its text, of
//! the object it names as the caller, and of the refusal when the run skipped a dependency app.
//!
//! The caller is one measured rule (`Session::named_caller`): BC names the object one frame below the code that asks for
//! the missing object, and code in a trigger of a page, a report or an XmlPort names that object itself. Where no cell measures the
//! call, the answer from before the rule stays: the outermost object below the runner (`Session::unmeasured_caller`). Entry points: `Session::missing_object`,
//! `Session::missing_object_of_run` (a run by id, whose cells are pinned in more forms), `Session::missing_object_from`.

use al_builtins::assumptions::Assumption;
use al_builtins::record_op::RecordOp;
use al_ir::ObjKind;

use crate::Session;
use crate::records::running_ops::RunningOp;
use crate::transactions::al_error_code;

/// Microsoft's runner codeunit that calls a test method under runner 130450 (Test Runner app, `RunTests`).
pub(crate) const TEST_RUNNER_MGT: &str = "Test Runner - Mgt";
/// The id of [`TEST_RUNNER_MGT`] in Microsoft's Test Runner app.
const TEST_RUNNER_MGT_ID: u32 = 130_454;
/// Microsoft's runner codeunit 130450 "Test Runner - Isol. Codeunit", under which the direct cells are measured.
const RUNNER_ISOL_CODEUNIT_ID: u32 = 130_450;

/// The runs by object id whose caller corpus:"MOC Missing Caller Tests" pins ([`Session::missing_object_of_run`]). The caller is the
/// same rule for every raise site; only whether it is pinned differs.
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

    /// The argument count of the pinned form: the number only, and the number and the
    /// OutStream for `Xmlport.Export` (corpus:"LT XpT Static And Instance"/Static_ExportNonexistentId) and `Query.SaveAsXml`
    /// (corpus:"MOC Missing Caller Tests"/Direct_Query).
    fn pinned_args(self) -> usize {
        match self {
            RunById::XmlportExport | RunById::QuerySaveAsXml => 2,
            RunById::CodeunitRun { .. } | RunById::ReportRun | RunById::PageRun | RunById::XmlportRun => 1,
        }
    }
}

/// The handler functions whose code the cells run a missing object in (MissingCaller_MessageHandler_Codeunit and the ones next to it).
const MEASURED_HANDLERS: [&str; 7] = [
    "MessageHandler",
    "ConfirmHandler",
    "StrMenuHandler",
    "PageHandler",
    "ModalPageHandler",
    "SendNotificationHandler",
    "HyperlinkHandler",
];

/// The other attributes of a codeunit's procedures (no cell has one on a procedure of another object) the cells run a missing object under (MissingCaller_NestedTry_Codeunit,
/// MissingCaller_Nested_NonDebuggable_Codeunit and the ones next to them, corpus:"MOC Missing Caller Tests"/Subscriber_Codeunit,
/// corpus-pr2875:"MOC Missing Caller Tests"/Deep_CodeunitObsolete, MissingScope_Nested_Codeunit).
const MEASURED_ATTRIBUTES: [&str; 7] = [
    "TryFunction",
    "NonDebuggable",
    "InherentPermissions",
    "CommitBehavior",
    "Obsolete",
    "Scope",
    "EventSubscriber",
];

/// The triggers of an object of `kind` that name the object itself (MissingCaller_PageTrigger_OnOpenPage and the ones next to it).
fn measured_triggers(kind: ObjKind) -> &'static [&'static str] {
    match kind {
        ObjKind::Page => &[
            "OnOpenPage",
            "OnAfterGetRecord",
            "OnAfterGetCurrRecord",
            "OnFindRecord",
            "OnNewRecord",
            "OnModifyRecord",
            "OnQueryClosePage",
            "OnClosePage",
            "OnAction",
            "OnValidate",
        ],
        ObjKind::PageExtension => &[
            "OnOpenPage",
            "OnAfterGetRecord",
            "OnAfterGetCurrRecord",
            "OnAction",
            "OnBeforeAction",
            "OnAfterAction",
        ],
        ObjKind::Report => &[
            "OnPreReport",
            "OnPreDataItem",
            "OnAfterGetRecord",
            "OnPostDataItem",
            "OnPostReport",
        ],
        ObjKind::ReportExtension => &["OnPreReport"],
        ObjKind::XmlPort => &[
            "OnPreXmlPort",
            "OnPreXmlItem",
            "OnAfterGetRecord",
            "OnAfterInitRecord",
            "OnBeforeInsertRecord",
            "OnPostXmlPort",
        ],
        _ => &[],
    }
}

/// Whether trigger `name` runs while its page, report or XmlPort is made: it names the frame below, as a procedure does
/// (MissingCaller_PageTrigger_OnInit, MissingCaller_ReportTrigger_OnInitReport, MissingCaller_XmlPortExport_OnInitXmlPort).
fn runs_while_made(name: &str) -> bool {
    ["OnInit", "OnInitReport", "OnInitXmlPort"]
        .iter()
        .any(|n| n.eq_ignore_ascii_case(name))
}

/// The error `e` as it leaves a page's OnAfterGetCurrRecord. A missing object's code is `AL:TargetInvocation` there while the test's
/// own open runs (`test_opens`), in a page's trigger and in a page extension's, for OpenView and OpenEdit (assumption
/// `missing-object-caller`, MissingCaller_PlainPage_OnAfterGetCurrRecord_OpenView, MissingCaller_PlainPageExtension_OnAfterGetCurrRecord_OpenEdit
/// and the ones next to them); every other error stays. Every other way to open keeps main's code
/// under the same mark: BC has AL:TargetInvocation behind a `Page.Run` too (MissingCaller_PlainPage_OnAfterGetCurrRecord_PageRun).
pub(crate) fn out_of_curr_record(mut e: Box<al_builtins::native::AlError>, test_opens: bool) -> Signal {
    if e.code == "AL:MetadataNotFound" {
        if test_opens {
            e.code = "AL:TargetInvocation".into();
        }
        e.read_hits = e.read_hits.with(Assumption::MissingObjectCaller);
    }
    Signal::Error(e)
}

/// The platform events whose subscribers the cells run a missing object in, by the kind of the publisher
/// (MissingCaller_TableEvent_OnAfterInsertEvent and the ones next to it, MissingCaller_PageEvent_OnOpenPage, MissingCaller_PageEvent_OnBeforeActionEvent_ActNoTrigger and the ones next to it).
const MEASURED_PLATFORM_EVENTS: [(ObjKind, &str); 6] = [
    (ObjKind::Table, "onbeforeinsertevent"),
    (ObjKind::Table, "onafterinsertevent"),
    (ObjKind::Table, "onaftermodifyevent"),
    (ObjKind::Page, "onopenpageevent"),
    (ObjKind::Page, "onbeforeactionevent"),
    (ObjKind::Page, "onafteractionevent"),
];

impl Session {
    /// The missing-object error for an object of `kind` and `id` that no app declares, naming the caller
    /// ([`Session::named_caller`], else [`Session::unmeasured_caller`]): assumption `missing-object-caller`.
    pub(crate) fn missing_object(&self, kind: &str, id: i64) -> Signal {
        match self.named_caller().or_else(|| self.unmeasured_caller(kind)) {
            Some(caller) if self.pinned_named_caller(kind) => self.missing_object_from(kind, id, caller),
            Some(caller) => self.assumed_caller(self.missing_object_from(kind, id, caller)),
            None => self.unknown_caller(kind, id),
        }
    }

    /// The missing-object error of a run by id with `args` arguments: [`Session::missing_object`], without the assumption in a
    /// call the corpus pins ([`Session::pinned_run_caller`]). A query whose caller no cell measures refuses: it is not
    /// known to raise there.
    pub(crate) fn missing_object_of_run(&self, run: RunById, id: i64, args: usize) -> Signal {
        let pinned = self.pinned_run_caller(run, args);
        // The pinned cells of the test method itself run under runner 130450, also where the corpus routing of al-runner takes their
        // codeunit for one of the hub.
        let direct = self.frames.len() == self.test_frame_base() + 1;
        match self.named_caller() {
            _ if pinned && direct => {
                let sig = self.missing_object_from(run.kind(), id, TEST_RUNNER_MGT);
                if self.on_hub() { self.assumed_caller(sig) } else { sig }
            }
            Some(caller) if pinned => self.missing_object_from(run.kind(), id, caller),
            None if run == RunById::QuerySaveAsXml => Signal::unsupported(
                "Query.SaveAsXml(Number, OutStream) of an unknown id with the answer dropped, from a caller no cell measures (not pinned)",
            ),
            _ => self.missing_object(run.kind(), id),
        }
    }

    /// `sig` with the mark of assumption `missing-object-caller` on its text: only a read of the text depends on the caller.
    fn assumed_caller(&self, mut sig: Signal) -> Signal {
        if let Signal::Error(e) = &mut sig {
            e.text_hits = e.text_hits.with(Assumption::MissingObjectCaller);
        }
        sig
    }

    /// The missing-object error of the static report call `id` of the id `n`, with `args` arguments, that no report
    /// declares. Pinned: Run and RunModal from the test method (corpus:"LT P91 Run Tests"/Run_InvalidIds) and from a try
    /// function (corpus:"W5 Missing Object Tests"/MissingReport_Page_XmlPort), Run through [`Session::missing_object_of_run`]; Execute from the test
    /// method (corpus:"LT P91 Run Tests"/Execute_InvalidIds) and, assumption `missing-object-caller`, from every measured caller. Every other
    /// call is refused.
    pub(crate) fn missing_report(&self, id: al_ir::BuiltinId, n: i32, args: usize) -> Signal {
        use al_builtins::builtin_id::ids;
        if id == ids::REPORT_RUN_3 {
            return self.missing_object_of_run(RunById::ReportRun, i64::from(n), args);
        }
        if id == ids::REPORT_RUNMODAL_3
            || (id == ids::REPORT_EXECUTE_3 && (self.in_test_method_itself() || self.named_caller().is_some()))
        {
            return self.missing_object("Report", i64::from(n));
        }
        Signal::unsupported(format!(
            "{id} of id {n}, which no report declares (error text not pinned)"
        ))
    }

    /// The object the missing-object error names as the caller, where a cell measures the call; `None`: every other call.
    /// The kind of the missing object, the arguments of the call, the attributes of the procedures and the depth do not matter
    /// (corpus:"MOC Missing Caller Tests", and the cells of assumption `missing-object-caller`).
    ///
    /// - The test method itself (not another procedure or trigger the runner calls): the object that calls it. Under runner 130450 ([`Session::under_runner_130450`]) that is "Test
    ///   Runner - Mgt" (corpus:"MOC Missing Caller Tests"/Direct_XmlPort). On the TestRunnerHub ([`Session::unmeasured_caller`]): `None`.
    /// - A trigger of a page, a report or an XmlPort ([`measured_triggers`]): that object itself, and the page or report an
    ///   extension extends. The triggers that run while it is made ([`runs_while_made`]) are as a procedure.
    /// - A procedure, a subscriber, a handler function ([`MEASURED_HANDLERS`]), a table's trigger and a codeunit's OnRun: the
    ///   object one frame below (corpus:"MOC Missing Caller Tests"/Nested_All, Subscriber_Codeunit, TableTrigger_Codeunit).
    ///   Only what a cell measures: the attributes [`MEASURED_ATTRIBUTES`], a codeunit's own events and [`MEASURED_PLATFORM_EVENTS`],
    ///   a table extension's OnBeforeInsert, and the triggers of [`Session::of_al_statement`].
    /// - A codeunit's TryFunction whose result its caller uses: its own codeunit (MissingCaller_UsedTry_Codeunit and the ones next
    ///   to it). Called as a statement it is as any procedure (MissingCaller_NestedTry_Codeunit).
    /// - Everything else: `None`, and main's answer stays.
    fn named_caller(&self) -> Option<&str> {
        let base = self.test_frame_base();
        let objects = &self.engine.program.objects;
        let test = &objects[*self.frames.get(base)?];
        if !Self::is_test_codeunit(test) {
            return None;
        }
        let calling = self.frames.len() - 1;
        if calling == base {
            let method = self.is_test_method(self.frames[base], self.call_stack[base].routine);
            return (method && !self.on_hub() && self.under_runner_130450(base)).then_some(TEST_RUNNER_MGT);
        }
        let (object, routine) = self.routine_at(calling);
        if !self.of_al_statement(calling) {
            return None;
        }
        let below = objects[self.frames[calling - 1]].name.as_str();
        match object.kind {
            ObjKind::Codeunit => {
                let measured = |name: &str| {
                    let mut names = MEASURED_HANDLERS.iter().chain(&MEASURED_ATTRIBUTES);
                    names.any(|m| m.eq_ignore_ascii_case(name))
                };
                if !routine.attributes.iter().all(|a| measured(&a.name)) {
                    return None;
                }
                let subscriber = Self::has_attribute(routine, "EventSubscriber");
                if subscriber && !self.call_stack[calling - 1].event {
                    return self.platform_publisher(calling);
                }
                if self
                    .is_used_try_frame_or_set_aside(calling, (self.frames[calling], self.call_stack[calling].routine))
                {
                    return Some(object.name.as_str());
                }
                // The cells raise a codeunit's own events.
                (!subscriber || objects[self.frames[calling - 1]].kind == ObjKind::Codeunit).then_some(below)
            }
            // The cells have attributes on a codeunit's procedures only.
            _ if !routine.attributes.is_empty() => None,
            ObjKind::Table => Some(below),
            ObjKind::TableExtension if !routine.is_trigger || routine.name.eq_ignore_ascii_case("OnBeforeInsert") => {
                Some(below)
            }
            ObjKind::Page | ObjKind::Report if !routine.is_trigger => Some(below),
            ObjKind::Page | ObjKind::Report | ObjKind::XmlPort if runs_while_made(&routine.name) => Some(below),
            kind if routine.is_trigger
                && measured_triggers(kind)
                    .iter()
                    .any(|t| t.eq_ignore_ascii_case(&routine.name)) =>
            {
                self.extended_or_own_name(self.frames[calling])
            }
            _ => None,
        }
    }

    /// Whether the trigger at frame `i` is one a measured statement of the AL code below it runs: a table's trigger that an `Insert`,
    /// `Modify`, `Delete` or `Rename` of a record variable runs or a `RecordRef.Insert` (MissingCaller_NestedTableTrigger_Insert and
    /// the ones next to it, MissingCaller_RecordRefInsert_Helper), a field's OnValidate that `Record.Validate` or `FieldRef.Validate`
    /// runs (MissingCaller_NestedTableTrigger_Validate, MissingCaller_FieldRefValidate_Helper), and a codeunit's OnRun that
    /// `Codeunit.Run` runs. Every other trigger of a table or a codeunit: `false`, and main's answer stays. BC names the page or
    /// XmlPort where it makes the write or the run itself (MissingCaller_PageInsert_OnInsert,
    /// MissingCaller_PageField_OnValidate_FromHelper, MissingCaller_XmlPortImport_OnInsert, MissingCaller_PageAction_RunObject).
    /// Every routine that is no such trigger: `true`.
    fn of_al_statement(&self, i: usize) -> bool {
        let (object, routine) = self.routine_at(i);
        if !routine.is_trigger {
            return true;
        }
        match object.kind {
            ObjKind::Codeunit => self.codeunit_on_run(i) && self.run_callers.iter().any(|r| r.at == i),
            ObjKind::Table | ObjKind::TableExtension if routine.field.is_some() => {
                use crate::records::ValidateSite;
                self.validate_sites.iter().any(|v| {
                    v.depth == i && matches!(v.site, Some(ValidateSite::AlRecordValidate | ValidateSite::FieldRef))
                })
            }
            ObjKind::Table | ObjKind::TableExtension => self.in_write_statement(i),
            _ => true,
        }
    }

    /// Whether a write statement of [`Session::of_al_statement`] that began at depth `i` runs. `RecordRef.Insert` is measured for the
    /// table's OnInsert, a table extension's OnBeforeInsert and the subscribers of OnBeforeInsertEvent and OnAfterInsertEvent
    /// (MissingCaller_RecordRefInsert_Helper and the ones next to it).
    fn in_write_statement(&self, i: usize) -> bool {
        let of_ref = |op: &RunningOp| op.facts.of_recordref && op.facts.method == RecordOp::Insert;
        self.in_record_statement(i) || self.running_ops.borrow().iter().any(|op| op.depth == i && of_ref(op))
    }

    /// Whether a write statement of AL code on a record variable that began at depth `i` runs.
    fn in_record_statement(&self, i: usize) -> bool {
        self.running_ops
            .borrow()
            .iter()
            .any(|op| op.depth == i && op.facts.of_al)
    }

    /// The table or page whose event the platform raised to the subscriber at frame `calling`, which has no frame of its own
    /// ([`MEASURED_PLATFORM_EVENTS`]); `None`: another event, or a table's event that no write statement of AL code raises.
    fn platform_publisher(&self, calling: usize) -> Option<&str> {
        let running = (self.frames[calling], self.call_stack[calling].routine);
        let objects = &self.engine.program.objects;
        let mut publishers = self
            .engine
            .events
            .subscribers
            .iter()
            .filter_map(|((object, event), subscribers)| {
                let subscribed = subscribers.iter().any(|s| (s.object, s.routine) == running);
                let publisher = subscribed.then(|| objects.get(*object)).flatten()?;
                let measured = MEASURED_PLATFORM_EVENTS.contains(&(publisher.kind, event.as_str()))
                    && (publisher.kind != ObjKind::Table || self.in_write_statement(calling));
                measured.then_some(publisher.name.as_str())
            });
        // A subscriber of two such events names neither: which one runs is not known here.
        publishers.next().filter(|_| publishers.next().is_none())
    }

    /// The name of the page or report that extension `object` extends, or its own name when it is no extension.
    fn extended_or_own_name(&self, object: usize) -> Option<&str> {
        let objects = &self.engine.program.objects;
        let own = &objects[object];
        let base = match own.kind {
            ObjKind::PageExtension => ObjKind::Page,
            ObjKind::ReportExtension => ObjKind::Report,
            _ => return Some(own.name.as_str()),
        };
        let heads = objects.heads();
        let extended = heads
            .iter()
            .position(|o| o.is_kind(base) && o.id == own.extends_id && Some(o.app) == own.extends_app)?;
        Some(objects[extended].name.as_str())
    }

    /// The object named where no cell measures the caller: "Test Runner - Mgt" for a codeunit, a report or a page the test method
    /// itself runs, else the outermost object below the runner. On the TestRunnerHub, which adds no AL frame, BC names the test codeunit for
    /// each of them (datatypes/codeunit/run/MOCInner.Codeunit.al, its header); al-runner's corpus routing also takes codeunits for the hub's
    /// that ran under runner 130450 (corpus:"LT AZ Error Texts"/CodeunitRun_MissingId_RawText), so those three keep "Test Runner - Mgt". `None`: a page at no try depth from any other frame, whose text
    /// was never served.
    fn unmeasured_caller(&self, kind: &str) -> Option<&str> {
        let direct = self.in_test_method_itself();
        if direct && matches!(kind, "CodeUnit" | "Report" | "Page") {
            return Some(TEST_RUNNER_MGT);
        }
        if kind == "Page" && self.tx.try_depth == 0 {
            return None;
        }
        let outermost = self.frames.get(self.test_frame_base());
        Some(outermost.map_or("", |&o| self.engine.program.objects[o].name.as_str()))
    }

    /// Whether the corpus pins the caller of `run` with `args` arguments here, so that the text is no assumption: the pinned
    /// form of the run, at no try depth, from
    ///
    /// - the test method itself under runner 130450 (corpus:"MOC Missing Caller Tests"/Direct_XmlPort and the ones next to it), but for
    ///   `Xmlport.Export`;
    /// - procedures without an attribute that procedures call, at any depth (Local_Codeunit, Helper_All, Nested_All, Deep_All,
    ///   HelperLocal_Codeunit; `Xmlport.Export` two deep: corpus:"LT XpT Static And Instance"/Static_ExportNonexistentId);
    /// - for a `Codeunit.Run` as a statement also through the steps of [`Session::pinned_codeunit_step`].
    fn pinned_run_caller(&self, run: RunById, args: usize) -> bool {
        let base = self.test_frame_base();
        let above = self.frames.len().saturating_sub(base + 1);
        let in_test_method = self.tx.try_depth == 0
            && self.frames.len() > base
            && self.is_test_method(self.frames[base], self.call_stack[base].routine);
        if args != run.pinned_args() || !in_test_method {
            return false;
        }
        match run {
            _ if above == 0 => run != RunById::XmlportExport && self.under_runner_130450(base),
            RunById::XmlportExport if above == 1 => false,
            _ if !self.local_calls_pinned(run, base) => false,
            RunById::CodeunitRun { guarded: false } => {
                (base + 1..self.frames.len()).all(|i| self.plain_procedure(i) || self.pinned_codeunit_step(i))
            }
            _ => (base + 1..self.frames.len()).all(|i| self.plain_procedure(i)),
        }
    }

    /// Whether the corpus pins `run` behind each call of a codeunit's own procedure above `base`: in the test codeunit a codeunit and a
    /// report (Local_Codeunit, Local_Report), in a helper a `Codeunit.Run` as a statement (HelperLocal_Codeunit) and
    /// `Xmlport.Export` (corpus:"LT XpT Static And Instance"/Static_ExportNonexistentId).
    fn local_calls_pinned(&self, run: RunById, base: usize) -> bool {
        (base + 1..self.frames.len())
            .filter(|&i| self.frames[i] == self.frames[i - 1] && !self.call_stack[i].event)
            .all(|i| match run {
                RunById::CodeunitRun { guarded: false } => true,
                RunById::ReportRun => i == base + 1,
                RunById::XmlportExport => i > base + 1,
                _ => false,
            })
    }

    /// Whether frame `i` runs a codeunit's procedure without an attribute that a procedure called by name.
    fn plain_procedure(&self, i: usize) -> bool {
        self.plain_codeunit_procedure(i) && self.routine_at(i).1.attributes.is_empty()
    }

    /// Whether frame `i` is a step, other than a procedure call, that corpus:"MOC Missing Caller Tests" runs a `Codeunit.Run` behind: the
    /// event frame of a codeunit's `[IntegrationEvent(false, false)]` and the subscriber above it (Subscriber_Codeunit), a
    /// table's OnInsert that a statement on a record variable runs (TableTrigger_Codeunit), a method an interface call enters (Interface_Codeunit) and the OnRun of a
    /// `Codeunit.Run` as a statement (OnRun_Codeunit; with its result used: MissingCaller_UsedRun_OnRun).
    fn pinned_codeunit_step(&self, i: usize) -> bool {
        if !self.of_al_statement(i) {
            return false;
        }
        let of_event = |i: usize| {
            let (object, routine) = self.routine_at(i);
            self.call_stack[i].event && object.kind == ObjKind::Codeunit && Self::integration_event_measured(routine)
        };
        let (object, routine) = self.routine_at(i);
        let subscriber = routine.attributes.len() == 1 && Self::has_attribute(routine, "EventSubscriber");
        let on_insert = object.kind == ObjKind::Table
            && routine.is_trigger
            && routine.name.eq_ignore_ascii_case("OnInsert")
            && self.in_record_statement(i);
        let interface = self.iface_frames.contains(&i) && routine.attributes.is_empty();
        let subscribed = of_event(i - 1) && !self.call_stack[i].event && subscriber;
        let on_run = self.codeunit_on_run(i) && self.run_callers.iter().any(|r| r.at == i && !r.guarded);
        of_event(i) || subscribed || on_insert || interface || on_run
    }

    /// Whether the corpus pins the caller of any call that asks for a missing object of `kind` here:
    ///
    /// - a report or a page, from the test method itself: `Report.RunModal` and `Execute` (corpus:"LT P91 Run Tests"/Run_InvalidIds,
    ///   Execute_InvalidIds) and `Page.RunModal` (corpus:"LT P70 RunModal Field"/RunModal_UnknownPageId);
    /// - a try function of the test codeunit, below the test method and only its own procedures: a table
    ///   (recordref-fieldref/recordref/RecordRefOpenSystemTables.al, corpus:"LT RecordRef Open System"/RecordRef_Open_SystemTables_ByNumber),
    ///   a report, a page and an XmlPort (corpus:"W5 Missing Object Tests"/MissingReport_Page_XmlPort).
    fn pinned_named_caller(&self, kind: &str) -> bool {
        let base = self.test_frame_base();
        if self.in_test_method_itself() {
            return matches!(kind, "Report" | "Page") && !self.on_hub() && self.under_runner_130450(base);
        }
        let calling = self.frames.len().saturating_sub(1);
        let attributes = |i: usize| &self.routine_at(i).1.attributes[..];
        calling > base
            && (base + 1..=calling).all(|i| self.frames[i] == self.frames[base])
            && self.is_test_method(self.frames[base], self.call_stack[base].routine)
            && (base + 1..calling).all(|i| attributes(i).is_empty())
            && matches!(attributes(calling), [a] if a.name.eq_ignore_ascii_case("TryFunction"))
            && matches!(kind, "Table" | "Report" | "Page" | "XmlPort")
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
                let sig = self.missing_object_from("Table", n, caller);
                let sig = if self.record_ref_get_caller_measured() {
                    sig
                } else {
                    self.assumed_caller(sig)
                };
                (sig, ExceptionKind::MissingObject)
            }
            None if open_no_table => {
                return Signal::unsupported(
                    "RecordRef.Get of a RecordId of a table number no table has, as a statement on an open ref, from a caller corpus PR 1906 does not measure",
                );
            }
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
            if self.on_hub() {
                return Some(test_codeunit);
            }
            return self.under_runner_130450(base).then_some(TEST_RUNNER_MGT);
        }
        (base + 1..self.frames.len())
            .all(|i| self.plain_codeunit_procedure(i) || self.codeunit_on_run(i))
            .then(|| self.named_caller().unwrap_or(test_codeunit))
    }

    /// Whether corpus PR 1906 measures the caller [`Session::record_ref_get_caller`] names: at most one call above the test
    /// method, of a procedure without an attribute or of an OnRun an AL statement runs.
    fn record_ref_get_caller_measured(&self) -> bool {
        let base = self.test_frame_base();
        let calling = self.frames.len().saturating_sub(1);
        calling == base
            || (calling == base + 1
                && self.routine_at(calling).1.attributes.is_empty()
                && self.of_al_statement(calling))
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

    /// Whether al-runner's own runner runs the test codeunit as the TestRunnerHub does: no frame below it and none replayed.
    fn on_hub(&self) -> bool {
        self.test_frame_base() == 0 && self.runner_frames.is_empty()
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

    /// The missing-object error where the caller is not known: its pinned code, and a text a read of which refuses.
    fn unknown_caller(&self, kind: &str, id: i64) -> Signal {
        if let Some(skipped) = self.missing_may_be_skipped(kind, id) {
            return Signal::unsupported(skipped);
        }
        Signal::Error(Box::new(al_builtins::native::unpinned_text_error(
            "AL:MetadataNotFound",
            "the caller the missing-object error names for a page opened at no try depth by a frame no cell measures",
        )))
    }

    /// The missing-object error with the object it names as the caller. The text ends in the emit version of the run's
    /// build, read from its platform artifact (`Engine::emit_version`): corpus:"LT P160 Emit Version"/MissingCodeunit_InTestMethod and
    /// corpus:"LT P160 Emit Version"/MissingTablePageReport_SameNumber compare the exact number on BC 29, and on BC 27 and 28 its major
    /// and that the kinds have the same number. For an XmlPort and a query, and for every
    /// kind before BC 29: assumption `missing-object-emit-version-from-artifact`.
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
        let mut sig = al_error_code(
            &format!(
                "You tried to invoke the {kind} object with the ID {id} from the object {caller}. \
                 An object with that ID does not exist in the current application compiled with emit version {emit_version}."
            ),
            "AL:MetadataNotFound",
        );
        let exact = self.engine.target.as_ref().map_or(29, |t| t.bc.major) >= 29;
        if let Signal::Error(e) = &mut sig
            && (!exact || matches!(kind, "XmlPort" | "Query"))
        {
            e.text_hits = e.text_hits.with(Assumption::MissingObjectEmitVersionFromArtifact);
        }
        sig
    }

    /// Why an object of `kind` and `id` that no loaded app declares may still exist on BC: the run skipped a dependency
    /// app, and the object may be one of its own (al-runner issue 5749). `None`: no app was skipped, or the id is none an
    /// app can declare (0, or the platform's range from 2 000 000 000).
    pub(crate) fn missing_may_be_skipped(&self, kind: &str, id: i64) -> Option<String> {
        let skipped = &self.engine.skipped_apps;
        let wanted = |o: &al_ir::UnsourcedObject| o.kind.label().eq_ignore_ascii_case(kind) && i64::from(o.id) == id;
        let unsourced = &self.engine.unsourced_objects;
        if let (Some(name), Some(by)) = (unsourced.name_of(wanted), unsourced.declarers(wanted)) {
            return Some(al_ir::skipped_declares(kind, id, name, &by));
        }
        ((1..2_000_000_000).contains(&id) && !skipped.is_empty()).then(|| {
            format!(
                "{kind} object {id} is in no app that was loaded, and the run skipped the dependency {} (no package with its AL source was found): the object may be one of its own, which BC would find",
                skipped.join(", ")
            )
        })
    }
}

use crate::Signal;
