//! The request page with triggers on a run-changing reportextension's request page (`ir::Report::request_page_ext_triggers`,
//! al-sema `lower/ext_request_page.rs`). The triggers run as ordinary code on the extension's instance. The corpus measured
//! the static Report.Run, Report.RunModal and Report.RunRequestPage of the report id
//! (corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals, corpus:"W3 RpExt Probe"/Run_ExtensionControls_ReachTheVariablesAndTheRunIsUnchanged, corpus:"W3 RpExt Probe"/SetAllHandler, corpus:"W3 RpExt Probe"/Run_Cancel_OnlyTheRequestPageTriggersRun, corpus:"W3 RpExt Probe"/CancelHandler, corpus:"W3 RpExt Probe"/RunRequestPage_ParametersText_ListsExtensionControls, corpus:"W3 RpExt Probe"/RunRequestPage_SeededWithExtensionControlValues, corpus:"W3 RpExt Probe"/ReadHandler)
//! and RunModal on a report variable after a procedure of the extension (corpus:"LT OR RpExt Own Record"/RunModal_ExtProcedureBeforeRun_ReachesTriggers),
//! with no error raised while the page was open. Run and RunRequestPage on a report variable and an error raised while the
//! page is open are refused here (steps 12 and 7 of al-runner issue 10580, not measured at this pin). Entry points:
//! `request_ext_triggers_call` (the variable Run in reports.rs, `RunRequestPage`), `request_ext_triggers_open` (`run_request_page`).

use super::request::RequestClosed;
use super::*;

impl Session {
    /// Whether report `object`'s request page is the one `ir::Report::request_page_ext_triggers` marks.
    pub(crate) fn request_ext_triggers(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .report
            .as_ref()
            .is_some_and(|r| r.request_page_ext_triggers)
    }

    fn refuse_ext_triggers<T>(&self, object: usize, what: &str) -> Result<T, Signal> {
        let name = &self.engine.program.objects[object].name;
        unsupported(format!(
            "{what} on the request page of report \"{name}\" with triggers on a run-changing reportextension's request page (not pinned)"
        ))
    }

    /// A call of report `object`: refused when it is Run or RunRequestPage on a report variable that opens the page
    /// (`variable_page`: it shows the page and OnInitReport did not quit), whose extensions may hold state from an earlier call
    /// of a procedure of theirs or an earlier run. RunModal on a variable is the measured cell 11.
    pub(crate) fn request_ext_triggers_call(&self, object: usize, variable_page: bool) -> Result<(), Signal> {
        if self.request_ext_triggers(object) && variable_page {
            return self.refuse_ext_triggers(object, "Run or RunRequestPage on a report variable");
        }
        Ok(())
    }

    /// A run of report `object` that reaches the triggers on its request page: marks the assumptions they rest on (the order,
    /// and `rpext-request-page-steps` when the extensions are of another app than the report). The call forms are
    /// measured for a base in the extension's app; the boundary "base in another app" is cell 19 of corpus PR 1960.
    pub(crate) fn request_ext_triggers_reached(&self, object: usize) {
        if let Some(r) = &self.engine.program.objects[object].report {
            r.request_page_assumes
                .iter()
                .for_each(|a| al_builtins::assumptions::assume(*a));
        }
    }

    /// Opens report `object`'s request page through `open`, marks the assumptions its triggers rest on, and refuses an error raised while it is open (its triggers, the
    /// procedures they call, the handler).
    pub(super) fn request_ext_triggers_open(
        &mut self,
        object: usize,
        open: impl FnOnce(&mut Self) -> Result<(RequestClosed, Option<String>), Signal>,
    ) -> Result<(RequestClosed, Option<String>), Signal> {
        let marked = self.request_ext_triggers(object);
        self.request_ext_triggers_reached(object);
        match open(self) {
            Err(Signal::Error(_)) if marked => {
                self.refuse_ext_triggers(object, "an error raised while the page is open")
            }
            Ok(_) if self.tx.write_counts.of_tables(&traces) != written => {
                self.refuse_ext_triggers(object, "a write to the shared trace's table while the page is open")
            }
            other => other,
        }
    }
}
