//! The Preview and Print actions of a report's request page: where a handler may invoke them, and the close they ask for. The
//! CloseAction the close triggers get is `Preview` or `Print` (`al_builtins::sysenum::CLOSE_ACTION_MEMBERS`,
//! corpus:"W3 ObjId Probe"/QV_Preview_Run_PreviewAction, corpus:"W3 ObjId Probe"/QV_Preview_Run_PrintAction). What the report does
//! afterwards is `reports/preview_print.rs`. Entry points: `request_preview_print_pinned`, `close_by_built_in`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Refuses the Preview or Print action (`which`) of a request page in a shape no test measured. A processing-only report and
    /// the page `RunRequestPage` opens do not offer the two (`request_builtin_offered`): the call raises TestActionNotFound
    /// (corpus:"LT RpT Request Page"/Preview_Invoke_RunsReport, corpus:"LT RpT Request Page"/Print_Invoke_RunsReport,
    /// corpus:"W3 Order Probe"/RunRequestPage_NonProcessingOnly_ActionsOfThePage).
    pub(super) fn request_preview_print_pinned(&self, st: &St, which: &str) -> Result<(), Signal> {
        if self.save_values(st) {
            return unsupported(format!(
                "the {which} action on the request page of a report with SaveValues (not pinned)"
            ));
        }
        let measured_page = which == "Preview" && !self.report.run_modal && self.request_without_layout(st);
        let object = st.borrow().object as usize;
        if !self.request_builtin_offered(st, which) {
            // The pins open a processing-only report with `Report.Run`.
            if self.report.run_modal && !st.borrow().parameters_wanted {
                assume(Assumption::RequestPagePreviewPrint);
            }
            return Ok(());
        }
        if measured_page && !self.object_asks_at_close(object) {
            return Ok(());
        }
        let what = if self.has_source(st) {
            "a source table"
        } else if !st.borrow().parts.is_empty() || !st.borrow().hidden_parts.is_empty() {
            "parts"
        } else if ["onqueryclosepageevent", "onclosepageevent"]
            .iter()
            .any(|e| self.engine.events.is_subscribed(object, e))
        {
            "subscribers to its close events"
        } else {
            return Ok(());
        };
        unsupported(format!("the {which} action on a request page with {what} (not pinned)"))
    }

    /// Marks what the page answers to the two actions, but for the pinned page: `Report.Run` of a report without a layout and
    /// without OnQueryClosePage (corpus:"W3 ObjId Probe"/Preview_RequestPagePreviewAction,
    /// corpus:"W3 Order Probe"/Run_PrintActionOfTheRequestPage, corpus:"W3 Order Probe"/Run_NonProcessingOnly_ActionsOfThePage).
    pub(super) fn mark_preview_print(&self, st: &St) {
        let object = st.borrow().object as usize;
        if self.report.run_modal || !self.request_without_layout(st) || self.object_asks_at_close(object) {
            assume(Assumption::RequestPagePreviewPrint);
        }
    }

    /// Whether the report of the open request page renders and has no layout at all.
    pub(super) fn request_without_layout(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine.program.objects[object].report.as_ref().is_some_and(|r| {
            r.layout == ir::ReportLayout::None
                && !r.layout_file_missing
                && !r.output.iter().any(|o| o.contains("(a layout)"))
        })
    }

    /// Whether the page of `object` or an extension of it declares OnQueryClosePage.
    pub(crate) fn object_asks_at_close(&self, object: usize) -> bool {
        self.engine.program.objects[object].page.as_ref().is_some_and(|p| {
            let own = p.triggers.iter().map(|(n, _)| n);
            own.chain(p.ext_triggers.iter().map(|(n, _, _)| n))
                .any(|n| n == "onqueryclosepage")
        })
    }

    /// The close a built-in action `name` asks for. After Preview or Print an OnQueryClosePage that refuses the close, or raises,
    /// leaves the page open: how that run ends has no pin and is refused.
    pub(super) fn close_by_built_in(&mut self, st: &St, name: &str) -> Result<Value, Signal> {
        if matches!(name, "Preview" | "Print") {
            self.mark_preview_print(st);
        }
        let closed = self.close_with(st, name, true, true);
        if !matches!(name, "Preview" | "Print") || !self.object_asks_at_close(st.borrow().object as usize) {
            return closed;
        }
        match closed {
            Err(Signal::Error(_)) => unsupported(format!(
                "an error in OnQueryClosePage after the {name} action of a request page (not pinned)"
            )),
            Ok(_) if st.borrow().open => unsupported(format!(
                "an OnQueryClosePage that refuses the close after the {name} action of a request page (not pinned)"
            )),
            other => other,
        }
    }
}
