//! The printer and download events BC raises around the render of a Run, RunModal or Execute: which of them this runtime
//! raises, and what it answers for the others (corpus-pr3144:"Test Report Events", assumption `report-run-without-output`).
//!
//! One decision per event, at the event, with the bindings as they are then:
//! - a measured raise ([`Session::printer_events_measured`]) calls every bound subscriber through the normal dispatch, seen
//!   by the test or not: GetPrinterName, then GetPaperTrayForReport, both before OnPreReport;
//! - any other raise calls nobody: a subscriber the test can see refuses the run, or the run goes on in silence.
//!
//! Base Application's ReportManagement passes each event on ([`RunEvent::forward`]). SubstituteReport comes earlier
//! (`reports.rs`), OnAfterDocumentReady later (`report_save::document_ready`).

use crate::dispatch::BoundAt;
use crate::report_save::Since;
use crate::reports::{Run, Schema};
use crate::{Session, Signal, Value};
use al_builtins::native::unsupported;
use std::cell::{Cell, RefCell};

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

/// The events a measured run raises.
const RAISED: &[RunEvent] = &[NAME, TRAY];

/// The events after [`RAISED`] that no run raises. A subscriber to the platform event refuses the run; one to the
/// integration event refuses it while the test sees ReportManagement's subscriber too (without that, no cell measures the
/// call, and the run goes on).
const REFUSED: &[RunEvent] = &[
    RunEvent {
        platform: "setupprinters",
        forward: "onaftersetupprinters",
    },
    RunEvent {
        platform: "ondocumentdownload",
        forward: "onafterdocumentdownload",
    },
];

/// The events that no run raises and that refuse nothing by themselves. Beside a subscriber to one of [`RAISED`] that the
/// test can see they do ([`Session::refuse_beside_unraised_events`]).
const SILENT: &[RunEvent] = &[
    RunEvent {
        platform: "getfilename",
        forward: "ongetfilename",
    },
    RunEvent {
        platform: "ondocumentprintready",
        forward: "onafterdocumentprintready",
    },
];

/// The layout events BC raises before GetPrinterName, with their forwards, and the two that are refused or raised elsewhere.
const BEFORE_THE_NAME: &[&str] = &[
    "substitutereport",
    "selectreportlayoutcode",
    "hascustomlayout",
    "selectedbuiltinlayouttype",
    "onaftersubstitutereport",
    "onselectreportlayoutcode",
    "onafterhascustomlayout",
    "onafterdocumentready",
];

/// What the events of a run need to know about it.
#[derive(Default)]
pub(crate) struct RunFacts {
    pub(crate) page_shown: bool,
    /// The bindings after the measured events; `None` while the run raised none.
    raised_at: Cell<Option<BoundAt>>,
    /// The subscriber to one of [`RAISED`] the test could see when the run raised them, as text for a refusal.
    seen: RefCell<Option<String>>,
    /// The test sees a subscriber to a forward of one of [`RAISED`], and none that fills `seen`.
    forward_only: Cell<bool>,
}

impl RunFacts {
    /// `since` with the bindings the events of the run left: what they bind or unbind is no change by a trigger.
    pub(crate) fn after_events(&self, since: Since) -> Since {
        Since {
            at: self.raised_at.get().unwrap_or(since.at),
            ..since
        }
    }

    fn raised(&self) -> bool {
        self.raised_at.get().is_some()
    }
}

impl Session {
    /// Whether BC's GetPrinterName and GetPaperTrayForReport are measured for the run: an RDLC or Word default layout, no
    /// request page shown (BC raises GetPrinterName before the page, corpus-pr3144:"Test Report Events"), Base Application's
    /// ReportManagement there, and no layout selected by "Report Layout Selection", "Custom Report Layout" or a held
    /// design-time selection. A Tenant Report Layout Selection row changes neither event, nor does a Printer Selection row.
    fn printer_events_measured(&self, run: &Run, schema: &Schema) -> Result<bool, Signal> {
        Ok(!run.facts.page_shown
            && matches!(schema.report().default_layout_kind.as_str(), "rdlc" | "word")
            && self.report_management_object().is_some()
            && self.design_time_selection().is_none()
            && !self.has_layout_row(schema)?)
    }

