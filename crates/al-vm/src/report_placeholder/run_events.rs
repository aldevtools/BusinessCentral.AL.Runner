//! The platform events of a Run, RunModal or Execute that renders: which start raises which of them, in what order, and
//! what a subscriber's answer changes (corpus-pr3144:"Test Report Events", assumption `report-run-without-output`; their
//! place against the triggers: corpus-pr2136:"LT RIT Twin Tests"/R9_ERun_X_vs_N). A SaveAs raises none of them here. Base
//! Application's ReportManagement passes some on (`RunEvent::forward`).
//!
//! One plan per run, made before the first event (`Session::plan_run_events`): a run in the state the cells ran in is
//! *served*, and raises every event to every subscriber once somebody other than ReportManagement listens to one of them.
//! Any other run keeps the older answer: a subscriber the test can see refuses it, any other is not called.
//! SubstituteReport comes earlier (`reports.rs`).

use crate::report_save::Since;
use crate::reports::{Run, Schema};
use crate::{Session, Signal, Value};
use al_builtins::native::unsupported;
use al_builtins::stream::{Encoding, InState};
use al_builtins::value::LibraryValue;
use std::cell::{Cell, RefCell};
use std::rc::Rc;

/// An event of "Reporting Triggers", and the one ReportManagement raises from its own subscriber to it (empty: none).
struct RunEvent {
    platform: &'static str,
    forward: &'static str,
}

const LAYOUT_CODE: RunEvent = RunEvent {
    platform: "selectreportlayoutcode",
    forward: "onselectreportlayoutcode",
};
const CUSTOM_LAYOUT: RunEvent = RunEvent {
    platform: "hascustomlayout",
    forward: "onafterhascustomlayout",
};
const BUILTIN_LAYOUT: RunEvent = RunEvent {
    platform: "selectedbuiltinlayouttype",
    forward: "",
};
const NAME: RunEvent = RunEvent {
    platform: "getprintername",
    forward: "onaftergetprintername",
};
const TRAY: RunEvent = RunEvent {
    platform: "getpapertrayforreport",
    forward: "onaftergetpapertrayforreport",
};
const MERGE_STRATEGY: RunEvent = RunEvent {
    platform: "applicationreportmergestrategy",
    forward: "",
};
const PRINTERS: RunEvent = RunEvent {
    platform: "setupprinters",
    forward: "onaftersetupprinters",
};
const FILE_NAME: RunEvent = RunEvent {
    platform: "getfilename",
    forward: "ongetfilename",
};
const INTERMEDIATE: RunEvent = RunEvent {
    platform: "onintermediatedocumentready",
    forward: "onafterintermediatedocumentready",
};
const READY: RunEvent = RunEvent {
    platform: "ondocumentready",
    forward: "onafterdocumentready",
};
const DOWNLOAD: RunEvent = RunEvent {
    platform: "ondocumentdownload",
    forward: "onafterdocumentdownload",
};
const PRINT: RunEvent = RunEvent {
    platform: "ondocumentprintready",
    forward: "onafterdocumentprintready",
};

/// The events a served run raises: one listener makes it raise them all.
const SERVED: &[RunEvent] = &[
    LAYOUT_CODE,
    CUSTOM_LAYOUT,
    BUILTIN_LAYOUT,
    NAME,
    TRAY,
    MERGE_STRATEGY,
    PRINTERS,
    FILE_NAME,
    INTERMEDIATE,
    READY,
    DOWNLOAD,
    PRINT,
];

/// The events a run that is not served refuses here; the layout events have their own check (`refuse_run_layout_events`).
const NOT_SERVED: &[RunEvent] = &[NAME, TRAY, PRINTERS, DOWNLOAD];

/// How the run started and what its events did so far.
#[derive(Default)]
pub(crate) struct RunFacts {
    pub(crate) execute: bool,
    pub(crate) page_shown: bool,
    /// The run is in the state the cells ran in ([`Session::plan_run_events`]).
    served: Cell<bool>,
    /// Somebody listened to an event of a served run.
    heard: Cell<bool>,
    /// GetPrinterName gave a printer name.
    named: Cell<bool>,
}

impl RunFacts {
    pub(crate) fn served(&self) -> bool {
        self.served.get()
    }

    /// The events of the run were raised, so its end is theirs too (the error of a run without a row).
    pub(crate) fn heard(&self) -> bool {
        self.heard.get()
    }
}

