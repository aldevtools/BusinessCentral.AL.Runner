//! The close of a request page whose OnQueryClosePage answers false, in the two shapes corpus PR 2319 measured
//! (assumption `request-page-query-close-false-handler`, runner issue 8194): a handler that raises, and a handler that
//! invokes OK or Cancel and returns. Both run only on the page `request_veto_measured` names and only for the handler
//! step sequences `handler_steps` lists (every call the handler made on the page, in order); every other page and
//! sequence keeps the refusals of `request.rs` (`close_after_handler_error`, `close_left_open_request_page`). Entry
//! points: `handler_error_veto`, `left_open_veto`.

use super::pinned_shape::{TestCall, TreeCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The facts corpus PR 2319 (`handler-error-query-close/LTQCPReports.Report.al`, `LTQCPHandlerErrorTests.Codeunit.al`)
    /// has, each read by equality: a processing-only report, started by the static `Report.Run(Id)` (the probe's 15 cells
    /// call `Report.Run(Report::"LT QCP With Query Close")`), whose request page has one control, a field, no extension and
    /// no SaveValues, on a report no event subscriber listens to; the page is not the one of a RunRequestPage.
    fn request_veto_measured(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let program_object = &engine.program.objects[object];
        let (Some(report), Some(page)) = (program_object.report.as_ref(), program_object.page.as_ref()) else {
            return false;
        };
        report.processing_only
            && self.report.run_bare
            && !self.report.run_modal
            && !self.report.run_by_variable
            && !st.borrow().parameters_wanted
            && !self.save_values(st)
            && page.extensions.is_empty()
            && page.controls.len() == 1
            && page.controls[0].kind == ir::ControlKind::Field
            && !engine.events.any_subscriber_of(object)
    }

    /// The calls the handler made on the request page, in order, each with whether it raised: `None` when the calls do not
    /// tell (a store write between two calls, too many calls) or one was made on a part.
    fn handler_steps(st: &St) -> Option<Vec<(TestCall, bool)>> {
        let s = st.borrow();
        if s.tree_calls_unknown || s.tree_calls.iter().any(|c| c.part.is_some() || c.no) {
            return None;
        }
        Some(s.tree_calls.iter().map(|c: &TreeCall| (c.call, c.failed)).collect())
    }

    /// A handler error with OnQueryClosePage(Cancel) answering false: the page closes without OnClosePage and the
    /// handler's error is the one raised (probe cells `HandlerError_ValidateError_QueryCloseFalse`: the handler's one call,
    /// a SetValue of the field, raised the TestValidation error; `HandlerError_DirectError_QueryCloseFalse`: its one call, a
    /// SetValue, returned and the handler then raised an AL `Error` (code Dialog); `... > OnQueryClosePage:Cancel`, no
    /// OnClosePage, no OnPreReport). Any other step before the error (an OK before it, a read, a second call) is not
    /// measured. `false`: not the measured shape.
    pub(super) fn handler_error_veto(&self, st: &St, err: &AlError) -> bool {
        let write = TestCall::Write(0);
        let steps = Self::handler_steps(st);
        let measured = match (steps.as_deref(), err.code.as_str()) {
            (Some([(call, true)]), "TestValidation") => *call == write,
            (Some([(call, false)]), "Dialog") => *call == write,
            _ => false,
        };
        if !(measured && !st.borrow().close.vetoed() && self.request_veto_measured(st)) {
            return false;
        }
        assume(Assumption::RequestPageQueryCloseFalseHandler);
        true
    }

    /// A handler that invoked OK or Cancel, was vetoed (`veto_before`: the close action the page's OnQueryClosePage
    /// refused last) and returned: the platform's own close with Cancel is vetoed again, the page closes without
    /// OnClosePage, the report runs as after OK, and the last error is the veto's. The handler's calls are the ones the
    /// probe cells make and nothing after the veto: `HandlerError_ValidOk_QueryCloseFalse` (SetValue, OK),
    /// `HandlerError_CaughtThenOk_QueryCloseFalse` (a SetValue that raised and was caught, SetValue, OK),
    /// `HandlerError_Cancel_QueryCloseFalse` (Cancel); `... > OnQueryClosePage:Cancel > OnPreReport > OnPostReport`,
    /// `GetLastErrorText` = the veto text. A repeated OK, a SetValue after the veto or a read are not measured.
    /// `false`: the shape is not the measured one.
    pub(super) fn left_open_veto(&mut self, st: &St, veto_before: Option<&str>) -> bool {
        let vetoed_again = {
            let s = st.borrow();
            s.open && s.close.vetoed() && !s.close.error()
        };
        let write = TestCall::Write(0);
        let invoke = TestCall::Other(PageMethod::Invoke);
        let (ok, cancel) = (TestCall::Page(PageMethod::OK), TestCall::Page(PageMethod::Cancel));
        // `RP.OK().Invoke()` is two calls: the accessor of the built-in action, then its Invoke.
        let measured = match (veto_before, Self::handler_steps(st).as_deref()) {
            (Some("OK"), Some([(w, false), (a, false), (i, false)])) => [*w, *a, *i] == [write, ok, invoke],
            (Some("OK"), Some([(w1, true), (w2, false), (a, false), (i, false)])) => {
                [*w1, *w2, *a, *i] == [write, write, ok, invoke]
            }
            (Some("Cancel"), Some([(a, false), (i, false)])) => [*a, *i] == [cancel, invoke],
            _ => false,
        };
        if !(measured && vetoed_again && self.request_veto_measured(st)) {
            return false;
        }
        assume(Assumption::RequestPageQueryCloseFalseHandler);
        self.last_error = state::veto_error();
        self.mark_closed_as(st, ClosedBy::Platform);
        st.borrow_mut().result = Some("OK".into());
        true
    }
}