    /// The printer events before OnPreReport, where a caller checked the layout events: raised when measured, else a
    /// subscriber the test can see refuses the run. One to a later event ([`REFUSED`]) refuses either way, and so does
    /// one bound during the events ([`Session::refuse_bound_during`]).
    pub(super) fn raise_printer_events(&mut self, run: &Run, schema: &Schema) -> Result<(), Signal> {
        let since = self.since(self.bound_at(), false);
        if !self.printer_events_measured(run, schema)? {
            return self.refuse_run_events(schema, &[RAISED, REFUSED], since);
        }
        self.refuse_run_events(schema, &[REFUSED], since)?;
        for event in RAISED {
            let who = self.run_event_seen(schema, event, since)?;
            run.facts.seen.replace_with(|seen| seen.take().or(who));
        }
        let forward = |s: &Self| {
            RAISED.iter().any(|e| {
                s.unraised_subscriber_since("reportmanagement", Some(e.forward), None, since.at)
                    .is_some()
            })
        };
        run.facts
            .forward_only
            .set(run.facts.seen.borrow().is_none() && forward(self));
        let left = self.events.late_targets_left;
        self.raise_printer_name(schema)?;
        self.refuse_bound_during(run, schema, since, left)?;
        self.raise_paper_tray(schema)?;
        self.refuse_bound_during(run, schema, since, left)?;
        run.facts.raised_at.set(Some(self.bound_at()));
        Ok(())
    }

    /// After a printer event the test saw raised: BC calls a subscriber bound during it for every later event, which this
    /// path does not raise, so it refuses the run, as main's refusal of the event did. SelectReportLayoutCode, HasCustomLayout
    /// and SelectedBuiltinLayoutType came earlier: a subscriber bound now is not called for them. `since`: before the events;
    /// `left`: `late_targets_left` then. A run whose raise the test does not see goes on, and the later event stays silent.
    fn refuse_bound_during(&self, run: &Run, schema: &Schema, since: Since, left: u64) -> Result<(), Signal> {
        let Some(who) = run.facts.seen.borrow().clone() else {
            return Ok(());
        };
        if self.bound_at() == since.at {
            return Ok(());
        }
        if self.events.late_targets_left != left {
            return self.refuse_run_with(schema, &who);
        }
        let now = Since {
            at: self.bound_at(),
            ..since
        };
        self.refuse_run_events(schema, &[REFUSED], now)?;
        self.refuse_layout_event_subscribers(schema, "a run", BEFORE_THE_NAME, None, now)
    }

    /// The error BC gives a run without a dataset row, after the data items and in place of OnPostReport: "The report
    /// couldn't be generated, because it was empty." Measured for `Report.Run` and `RunModal` by number of a report with one
    /// data item, while only ReportManagement's forwards listen. Beside a subscriber to GetFilename, which BC calls and this
    /// path does not, the run keeps ending without the error.
    pub(crate) fn empty_run_error(&self, run: &Run, schema: &Schema) -> Option<Signal> {
        let by_number = !self.report.run_by_variable && self.report.report_running.last().is_some_and(|r| r.by_run);
        if run.dataset
            || run.wrote_row.get()
            || !run.facts.forward_only.get()
            || !by_number
            || run.all_items().len() != 1
        {
            return None;
        }
        let (at, own) = (self.bound_at(), self.report_management_object());
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let file_name = &SILENT[0];
        let named = self.unraised_subscriber_since(&reporting, Some(file_name.platform), own, at);
        // A subscriber to the document event has its own answer (`Session::run_without_a_row`).
        if named.is_some()
            || self.document_ready_is_seen(at)
            || (self.unraised_subscriber_since("reportmanagement", Some(file_name.forward), None, at)).is_some()
        {
            return None;
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportRunWithoutOutput);
        Some(crate::report_save::document_ready::empty_run())
    }

    /// `GetPrinterName(ReportID, var PrinterName)`. ReportManagement's own subscriber reads the Printer Selection rows, so
    /// without another listener nobody can tell whether it ran.
    fn raise_printer_name(&mut self, schema: &Schema) -> Result<(), Signal> {
        let mut args = vec![
            Value::Integer(self.report_id(schema)?),
            Value::Text(String::new().into()),
        ];
        // `var PrinterName: Text[250]`, the declaration of Microsoft's publisher (ReportManagement.OnAfterGetPrinterName):
        // what `MaxStrLen` of it answers in a subscriber (assumption `report-run-without-output`).
        self.events.publisher_var_lens = vec![None, Some(250)];
        let raised = self.raise_run_event(&NAME, &["ReportID", "PrinterName"], &mut args);
        self.events.publisher_var_lens.clear();
        raised
    }

    /// `GetPaperTrayForReport(ReportID, var FirstPage, var DefaultPage, var LastPage)`. Any tray, also a negative one,
    /// leaves the run and its later events as they are.
    fn raise_paper_tray(&mut self, schema: &Schema) -> Result<(), Signal> {
        let tray = Value::Integer(0);
        let mut args = vec![
            Value::Integer(self.report_id(schema)?),
            tray.clone(),
            tray.clone(),
            tray,
        ];
        self.raise_run_event(&TRAY, &["ReportID", "FirstPage", "DefaultPage", "LastPage"], &mut args)
    }

