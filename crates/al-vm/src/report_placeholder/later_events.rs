//! The events of a run after GetPaperTrayForReport, for subscribers without parameters: which of them a run raises and where
//! (corpus-pr3196:"Test PNT Forward", assumption `report-run-without-output`). The order among them is the one of
//! corpus:"LT V Platform Event Tests"/PW_RaisedEvents_RunRunModal:
//! - before OnPreReport: ApplicationReportMergeStrategy, SetupPrinters, and GetFilename where nobody listens to an event whose
//!   order against it no cell measures;
//! - after the data items of a run with a dataset row, before OnPostReport: OnDocumentReady, OnDocumentDownload.
//!
//! An event is served while the test sees a listener and no listener takes a parameter ([`Session::serves`]): what BC passes
//! for a run is not measured for most of them. For every other one the checks of `run_events` and `report_save::events` answer.

use super::run_events::{DOWNLOAD, FILE_NAME, RunEvent, SETUP, TRAY};
use crate::report_save::Since;
use crate::reports::{Run, Schema};
use crate::{Session, Signal, Value};
use al_builtins::stream::{Encoding, InState};
use al_builtins::value::LibraryValue;
use std::cell::RefCell;
use std::rc::Rc;

const STRATEGY: RunEvent = RunEvent {
    platform: "applicationreportmergestrategy",
    forward: "",
};
const READY: RunEvent = RunEvent {
    platform: "ondocumentready",
    forward: "onafterdocumentready",
};

/// The events [`Session::served_later`] answers for.
const LATER: &[RunEvent] = &[STRATEGY, SETUP, READY, DOWNLOAD];

fn library(kind: &str, value: LibraryValue) -> Value {
    Value::Library(kind.into(), Rc::new(RefCell::new(value)))
}

impl Session {
    /// Whether an active subscriber that `counts`, other than ReportManagement's own, listens to `event` or its forward.
    fn run_event_heard(&self, event: &RunEvent, counts: &dyn Fn(&crate::events::Unraised) -> bool) -> bool {
        let now = self.bound_at();
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let own = self.report_management_object();
        [
            (reporting.as_str(), event.platform, own),
            ("reportmanagement", event.forward, None),
        ]
        .into_iter()
        .any(|(publisher, name, but)| {
            (self.engine.events)
                .unraised_subscriber(publisher, Some(name), but, &|u| {
                    self.unraised_active(u, now) && counts(u)
                })
                .is_some()
        })
    }

    /// Whether the test sees a listener to `event`, every listener has no parameter, and each one has code.
    fn serves(&self, event: &RunEvent) -> bool {
        let objects = &self.engine.program.objects;
        let missing = |object: usize, name| !self.engine.events.missing_at(object, name).is_empty();
        self.run_event_heard(event, &|u| self.unraised_seen(u))
            && !self.run_event_heard(event, &|u| objects[u.object].routines[u.routine].params != 0)
            && !missing(crate::events::REPORTING_TRIGGERS, event.platform)
            && !self
                .report_management_object()
                .is_some_and(|own| missing(own, event.forward))
    }

    /// The names, platform event and forward, of the later events the run raises with the bindings as they are. None once a
    /// trigger of the report changed the bindings or the layout state of `since`.
    pub(crate) fn served_later(&self, run: &Run, schema: &Schema, since: Since) -> Result<Vec<&'static str>, Signal> {
        if self.bound_at() != since.at {
            return Ok(Vec::new());
        }
        let served: Vec<&RunEvent> = LATER.iter().filter(|e| self.serves(e)).collect();
        if served.is_empty() || !self.printer_events_measured(run, schema)? {
            return Ok(Vec::new());
        }
        Ok(served.into_iter().flat_map(|e| [e.platform, e.forward]).collect())
    }

    /// Who listens to a later event that the run serves only because of this module.
    pub(super) fn later_event_seen(&self, schema: &Schema, since: Since) -> Result<Option<String>, Signal> {
        for event in LATER {
            // `report_save::document_ready` serves the forward of this one by its own rule.
            if event.platform == READY.platform && self.run_document_is_seen(schema, since.at) {
                continue;
            }
            if let Some(who) = self.run_event_seen(schema, event, since)? {
                return Ok(Some(who));
            }
        }
        Ok(None)
    }

    /// The later events before OnPreReport. Who is bound at each raise is called, one bound by an earlier event included.
    pub(super) fn raise_before_pre_report(&mut self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        let report = Value::Integer(self.report_id(schema)?);
        if self.serves(&STRATEGY) {
            let layout = Value::Text(String::new().into());
            let mut args = [report.clone(), layout, Value::Boolean(false)];
            self.raise_reporting(
                STRATEGY.platform,
                &["ObjectId", "LayoutCode", "InApplication"],
                &mut args,
            )?;
        }
        if self.serves(&SETUP) {
            self.raise_setup_printers()?;
        }
        let order_unknown = [TRAY, STRATEGY, SETUP]
            .iter()
            .any(|e| self.run_event_heard(e, &|u| self.unraised_seen(u)));
        if self.bound_at() == since.at && !order_unknown && self.serves(&FILE_NAME) {
            let mut args = [
                report,
                Value::Text(String::new().into()),
                crate::report_save::document_ready::object_payload(None),
                Value::Text(String::new().into()),
                library("RecordRef", LibraryValue::Empty),
                Value::Text(String::new().into()),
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
            self.raise_reporting(FILE_NAME.platform, &names, &mut args)?;
            run.facts.file_named.set(true);
        }
        Ok(())
    }

    /// The document events of a run with a dataset row, where BC raises them: before OnPostReport. A change of the bindings
    /// by a trigger of the report gives the answer of the checks.
    pub(crate) fn raise_run_document_events(&mut self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        let own = self.run_document_is_seen(schema, since.at);
        if own || run.facts.is_seen() {
            self.refuse_rebound_run_events(run, schema, since)?;
        }
        let as_left = self.bound_at() == since.at && self.printer_events_measured(run, schema)?;
        let ready = as_left && self.serves(&READY);
        if own || ready {
            self.raise_run_document(schema)?;
        }
        let download = as_left && self.serves(&DOWNLOAD);
        if download {
            let unread = al_builtins::stream::new_blob();
            unread.borrow_mut().put_mark(schema.name().into());
            let mut args = [
                Value::Integer(self.report_id(schema)?),
                crate::report_save::document_ready::object_payload(None),
                library(
                    "InStream",
                    LibraryValue::InStream(InState::live(unread, Encoding::Utf8)),
                ),
                Value::Boolean(false),
            ];
            let names = ["ObjectId", "ObjectPayload", "DocumentStream", "Success"];
            self.raise_reporting(DOWNLOAD.platform, &names, &mut args)?;
        }
        if !own && (ready || download) {
            self.refuse_bound_during(run, schema, since)?;
            run.facts.events_end_at(self.bound_at());
        }
        Ok(())
    }

    /// Whether a run that ended without the place of the document events leaves out one it serves.
    pub(super) fn leaves_out_document_events(&self) -> bool {
        self.serves(&READY) || self.serves(&DOWNLOAD)
    }

    /// Raises `event` of codeunit "Reporting Triggers" to every subscriber.
    pub(crate) fn raise_reporting(&mut self, event: &str, names: &[&str], args: &mut [Value]) -> Result<(), Signal> {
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
