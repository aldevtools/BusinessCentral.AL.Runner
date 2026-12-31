//! The request page triggers that run while its page is not shown: OnInit when a procedure first uses the report and in a
//! run that does not show the page, and for an Execute with parameters OnOpenPage and OnClosePage.

use al_builtins::assumptions::{Assumption, assume};

use super::*;

/// Refuses the OnInit a reportextension adds to the request page `page` of report `report`: when it runs there, and in which
/// order with the report's own, is not pinned. `when` says what runs it.
fn refuse_ext_on_init(page: &ir::Page, report: &str, when: &str) -> Result<(), Signal> {
    if page.ext_triggers.iter().any(|(n, _, _)| n == "oninit") {
        return unsupported(format!(
            "the OnInit a reportextension adds to the request page of report \"{report}\", {when} (not pinned)"
        ));
    }
    Ok(())
}

impl Session {
    /// The request page's OnInit of a report that a procedure uses first (see `first_use`): it runs right after OnInitReport and
    /// before the procedure's body, and the run does not run it again, with or without the request page
    /// (corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_TwoProceduresThenRun, corpus:"LT Y2 RP OnInit First Use"/OkHandler). Refused: an OnInit a reportextension adds, also when no
    /// run follows the call.
    pub(crate) fn request_page_init_at_first_use(&mut self, inst: &Inst) -> Result<(), Signal> {
        let object = inst.borrow().object as usize;
        let engine = self.engine.clone();
        let o = &engine.program.objects[object];
        if o.report.is_none() {
            return Ok(());
        }
        let Some(page) = o.page.as_ref() else {
            return Ok(());
        };
        refuse_ext_on_init(page, &o.name, "when a procedure first uses the report")?;
        let Some(r) = page.triggers.iter().find(|(n, _)| n == "oninit").map(|(_, r)| *r) else {
            return Ok(());
        };
        self.report.rp_init_done.push(Rc::downgrade(inst));
        self.request_page_on_init(object, r, inst)
    }

    /// A builtin that starts nothing (`UseRequestPage`), or a procedure of a reportextension, uses report variable `inst` first,
    /// after OnInitReport. With a SaveValues request page that is a first use as a procedure of the report is one: the page's
    /// OnInit runs and the variables take the stored values (corpus pull request 2736, "RPT SVX First Use Tests"
    /// Own_StoreBetweenBuiltinAndRun, Ext_StoreBetweenExtWriteAndRun). Both stay with the run for a report without SaveValues,
    /// and where a reportextension adds an OnInit to the page (no cell).
    pub(super) fn used_first_without_start(&mut self, inst: &Inst) -> Result<(), Signal> {
        let object = inst.borrow().object as usize;
        let engine = self.engine.clone();
        let page = engine.program.objects[object].page.as_ref();
        let ext_on_init = page.is_some_and(|p| p.ext_triggers.iter().any(|(n, _, _)| n == "oninit"));
        if ext_on_init || !self.object_saves_values(object) {
            return Ok(());
        }
        self.request_page_init_at_first_use(inst)?;
        self.take_stored_values(inst)
    }

    /// Runs the request page's OnInit `r` of `inst` where no page is open. The views of Rec and xRec are kept as in the
    /// OnInit of an open page (`page_trigger`), by the same owner (`SharedViews::page_trigger_starts`).
    fn request_page_on_init(&mut self, object: usize, r: usize, inst: &Inst) -> Result<(), Signal> {
        let records = self.instance_records(object, inst);
        let own = self.shared_views.page_trigger_starts("oninit", &records);
        let result = self.call(object, r, inst.clone(), Vec::new());
        self.shared_views.page_trigger_ends("oninit", own);
        result.map(|_| ())
    }

    /// Whether the request page's OnInit of `inst` already ran at a procedure's first use.
    pub(crate) fn request_page_init_done(&self, inst: &Inst) -> bool {
        self.report
            .rp_init_done
            .iter()
            .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
    }

    /// The request page's `OnInit` runs although the page is not shown, after OnInitReport and before OnPreReport, and
    /// OnOpenPage does not: a SaveAs (corpus:"LT PnB SaveAs Xml"/TriggerOrder, corpus:"LT PnB SaveAs Xml"/Rows_SkipAndBreak),
    /// an Execute and a Run with UseRequestPage(false) (corpus:"LT AE Report Handler"/Run_UseRequestPageFalse, corpus:"LT AE Report Handler"/Execute_WithReportHandler). The values of
    /// an Execute's or a SaveAs's parameters land after it (`report_body`). Not pinned, and refused: an OnInit a reportextension
    /// adds to the page. The values of a SaveAs's parameters landing after it: reports/runtime/
    /// corpus:"LT Y68 SC Tests"/Q1_SaveAs_SelfClosing_DataReport, corpus:"LT Y68 SC Tests"/Q1_RunRequestPage_WithSelfClosing_AndRoundTrip (Q1_SaveAs_SelfClosing_DataReport, a control they do not name keeps OnInit's value).
    /// Returns whether the trigger ran here.
    pub(crate) fn request_page_init_unshown(&mut self, inst: &Inst, schema: &Schema) -> Result<bool, Signal> {
        let engine = self.engine.clone();
        let Some(page) = engine.program.objects[schema.object].page.as_ref() else {
            return Ok(false);
        };
        refuse_ext_on_init(page, schema.name(), "which runs without its page")?;
        let Some(r) = page.triggers.iter().find(|(n, _)| n == "oninit").map(|(_, r)| *r) else {
            return Ok(false);
        };
        // It ran before the [ReportHandler] that runs the report now.
        if self
            .report
            .rp_init_by_handler
            .iter()
            .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
        {
            return Ok(false);
        }
        // It ran at the procedure that used the variable first and does not run again
        // (corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_TwoProceduresThenRun, corpus:"LT Y2 RP OnInit First Use"/OkHandler).
        if self.request_page_init_done(inst) {
            return Ok(false);
        }
        self.request_page_on_init(schema.object, r, inst).map(|_| true)
    }

