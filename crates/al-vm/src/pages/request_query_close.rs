//! The close of a request page whose OnQueryClosePage answers false, in the two shapes corpus PR 2319 measured
//! (assumption `request-page-query-close-false-handler`, runner issue 8194): a handler that raises, and a handler that
//! invokes OK or Cancel and returns. Both run only on the page `request_veto_measured` names; every other page keeps
//! the refusals of `request.rs` (`close_after_handler_error`, `close_left_open_request_page`). Entry points:
//! `handler_error_veto`, `left_open_veto`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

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

    /// A handler error with OnQueryClosePage(Cancel) answering false: the page closes without OnClosePage and the
    /// handler's error is the one raised (probe cells `HandlerError_ValidateError_QueryCloseFalse` and
    /// `HandlerError_DirectError_QueryCloseFalse`: `... > OnQueryClosePage:Cancel`, no OnClosePage, no OnPreReport). The
    /// handler invoked no OK or Cancel before: an error after a vetoed OK is not measured. `false`: not the measured shape.
    pub(super) fn handler_error_veto(&self, st: &St) -> bool {
        if st.borrow().close.vetoed() || !self.request_veto_measured(st) {
            return false;
        }
        assume(Assumption::RequestPageQueryCloseFalseHandler);
        true
    }

    /// A handler that invoked OK or Cancel, was vetoed (`vetoed_before`: the last close of the page was refused by
    /// OnQueryClosePage's false) and returned: the platform's own close with Cancel is vetoed again, the page closes without
    /// OnClosePage, the report runs as after OK, and the last error is the veto's (probe cells `HandlerError_ValidOk_QueryCloseFalse`,
    /// `HandlerError_CaughtThenOk_QueryCloseFalse`, `HandlerError_Cancel_QueryCloseFalse`: `... > OnQueryClosePage:Cancel >
    /// OnPreReport > OnPostReport`, `GetLastErrorText` = the veto text). `false`: the shape is not the measured one.
    pub(super) fn left_open_veto(&mut self, st: &St, vetoed_before: bool) -> bool {
        let vetoed_again = {
            let s = st.borrow();
            s.open && s.close.vetoed() && !s.close.error()
        };
        if !(vetoed_before && vetoed_again && self.request_veto_measured(st)) {
            return false;
        }
        assume(Assumption::RequestPageQueryCloseFalseHandler);
        self.last_error = state::veto_error();
        self.mark_closed_as(st, ClosedBy::Platform);
        st.borrow_mut().result = Some("OK".into());
        true
    }
}
