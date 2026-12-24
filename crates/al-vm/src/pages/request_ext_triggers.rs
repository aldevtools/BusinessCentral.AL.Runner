//! The request page with triggers on a run-changing reportextension's request page (`ir::Report::request_page_ext_triggers`,
//! al-sema `lower/ext_request_page.rs`). The triggers run as ordinary code on the extension's instance. The corpus measured
//! the static Report.Run, Report.RunModal and Report.RunRequestPage of the report id
//! (corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals, corpus:"W3 RpExt Probe"/Run_ExtensionControls_ReachTheVariablesAndTheRunIsUnchanged, corpus:"W3 RpExt Probe"/SetAllHandler, corpus:"W3 RpExt Probe"/Run_Cancel_OnlyTheRequestPageTriggersRun, corpus:"W3 RpExt Probe"/CancelHandler, corpus:"W3 RpExt Probe"/RunRequestPage_ParametersText_ListsExtensionControls, corpus:"W3 RpExt Probe"/RunRequestPage_SeededWithExtensionControlValues, corpus:"W3 RpExt Probe"/ReadHandler)
//! and RunModal on a report variable after a procedure of the extension (corpus:"LT OR RpExt Own Record"/RunModal_ExtProcedureBeforeRun_ReachesTriggers),
//! with no error raised while the page was open. Run and RunRequestPage on a report variable, an error raised while the page is
//! open, and the platform's close of a page the handler left open or raised on run under assumption
//! `rpext-request-page-steps`, marked here. Entry points: `request_ext_triggers_call` (the variable Run in reports.rs,
//! `RunRequestPage`), `request_ext_triggers_open` (`run_request_page`), `platform_closes_ext_triggers` (`request.rs`).

use super::request::RequestClosed;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether report `object`'s request page is the one `ir::Report::request_page_ext_triggers` marks.
    pub(crate) fn request_ext_triggers(&self, object: usize) -> bool {
        self.engine.program.objects[object]
            .report
            .as_ref()
            .is_some_and(|r| r.request_page_ext_triggers)
    }

    /// A call of report `object` that opens its request page: Run or RunRequestPage on a report variable (`variable_page`), whose
    /// extensions may hold what a procedure of theirs set before, is a step of the assumption (corpus PR 1960 cells 17 and 18;
    /// corpus PR 2391 `Transfer_*`). RunModal on a variable is pinned.
    pub(crate) fn request_ext_triggers_call(&self, object: usize, variable_page: bool) {
        if variable_page && self.request_ext_triggers(object) {
            assume(Assumption::RpextRequestPageSteps);
        }
    }

    /// Whether page trigger `name` of an extension of page `st` runs: `false` only for the OnAfterGetCurrRecord of a page
    /// `request_ext_triggers` marks, without a source table, on the versions that never run it
    /// (`al_version::request_page_extension_current_record`), under the assumption.
    pub(super) fn request_ext_trigger_runs(&self, st: &St, name: &str) -> bool {
        if name != "onaftergetcurrrecord"
            || self.has_source(st)
            || !self.request_ext_triggers(st.borrow().object as usize)
        {
            return true;
        }
        assume(Assumption::RpextRequestPageSteps);
        let target = self.engine.target.as_ref();
        al_builtins::assumptions::inherited_in(target, al_version::request_page_extension_current_record(target))
    }

    /// Whether the platform's close with Cancel of the page `st` (its handler left it open, or raised) may run the
    /// OnQueryClosePage and OnClosePage an extension declares: only those of a page `request_ext_triggers` marks (corpus PR 2391
    /// `N1_End_*`, `N2_End_*`), under the assumption.
    pub(super) fn platform_closes_ext_triggers(&self, st: &St) -> bool {
        let served = self.request_ext_triggers(st.borrow().object as usize);
        if served {
            assume(Assumption::RpextRequestPageSteps);
        }
        served
    }

    /// A run of report `object` that reaches the triggers on its request page: marks the assumptions they rest on (the order,
    /// and `rpext-request-page-steps` when the extensions are of another app than the report). The call forms are
    /// measured for a base in the extension's app; the boundary "base in another app" is cell 19 of corpus PR 1960.
    pub(crate) fn request_ext_triggers_reached(&self, object: usize) {
        if let Some(r) = &self.engine.program.objects[object].report {
            r.request_page_assumes.iter().for_each(|a| assume(*a));
        }
    }

    /// Opens report `object`'s request page through `open` and marks the assumptions its triggers rest on; an error raised while
    /// it is open (its triggers, the procedures they call, the handler) is a step of its own (corpus PR 2391 `N1_Err_*`, `N2_Err_*`).
    pub(super) fn request_ext_triggers_open(
        &mut self,
        object: usize,
        open: impl FnOnce(&mut Self) -> Result<(RequestClosed, Option<String>), Signal>,
    ) -> Result<(RequestClosed, Option<String>), Signal> {
        self.request_ext_triggers_reached(object);
        let closed = open(self);
        if matches!(closed, Err(Signal::Error(_))) && self.request_ext_triggers(object) {
            assume(Assumption::RpextRequestPageSteps);
        }
        closed
    }
}
