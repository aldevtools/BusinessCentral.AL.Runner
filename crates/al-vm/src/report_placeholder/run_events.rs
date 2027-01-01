//! The printer and download events BC raises around the render of a Run, RunModal or Execute: which of them this runtime
//! raises, and what it answers for the others (corpus-pr3144:"Test Report Events", assumption `report-run-without-output`).
//!
//! One decision per event, at the event, with the bindings as they are then:
//! - a measured raise ([`Session::printer_events_measured`]) calls every bound subscriber through the normal dispatch, seen
//!   by the test or not: GetPrinterName, then GetPaperTrayForReport, both before OnPreReport;
//! - any other raise calls nobody: a subscriber the test can see refuses the run, or the run goes on in silence.
//!
//! Base Application's ReportManagement passes each event on ([`RunEvent::forward`]). SubstituteReport comes earlier
//! (`reports.rs`), the others later (`later_events`; OnAfterDocumentReady also in `report_save::document_ready`).

use crate::dispatch::BoundAt;
use crate::report_save::Since;
use crate::reports::{Run, Schema};
use crate::{Session, Signal, Value};
use al_builtins::native::unsupported;
use std::cell::{Cell, RefCell};

/// An event of "Reporting Triggers", and the one ReportManagement raises from its own subscriber to it.
pub(super) struct RunEvent {
    pub(super) platform: &'static str,
    pub(super) forward: &'static str,
}

const NAME: RunEvent = RunEvent {
    platform: "getprintername",
    forward: "onaftergetprintername",
};
pub(super) const TRAY: RunEvent = RunEvent {
    platform: "getpapertrayforreport",
    forward: "onaftergetpapertrayforreport",
};
pub(super) const FILE_NAME: RunEvent = RunEvent {
    platform: "getfilename",
    forward: "ongetfilename",
};
pub(super) const SETUP: RunEvent = RunEvent {
    platform: "setupprinters",
    forward: "onaftersetupprinters",
};
pub(super) const DOWNLOAD: RunEvent = RunEvent {
    platform: "ondocumentdownload",
    forward: "onafterdocumentdownload",
};

/// The events a measured run raises.
const RAISED: &[RunEvent] = &[NAME, TRAY];

/// The events after [`RAISED`] that refuse a run where `later_events` does not serve them. A subscriber to the platform event
/// refuses the run; one to the integration event refuses it while the test sees ReportManagement's subscriber too (else the
/// run goes on in silence).
const REFUSED: &[RunEvent] = &[SETUP, DOWNLOAD];

/// The events that refuse nothing by themselves where no run raises them. Beside a subscriber to one of [`RAISED`] that the
/// test can see they do ([`Session::refuse_beside_unraised_events`]).
const SILENT: &[RunEvent] = &[
    FILE_NAME,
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
    /// The subscriber to one of [`RAISED`] or to a later event the test could see when the run raised them, as text for a
    /// refusal.
    seen: RefCell<Option<String>>,
    /// The run raised GetFilename.
    pub(super) file_named: Cell<bool>,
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

    pub(super) fn events_end_at(&self, at: BoundAt) {
        self.raised_at.set(Some(at));
    }

    pub(super) fn is_seen(&self) -> bool {
        self.seen.borrow().is_some()
    }
}

impl Session {
    /// Whether BC's GetPrinterName and GetPaperTrayForReport are measured for the run: an RDLC or Word default layout, no
    /// request page shown (BC raises GetPrinterName before the page, corpus-pr3144:"Test Report Events"), Base Application's
    /// ReportManagement there, and no layout selected by "Report Layout Selection", "Custom Report Layout" or a held
    /// design-time selection. A Tenant Report Layout Selection row changes neither event, nor does a Printer Selection row.
    pub(super) fn printer_events_measured(&self, run: &Run, schema: &Schema) -> Result<bool, Signal> {
        Ok(!run.facts.page_shown
            && matches!(schema.report().default_layout_kind.as_str(), "rdlc" | "word")
            && self.report_management_object().is_some()
            && self.design_time_selection().is_none()
            && !self.has_layout_row(schema)?)
    }

    /// The printer events before OnPreReport, where a caller checked the layout events: raised when measured, else a
    /// subscriber the test can see refuses the run. One to a later event is called where `later_events` serves it; else it
    /// refuses, and so does one bound during the events ([`Session::refuse_bound_during`]).
    pub(super) fn raise_printer_events(&mut self, run: &Run, schema: &Schema) -> Result<(), Signal> {
        let since = self.since(self.bound_at(), false);
        if !self.printer_events_measured(run, schema)? {
            return self.refuse_run_events(schema, &[RAISED, REFUSED], &[], since);
        }
        let served = self.served_later(run, schema, since)?;
        self.refuse_run_events(schema, &[REFUSED], &served, since)?;
        for event in RAISED {
            let who = self.run_event_seen(schema, event, since)?;
            run.facts.seen.replace_with(|seen| seen.take().or(who));
        }
        let later = self.later_event_seen(schema, since)?;
        run.facts.seen.replace_with(|seen| seen.take().or(later));
        self.raise_printer_name(schema)?;
        self.raise_paper_tray(schema)?;
        self.raise_before_pre_report(run, schema, since)?;
        self.refuse_bound_during(run, schema, since)?;
        run.facts.events_end_at(self.bound_at());
        Ok(())
    }