    /// Whether a SaveAs with parameters that reads a kept view (`handler_record_saved`) runs OnOpenPage: the request page has that
    /// trigger and no OnClosePage, and no reportextension adds one of them. Not measured with those: neither runs.
    pub(super) fn save_opens_page(&self, schema: &Schema) -> bool {
        let page = self.engine.program.objects[schema.object].page.as_ref();
        let opens = page.is_some_and(|p| {
            let own = |name| p.triggers.iter().any(|(n, _)| n == name);
            let added = |name| p.ext_triggers.iter().any(|(n, _, _)| n == name);
            own("onopenpage") && !own("onclosepage") && !added("onopenpage") && !added("onclosepage")
        });
        if opens {
            assume(Assumption::ReportHandlerRecordArgument);
        }
        opens
    }

    /// The request page's OnOpenPage, then its OnClosePage, for the parameters of an Execute whose page's OnInit ran without
    /// the page (`report_body`). A SaveAs with parameters runs OnOpenPage too (corpus:"RPT ExecRef Tests":
    /// 556-617 `request page opened;pre opt=8;..`, static and variable SaveAs, BC 27, 28 and 29); its OnClosePage there is not
    /// pinned and refused. An Execute runs the triggers of the page's run-changing reportextensions after the report's own
    /// (corpus:"LT OR RpExt Own Record"/Execute_NoPage_RequestPageTriggersStillRun: base open, ext open, base close, ext close,
    /// then OnPreReport; `run_exts`: the instances the run uses); a SaveAs refuses them (not pinned).
    pub(super) fn request_page_open_close_unshown(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        call: ParamsCall,
        run_exts: &[(Inst, usize)],
    ) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let Some(page) = engine.program.objects[schema.object].page.as_ref() else {
            return Ok(());
        };
        let what = if call == ParamsCall::SaveAs {
            "a SaveAs"
        } else {
            "an Execute"
        };
        let ext_served = call == ParamsCall::Execute && self.request_ext_triggers(schema.object);
        for name in ["onopenpage", "onclosepage"] {
            if !ext_served && page.ext_triggers.iter().any(|(n, _, _)| n == name) {
                return unsupported(format!(
                    "the {name} trigger a reportextension adds to the request page of report \"{}\", for {what} with parameters (not pinned)",
                    schema.name()
                ));
            }
        }
        if call == ParamsCall::SaveAs && page.triggers.iter().any(|(n, _)| n == "onclosepage") {
            return unsupported(format!(
                "the OnClosePage trigger of the request page of report \"{}\", for a SaveAs with parameters (not pinned)",
                schema.name()
            ));
        }
        if ext_served {
            self.request_ext_triggers_reached(schema.object);
        }
        let ext_run: Vec<(usize, Inst)> = run_exts.iter().map(|(i, e)| (*e, i.clone())).collect();
        let exts = self.request_page_extension_instances(&page.extensions, &ext_run);
        for name in ["onopenpage", "onclosepage"] {
            let own = page
                .triggers
                .iter()
                .filter(|(n, _)| n == name)
                .map(|(_, r)| (schema.object, *r, inst.clone()));
            let extended = page
                .ext_triggers
                .iter()
                .filter(|(n, _, _)| n == name)
                .filter_map(|(_, e, r)| exts.iter().find(|(x, _)| x == e).map(|(_, i)| (*e, *r, i.clone())));
            for (object, r, on) in own.chain(extended) {
                let kind = match name {
                    "onopenpage" => crate::pages::TriggerKind::OpenPage,
                    _ => crate::pages::TriggerKind::Other,
                };
                let (page, view, open_id, frame) = (std::ptr::null(), None, 0, self.frames.len());
                let trigger = crate::pages::PageTrigger {
                    page,
                    kind,
                    view,
                    open_id,
                    frame,
                };
                self.pages.trigger_kinds.push(trigger);
                let called = self.call(object, r, on, Vec::new());
                self.pages.trigger_kinds.pop();
                called?;
            }
        }
        Ok(())
    }
}