impl Session {
    /// Whether the events of the run are served: an RDLC or Word layout, no request page shown, ReportManagement there, and
    /// no layout selection of any kind. Each is a fact every cell held.
    fn run_is_served(&mut self, run: &Run, schema: &Schema, since: Since) -> Result<bool, Signal> {
        let plain = !run.facts.page_shown
            && matches!(schema.report().default_layout_kind.as_str(), "rdlc" | "word")
            && self.report_management_object().is_some();
        // The merger event is in no log of a run, so where BC raises it for another layout is open.
        let merger = "oncustomdocumentmergerex";
        Ok(plain
            && self
                .unraised_subscriber_since("reportmanagement", Some(merger), None, since.at)
                .is_none()
            && !self.has_layout_selection(schema)?)
    }

    /// The one decision about the events of a run, before the first of them. Refuses what the test could see and no cell
    /// measures.
    pub(super) fn plan_run_events(&mut self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        let served = self.run_is_served(run, schema, since)?;
        run.facts.served.set(served);
        if served {
            return self.refuse_unserved_layout_events(schema, since);
        }
        self.refuse_run_layout_events(schema, since.at)
    }

    /// The events before OnPreReport, for a run whose layout and printer the caller checked.
    pub(super) fn raise_run_events_before(
        &mut self,
        run: &Run,
        schema: &Schema,
        since: Since,
    ) -> Result<(), Signal> {
        let facts = &run.facts;
        if !facts.served.get() {
            return self.refuse_run_events(schema, NOT_SERVED, "in a state no cell measures", since);
        }
        if !self.run_events_heard() {
            // A subscriber bound in a trigger gets the later events, which depend on the name.
            if self.has_printer_row(schema)? {
                facts.named.set(self.raise_printer_name(schema)?);
            }
            return Ok(());
        }
        facts.heard.set(true);
        self.raise_layout_events(schema, since)?;
        let named = self.raise_printer_name(schema)?;
        facts.named.set(named);
        let word = schema.report().default_layout_kind == "word";
        if named {
            self.raise_run_printers(schema, since)?;
        }
        self.raise_paper_tray(schema)?;
        self.raise_merge_strategy(schema, since)?;
        if !named && !(word && facts.execute) {
            self.raise_run_printers(schema, since)?;
        }
        self.raise_file_name(schema, since)
    }

    /// The events of a served run after its rows, before OnPostReport. Who is bound now is called, whoever listened before.
    pub(crate) fn raise_run_events_after(&mut self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        let facts = &run.facts;
        if !facts.heard.get() && !self.run_events_heard() {
            return Ok(());
        }
        facts.heard.set(true);
        if !run.wrote_row.get() {
            return Err(crate::report_save::document_ready::empty_run());
        }
        if schema.report().default_layout_kind == "word" {
            self.raise_intermediate(schema, since)?;
            self.raise_intermediate(schema, since)?;
        }
        if self.after_document_ready_is_seen(since.at) {
            use al_builtins::assumptions::{Assumption, assume};
            assume(Assumption::ReportDocumentReadyEvent);
        }
        if self.raise_run_document(schema)? {
            // What BC raises after a subscriber replaced the document is not measured.
            return self.refuse_run_events(schema, &[DOWNLOAD, PRINT], "after OnDocumentReady with Success", since);
        }
        if facts.named.get() && !facts.execute {
            let object_type: std::sync::Arc<[String]> = ["Report".to_string(), "Page".to_string()].into();
            let mut args = vec![Value::Option(0, object_type)];
            args.extend(self.document_args(schema)?);
            let names = ["ObjectType", "ObjectId", "ObjectPayload", "DocumentStream", "Success"];
            self.raise_reporting(PRINT.platform, &names, &mut args)?;
            // Success there: no download event (cell F_Rdlc "name succ").
            if matches!(args.last(), Some(Value::Boolean(true))) {
                return Ok(());
            }
        }
        // Success changes nothing: the run writes no output.
        let mut args = self.document_args(schema)?;
        let names = ["ObjectId", "ObjectPayload", "DocumentStream", "Success"];
        self.raise_reporting(DOWNLOAD.platform, &names, &mut args)
    }

    /// Refuses a run that ends without a document (no dataset row, or a Quit) while the test sees a subscriber: no cell
    /// measures it for a run that is not served.
    pub(super) fn refuse_run_events_without_document(&self, schema: &Schema, since: Since) -> Result<(), Signal> {
        self.refuse_run_events(schema, NOT_SERVED, "in a run without a document", since)
    }

