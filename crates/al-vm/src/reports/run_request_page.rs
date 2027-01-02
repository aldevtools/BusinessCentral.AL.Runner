//! `Rep.RunRequestPage` and `Report.RunRequestPage`: OnInitReport first (a quit there is `quit_in_init.rs`), then the request
//! page alone (`report_request_only`), whose OK answers the parameters.

use super::*;
use crate::state::RequestPagePhase;

impl Session {
    /// `Rep.RunRequestPage` (`REPORT_RUNREQUESTPAGE_1`) and `Report.RunRequestPage` (`REPORT_RUNREQUESTPAGE_2`).
    pub(super) fn report_run_request_page(
        &mut self,
        id: al_ir::BuiltinId,
        receiver: Option<Value>,
        args: &[Value],
    ) -> Result<Value, Signal> {
        // Counted before any AL code the call runs (SubstituteReport, SetupPrinters, OnInitReport, the request page).
        self.request_page_call_starts();
        let mut printers_error = None;
        let (inst, schema, seed, pinned_call) = if id == ids::REPORT_RUNREQUESTPAGE_1 {
            let (inst, quit) = self.report_instance(receiver, InitQuit::Stops)?;
            if quit {
                return self.request_page_after_quit(&self.report_schema(&inst)?, false, args);
            }
            if self.report_started_before(&inst, Started::RequestPage) {
                return Err(running::already_run());
            }
            let schema = self.report_schema(&inst)?;
            (inst, schema, args.first(), false)
        } else {
            // The static form raises SubstituteReport with RunMode ParametersOnly first, once, with an empty
            // RequestPageXml also when old parameters are given (corpus:"LT V Platform Event Tests"/RunRequestPage_RaisedEvents, corpus:"LT V Platform Event Tests"/PW_RaisedEvents_RequestPage:
            // `SubstituteReport(69860,ParametersOnly,in=-1)`; corpus:"LT Y14 Rep Tests"/RunRequestPage_Swap_After_HandlerB, corpus:"LT Y14 Rep Tests"/RunRequestPage_Old_Swap_HandlerA).
            // A subscriber that sets another report swaps it: that report's request page opens, its handler runs and
            // the parameters are that report's (Y14ReportSubstitute.al:225 platform event, :261 OnAfterSubstituteReport,
            // :447 with old parameters; corpus master).
            let number = self.substitute_static(args.first(), 1, "")?;
            // SetupPrinters follows, once, with an empty Printers (corpus:"LT V Platform Event Tests"/RunRequestPage_RaisedEvents
            // RunRequestPage_RaisedEvents `SubstituteReport(69860,ParametersOnly,in=-1);SetupPrinters(in=0);`, corpus:"LT V Platform Event Tests"/PW_RaisedEvents_RequestPage).
            // In the shape corpus pull request 1687 measures, an error of a subscriber does not stop the call: the request
            // page still opens and its handler runs, and the error comes out when the page closes (`request_page_closed`).
            // In any other shape the error comes out at once, as before (`printers_error_held`).
            let raised = match self.raise_setup_printers() {
                Ok(false) => None,
                Ok(true) => {
                    return unsupported(
                        "a SetupPrinters subscriber added a printer (what a request page does with it is not pinned)",
                    );
                }
                Err(Signal::Error(e)) => Some(e),
                Err(other) => return Err(other),
            };
            // With a subscriber's error pending, an error of the lookup is not reached: the subscriber's comes out.
            let (inst, schema) = match self.report_by_number(id, number.as_ref().or(args.first())) {
                Ok(found) => found,
                Err(e) => return Err(raised.map_or(e, Signal::Error)),
            };
            if let Some(e) = raised {
                printers_error = Some(self.printers_error_held(e, args.len() == 1 && number.is_none(), &schema)?);
            }
            // OnInitReport runs first, so the views the data items get next are what the handler sees
            // (corpus:"W3 Order Probe"/RunRequestPage_OrderOfReportAndRequestPageTriggers, RunRequestPage_OrderOfReportAndRequestPageTriggers: `view=[1..3]`).
            if self.report_init(&inst)? {
                return self.request_page_after_quit(&schema, true, args);
            }
            (inst, schema, args.get(1), args.len() == 1 && number.is_none())
        };
        self.request_ok_only_call(schema.object, pinned_call)?;
        self.request_ext_triggers_call(schema.object, id == ids::REPORT_RUNREQUESTPAGE_1);
        // Only the empty string and the text this runtime produced are understood; how BC
        // loads a parameters string into the page is pinned only by its result
        // (reports/TestReportInstanceRunReqPage.al:SeededWithParameters_StillRunsTheHandler).
        let seed = match seed {
            Some(Value::Text(s)) if !s.is_empty() => Some(s.clone()),
            None | Some(Value::Text(_)) => None,
            Some(other) => return unsupported(format!("{id} seeded with {}", other.describe())),
        };
        // RunRequestPage always shows the page, so it always enters a transaction world
        // (corpus:"Test TxModel Report Exec"/TxReportExec_Test02_RunRequestPageWithPendingWriteIsRefused, corpus:"Test TxModel Report Exec"/TxReportExec_Test03_StaticRunRequestPageWithPendingWriteIsRefused, Test02 and Test03).
        let enters = self.report_enter_world(&schema, true, super::ReportCall::RequestPage)?;
        let call = PageCall {
            seed,
            form: match id {
                ids::REPORT_RUNREQUESTPAGE_1 => PageForm::Variable,
                _ if pinned_call => PageForm::StaticPlain,
                _ => PageForm::Static,
            },
            printers_error,
        };
        self.runner_log_other_step(crate::storage_checkpoint::NotKept::ReportPage);
        self.report_in_world(enters, |s| s.report_request_only(&inst, &schema, call, enters))
            .map(|s| Value::Text(s.into()))
    }

