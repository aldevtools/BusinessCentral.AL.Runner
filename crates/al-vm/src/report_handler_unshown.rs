//! Which report runs a test's `[ReportHandler]` takes over, and the hand-over itself.
//!
//! A run that shows the request page goes to `Session::report_handler_answers` (corpus:"LT AE Report Handler"/Seed, corpus:"LT AE Report Handler"/Run_StaticCall, corpus:"LT AE Report Handler"/PlainHandler, corpus:"LT AE Report Handler"/Run_VariableRun, corpus:"LT AE Report Handler"/Run_VariableRunModal, corpus:"LT AE Report Handler"/Run_UseRequestPageFalse, corpus:"LT AE Report Handler"/Run_UseRequestPageTrue, corpus:"LT AE Report Handler"/Run_Twice_HandlerCalledTwice, corpus:"LT AE Report Handler"/Execute_WithReportHandler, corpus:"LT AE Report Handler"/SaveAs_WithReportHandler, corpus:"LT AE Report Handler"/RunRequestPage_WithReportHandler).
//! A plain Run or RunModal without the page of a report that renders output (not processing-only) calls the handler bound for
//! it too, and the run ends there: Run is pinned by corpus:"LT Y43 SP Request Page Tests"/Y43_G411_Layout_Run_ReqFalse_Sp_ReportHandler
//! Y43_G411_Layout_Run_ReqFalse_Sp_ReportHandler (`ok / handler;`, no OnPreReport, no data item); RunModal by
//! reports/reporthandler/AeReportHandler.al:237 Report_RunModal_RdlcReportCallsRegisteredHandler (corpus pull request 1199,
//! al-runner issue 7269: `Report.RunModal(Report::"Assembly Order", false, false)` logs only what the handler adds). Execute and SaveAs keep not calling it (corpus:"LT AE Report Handler"/Execute_WithReportHandler,
//! corpus:"LT AE Report Handler"/SaveAs_WithReportHandler). A processing-only report run without its page is left as it was: whether the handler is called there is not pinned.

use std::cell::RefCell;
use std::rc::Rc;

use al_builtins::value::{Instance, LibraryValue, RecordState, Value};

use crate::reports::Schema;
use crate::ui::UiKind;
use crate::{Session, Signal};

type Inst = Rc<RefCell<Instance>>;
type Rec = Rc<RefCell<RecordState>>;

/// What `report_set_view` copies to a data item record, each at its value in a new variable.
fn has_no_view(r: &RecordState) -> bool {
    r.filters.is_empty()
        && r.filter_group == 0
        && r.key == 0
        && r.adhoc.is_none()
        && r.ascending
        && r.field_descending == 0
        && r.marks.is_empty()
        && !r.marked_only
}

impl Session {
    /// Whether the test's `[ReportHandler]` took this run over (and ran): see the module comment.
    pub(crate) fn report_handler_takes_run(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        shows_page: bool,
        save_as: bool,
    ) -> Result<bool, Signal> {
        if shows_page {
            return self.report_handler_answers(inst, schema);
        }
        let plain_run = !save_as && self.report.execute_parameters.is_none();
        if !plain_run || !self.report_handler_gets_run(schema, shows_page) {
            return Ok(false);
        }
        if self.has_page_handler(UiKind::RequestPage, schema.object as u32) {
            return Err(Signal::unsupported(format!(
                "a [ReportHandler] and a [RequestPageHandler] for report \"{}\" in one test, run without its request page (not pinned)",
                schema.name()
            )));
        }
        self.hand_run_to_report_handler(inst, schema)
    }

    /// Whether the bound `[ReportHandler]` gets a Run or RunModal of this report: with the request page every report
    /// (corpus:"LT RHK Tests"), without it only one that is not processing-only (the module comment).
    fn report_handler_gets_run(&self, schema: &Schema, shows_page: bool) -> bool {
        self.has_page_handler(UiKind::Report, schema.object as u32) && (shows_page || !schema.report().processing_only)
    }

    /// The record argument of a static `Report.Run` or `RunModal`. Where the handler gets the run (not after a Quit in
    /// OnInitReport) a Record or RecordRef is dropped: its filter does not reach the report, and a record of another table
    /// raises no error (`report-handler-record-argument`). Otherwise, and where applying it would change nothing, it goes
    /// to `report_set_view`.
    pub(crate) fn report_static_record(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        record: &Value,
        shows_page: bool,
        quit: bool,
    ) -> Result<(), Signal> {
        let held = match record {
            Value::Record(rec) => Some(rec.clone()),
            Value::Library(_, held) => match &*held.borrow() {
                LibraryValue::RecordRef(rec) => Some(rec.clone()),
                _ => None,
            },
            _ => None,
        };
        if let Some(rec) = held {
            if !quit
                && self.report_handler_gets_run(schema, shows_page)
                && !self.report_view_changes_nothing(inst, schema, &rec)
            {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportHandlerRecordArgument);
                return Ok(());
            }
        }
        self.report_set_view(inst, schema, Some(record))
    }

    /// Neither the record nor the data item record it would go to has a view of its own, so applying it and dropping it
    /// leave the report the same. No data item for its table: applying raises, so it changes something.
    fn report_view_changes_nothing(&mut self, inst: &Inst, schema: &Schema, record: &Rec) -> bool {
        has_no_view(&record.borrow())
            && self
                .report_view_target(inst, schema, record)
                .is_ok_and(|target| has_no_view(&target.borrow()))
    }

    /// The request page's OnInit, then the handler gets the report, and the run ends there.
    pub(crate) fn hand_run_to_report_handler(&mut self, inst: &Inst, schema: &Schema) -> Result<bool, Signal> {
        self.runner_log_other_step(crate::storage_checkpoint::NotKept::ReportPage);
        self.request_page_init_unshown(inst, schema)?;
        self.report.rp_init_by_handler.push(Rc::downgrade(inst));
        let (o, r, hi) = self.bind_page_handler(UiKind::Report, schema.object as u32)?;
        // The handler takes the run over: its Run or RunModal of the instance runs it (corpus:"LT AE Report Handler Calls"/Handler_RunsReport, corpus:"LT AE Report Handler Calls"/Handler_RunsReportModal), so the
        // instance does not count as running while the handler runs.
        let running = std::mem::take(&mut self.report.report_running);
        let called = self.in_report_handler(|s| s.call(o, r, hi, vec![Value::Codeunit(inst.clone())]));
        self.report.report_running = running;
        called?;
        Ok(true)
    }
}