    /// Where BC raises the events of a run that renders and is not served: the first check ran at `since`, so a subscriber
    /// bound inside a trigger of the report (maybe unbound again since) is seen here, and so is state a trigger created that
    /// ReportManagement's subscribers read, also when a later trigger took it away.
    pub(crate) fn refuse_rebound_run_events(&self, schema: &Schema, since: Since) -> Result<(), Signal> {
        let rebound = self.bound_at() != since.at;
        if !rebound && !self.report_management_state_unmeasured(schema, since)? {
            return Ok(());
        }
        self.refuse_run_layout_subscribers(schema, since)?;
        let why = match rebound {
            true => "and a binding that changed during the run",
            false => "and a layout or printer selection that was there during the run",
        };
        self.refuse_run_events(schema, NOT_SERVED, why, since)
    }

    /// Whether a subscriber of any loaded app, seen by the test or not (its body is compiled, al-sema `check::demand`), runs
    /// for one of the events now.
    fn run_events_heard(&self) -> bool {
        SERVED.iter().any(|event| self.run_event_listened(event))
    }

    /// Whether a subscriber other than ReportManagement's own runs when the event is raised now, seen by the test or not.
    fn run_event_listened(&self, event: &RunEvent) -> bool {
        let now = self.bound_at();
        let listens = |publisher: &str, name, but| {
            (self.engine.events)
                .unraised_subscriber(publisher, Some(name), but, &|u| self.unraised_active(u, now))
                .is_some()
        };
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        listens(&reporting, event.platform, self.report_management_object())
            || listens("reportmanagement", event.forward, None)
    }

    fn forward_listener(&self, event: &RunEvent, since: Since) -> Option<&str> {
        self.unraised_subscriber_since("reportmanagement", Some(event.forward), None, since.at)
            .map(|(_, sub)| sub)
    }

    /// The subscriber to the event the test can see, as text for a refusal. One to the forward counts only while the test
    /// sees ReportManagement's subscriber too.
    fn run_event_seen(&self, schema: &Schema, event: &RunEvent, since: Since) -> Result<Option<String>, Signal> {
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        if self
            .unraised_subscriber_since(&reporting, Some(event.platform), None, since.at)
            .is_none()
        {
            return Ok(None);
        }
        if let Some(sub) = self.render_event_subscriber(schema, event.platform, None, since)? {
            return Ok(Some(format!("a subscriber to {} ({sub})", event.platform)));
        }
        Ok(self
            .forward_listener(event, since)
            .map(|sub| format!("a subscriber to ReportManagement's {} ({sub})", event.forward)))
    }

    fn refuse_run_events(&self, schema: &Schema, events: &[RunEvent], why: &str, since: Since) -> Result<(), Signal> {
        for event in events {
            if let Some(who) = self.run_event_seen(schema, event, since)? {
                return unsupported(format!(
                    "a run of report \"{}\" with {who} {why} (not pinned)",
                    schema.name()
                ));
            }
        }
        Ok(())
    }

    /// `SelectReportLayoutCode`, `HasCustomLayout` and `SelectedBuiltinLayoutType`. A subscriber that answers one of them
    /// has no cell: refused when the test can see it, else the run goes on with the layout of the report, as before.
    fn raise_layout_events(&mut self, schema: &Schema, since: Since) -> Result<(), Signal> {
        let none = crate::report_save::layout_type(0);
        let mut args = vec![
            self.report_id_arg(schema)?,
            Value::Text("".into()),
            none.clone(),
            Value::Boolean(false),
        ];
        let names = ["ObjectId", "LayoutCode", "LayoutType", "Success"];
        self.raise_reporting(LAYOUT_CODE.platform, &names, &mut args)?;
        if !matches!(args[3], Value::Boolean(false)) || !matches!(args[2], Value::Option(0, _)) {
            self.refuse_run_events(schema, &[LAYOUT_CODE], "that selects a layout", since)?;
        }
        let object_type: std::sync::Arc<[String]> = ["Report".to_string(), "Page".to_string()].into();
        let mut args = vec![Value::Option(0, object_type), self.report_id_arg(schema)?, none.clone()];
        self.raise_reporting(CUSTOM_LAYOUT.platform, &["ObjectType", "ObjectID", "LayoutType"], &mut args)?;
        if !matches!(args[2], Value::Option(0, _)) {
            self.refuse_run_events(schema, &[CUSTOM_LAYOUT], "that selects a layout", since)?;
        }
        let mut args = vec![self.report_id_arg(schema)?, none];
        self.raise_reporting(BUILTIN_LAYOUT.platform, &["ObjectID", "LayoutType"], &mut args)?;
        if !matches!(args[1], Value::Option(0, _)) {
            self.refuse_run_events(schema, &[BUILTIN_LAYOUT], "that selects a layout", since)?;
        }
        Ok(())
    }

