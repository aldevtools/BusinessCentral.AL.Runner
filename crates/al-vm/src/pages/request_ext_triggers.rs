//! The request page with triggers on a run-changing reportextension's request page (`ir::Report::request_page_ext_triggers`,
//! al-sema `lower/ext_request_page.rs`). The triggers run as ordinary code on the extension's instance. The corpus measured
//! the static Report.Run, Report.RunModal and Report.RunRequestPage of the report id
//! (corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals, corpus:"W3 RpExt Probe"/Run_ExtensionControls_ReachTheVariablesAndTheRunIsUnchanged, corpus:"W3 RpExt Probe"/SetAllHandler, corpus:"W3 RpExt Probe"/Run_Cancel_OnlyTheRequestPageTriggersRun, corpus:"W3 RpExt Probe"/CancelHandler, corpus:"W3 RpExt Probe"/RunRequestPage_ParametersText_ListsExtensionControls, corpus:"W3 RpExt Probe"/RunRequestPage_SeededWithExtensionControlValues, corpus:"W3 RpExt Probe"/ReadHandler)
//! and RunModal on a report variable after a procedure of the extension (corpus:"LT OR RpExt Own Record"/RunModal_ExtProcedureBeforeRun_ReachesTriggers),
//! with no error raised while the page was open. Run and RunRequestPage on a report variable, an error raised while the page is
//! open, and the platform's close of a page the handler left open or raised on run under assumption
//! `rpext-request-page-steps`, marked here. The same entry covers close errors and the AssistEdit rerun of a report without
//! page extensions (corpus PR 2966). Entry points: `request_ext_triggers_call` (the variable Run in reports.rs,
//! `RunRequestPage`), `request_ext_triggers_open` (`run_request_page`), `platform_closes_ext_triggers` (`request.rs`).

