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

use al_builtins::value::{Instance, Value};

use crate::reports::Schema;
use crate::ui::UiKind;
use crate::{Session, Signal};

type Inst = Rc<RefCell<Instance>>;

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
        if !plain_run || schema.report().processing_only || !self.has_page_handler(UiKind::Report, schema.object as u32)
        {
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

    /// The request page's OnInit, then the handler gets the report, and the run ends there.
    pub(crate) fn hand_run_to_report_handler(&mut self, inst: &Inst, schema: &Schema) -> Result<bool, Signal> {
        self.runner_log_other_step(crate::storage_checkpoint::NotKept::ReportPage);
        self.request_page_init_unshown(inst, schema)?;
        self.report.rp_init_by_handler.push(Rc::downgrade(inst));
        let (o, r, hi) = self.bind_page_handler(UiKind::Report, schema.object as u32)?;
        // The handler takes the run over: its Run or RunModal of the instance runs it (corpus:"LT AE Report Handler Calls"/Handler_RunsReport, corpus:"LT AE Report Handler Calls"/Handler_RunsReportModal), so the
        // instance does not count as running while the handler runs.
        let running = std::mem::take(&mut self.report.report_running);
        // A region that the handler sets ends with it for .NET: the session's culture is back after a report (corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion).
        let called =
            self.in_session_culture(|s| s.in_report_handler(|s| s.call(o, r, hi, vec![Value::Codeunit(inst.clone())])));
        self.report.report_running = running;
        called?;
        Ok(true)
    }
}