    /// Raises `event` to every bound subscriber while one other than ReportManagement's own listens to it or its forward.
    fn raise_run_event(&mut self, event: &RunEvent, names: &[&str], args: &mut [Value]) -> Result<(), Signal> {
        let now = self.bound_at();
        let listens = |publisher: &str, name, but| {
            (self.engine.events)
                .unraised_subscriber(publisher, Some(name), but, &|u| self.unraised_active(u, now))
                .is_some()
        };
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        if !listens(&reporting, event.platform, self.report_management_object())
            && !listens("reportmanagement", event.forward, None)
        {
            return Ok(());
        }
        let names: Vec<String> = names.iter().map(|n| n.to_string()).collect();
        let call = crate::dispatch::EventCall {
            object: crate::events::REPORTING_TRIGGERS,
            event: event.platform,
            element: None,
            isolated: false,
            names: &names,
            sender: None,
        };
        self.raise(&call, args)?;
        Ok(())
    }

    /// The subscriber to `event` the test can see, as text for a refusal.
    fn run_event_seen(&self, schema: &Schema, event: &RunEvent, since: Since) -> Result<Option<String>, Signal> {
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let RunEvent { platform, forward } = event;
        // Nothing heard, ReportManagement's own included: the event cannot refuse the run, its forward neither.
        if self
            .unraised_subscriber_since(&reporting, Some(platform), None, since.at)
            .is_none()
        {
            return Ok(None);
        }
        if let Some(sub) = self.render_event_subscriber(schema, platform, None, since)? {
            return Ok(Some(format!("a subscriber to {platform} ({sub})")));
        }
        Ok(self
            .unraised_subscriber_since("reportmanagement", Some(forward), None, since.at)
            .map(|(_, sub)| format!("a subscriber to ReportManagement's {forward} ({sub})")))
    }

    /// Refuses a run while a subscriber the test can see listens to one of `events`.
    fn refuse_run_events(&self, schema: &Schema, events: &[&[RunEvent]], since: Since) -> Result<(), Signal> {
        for event in events.iter().copied().flatten() {
            if let Some(who) = self.run_event_seen(schema, event, since)? {
                return self.refuse_run_with(schema, &who);
            }
        }
        Ok(())
    }

    /// Where BC raises the events of a run that renders: the first check ran at `since`, so a subscriber bound inside a trigger
    /// of the report (maybe unbound again since) is seen here, and so is state a trigger created that ReportManagement's
    /// subscribers read, also when a later trigger took it away. One bound to an event the run raised already is too late.
    pub(crate) fn refuse_rebound_run_events(&self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        if self.bound_at() == since.at && !self.report_management_state_unmeasured(schema, since)? {
            return Ok(());
        }
        self.refuse_run_layout_subscribers(schema, since)?;
        let events: &[&[RunEvent]] = if run.facts.raised() {
            &[REFUSED]
        } else {
            &[RAISED, REFUSED]
        };
        self.refuse_run_events(schema, events, since)
    }

    /// The end of a run that raised its printer events to a subscriber the test can see, where BC does something this runtime
    /// leaves out in silence: an event of [`SILENT`] with a listener, or the "report was empty" error of a run without a row
    /// (`empty`). `since`: from after the events.
    pub(super) fn refuse_beside_unraised_events(
        &self,
        run: &Run,
        schema: &Schema,
        empty: bool,
        ended_early: bool,
        since: Since,
    ) -> Result<(), Signal> {
        if !run.facts.raised() {
            return Ok(());
        }
        let mut silent = empty;
        for event in SILENT {
            silent = silent || self.run_event_seen(schema, event, since)?.is_some();
        }
        if !silent {
            return Ok(());
        }
        if let Some(who) = run.facts.seen.borrow().as_ref() {
            return self.refuse_run_with(schema, who);
        }
        // A run that ended before its render reached no event a trigger could bind to. With the bindings as the events left
        // them, a subscriber seen now was bound by one the test does not see: main ran that, so it goes on.
        let changed = self.bound_at() != since.at || self.report_management_state_unmeasured(schema, since)?;
        if ended_early || !changed {
            return Ok(());
        }
        self.refuse_run_events(schema, &[RAISED], since)
    }

    fn refuse_run_with<T>(&self, schema: &Schema, who: &str) -> Result<T, Signal> {
        unsupported(format!(
            "a run of report \"{}\" with {who} (BC raises the printer and download events around a render; this runtime \
             renders nothing and does not do here what BC does)",
            schema.name()
        ))
    }
}