    /// Shows the request page of a Run or RunModal and says how it closed.
    pub(super) fn show_request_page(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        run: &Run,
    ) -> Result<RequestClosed, Signal> {
        self.hide_procedure_filters(run)?;
        let ext: Vec<(usize, Inst)> = run.exts.iter().map(|(i, e)| (*e, i.clone())).collect();
        let outer = self.request_page_phase(RequestPagePhase::Page);
        let closed = self.run_request_page(inst, schema.object, None, ext, false);
        self.request_page_phase(outer);
        let closed = closed?.0;
        if closed == RequestClosed::Ok {
            self.commit_snapshot_page()?;
        }
        Ok(closed)
    }

    /// `RunRequestPage`: the request page and nothing else. A cancelled page returns no parameters
    /// (corpus:"Test Report RunRequestPage"/TestReport_RunRequestPage_CancelledHandlerReturnsNoParameters);
    /// confirming it is not a run, so a `SaveValues` page does not remember what was confirmed
    /// (corpus:"Rpt RequestPage SaveValues"/SourceReport_SaveValues_RunRequestPageReturnsTheValueWithoutSavingIt).
    fn report_request_only(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        mut call: PageCall,
        enters: bool,
    ) -> Result<String, Signal> {
        // A [ReportHandler] answers RunRequestPage as well, and the parameters are empty
        // (corpus:"LT AE Report Handler"/RunRequestPage_WithReportHandler).
        if self.request_page_only_starts(inst, schema, &call)? {
            return Ok(String::new());
        }
        self.parameters_page_starts(inst, matches!(call.form, PageForm::Variable));
        let how = (call.seed.as_deref()).map_or(ItemStart::Unpinned(""), ItemStart::PageParameters);
        let run = self.report_prepare(inst, schema, false, how)?;
        let before = self.pages.saved_values.get(&(schema.object as u32)).cloned();
        let ext: Vec<(usize, Inst)> = run.exts.iter().map(|(i, e)| (*e, i.clone())).collect();
        self.report
            .report_preview_pinned
            .push(crate::state::ReportStart::RequestOnly);
        let closed = self.request_page_in_region(schema, |s| {
            s.request_page_turned_on(inst, schema, |s| {
                s.run_request_page(inst, schema.object, call.seed.as_deref(), ext, true)
            })
        });
        self.report.report_preview_pinned.pop();
        match before {
            Some(v) => {
                self.pages.saved_values.insert(schema.object as u32, v);
            }
            None => {
                self.pages.saved_values.remove(&(schema.object as u32));
            }
        }
        let closed = self.request_page_closed(inst, schema, closed, &mut call)?;
        self.report_mark_started(inst, Started::RequestPage);
        match closed {
            (RequestClosed::Cancel, _) => Ok(String::new()),
            (RequestClosed::Ok, parameters) => Ok(parameters.expect("parameters were asked for")),
            (RequestClosed::Vetoed, _) => {
                self.refuse_given_view_unmeasured(inst, call.seed.as_deref())?;
                self.report_run_vetoed(&run, schema, enters)
            }
            (RequestClosed::SavedAsXml, _) => {
                unsupported("SaveAsXml in the request page of a RunRequestPage (not pinned)")
            }
            // This page has no Preview action and `request_preview_print_pinned` refuses Print: neither closes it.
            (RequestClosed::Preview | RequestClosed::Print, _) => {
                unsupported("Preview or Print in the request page of a RunRequestPage (not pinned)")
            }
        }
    }
}

impl Session {
    /// The request page refused to close: the report runs inside RunRequestPage as one Run of the instance
    /// (corpus-pr3194:"QCL Ext Tests"/Params_Leave, corpus-pr3194:"QCL Run Tests"/Base_Params_Leave). The parameters are the
    /// views its data items have after that run (corpus-pr3194:"QCL Run Tests"/View_Group0_PostReport); CurrReport.Quit leaves
    /// none (corpus-pr3194:"QCL Run Tests"/Quit_Params_Leave, corpus-pr3194:"QCL Run Tests"/QuitPre_Params_Leave). Unlike after
    /// a Run, a report variable is not cleared (corpus-pr3194:"QCL Run Tests"/Base_VarParams_Leave).
    fn report_run_vetoed(&mut self, run: &Run, schema: &Schema, enters: bool) -> Result<String, Signal> {
        // The start gate of a Run (`report_run_unshown`): a report that declares InherentPermissions or InherentEntitlements
        // is decided here; any other report the lookup checked when the call began.
        self.report_start_gate(&run.base, schema, super::permission_gates::StartKind::Run, false)?;
        let ran = self.report_in_setup(&run.base, schema, Entry::Vetoed, true, enters, |s, _| {
            s.report_after_page(run, schema)
        })?;
        if !ran {
            return Ok(String::new());
        }
        self.parameters_after_run(run)
    }
}

/// How a `RunRequestPage` was called, for the SaveAs trigger-error gate (`save_trigger_error.rs`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum PageForm {
    /// `Rep.RunRequestPage` on a report variable.
    Variable,
    /// `Report.RunRequestPage(Id)`: no parameters, and no SubstituteReport subscriber swapped the report.
    StaticPlain,
    /// Any other static call.
    Static,
}

/// One `RunRequestPage` call, from `report_run_request_page` to its page's close.
pub(crate) struct PageCall {
    /// The parameters the page is seeded with (none for an empty string).
    pub(crate) seed: Option<al_builtins::text::Txt>,
    pub(crate) form: PageForm,
    /// The error a SetupPrinters subscriber raised during a static call, held until the page closes.
    pub(crate) printers_error: Option<Box<al_builtins::native::AlError>>,
}
