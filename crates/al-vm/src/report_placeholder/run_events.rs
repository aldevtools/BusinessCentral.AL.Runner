//! The printer, paper tray, print and download events of a Run, RunModal or Execute that renders: which start raises which
//! of them, in what order, and what a subscriber's answer changes (corpus-pr3144:"Test Report Events", assumption
//! `report-run-without-output`; their place against the triggers: corpus-pr2136:"LT RIT Twin Tests"/R9_ERun_X_vs_N). A
//! SaveAs raises none. Base Application's ReportManagement passes each one on (`RunEvent::forward`).
//!
//! An event is raised only when somebody other than ReportManagement listens to it or to its forward. What no cell
//! measures keeps the older answer: a subscriber the test can see refuses the run, any other is not called.

use crate::report_save::Since;
use crate::reports::end_of_run::has_on_post;
use crate::reports::{Run, Schema};
use crate::{Session, Signal, Value};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::unsupported;
use al_builtins::stream::{Encoding, InState};
use al_builtins::value::LibraryValue;
use std::cell::{Cell, RefCell};
use std::rc::Rc;

/// An event of "Reporting Triggers", and the one ReportManagement raises from its own subscriber to it.
struct RunEvent {
    platform: &'static str,
    forward: &'static str,
}

const NAME: RunEvent = RunEvent {
    platform: "getprintername",
    forward: "onaftergetprintername",
};
const TRAY: RunEvent = RunEvent {
    platform: "getpapertrayforreport",
    forward: "onaftergetpapertrayforreport",
};
const PRINTERS: RunEvent = RunEvent {
    platform: "setupprinters",
    forward: "onaftersetupprinters",
};
const DOWNLOAD: RunEvent = RunEvent {
    platform: "ondocumentdownload",
    forward: "onafterdocumentdownload",
};
const PRINT: RunEvent = RunEvent {
    platform: "ondocumentprintready",
    forward: "onafterdocumentprintready",
};

/// The events every start raises, whatever the subscribers answer (`PRINT` waits for a printer name).
const ALWAYS: &[RunEvent] = &[NAME, TRAY, PRINTERS, DOWNLOAD];

/// How the run started and what its events did so far.
#[derive(Default)]
pub(crate) struct RunFacts {
    pub(crate) execute: bool,
    pub(crate) page_shown: bool,
    /// The events before the triggers were raised, so the ones after the rows follow.
    raised: Cell<bool>,
    /// A subscriber gave a printer name.
    named: Cell<bool>,
    /// The test sees the subscriber that gave it.
    name_seen: Cell<bool>,
}

impl Session {
    /// The events before OnPreReport, for a run whose layout and printer the caller checked. `excel`: the run fails after
    /// them.
    pub(super) fn raise_run_events_before(
        &mut self,
        run: &Run,
        schema: &Schema,
        excel: bool,
        since: Since,
    ) -> Result<(), Signal> {
        let facts = &run.facts;
        // Every cell ran without a request page.
        if facts.page_shown || !self.run_events_are_measured(schema, since)? {
            return self.refuse_run_events(schema, ALWAYS, "in a state no cell measures", since);
        }
        if excel {
            // The run fails after the events, so no other path flags it.
            assume(Assumption::ReportRunWithoutOutput);
        } else if has_on_post(run, schema) {
            self.refuse_run_events(schema, &[DOWNLOAD], "beside an OnPostReport trigger", since)?;
        }
        facts.raised.set(true);
        let named = self.raise_printer_name(schema)?;
        facts.named.set(named);
        // A name from a subscriber the test does not see: what is not measured after it keeps the older answer (no call, no
        // refusal).
        facts
            .name_seen
            .set(named && self.run_event_seen(schema, &NAME, since)?.is_some());
        let word = schema.report().default_layout_kind == "word";
        let printers = !excel && (named || !(word && facts.execute));
        if named {
            self.raise_run_printers(schema, printers, since)?;
            self.raise_paper_tray(schema)?;
        } else {
            self.raise_paper_tray(schema)?;
            self.raise_run_printers(schema, printers, since)?;
        }
        if facts.name_seen.get() && !excel && !facts.execute && has_on_post(run, schema) {
            self.refuse_run_events(schema, &[PRINT], "beside an OnPostReport trigger", since)?;
        }
        Ok(())
    }

