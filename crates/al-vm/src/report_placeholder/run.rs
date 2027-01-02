//! `Report.Run`, `RunModal` and `Execute` of a report that renders output, in a test session (ADR-040 amendment of
//! 2026-11-11): the report runs as on the Xml path (request page, triggers, data items) and writes no output.
//!
//! - RDLC or Word default layout: the run goes on and answers as BC does (reports/runtime/LtTkShowPrintStatus.al:960-984
//!   Layout_T_Run, _RunModal, _Execute and :1009 Layout_F_*: OnPreReport, the rows, OnPostReport, Yes). BC renders and raises
//!   the layout and printer events there (corpus:"LT V Platform Event Tests"/PW_RaisedEvents_RunRunModal, corpus:"LT V Platform Event Tests"/PW_RaisedEvents_Execute, Windows values); this path raises none
//!   of them, so a subscriber the test can see refuses the run. Assumption `report-run-without-output`. One exception:
//!   `ReportManagement.OnAfterDocumentReady` (`report_save::document_ready`).
//! - Excel default layout: BC refuses the operation before OnPreReport (corpus:"LT CI Report Run Leads"/ExcelOnly_Run_RunModal_Execute_Print_SaveAs
//!   ExcelOnly_Run_RunModal_Execute_Print_SaveAs: `ReportUnsupportedOperation`, no trigger logged). That pins a report
//!   without OnInitReport, request page or reportextension. With an Excel rendering default, the three are served too
//!   (assumption `report-extension-layout-properties`); another Excel default with one of them is refused.
//! - Any other default layout (Custom, none that can be told, a missing layout file) keeps the refusal.
//! - Before any of these: a subscriber the test can see to a layout or printer event, a layout selection, and a run that would
//!   print (SystemPrinter `true`, or a report that declares `UseSystemPrinter = true`) refuse the run. Printing is not part of
//!   the amendment ("What stays refused"), and BC may run an Excel layout report a selection points at a Word layout.

use crate::report_save::Since;
use crate::reports::Schema;
use crate::{Session, Signal, Value};
use al_builtins::native::{AlError, unsupported};

/// The printer and download events BC raises around the render of a Run, RunModal or Execute (corpus:"LT V Platform Event Tests"/PW_RaisedEvents_RunRunModal, corpus:"LT V Platform Event Tests"/PW_RaisedEvents_Execute) that this
/// runtime does not raise there, each with the integration event Base Application's ReportManagement calls from its own
/// subscriber to it. A subscriber to the platform event refuses the run; one to the integration event refuses it while the
/// test sees ReportManagement's subscriber too (without that, no cell measures the call, and the run goes on).
const RUN_EVENTS: &[(&str, &str)] = &[
    ("getprintername", "onaftergetprintername"),
    ("getpapertrayforreport", "onaftergetpapertrayforreport"),
    ("setupprinters", "onaftersetupprinters"),
    ("ondocumentdownload", "onafterdocumentdownload"),
];