use super::request::RequestClosed;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// An error an AL `Error` raised (code Dialog). The corpus measured the request page's close errors with `Error` alone, so an
/// error with another code, of a close trigger or of the handler, is not served (corpus PR 2966 `*QueryCloseError*`,
/// `*OnClosePageError*`, `*HandlerRaises`).
pub(super) fn raised_by_error(code: &str) -> bool {
    code == "Dialog"
}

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
    /// `request_ext_triggers` marks whose report declares none, on the versions that never run it
    /// (`al_version::request_page_extension_current_record`; corpus PR 2966 `AssistEdit_*`), under the assumption.
    pub(super) fn request_ext_trigger_runs(&self, st: &St, name: &str) -> bool {
        if name != "onaftergetcurrrecord" || !self.request_ext_triggers(st.borrow().object as usize) {
            return true;
        }
        if self.declares(st, name) {
            assume(Assumption::RpextRequestPageSteps);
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

    /// The value control `idx` holds before its triggers run, on a page `request_ext_triggers` marks; `None` on every other page.
    pub(super) fn request_ext_held_value(&mut self, st: &St, idx: usize) -> Result<Option<Value>, Signal> {
        if !self.request_ext_triggers(st.borrow().object as usize) {
            return Ok(None);
        }
        self.control_value(st, idx).map(Some)
    }

    /// Refuses the SetValue on control `idx` whose triggers left another value than `held` (`request_ext_held_value`) in it: BC
    /// runs OnValidate and the extensions' OnAfterValidate a second time there (al-runner issue 11532), the runner once.
    pub(super) fn refuse_request_ext_rewrite(
        &mut self,
        st: &St,
        idx: usize,
        held: Option<&Value>,
    ) -> Result<(), Signal> {
        match held {
            Some(held) if !crate::hostvalues::same_value(held, &self.control_value(st, idx)?) => unsupported(
                "an OnValidate that leaves another value in its own control, on the request page of a report whose \
                 reportextension declares triggers there (Business Central runs OnValidate twice; al-runner issue 11532)",
            ),
            _ => Ok(()),
        }
    }

    /// What showing the error of OnQueryClosePage as a message gave (`shown`) at the handler's OK or Cancel: the message no
    /// MessageHandler took leaves the handler with the code TestWrapped:MissingUIHandler (corpus PR 2391 `N1_Err_*ErrorQuery*`,
    /// `N2_Err_*ErrorQuery*`, XApp_ExtA_ErrorQuery_OK), under the assumption. Another page keeps the code of `ui_message`.
    pub(super) fn request_ext_query_error_shown(&self, st: &St, shown: Result<(), Signal>) -> Result<(), Signal> {
        match shown {
            Err(Signal::Error(mut e))
                if e.code == "MissingUIHandler"
                    && self.is_request_page(st)
                    && self.request_ext_triggers(st.borrow().object as usize) =>
            {
                assume(Assumption::RpextRequestPageSteps);
                e.code = super::actions::action_error_code(&e.code, &e.message);
                Err(Signal::Error(e))
            }
            other => other,
        }
    }

    /// Whether the pins hold an error of a close trigger on request page `st` (corpus PR 2966 `NoExt_*`, `Ext*`): a page
    /// `request_ext_triggers` marks, or one without page extensions and SaveValues of a report run by Report.Run or RunModal
    /// with the id alone, by Run or RunModal on a report variable, or by RunRequestPage.
    pub(super) fn request_close_error_measured(&self, st: &St) -> bool {
        self.request_ext_triggers(st.borrow().object as usize)
            || (page_of(&self.engine(), st).extensions.is_empty()
                && !self.save_values(st)
                && (self.report.run_bare
                    || self.report.run_by_variable
                    || self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::RequestOnly)))
    }

    /// The platform's close of a page the handler left open, or closed with an OK or Cancel that OnQueryClosePage failed, where
    /// OnQueryClosePage raises an `Error` (code Dialog) once more: the message was shown, the page closes without OnClosePage and
    /// the report runs as after OK, also after Cancel (corpus PR 2966 `*QueryCloseError*` without HandlerRaises), under the
    /// assumption. `false`: no such close, not measured, or RunRequestPage: there BC runs the report too (corpus PR 2966
    /// `ExtQuery_ExtQueryCloseError_RunRequestPage_Ok`), which is not implemented.
    pub(super) fn left_open_query_error(&mut self, st: &St) -> bool {
        let raised = {
            let s = st.borrow();
            s.open && s.close.failed_query_code().is_some_and(raised_by_error) && !s.close.vetoed()
        };
        // A page with a source table: every start form runs the report, RunRequestPage too (`request_source_table.rs`).
        let source = self.has_source(st);
        let measured = if source {
            self.source_page_veto_measured(st)
        } else {
            self.request_close_error_measured(st)
                && self.report.report_preview_pinned.last() != Some(&crate::state::ReportStart::RequestOnly)
                && self.handler_calls_measured(st)
        };
        if !(raised && measured) {
            return false;
        }
        assume(if source {
            Assumption::RequestPageSourceTable
        } else {
            Assumption::RpextRequestPageSteps
        });
        self.mark_closed_as(st, ClosedBy::Platform);
        st.borrow_mut().result = Some("OK".into());
        true
    }

    /// The error an AL `Error` (code Dialog) of OnClosePage leaves when the handler's OK or Cancel, or the platform after the
    /// handler returned, closes request page `st`: the page is closed, the close triggers after the failing one do not run, and
    /// `closing_error` is raised (corpus:"LT CH Report Leads"/CloseError_RunModal_Ok, corpus:"LT CH Report Leads"/CloseError_RunModal_Cancel,
    /// corpus:"LT CH Report Leads"/CloseError_Run_Ok: those three forms are clean). Every other case
    /// `request_close_error_measured` holds is a step of the assumption (corpus PR 2966 `*OnClosePageError*`). `None`: no such
    /// error.
    pub(super) fn request_close_page_error(
        &mut self,
        st: &St,
        r: &Result<Option<Value>, Signal>,
        by_action: Option<&str>,
    ) -> Option<Signal> {
        let Err(Signal::Error(e)) = r else {
            return None;
        };
        if !raised_by_error(&e.code)
            || !self.is_request_page(st)
            || self.has_source(st)
            || !st.borrow().parts.is_empty()
        {
            return None;
        }
        let ext_triggers = self.request_ext_triggers(st.borrow().object as usize);
        // A left-open page closes with Cancel.
        let at_close = matches!(by_action, Some("OK" | "Cancel"));
        let pinned = !ext_triggers
            && at_close
            && !st.borrow().close.left_open()
            && self.report.run_bare
            && !self.save_values(st)
            && page_of(&self.engine(), st).extensions.is_empty();
        if !pinned {
            if !(ext_triggers || at_close && self.request_close_error_measured(st)) {
                return None;
            }
            assume(Assumption::RpextRequestPageSteps);
        }
        self.mark_closed(st);
        Some(super::relation_lookup_close::closing_error(&e.message))
    }

    /// A TestRequestPage AssistEdit runs OnAfterGetCurrRecord once more after the trigger, the report's and then the extensions';
    /// Lookup, DrillDown and SetValue do not (corpus PR 2391 N1_Kind_AssistEdit, N1_Kind_Lookup_AnswersTrue,
    /// N1_Kind_DrillDown; corpus PR 2966 `AssistEdit_*`, also without an extension). With a source table the page's refresh
    /// after AssistEdit runs it (`actions.rs`); al-sema refuses such a page where the extension alone declares the trigger.
    /// The report's trigger also reruns under an extension without request page triggers (`ir::Report::request_page_ext_silent`;
    /// assumption entry (10)).
    pub(super) fn request_ext_assist_edit_done(&mut self, st: &St, method: PageMethod) -> Result<(), Signal> {
        if method != PageMethod::AssistEdit || !self.is_request_page(st) || self.has_source(st) {
            return Ok(());
        }
        // A page without the trigger runs nothing and stays a clean pass.
        let object = st.borrow().object as usize;
        let silent = self.engine.program.objects[object]
            .report
            .as_ref()
            .is_some_and(|r| r.request_page_ext_silent);
        if self.request_ext_triggers(object) || (silent && self.declares(st, "onaftergetcurrrecord")) {
            assume(Assumption::RpextRequestPageSteps);
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
        }
        Ok(())
    }
}
