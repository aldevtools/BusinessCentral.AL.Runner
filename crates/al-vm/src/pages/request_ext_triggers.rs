//! The request page that al-sema `lower/ext_request_triggers.rs` admits with triggers on the request pages of run-changing
//! reportextensions (`ir::Report::request_page_ext_triggers`). The corpus measured it for extensions that had no state before
//! the run: the static Report.Run, Report.RunModal and Report.RunRequestPage of the report id
//! (corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals, corpus:"W3 RpExt Probe"/Run_ExtensionControls_ReachTheVariablesAndTheRunIsUnchanged, corpus:"W3 RpExt Probe"/SetAllHandler, corpus:"W3 RpExt Probe"/Run_Cancel_OnlyTheRequestPageTriggersRun, corpus:"W3 RpExt Probe"/CancelHandler, corpus:"W3 RpExt Probe"/RunRequestPage_ParametersText_ListsExtensionControls, corpus:"W3 RpExt Probe"/RunRequestPage_SeededWithExtensionControlValues, corpus:"W3 RpExt Probe"/ReadHandler), with no error raised while the page was
//! open. A call on a report variable (whose extensions may hold state from a procedure of theirs called before, or from an
//! earlier run) and an error raised while the page is open are refused here. Entry points: `request_ext_triggers_call` (the
//! variable Run and RunModal in reports.rs, `RunRequestPage`), `request_ext_triggers_open` (`run_request_page`).
//! The shared trace's `Add` that the triggers may call writes its table only when `AlsoToTable` is true, a state no test
//! measured (al-sema `ext_request_triggers::shared_trace_add`): a write to `ir::Report::request_page_trace_tables` while the
//! page is open is refused after the page closes. A write to any other table is not counted: the handler may write.

use super::request::RequestClosed;
use super::*;

impl Session {
    /// Whether report `object`'s request page is the one `ir::Report::request_page_ext_triggers` marks.
    pub(super) fn request_ext_triggers(&self, object: usize) -> bool {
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

    /// A call of report `object`: refused when it is a call on a report variable that opens the page (`variable_page`: it shows
    /// the page and OnInitReport did not quit), whose extensions may hold state from an earlier call of a procedure of theirs
    /// or an earlier run.
    pub(crate) fn request_ext_triggers_call(&self, object: usize, variable_page: bool) -> Result<(), Signal> {
        if self.request_ext_triggers(object) && variable_page {
            return self.refuse_ext_triggers(object, "a call on a report variable");
        }
        Ok(())
    }

    /// Opens report `object`'s request page through `open`, marks the assumptions its triggers rest on, and refuses an error raised while it is open (its triggers, the
    /// procedures they call, the handler).
    pub(super) fn request_ext_triggers_open(
        &mut self,
        object: usize,
        open: impl FnOnce(&mut Self) -> Result<(RequestClosed, Option<String>), Signal>,
    ) -> Result<(RequestClosed, Option<String>), Signal> {
        let marked = self.request_ext_triggers(object);
        if let Some(r) = &self.engine.program.objects[object].report {
            r.request_page_assumes
                .iter()
                .for_each(|a| al_builtins::assumptions::assume(*a));
        }
        let traces: Vec<u32> = self.engine.program.objects[object]
            .report
            .as_ref()
            .map(|r| r.request_page_trace_tables.clone())
            .unwrap_or_default();
        let written = self.tx.write_counts.of_tables(&traces);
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