impl Session {
    /// Called by a Run, RunModal or Execute of a report that renders (`ir::Report::output` not empty) once its request page
    /// closed with OK or was not shown: `Ok` goes on with the triggers and writes nothing; otherwise the pinned error or a
    /// refusal naming `why` (the first reason the report renders).
    pub(crate) fn run_without_output(&mut self, schema: &Schema, why: &str) -> Result<(), Signal> {
        let report = schema.report();
        let refused = || {
            unsupported(format!(
                "report \"{}\" renders output, which the runtime does not produce: {why}",
                schema.name()
            ))
        };
        if report.processing_only || report.layout_file_missing {
            return refused();
        }
        if !matches!(report.default_layout_kind.as_str(), "rdlc" | "word" | "excel") {
            return refused();
        }
        let at = self.bound_at();
        self.refuse_run_layout_events(schema, at)?;
        self.refuse_run_event_subscriber(schema, self.since(at, false))?;
        let declared = self.object_property(schema.object(), "UseSystemPrinter");
        if self.report.system_printer || declared.is_some_and(|v| v.trim().eq_ignore_ascii_case("true")) {
            return unsupported(format!(
                "a run of report \"{}\" on the system printer (printing is not produced; ADR-040 amendment 2026-11-11)",
                schema.name()
            ));
        }
        match report.default_layout_kind.as_str() {
            "rdlc" | "word" => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportRunWithoutOutput);
                Ok(())
            }
            // With an Excel rendering default, reportextensions, OnInitReport and the request page change nothing (assumption
            // `report-extension-layout-properties`). Another Excel default: only a report without all three.
            "excel" => {
                let plain = report.on_init.is_none() && !report.has_request_page && report.extensions.is_empty();
                if !plain {
                    if !report.excel_rendering_default() {
                        return refused();
                    }
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::ReportExtensionLayoutProperties,
                    );
                }
                Err(Signal::Error(Box::new(AlError {
                    message: "The current report operation is not supported for Excel Layout reports.".into(),
                    code: "ReportUnsupportedOperation".into(),
                    call_stack: String::new(),
                    ..Default::default()
                })))
            }
            _ => refused(),
        }
    }

    /// Runs `run` as a report started by `RunModal` (`modal`), with the SystemPrinter argument `printer`, and by the static
    /// call with only the report id and no substitution (`bare`), and restores the state of the run around it afterwards (a
    /// report run from a trigger of another).
    pub(crate) fn run_started_as(
        &mut self,
        modal: bool,
        printer: Option<&Value>,
        bare: bool,
        run: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        let outer = self.report.start_run(crate::state::RunStart {
            modal,
            bare,
            by_variable: false,
        });
        let printer = matches!(printer, Some(Value::Boolean(true)));
        let outer_printer = std::mem::replace(&mut self.report.system_printer, printer);
        let ran = run(self);
        self.report.end_run(outer);
        self.report.system_printer = outer_printer;
        ran
    }

    /// Everything of a run after its request page: the triggers and the data items. A run that renders checks the events BC
    /// raises around the render before the triggers (`run_without_output`) and again after them, where BC raises them: a
    /// subscriber a trigger bound is seen there (`refuse_rebound_run_events`). The document event is raised before
    /// OnPostReport (`reports/end_of_run.rs`).
    ///
    /// Every render of a run and of a save ends here, so here is the one question about the state ReportManagement's
    /// subscribers would read: asked before any end of a render is answered, an error's included. A run or save that ended
    /// before its render (`Run::past_pre_report`) is not asked.
    pub(crate) fn report_after_page(&mut self, run: &crate::reports::Run, schema: &Schema) -> Result<bool, Signal> {
        let at = self.bound_at();
        let since = self.since(at, false);
        let ran = self.report_triggers_and_items(run, schema, since);
        if schema.report().output.is_empty() {
            return ran;
        }
        if matches!(ran, Ok(_) | Err(Signal::Error(_))) {
            let rendered = run.past_pre_report.get();
            if run.dataset {
                if rendered {
                    self.refuse_state_at_end_of_save(schema)?;
                }
            } else if ran.is_ok() || rendered && self.report_management_state_unmeasured(schema, since)? {
                // A run that ends normally asks for a subscriber bound on the way too.
                self.refuse_rebound_run_events(schema, since)?;
            }
        }
        if run.dataset {
            return ran;
        }
        match ran {
            Ok(done) => {
                if done && !run.wrote_row.get() {
                    self.run_without_a_row(schema, false, at)?;
                }
                Ok(done)
            }
            // Past the items only OnPostReport is left.
            Err(Signal::Error(e)) if run.items_done.get() && !run.wrote_row.get() => {
                self.run_without_a_row(schema, true, at)?;
                Err(Signal::Error(e))
            }
            failed => failed,
        }
    }

    /// Refuses a run while a subscriber the test can see listens to an event of [`RUN_EVENTS`].
    fn refuse_run_event_subscriber(&self, schema: &Schema, since: Since) -> Result<(), Signal> {
        let at = since.at;
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let mut who = None;
        for (e, forward) in RUN_EVENTS {
            // Nothing heard, ReportManagement's own included: the event cannot refuse the run, its forward neither.
            if self.unraised_subscriber_since(&reporting, Some(e), None, at).is_none() {
                continue;
            }
            who = self
                .render_event_subscriber(schema, e, None, since)?
                .map(|sub| format!("a subscriber to {e} ({sub})"))
                .or_else(|| {
                    self.unraised_subscriber_since("reportmanagement", Some(forward), None, at)
                        .map(|(_, sub)| format!("a subscriber to ReportManagement's {forward} ({sub})"))
                });
            if who.is_some() {
                break;
            }
        }
        match who {
            Some(who) => unsupported(format!(
                "a run of report \"{}\" with {who} (BC raises the printer and download events around a render; this runtime \
                 renders nothing and raises none of them)",
                schema.name()
            )),
            None => Ok(()),
        }
    }

    /// Where BC raises the events of a run that renders: the first check ran at `since`, so a subscriber bound inside a trigger
    /// of the report (maybe unbound again since) is seen here, and so is state a trigger created that ReportManagement's
    /// subscribers read, also when a later trigger took it away.
    pub(crate) fn refuse_rebound_run_events(&self, schema: &Schema, since: Since) -> Result<(), Signal> {
        if self.bound_at() == since.at && !self.report_management_state_unmeasured(schema, since)? {
            return Ok(());
        }
        self.refuse_run_layout_subscribers(schema, since)?;
        self.refuse_run_event_subscriber(schema, since)
    }
}
