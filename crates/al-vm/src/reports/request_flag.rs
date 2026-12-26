//! The hidden flag slot `Report.UseRequestPage(x)` sets on a report instance (`ir::Report::request_flag_slot`), and the
//! value a static `Report.Run(Id)` or `Report.RunModal(Id)` gives it.
use crate::Session;
use crate::clientless::RequestWindow;
use crate::reports::running::{Started, already_run};
use crate::reports::{Inst, Schema};
use crate::ui::UiKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::{Instance, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// Values of a report's request-page flag slot (`UseRequestPage`); any other value means "never set": the report's own
/// property decides.
pub(super) const REQUEST_PAGE_ON: i32 = 1;
pub(super) const REQUEST_PAGE_OFF: i32 = 2;
/// The page is hidden by a static `RunModal(id, false)`, or skipped by the test session under `--no-client`: the getter is
/// pinned in OnPreReport only for the first, and refused elsewhere.
pub(super) const REQUEST_PAGE_OFF_UNPINNED_GETTER: i32 = 3;
/// Off since an `Execute` or `Print` of a variable whose `UseRequestPage` was set, or one the [ReportHandler] takes. Only
/// `report-handler-nested-run` says that it is off, and only with a [ReportHandler] bound: refused without one
/// (corpus:"LT PnH UseRp Tests"/WithRP_UseFalse_Run_RunModal_Execute pins only the variable never set).
pub(super) const REQUEST_PAGE_OFF_BY_EXECUTE: i32 = 4;
/// On since a `RunRequestPage` the [ReportHandler] took, where it was off (`report-handler-nested-run`).
pub(super) const REQUEST_PAGE_ON_BY_REQUEST_PAGE: i32 = 5;

impl Session {
    /// The RequestWindow the static `Report.Run(Id)` or `Report.RunModal(Id)` (`modal`) of report `schema` goes on with, given
    /// the call's own `explicit` RequestWindow and whether the call names the report and nothing else (`plain`): what a session
    /// without a client makes of the call (`clientless_report`), with the flag that sets on `inst` ([`static_run`]).
    pub(super) fn static_request_window(
        &self,
        inst: &Rc<RefCell<Instance>>,
        schema: &Schema,
        explicit: Option<bool>,
        plain: bool,
        modal: bool,
    ) -> Result<Option<bool>, Signal> {
        let (explicit, flag) = static_run(self.clientless_report(schema, explicit, plain, modal)?, modal);
        if let Some(flag) = flag {
            inst.borrow_mut().globals[schema.report().request_flag_slot] = Value::Integer(flag);
        }
        Ok(explicit)
    }

    /// Whether a `Run` of `inst` opens the request page: the variable's own `UseRequestPage(..)`
    /// first, else the report's property, which is true when it is not declared
    /// (reports/TestReportRuntimeContracts.al:416-440).
    pub(super) fn report_shows_page(&self, inst: &Inst, schema: &Schema) -> Result<bool, Signal> {
        let measured_off = match flag_of(inst, schema) {
            REQUEST_PAGE_ON => return Ok(true),
            REQUEST_PAGE_OFF => return Ok(false),
            REQUEST_PAGE_ON_BY_REQUEST_PAGE => {
                assume(Assumption::ReportHandlerNestedRun);
                return Ok(true);
            }
            // The report a handler got from a static `RunModal(id, false)`.
            REQUEST_PAGE_OFF_UNPINNED_GETTER => self.in_handler_of(schema.object),
            REQUEST_PAGE_OFF_BY_EXECUTE => self.has_page_handler(UiKind::Report, schema.object as u32),
            _ => return Ok(schema.report().use_request_page != Some(false)),
        };
        if !measured_off {
            return unsupported(format!(
                "UseRequestPage of report \"{}\" after a static RunModal(id, false) or after an Execute of a variable \
                 whose UseRequestPage was set (not pinned)",
                schema.name()
            ));
        }
        assume(Assumption::ReportHandlerNestedRun);
        Ok(false)
    }

    /// Runs an `Execute` or `Print` of report variable `inst`, refused where the variable already ran. It turns the request page
    /// off: before the run where the handler takes the call (`taken`), which sees it there, and also when it is refused. A
    /// variable never set answers false afterwards (corpus:"LT PnH UseRp Tests"/WithRP_UseFalse_Run_RunModal_Execute); for one
    /// that was set see `REQUEST_PAGE_OFF_BY_EXECUTE`.
    pub(super) fn execute_variable(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        taken: bool,
        run: impl FnOnce(&mut Self) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        let before = flag_of(inst, schema);
        let off = before == REQUEST_PAGE_OFF || before == 0 && schema.report().use_request_page == Some(false);
        if self.report_started_before(inst, Started::Execute, taken) {
            // Measured with a [ReportHandler] bound only.
            if !off && self.has_page_handler(UiKind::Report, schema.object as u32) {
                set_flag(inst, schema, REQUEST_PAGE_OFF_BY_EXECUTE);
            }
            return Err(already_run());
        }
        self.report_mark_call(inst, Started::Execute, taken);
        if taken && !off {
            set_flag(inst, schema, REQUEST_PAGE_OFF_BY_EXECUTE);
        }
        let result = run(self);
        match flag_of(inst, schema) {
            0 | REQUEST_PAGE_OFF_BY_EXECUTE if before == 0 => set_flag(inst, schema, REQUEST_PAGE_OFF),
            // The handler turned it on again.
            REQUEST_PAGE_ON | REQUEST_PAGE_ON_BY_REQUEST_PAGE if taken => {}
            _ => set_flag(inst, schema, REQUEST_PAGE_OFF_BY_EXECUTE),
        }
        result
    }

    /// A `RunRequestPage` the handler takes turns the request page on, before the handler runs.
    pub(super) fn flag_on_by_request_page(&self, inst: &Inst, schema: &Schema) {
        let on = match flag_of(inst, schema) {
            0 => schema.report().use_request_page != Some(false),
            flag => matches!(flag, REQUEST_PAGE_ON | REQUEST_PAGE_ON_BY_REQUEST_PAGE),
        };
        if !on {
            set_flag(inst, schema, REQUEST_PAGE_ON_BY_REQUEST_PAGE);
        }
    }
}

/// The value of the flag slot, 0 where `UseRequestPage` was never set.
fn flag_of(inst: &Inst, schema: &Schema) -> i32 {
    match inst.borrow().globals[schema.report().request_flag_slot] {
        Value::Integer(flag) => flag,
        _ => 0,
    }
}

fn set_flag(inst: &Inst, schema: &Schema, flag: i32) {
    inst.borrow_mut().globals[schema.report().request_flag_slot] = Value::Integer(flag);
}

/// The RequestWindow a static run goes on with, and the flag it sets (`None`: the slot stays as it is), from what a session
/// without a client made of the call (`Session::clientless_report`). An explicit RequestWindow sets the flag; `RunModal(id,
/// false)` hides the page with the getter pinned in OnPreReport only. A request page the test session under `--no-client`
/// skips runs as `false`, and the getter is not measured there.
fn static_run(window: RequestWindow, run_modal: bool) -> (Option<bool>, Option<i32>) {
    match window {
        RequestWindow::As(None) => (None, None),
        RequestWindow::As(Some(true)) => (Some(true), Some(REQUEST_PAGE_ON)),
        RequestWindow::As(Some(false)) if run_modal => (Some(false), Some(REQUEST_PAGE_OFF_UNPINNED_GETTER)),
        RequestWindow::As(Some(false)) => (Some(false), Some(REQUEST_PAGE_OFF)),
        RequestWindow::Skipped => (Some(false), Some(REQUEST_PAGE_OFF_UNPINNED_GETTER)),
    }
}
