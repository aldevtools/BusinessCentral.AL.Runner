//! Which code runs with BC's space before AM and PM in .NET texts and which keeps the U+202F of .NET's own en-US data, because no
//! corpus test measures BC there. `Session::dotnet_ready` tells the .NET host before a call.
//!
//! The session has the plain space (corpus:"LT DotNet DtAmPmSpace"/AmPm_ObjectNowAndCulture). Report code has the session's culture:
//!
//! - in the triggers, the shown request page and its handler in a run of a report without a region, however the run starts and
//!   whatever its layout. The merged corpus pins the triggers of [`Session::pinned_trigger`], the rest runs on an assumption;
//! - in the OnInitReport, the OnInit of a request page that is not shown and the [ReportHandler] of any report, and outside a
//!   started run, on an assumption.
//!
//! `Session::assumed_time_text` names the assumption. .NET's text stays in the triggers, the shown request page and its handler
//! when the report has a region: from the property `FormatRegion`, from its variable, or set by its code. A language, of the
//! session, the variable or the report, does not count (corpus-pr2908:"DOT RcTimes Tests"/RcTimes_LanguageSet_Run, RcTimes_Languages_Run).

use super::*;
use al_builtins::assumptions::Assumption;

impl Session {
    /// The triggers and data items of a run (`report_triggers_and_items`), with .NET's own time texts when the report has a
    /// region.
    pub(crate) fn report_in_its_culture(&mut self, run: &Run, schema: &Schema, at: Since) -> Result<bool, Signal> {
        let insts = std::iter::once(&run.base).chain(run.exts.iter().map(|(i, _)| i));
        let unmeasured = self.has_region(schema.report(), insts);
        self.in_unmeasured_culture(unmeasured, |s| s.report_triggers_and_items(run, schema, at))
    }

    /// `f`, with .NET's own time texts when `unmeasured`.
    pub(crate) fn in_unmeasured_culture<T>(&mut self, unmeasured: bool, f: impl FnOnce(&mut Self) -> T) -> T {
        let outer = self.report.dotnet_culture_unmeasured;
        self.report.dotnet_culture_unmeasured |= unmeasured;
        let done = f(self);
        self.report.dotnet_culture_unmeasured = outer;
        done
    }

    /// `f`, the OnInitReport of a report, the OnInit of its request page that is not shown or its [ReportHandler]: in the session's culture, also when
    /// the report has a region (corpus-pr2908:"DOT RcTimes Tests"/RcTimes_Handler_RunRequestPage, _RefusedSaveAs, _RegionSet_Run,
    /// _VariableRegionDe_RunRequestPage_Handler, corpus-pr3143:"LT DtPl Tests"/RunDe_RequestPageOnInit, ReportHandlerRunDe_Handler). A region that
    /// `f` sets ends with it.
    pub(crate) fn in_session_culture<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> T {
        self.in_unmeasured_culture(false, f)
    }

    /// `f`, the shown request page of report `inst` and its handler, or OnOpenPage and OnClosePage without the page: with .NET's own time texts when the
    /// report has a region (corpus-pr3143:"LT DtPl Tests"/Shown_RequestPageHandler, ReqPageOnly_OnOpenPage, ExecuteParam_OnOpenPage,
    /// corpus-pr2908:"DOT RcTimes Tests"/RcTimes_RegionSet_RunRequestPage, _VariableRegionDe_RunRequestPage).
    pub(crate) fn request_page_in_its_culture<T>(
        &mut self,
        report: &ir::Report,
        inst: &Inst,
        f: impl FnOnce(&mut Self) -> T,
    ) -> T {
        let unmeasured = self.has_region(report, std::iter::once(inst));
        self.in_unmeasured_culture(unmeasured, f)
    }

    /// Report code runs and no run has started: OnInitReport at the first use of a report variable, a procedure of it, or what a
    /// call of a report builtin runs before a run or without one (the request page's OnInit, a [ReportHandler] that answers
    /// `RunRequestPage`). It has the session's culture.
    fn report_code_outside_run(&self) -> bool {
        matches!(
            self.report.report_preview_pinned.last(),
            None | Some(ReportStart::FirstUse)
        ) && self.report_code_runs()
    }

    /// The assumption on which the code running now has the session's culture; `None` where the merged corpus pins it, or where
    /// .NET's own texts stay.
    pub(crate) fn assumed_time_text(&self) -> Option<Assumption> {
        if self.report_code_outside_run() {
            return Some(Assumption::DotnetTimeTextOutsideReportRun);
        }
        let in_run = !self.report.report_preview_pinned.is_empty() && self.dotnet_region().is_none();
        (in_run && !self.pinned_trigger()).then_some(Assumption::DotnetTimeTextInReportRun)
    }

    /// OnPreReport or OnAfterGetRecord of a static `Report.Run` of a processing-only report without its request page and
    /// without an extension, in a session with the language 1033 and no other one set
    /// (corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion).
    fn pinned_trigger(&self) -> bool {
        let r = &self.report;
        let plain = |run: &crate::state::RunningReport| {
            let report = run.inst.upgrade().and_then(|i| self.report_schema_of(&i).ok());
            !run.shows_page && report.is_some_and(|s| s.report().extensions.is_empty() && s.report().output.is_empty())
        };
        matches!(r.report_preview_pinned[..], [ReportStart::Run])
            && !(r.run_modal || r.run_by_variable)
            && matches!(r.report_trigger, Some((_, TrigKind::Pre | TrigKind::Row)))
            && self.global_language() == 1033
            && r.curr_report_language.or(r.run_language).is_none()
            && r.report_running.last().is_some_and(plain)
    }

    /// `CurrReport.FormatRegion :=` ran in code of `running`: the rest of the run is not measured, `en-US` included, which reads
    /// back as no region. OnInitReport and the request page end before the run and are noted for it, and so is every other place:
    /// a later run of the same variable keeps .NET's text too. Outside a report no caller would end it.
    pub(super) fn report_culture_set(&mut self, running: &Inst) {
        self.report.dotnet_culture_unmeasured |= !self.report.report_preview_pinned.is_empty();
        let noted = &mut self.report.dotnet_culture_set_before_run;
        noted.retain(|w| w.strong_count() > 0 && w.as_ptr() != Rc::as_ptr(running));
        noted.push(Rc::downgrade(running));
    }

    /// The report of `insts` has a region: the property, one that its variable or a SaveAs gave it, or one that its code set.
    fn has_region<'i>(&self, report: &ir::Report, insts: impl Iterator<Item = &'i Inst>) -> bool {
        let r = &self.report;
        let own = |i: &Inst| {
            r.dotnet_culture_set_before_run
                .iter()
                .any(|w| w.as_ptr() == Rc::as_ptr(i))
                || self
                    .variable_culture_of(i)
                    .is_some_and(|(_, _, region)| region.is_some())
        };
        report.format_region.is_some() || r.format_region.is_some() || insts.into_iter().any(own)
    }

    /// The region whose .NET culture counts in place of the session's.
    pub(crate) fn dotnet_region(&self) -> Option<&'static str> {
        self.report.dotnet_culture_unmeasured.then_some("en-US")
    }
}