    /// The events after the rows of a run that gave one, after `OnDocumentReady`. `replaced`: a subscriber to that one set
    /// Success; what BC raises then is not measured.
    pub(crate) fn raise_run_events_after(
        &mut self,
        run: &Run,
        schema: &Schema,
        replaced: bool,
        since: Since,
    ) -> Result<(), Signal> {
        // Their place against OnPostReport is not measured: a subscriber the test sees refused the run at its start.
        if !run.facts.raised.get() || has_on_post(run, schema) {
            return Ok(());
        }
        let prints = run.facts.named.get() && !run.facts.execute && self.run_event_listened(&PRINT);
        let downloads = self.run_event_listened(&DOWNLOAD);
        if !prints && !downloads {
            return Ok(());
        }
        self.refuse_rebound_run_events(schema, since)?;
        if replaced {
            let why = "after OnDocumentReady with Success";
            self.refuse_run_events(schema, &[DOWNLOAD], why, since)?;
            if prints && run.facts.name_seen.get() {
                self.refuse_run_events(schema, &[PRINT], why, since)?;
            }
            return Ok(());
        }
        if prints {
            let object_type: std::sync::Arc<[String]> = ["Report".to_string(), "Page".to_string()].into();
            let mut args = vec![Value::Option(0, object_type)];
            args.extend(self.document_args(schema)?);
            let names = ["ObjectType", "ObjectId", "ObjectPayload", "DocumentStream", "Success"];
            self.raise_reporting(PRINT.platform, &names, &mut args)?;
            if run.facts.name_seen.get() && matches!(args.last(), Some(Value::Boolean(true))) {
                self.refuse_run_events(schema, &[PRINT], "that sets Success", since)?;
            }
        }
        if downloads {
            // Success changes nothing: the run writes no output.
            let mut args = self.document_args(schema)?;
            let names = ["ObjectId", "ObjectPayload", "DocumentStream", "Success"];
            self.raise_reporting(DOWNLOAD.platform, &names, &mut args)?;
        }
        Ok(())
    }

    /// Refuses a run that ends without a document (no dataset row, or a Quit) while the test sees a subscriber: no cell
    /// measures it.
    pub(super) fn refuse_run_events_without_document(&self, schema: &Schema, since: Since) -> Result<(), Signal> {
        self.refuse_run_events(schema, ALWAYS, "in a run without a document", since)
    }

    /// Where BC raises the events of a run that renders: the first check ran at `since`, so a subscriber bound inside a
    /// trigger of the report (maybe unbound again since) is seen here, and so is state a trigger created that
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
        self.refuse_run_events(schema, ALWAYS, why, since)
    }

    /// Whether the events can be raised: the test can see a subscriber to one of them, and ReportManagement is there with
    /// its own subscribers in the state the cells ran in ([`Session::report_management_exempt`]). No cell ran a program
    /// without ReportManagement. With none seen nothing is raised: a subscriber of a dependency app that no test sees may
    /// have a body nothing compiled.
    fn run_events_are_measured(&self, schema: &Schema, since: Since) -> Result<bool, Signal> {
        let mut seen = false;
        for event in ALWAYS.iter().chain([&PRINT]) {
            seen |= self.run_event_seen(schema, event, since)?.is_some();
        }
        Ok(
            seen && self.report_management_object().is_some()
                && self.report_management_exempt(schema, since)?.is_some(),
        )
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

    /// `GetPrinterName(ReportID, var PrinterName)`; answers whether a subscriber gave a name.
    fn raise_printer_name(&mut self, schema: &Schema) -> Result<bool, Signal> {
        if !self.run_event_listened(&NAME) {
            return Ok(false);
        }
        let mut args = vec![self.report_id_arg(schema)?, Value::Text(String::new().into())];
        self.raise_reporting(NAME.platform, &["ReportID", "PrinterName"], &mut args)?;
        Ok(matches!(&args[1], Value::Text(name) | Value::Code(name) if !name.is_empty()))
    }

    /// `GetPaperTrayForReport(ReportID, var FirstPage, var DefaultPage, var LastPage)`: the run prints nothing, so the trays
    /// change nothing.
    fn raise_paper_tray(&mut self, schema: &Schema) -> Result<(), Signal> {
        if !self.run_event_listened(&TRAY) {
            return Ok(());
        }
        let tray = Value::Integer(0);
        let mut args = vec![self.report_id_arg(schema)?, tray.clone(), tray.clone(), tray];
        let names = ["ReportID", "FirstPage", "DefaultPage", "LastPage"];
        self.raise_reporting(TRAY.platform, &names, &mut args)
    }

    /// `SetupPrinters` of a run. What BC does with an added printer is not proven (the text of its error for an empty
    /// payload is redacted in the raw result), so an addition is refused.
    fn raise_run_printers(&mut self, schema: &Schema, raised: bool, since: Since) -> Result<(), Signal> {
        if !raised || !self.run_event_listened(&PRINTERS) || self.added_printers()?.is_empty() {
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

    fn raise_reporting(&mut self, event: &'static str, names: &[&str], args: &mut Vec<Value>) -> Result<(), Signal> {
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