    /// After events of a run the test saw raised: BC calls a subscriber bound during them for every later event
    /// (corpus-pr3196:"Test PNT Forward"), and one this path does not raise (`later_events`) refuses the run.
    /// SelectReportLayoutCode, HasCustomLayout and SelectedBuiltinLayoutType came earlier: a subscriber bound now is not
    /// called for them. `since`: before the events. A run without a platform subscriber the test sees goes on, and such an
    /// event stays silent.
    pub(super) fn refuse_bound_during(&self, run: &Run, schema: &Schema, since: Since) -> Result<(), Signal> {
        if self.bound_at() == since.at || !run.facts.is_seen() {
            return Ok(());
        }
        let now = Since {
            at: self.bound_at(),
            ..since
        };
        let served = self.served_later(run, schema, now)?;
        self.refuse_run_events(schema, &[REFUSED], &served, now)?;
        let except = [BEFORE_THE_NAME, &served].concat();
        self.refuse_layout_event_subscribers(schema, "a run", &except, None, now)
    }

    /// The error BC gives a run without a dataset row, after the data items and in place of OnPostReport: "The report
    /// couldn't be generated, because it was empty." Measured for Run, RunModal and Execute by number and for Run and RunModal
    /// of a variable, with an RDLC and a Word layout, one and several data items, with and without subscribers, and for a
    /// PrintOnlyIfDetail item without a child row (corpus-pr3196:"Test PNT Forward"). Beside a subscriber to GetFilename
    /// that this run did not call, it keeps ending without the error; so does a report without data items.
    pub(crate) fn empty_run_error(&self, run: &Run, schema: &Schema) -> Result<Option<Signal>, Signal> {
        if run.dataset
            || run.wrote_row.get()
            || run.item_count() == 0
            || schema.report().output.is_empty()
            || !self.printer_events_measured(run, schema)?
        {
            return Ok(None);
        }
        let (at, own) = (self.bound_at(), self.report_management_object());
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let named = self.unraised_subscriber_since(&reporting, Some(FILE_NAME.platform), own, at);
        let forward = self.unraised_subscriber_since("reportmanagement", Some(FILE_NAME.forward), None, at);
        if !run.facts.file_named.get() && (named.is_some() || forward.is_some()) {
            return Ok(None);
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportRunWithoutOutput);
        Ok(Some(crate::report_save::document_ready::empty_run()))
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
        self.raise_reporting(event.platform, names, args)
    }

    /// The subscriber to `event` the test can see, as text for a refusal.
    pub(super) fn run_event_seen(
        &self,
        schema: &Schema,
        event: &RunEvent,
        since: Since,
    ) -> Result<Option<String>, Signal> {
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

    /// Refuses a run while a subscriber the test can see listens to one of `events` that is not in `served`.
    fn refuse_run_events(
        &self,
        schema: &Schema,
        events: &[&[RunEvent]],
        served: &[&str],
        since: Since,
    ) -> Result<(), Signal> {
        let refused = |e: &&RunEvent| !served.contains(&e.platform);
        for event in events.iter().copied().flatten().filter(refused) {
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
        self.refuse_run_layout_subscribers(run, schema, since)?;
        let served = self.served_later(run, schema, since)?;
        let events: &[&[RunEvent]] = if run.facts.raised() {
            &[REFUSED]
        } else {
            &[RAISED, REFUSED]
        };
        self.refuse_run_events(schema, events, &served, since)
    }

    /// The end of a run that raised its events to a subscriber the test can see, where BC does something this runtime leaves
    /// out in silence: an event of [`SILENT`] with a listener, the "report was empty" error of a run without a row, or the
    /// document events of a run that a Quit ended (`ran`, the answer of the run). `since`: from after the events.
    pub(super) fn refuse_beside_unraised_events(
        &self,
        run: &Run,
        schema: &Schema,
        ran: &Result<bool, Signal>,
        since: Since,
    ) -> Result<(), Signal> {
        if !run.facts.raised() {
            return Ok(());
        }
        let at_end = matches!(ran, Ok(true)) || ran.is_err() && run.items_done.get();
        let ended_early = ran.is_err() && !run.past_pre_report.get();
        let quit = matches!(ran, Ok(false)) && run.facts.is_seen() && self.leaves_out_document_events();
        let mut silent = at_end && !run.wrote_row.get() || quit;
        for event in SILENT {
            if event.platform == FILE_NAME.platform && run.facts.file_named.get() {
                continue;
            }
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
        self.refuse_run_events(schema, &[RAISED], &[], since)
    }

    fn refuse_run_with<T>(&self, schema: &Schema, who: &str) -> Result<T, Signal> {
        unsupported(format!(
            "a run of report \"{}\" with {who} (BC raises the printer and download events around a render; this runtime \
             renders nothing and does not do here what BC does)",
            schema.name()
        ))
    }
}
