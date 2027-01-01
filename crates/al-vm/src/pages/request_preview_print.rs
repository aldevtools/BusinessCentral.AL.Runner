//! The Preview and Print actions of a report's request page: where a handler may invoke them, and the close they ask for. The
//! CloseAction the close triggers get is `Preview` or `Print` (`al_builtins::sysenum::CLOSE_ACTION_MEMBERS`,
//! corpus:"W3 ObjId Probe"/QV_Preview_Run_PreviewAction, corpus:"W3 ObjId Probe"/QV_Preview_Run_PrintAction). What the report does
//! afterwards is `reports/preview_print.rs`. Entry points: `request_preview_print_pinned`, `close_by_built_in`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Refuses the Preview or Print action (`which`) of a request page in a shape no test measured. The lookup of the action and
    /// its `Invoke` (`invoking`) both ask.
    ///
    /// - A processing-only report and the page `RunRequestPage` opens do not offer the two (`request_builtin_offered`): the call
    ///   raises TestActionNotFound (corpus:"LT RpT Request Page"/Preview_Invoke_RunsReport, corpus:"LT RpT Request Page"/Print_Invoke_RunsReport,
    ///   corpus:"W3 Order Probe"/RunRequestPage_NonProcessingOnly_ActionsOfThePage).
    /// - With an Excel rendering default both fail as the run does, started by `Run` and `RunModal` (corpus pull request 3053,
    ///   codeunit 98355), on a page without OnQueryClosePage.
    pub(super) fn request_preview_print_pinned(&self, st: &St, which: &str, invoking: bool) -> Result<(), Signal> {
        let object = st.borrow().object as usize;
        let report = self.engine.program.objects[object].report.as_ref();
        let processing_only = report.is_some_and(|r| r.processing_only);
        let asks = self.object_asks_at_close(object);
        let refuse = |what: &str| unsupported(format!("the {which} action on {what} (not pinned)"));
        if self.save_values(st) {
            return refuse("the request page of a report with SaveValues");
        }
        if st.borrow().parameters_wanted {
            if processing_only || asks {
                return refuse("the page RunRequestPage opens");
            }
            if which == "Preview" {
                assume(Assumption::ReportExtensionLayoutProperties);
            }
            return Ok(());
        }
        if processing_only {
            // The pins open a page without OnQueryClosePage with `Report.Run`.
            if self.report.run_modal || asks {
                assume(Assumption::RequestPagePreviewPrint);
            }
            return Ok(());
        }
        if report.is_some_and(|r| r.excel_rendering_default()) {
            return if asks {
                refuse("a request page with OnQueryClosePage and an Excel layout")
            } else {
                Ok(())
            };
        }
        let without_layout = which == "Preview" && !self.report.run_modal && self.request_without_layout(st);
        if !asks && (without_layout || !invoking && !self.new_lookup(st, which)) {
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
        refuse(&format!("a request page with {what}"))
    }

    /// Whether a handler reaches the action `which` of a report that renders only under the assumption: on a page with
    /// OnQueryClosePage, and in a `RunModal` but for a Preview with a measured `Visible` and an Excel rendering default.
    pub(super) fn new_lookup(&self, st: &St, which: &str) -> bool {
        let object = st.borrow().object as usize;
        let Some(report) = self.engine.program.objects[object].report.as_ref() else {
            return false;
        };
        if report.processing_only || report.excel_rendering_default() {
            return false;
        }
        self.object_asks_at_close(object)
            || self.report.run_modal && (which != "Preview" || self.preview_cell(report).is_none())
    }

    /// `Visible` and `Enabled` (`enabled`) of an action only the assumption reaches ([`Session::new_lookup`]). Measured is
    /// `Visible` where the layout of the report gives Preview one, and `Enabled` under `Report.Run` (codeunit "RPT ReqPreview Tests"
    /// `Preview_VisibleAndEnabled`, `Preview_VisibleAndEnabled_Rdlc`).
    pub(super) fn mark_new_lookup(&self, st: &St, which: &str, enabled: bool) -> Result<(), Signal> {
        if !self.is_request_page(st) || !matches!(which, "Preview" | "Print") || !self.new_lookup(st, which) {
            return Ok(());
        }
        let object = st.borrow().object as usize;
        let report = self.engine.program.objects[object].report.as_ref();
        if report.and_then(|r| self.preview_cell(r)).is_none() || enabled && self.report.run_modal {
            return unsupported(format!(
                "Visible or Enabled of the {which} action on a request page with OnQueryClosePage or under RunModal (not pinned)"
            ));
        }
        assume(Assumption::RequestPagePreviewPrint);
        Ok(())
    }

    /// Marks the close by one of the two actions, but for what main answers without the assumption: `Report.Run` of a report
    /// without a layout and without OnQueryClosePage (corpus:"W3 ObjId Probe"/Preview_RequestPagePreviewAction,
    /// corpus:"W3 Order Probe"/Run_PrintActionOfTheRequestPage), and an Excel rendering default.
    fn mark_preview_print(&self, st: &St) {
        let object = st.borrow().object as usize;
        let report = self.engine.program.objects[object].report.as_ref();
        if report.is_some_and(|r| r.excel_rendering_default()) {
            return;
        }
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
