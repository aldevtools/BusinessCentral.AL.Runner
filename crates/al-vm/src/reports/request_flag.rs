//! The hidden flag slot `Report.UseRequestPage(x)` sets on a report instance (`ir::Report::request_flag_slot`), and the
//! value a static `Report.Run(Id)` or `Report.RunModal(Id)` gives it.
use crate::Session;
use crate::clientless::RequestWindow;
use crate::reports::{Inst, Schema};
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
/// After an `Execute` of a variable whose `UseRequestPage` was set: what the getter answers is not pinned
/// (corpus:"LT PnH UseRp Tests"/WithRP_UseFalse_Run_RunModal_Execute pins only the variable never set), so it is refused.
pub(super) const REQUEST_PAGE_UNPINNED_GETTER: i32 = 4;
/// After an `Execute` in a `[ReportHandler]` of the report of a variable whose page was on or off: a later Run or RunModal in
/// that handler keeps it (`Session::run_shows_page`, `report-handler-nested-run`), and the getter is refused.
pub(super) const REQUEST_PAGE_ON_IN_HANDLER: i32 = 5;
pub(super) const REQUEST_PAGE_OFF_IN_HANDLER: i32 = 6;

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
    pub(super) fn report_shows_page(inst: &Inst, schema: &Schema) -> Result<bool, Signal> {
        match inst.borrow().globals[schema.report().request_flag_slot] {
            Value::Integer(REQUEST_PAGE_ON) => Ok(true),
            Value::Integer(REQUEST_PAGE_OFF) => Ok(false),
            Value::Integer(
                REQUEST_PAGE_OFF_UNPINNED_GETTER
                | REQUEST_PAGE_UNPINNED_GETTER
                | REQUEST_PAGE_ON_IN_HANDLER
                | REQUEST_PAGE_OFF_IN_HANDLER,
            ) => unsupported(format!(
                "UseRequestPage of report \"{}\" after a static RunModal(id, false) or after an Execute of a variable \
                 whose UseRequestPage was set (not pinned)",
                schema.name()
            )),
            _ => Ok(schema.report().use_request_page != Some(false)),
        }
    }

    /// What an `Execute` of report variable `inst` leaves in its request-page flag. The getter of a variable whose
    /// UseRequestPage was never set answers false after it (corpus:"LT PnH UseRp Tests"/WithRP_UseFalse_Run_RunModal_Execute).
    /// What the getter answers after an explicit UseRequestPage is not pinned. In a handler of the report the Execute does not
    /// run the report (`Session::execute_starts`), so the variable's next run there keeps its page.
    pub(super) fn flag_after_execute(&mut self, inst: &Inst, schema: &Schema) {
        let in_handler = self.in_handler_of_rendering_report(inst);
        let slot = schema.report().request_flag_slot;
        let after = match inst.borrow().globals[slot] {
            Value::Integer(REQUEST_PAGE_ON | REQUEST_PAGE_ON_IN_HANDLER) if in_handler => REQUEST_PAGE_ON_IN_HANDLER,
            Value::Integer(REQUEST_PAGE_OFF | REQUEST_PAGE_OFF_UNPINNED_GETTER | REQUEST_PAGE_OFF_IN_HANDLER)
                if in_handler =>
            {
                REQUEST_PAGE_OFF_IN_HANDLER
            }
            Value::Integer(
                REQUEST_PAGE_ON
                | REQUEST_PAGE_OFF
                | REQUEST_PAGE_OFF_UNPINNED_GETTER
                | REQUEST_PAGE_UNPINNED_GETTER
                | REQUEST_PAGE_ON_IN_HANDLER
                | REQUEST_PAGE_OFF_IN_HANDLER,
            ) => REQUEST_PAGE_UNPINNED_GETTER,
            _ => REQUEST_PAGE_OFF,
        };
        inst.borrow_mut().globals[slot] = Value::Integer(after);
    }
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