    /// `ApplicationReportMergeStrategy(ObjectId, LayoutCode, var InApplication)`.
    fn raise_merge_strategy(&mut self, schema: &Schema, since: Since) -> Result<(), Signal> {
        let mut args = vec![
            self.report_id_arg(schema)?,
            Value::Text("".into()),
            Value::Boolean(false),
        ];
        self.raise_reporting(MERGE_STRATEGY.platform, &["ObjectId", "LayoutCode", "InApplication"], &mut args)?;
        if !matches!(args[2], Value::Boolean(false)) {
            self.refuse_run_events(schema, &[MERGE_STRATEGY], "that sets InApplication", since)?;
        }
        Ok(())
    }

    /// `GetFilename(ReportID, Caption, ObjectPayload, FileExtension, ReportRecordRef, var Filename, var Success)`. The cells
    /// read the payload, the extension and the name; a subscriber that takes one of the other two keeps the older answer.
    /// What the subscriber answers changes nothing: the run writes no output.
    fn raise_file_name(&mut self, schema: &Schema, since: Since) -> Result<(), Signal> {
        // The cells have reports without a Caption of their own, so which of the two names the file is open.
        let own_caption = self.object_property(schema.object(), "Caption").is_some();
        let unmeasured: &[&str] = match own_caption {
            true => &["caption", "reportrecordref", "filename"],
            false => &["caption", "reportrecordref"],
        };
        if self.run_event_reads(&FILE_NAME, unmeasured) {
            return self.refuse_run_events(schema, &[FILE_NAME], "that takes a value no cell reads", since);
        }
        let record = LibraryValue::Empty;
        let mut args = vec![
            self.report_id_arg(schema)?,
            Value::Text(schema.name().into()),
            crate::report_save::document_ready::object_payload(None),
            Value::Text(".pdf".into()),
            Value::Library("RecordRef".into(), Rc::new(RefCell::new(record))),
            Value::Text(format!("{}.pdf", schema.name()).into()),
            Value::Boolean(false),
        ];
        let names = [
            "ReportID",
            "Caption",
            "ObjectPayload",
            "FileExtension",
            "ReportRecordRef",
            "Filename",
            "Success",
        ];
        self.raise_reporting(FILE_NAME.platform, &names, &mut args)
    }

    /// Whether a subscriber other than ReportManagement's own, to the event or to its forward, has one of `params` (lower
    /// case) among its parameters.
    fn run_event_reads(&self, event: &RunEvent, params: &[&str]) -> bool {
        let own = self.report_management_object();
        let platform = (crate::events::REPORTING_TRIGGERS, event.platform.to_string());
        let forward = own.map(|o| (o, event.forward.to_string()));
        let registry = &self.engine.events.subscribers;
        let subs = registry.get(&platform).into_iter().flatten();
        subs.chain(forward.and_then(|key| registry.get(&key)).into_iter().flatten())
            .filter(|s| Some(s.object) != own && s.can_run(|o| self.is_bound_object(o)))
            .any(|s| {
                let r = &self.engine.program.objects[s.object].routines[s.routine];
                r.locals[..r.params]
                    .iter()
                    .any(|slot| params.iter().any(|p| slot.name.eq_ignore_ascii_case(p)))
            })
    }

    /// `GetPrinterName(ReportID, var PrinterName)`; answers whether it gave a name. ReportManagement's own subscriber reads
    /// the Printer Selection rows.
    fn raise_printer_name(&mut self, schema: &Schema) -> Result<bool, Signal> {
        let mut args = vec![self.report_id_arg(schema)?, Value::Text(String::new().into())];
        self.raise_reporting(NAME.platform, &["ReportID", "PrinterName"], &mut args)?;
        Ok(matches!(&args[1], Value::Text(name) | Value::Code(name) if !name.is_empty()))
    }

