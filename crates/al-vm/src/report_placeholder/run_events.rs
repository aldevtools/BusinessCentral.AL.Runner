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

/// The layout events BC raises before GetPrinterName: a subscriber bound by then is too late for them.
const BEFORE_THE_NAME: &[&str] = &[
    "substitutereport",
    "onaftersubstitutereport",
    "selectreportlayoutcode",
    "onselectreportlayoutcode",
    "hascustomlayout",
    "onafterhascustomlayout",
    "selectedbuiltinlayouttype",
];

/// What the events of a run need to know about it.
#[derive(Default)]
pub(crate) struct RunFacts {
    pub(crate) page_shown: bool,
    /// The bindings after the measured events; `None` while the run raised none.
    raised_at: Cell<Option<BoundAt>>,
    /// The subscriber to one of [`RAISED`] the test could see when the run raised them, as text for a refusal.
    seen: RefCell<Option<String>>,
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
    /// subscriber the test can see refuses the run. SetupPrinters follows the name when there is one, else the paper trays
    /// (corpus-pr3144:"Test Report Events").
    pub(super) fn raise_printer_events(&mut self, run: &Run, schema: &Schema) -> Result<(), Signal> {
        let before = self.bound_at();
        if !self.printer_events_measured(run, schema)? {
            return self.refuse_run_events(schema, &[RAISED, REFUSED], self.since(before, false));
        }
        for event in RAISED {
            let who = self.run_event_seen(schema, event, self.since(before, false))?;
            run.facts.seen.replace_with(|seen| seen.take().or(who));
        }
        let named = self.raise_printer_name(schema)?;
        if named {
            self.refuse_run_events(schema, &[REFUSED], self.since(self.bound_at(), false))?;
        }
        self.raise_paper_tray(schema)?;
        let now = self.bound_at();
        run.facts.raised_at.set(Some(now));
        let since = self.since(now, false);
        if now != before {
            self.refuse_later_layout_subscribers(schema, BEFORE_THE_NAME, since)?;
        }
        self.refuse_run_events(schema, &[REFUSED], since)
    }

    /// `GetPrinterName(ReportID, var PrinterName)`; answers whether it gave a name. ReportManagement's own subscriber reads
    /// the Printer Selection rows, so without another listener nobody can tell whether it ran.
    fn raise_printer_name(&mut self, schema: &Schema) -> Result<bool, Signal> {
        let mut args = vec![
            Value::Integer(self.report_id(schema)?),
            Value::Text(String::new().into()),
        ];
        self.raise_run_event(&NAME, &["ReportID", "PrinterName"], &mut args)?;
        Ok(matches!(&args[1], Value::Text(name) | Value::Code(name) if !name.is_empty()))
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
        // A run that ended before its render reached no event a trigger could bind to.
        if ended_early {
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
