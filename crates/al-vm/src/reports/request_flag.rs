//! The hidden flag slot `Report.UseRequestPage(x)` sets on a report instance (`ir::Report::request_flag_slot`), and the
//! value a static `Report.Run(Id)`, a static `Report.RunModal(Id)` or a `RunRequestPage` gives it.
use crate::Session;
use crate::clientless::RequestWindow;
use crate::reports::{Schema, unsupported};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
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
/// `RunRequestPage` turned the setting on where it was off ([`Session::request_page_turned_on`]).
const REQUEST_PAGE_ON_BY_PARAMETERS: i32 = 5;

impl Session {
    /// Whether a `Run` of `inst` opens the request page: the variable's own `UseRequestPage(..)`
    /// first, else the report's property, which is true when it is not declared
    /// (reports/TestReportRuntimeContracts.al:416-440).
    pub(super) fn report_shows_page(inst: &Rc<RefCell<Instance>>, schema: &Schema) -> Result<bool, Signal> {
        match inst.borrow().globals[schema.report().request_flag_slot] {
            Value::Integer(REQUEST_PAGE_ON) => Ok(true),
            Value::Integer(REQUEST_PAGE_ON_BY_PARAMETERS) => {
                assume(Assumption::RunRequestPageTurnsPageOn);
                Ok(true)
            }
            Value::Integer(REQUEST_PAGE_OFF) => Ok(false),
            Value::Integer(REQUEST_PAGE_OFF_UNPINNED_GETTER | REQUEST_PAGE_UNPINNED_GETTER) => unsupported(format!(
                "UseRequestPage of report \"{}\" after a static RunModal(id, false) or after an Execute of a variable \
                 whose UseRequestPage was set (not pinned)",
                schema.name()
            )),
            _ => Ok(schema.report().use_request_page != Some(false)),
        }
    }

    /// Runs `page`, the request page of a `RunRequestPage` of `inst`. The call turns the variable's `UseRequestPage` setting on
    /// before the page opens, whatever the variable or the report's property said, and it stays on after OK, Cancel and a
    /// refused close (corpus-pr3194:"QCL Window Tests"/Closed_Ok_SetFalse, corpus-pr3194:"QCL Window Tests"/Closed_Cancel_SetFalse,
    /// corpus-pr3194:"QCL Window Tests"/WindowProperty_VarParams). Only an answer this changes rests on the assumption. A page
    /// that ends in an error leaves the setting as it was (not measured).
    pub(super) fn request_page_turned_on<T>(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        schema: &Schema,
        page: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let slot = schema.report().request_flag_slot;
        let was = inst.borrow().globals[slot].clone();
        let on = match was {
            Value::Integer(REQUEST_PAGE_ON) => true,
            Value::Integer(
                REQUEST_PAGE_OFF
                | REQUEST_PAGE_OFF_UNPINNED_GETTER
                | REQUEST_PAGE_UNPINNED_GETTER
                | REQUEST_PAGE_ON_BY_PARAMETERS,
            ) => false,
            _ => schema.report().use_request_page != Some(false),
        };
        if on {
            return page(self);
        }
        inst.borrow_mut().globals[slot] = Value::Integer(REQUEST_PAGE_ON_BY_PARAMETERS);
        let closed = page(self);
        if closed.is_err() {
            inst.borrow_mut().globals[slot] = was;
        }
        closed
    }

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