    /// `GetPaperTrayForReport(ReportID, var FirstPage, var DefaultPage, var LastPage)`: the run prints nothing, so the trays
    /// change nothing.
    fn raise_paper_tray(&mut self, schema: &Schema) -> Result<(), Signal> {
        let tray = Value::Integer(0);
        let mut args = vec![self.report_id_arg(schema)?, tray.clone(), tray.clone(), tray];
        let names = ["ReportID", "FirstPage", "DefaultPage", "LastPage"];
        self.raise_reporting(TRAY.platform, &names, &mut args)
    }

    /// `SetupPrinters` of a run. An added printer with an empty payload is BC's error, whose text the raw result redacts
    /// (cells D_Rdlc and D_Word "add:empty"). Any other payload is refused where the test can see the subscriber.
    fn raise_run_printers(&mut self, schema: &Schema, since: Since) -> Result<(), Signal> {
        let added = self.added_printers()?;
        let empty = |v: &Value| al_builtins::json::is_empty_object(v);
        if added.iter().any(|(_, payload)| empty(payload)) {
            let probe = "corpus pull request 3144, SetupPrinters with an empty payload";
            return Err(Signal::Error(Box::new(al_builtins::native::unpinned_error_for(probe))));
        }
        if added.is_empty() {
            return Ok(());
        }
        self.refuse_run_events(schema, &[PRINTERS], "that adds a printer", since)
    }

    /// Raises `SetupPrinters` for a request page. What the subscribers add is not read: a printer they add is refused.
    pub(crate) fn raise_setup_printers(&mut self) -> Result<(), Signal> {
        let reporting = crate::events::REPORTING_TRIGGERS;
        if self.engine.events.is_subscribed(reporting, PRINTERS.platform) && !self.added_printers()?.is_empty() {
            return unsupported(
                "a SetupPrinters subscriber added a printer (what a request page does with it is not pinned)",
            );
        }
        Ok(())
    }

    /// Raises `SetupPrinters(var Printers: Dictionary of [Text[250], JsonObject])` with an empty dictionary and answers what
    /// the subscribers left in it.
    fn added_printers(&mut self) -> Result<Vec<(Value, Value)>, Signal> {
        let mut args = vec![Value::Dictionary(Rc::default())];
        self.raise_reporting(PRINTERS.platform, &["Printers"], &mut args)?;
        Ok(match &args[0] {
            Value::Dictionary(printers) => printers.borrow().clone(),
            _ => Vec::new(),
        })
    }

    /// `OnIntermediateDocumentReady(ObjectId, ObjectPayload, DocumentStream, var TargetStream, var Success)`, twice in a run
    /// of a Word layout. A replaced document has no cell.
    fn raise_intermediate(&mut self, schema: &Schema, since: Since) -> Result<(), Signal> {
        let mut args = self.document_args(schema)?;
        let target = LibraryValue::report_event_stream(al_builtins::stream::new_blob());
        args.insert(3, Value::Library("OutStream".into(), Rc::new(RefCell::new(target))));
        let names = ["ObjectId", "ObjectPayload", "DocumentStream", "TargetStream", "Success"];
        self.raise_reporting(INTERMEDIATE.platform, &names, &mut args)?;
        if matches!(args.last(), Some(Value::Boolean(true))) {
            self.refuse_run_events(schema, &[INTERMEDIATE], "that sets Success", since)?;
        }
        Ok(())
    }

    /// ObjectId, ObjectPayload, DocumentStream and Success of the events with a document. A read of the payload or of the
    /// stream is refused.
    fn document_args(&self, schema: &Schema) -> Result<Vec<Value>, Signal> {
        let document = crate::report_save::document_ready::run_document(schema)?;
        let stream = LibraryValue::InStream(InState::live(document, Encoding::Utf8));
        Ok(vec![
            self.report_id_arg(schema)?,
            crate::report_save::document_ready::object_payload(None),
            Value::Library("InStream".into(), Rc::new(RefCell::new(stream))),
            Value::Boolean(false),
        ])
    }

    fn report_id_arg(&self, schema: &Schema) -> Result<Value, Signal> {
        Ok(Value::Integer(self.object_id_of(schema.object as u32)? as i32))
    }

    fn raise_reporting(&mut self, event: &'static str, names: &[&str], args: &mut [Value]) -> Result<(), Signal> {
        let names: Vec<String> = names.iter().map(|n| n.to_string()).collect();
        let call = crate::dispatch::EventCall {
            object: crate::events::REPORTING_TRIGGERS,
            event,
            element: None,
            isolated: false,
            names: &names,
            sender: None,
        };
        self.raise(&call, args)?;
        Ok(())
    }
}
