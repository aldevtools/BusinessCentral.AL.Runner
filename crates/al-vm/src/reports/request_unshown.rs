//! The request page triggers that run without the page: OnInit, at the first use of the report instance, and for an Execute
//! with parameters OnOpenPage and OnClosePage.

use al_builtins::assumptions::{Assumption, assume};

use super::*;

impl Session {
    /// The request page's OnInit of report instance `inst`: it runs once for an instance, right after OnInitReport and before
    /// what used the instance first acts (`report_init_by`), whether the run shows the page or not and also when no run follows
    /// (corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithoutPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithPage, corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_TwoProceduresThenRun, corpus:"LT PnB SaveAs Xml"/TriggerOrder,
    /// corpus:"LT AE Report Handler"/Run_UseRequestPageFalse, corpus:"LT AE Report Handler"/Execute_WithReportHandler).
    /// A reportextension cannot add this trigger: the compiler of BC answers AL0162. This compiler does not, so a report with one is
    /// refused at its first use.
    pub(super) fn request_page_on_init(
        &mut self,
        inst: &Inst,
        object: usize,
        by: FirstUse,
        quit: bool,
    ) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let o = &engine.program.objects[object];
        let page = o.page.as_ref();
        if page.is_some_and(|p| p.ext_triggers.iter().any(|(n, _, _)| n == "oninit")) {
            return unsupported(format!(
                "the OnInit a reportextension adds to the request page of report \"{}\", when something first uses the report (AL0162)",
                o.name
            ));
        }
        let Some(r) = page.and_then(|p| p.triggers.iter().find(|(n, _)| n == "oninit").map(|(_, r)| *r)) else {
            return Ok(());
        };
        // The views of Rec and xRec are kept as in the OnInit of an open page (`page_trigger`), by the same owner.
        let records = self.instance_records(object, inst);
        let own = self.shared_views.page_trigger_starts("oninit", &records);
        let before = self.traces();
        let result = self.call(object, r, inst.clone(), Vec::new());
        self.shared_views.page_trigger_ends("oninit", own);
        let failed = matches!(result, Err(Signal::Error(_)));
        self.page_on_init_ran(inst, r, (by, quit), (before, failed));
        self.report.page_on_init_failed = failed;
        result.map(|_| ())
    }

    /// A builtin that starts nothing (`UseRequestPage`), or a procedure of a reportextension, uses report variable `inst` first.
    /// With a SaveValues request page that is a first use as a procedure of the report is one: the variables take the stored
    /// values (corpus pull request 2736, "RPT SVX First Use Tests" Own_StoreBetweenBuiltinAndRun, Ext_StoreBetweenExtWriteAndRun).
    pub(super) fn used_first_without_start(&mut self, inst: &Inst) -> Result<(), Signal> {
        let object = inst.borrow().object as usize;
        match self.object_saves_values(object) {
            true => self.take_stored_values(inst),
            false => Ok(()),
        }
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
    /// pinned and refused. Refused as well: the triggers a reportextension adds to the page (not pinned).
    pub(super) fn request_page_open_close_unshown(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        call: ParamsCall,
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
        for name in ["onopenpage", "onclosepage"] {
            if page.ext_triggers.iter().any(|(n, _, _)| n == name) {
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
        for name in ["onopenpage", "onclosepage"] {
            if let Some(r) = page.triggers.iter().find(|(n, _)| n == name).map(|(_, r)| *r) {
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
                let called = self.call(schema.object, r, inst.clone(), Vec::new());
                self.pages.trigger_kinds.pop();
                called?;
            }
        }
        Ok(())
    }
}
