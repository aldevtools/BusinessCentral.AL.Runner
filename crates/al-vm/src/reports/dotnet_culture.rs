//! Which code runs with BC's space before AM and PM in .NET texts and which keeps the U+202F of .NET's own en-US data, because no
//! corpus test measures BC there. `Session::dotnet_ready` tells the .NET host before a call.
//!
//! The session has the plain space (corpus:"LT DotNet DtAmPmSpace"/AmPm_ObjectNowAndCulture). Report code has the session's culture
//! where it is measured:
//!
//! - a started run of a report without a region: its triggers for the starts of [`Session::measured_run`], its request page,
//!   shown or not, and the handler. The merged corpus pins the triggers of [`Session::pinned_trigger`], the rest runs on an
//!   assumption;
//! - code outside a started run, on an assumption.
//!
//! `Session::assumed_time_text` names the assumption. .NET's text stays everywhere else: in a started run of a report with a
//! `FormatRegion` or `Language`, from the property, the variable or a trigger, its request page and handler included, but not its
//! OnInitReport; and after any other start.

use super::*;
use al_builtins::assumptions::Assumption;

impl Session {
    /// The triggers and data items of a run (`report_triggers_and_items`), with .NET's own time texts when the report has a
    /// region or a language: its own, its variable's, or one that OnInitReport or the request page set. A report that a trigger
    /// starts takes them over from that trigger.
    pub(crate) fn report_in_its_culture(&mut self, run: &Run, schema: &Schema, at: Since) -> Result<bool, Signal> {
        let of_run = |w: &std::rc::Weak<_>| {
            let is = |i: &Inst| w.as_ptr() == Rc::as_ptr(i);
            is(&run.base) || run.exts.iter().any(|(i, _)| is(i))
        };
        let unmeasured = !self.measured_run(run, schema.report())
            || self.has_region(schema.report())
            || self.report.dotnet_culture_set_before_run.iter().any(of_run);
        self.in_unmeasured_culture(unmeasured, |s| s.report_triggers_and_items(run, schema, at))
    }

    /// The start is one the corpus reads: a Run, RunModal or Execute of a report without output, and a SaveAs in Xml to a stream,
    /// without parameters or a RecordRef, of a report without a layout (corpus-pr2908:"DOT RcTimes Tests"/RcTimes_NoRegion_Run,
    /// _RunModal, _VariableRun, _VariableRunModal, _Execute, _SaveAsXml, _VariableSaveAsXml).
    fn measured_run(&self, run: &Run, report: &ir::Report) -> bool {
        if run.dataset {
            no_layout(report) && self.report.dataset.as_ref().is_some_and(|d| d.is_plain_xml())
        } else {
            report.output.is_empty()
        }
    }

    /// `f`, with .NET's own time texts when `unmeasured`.
    pub(crate) fn in_unmeasured_culture<T>(&mut self, unmeasured: bool, f: impl FnOnce(&mut Self) -> T) -> T {
        let outer = self.report.dotnet_culture_unmeasured;
        self.report.dotnet_culture_unmeasured |= unmeasured;
        let done = f(self);
        self.report.dotnet_culture_unmeasured = outer;
        done
    }

    /// `f`, OnInitReport of `report`: in the session's culture, also with a `FormatRegion` property
    /// (corpus-pr2908:"DOT RcTimes Tests"/RcTimes_VariableProcedure, _Handler_RunRequestPage, _RefusedSaveAs, _Subscriber_Run).
    pub(super) fn init_report_in_its_culture<T>(&mut self, report: &ir::Report, f: impl FnOnce(&mut Self) -> T) -> T {
        self.in_unmeasured_culture(!no_layout(report), f)
    }

    /// `f`, code of `report` beside its triggers: a request page, shown or not, or a [ReportHandler], in a Run, RunModal, Execute or
    /// RunRequestPage of a report without output or a SaveAs in Xml of one without a layout
    /// (corpus-pr3143:"LT DtPl Tests"/Shown_RequestPageHandler, ReqPageOnly_OnOpenPage, ExecuteParam_OnOpenPage,
    /// SaveXmlParam_RequestPageOnInit, ReportHandlerRun_Handler).
    /// Outside a started run the code is the session's (`report_code_outside_run`).
    pub(crate) fn beside_report_in_its_culture<T>(&mut self, report: &ir::Report, f: impl FnOnce(&mut Self) -> T) -> T {
        let started = !self.report.report_preview_pinned.is_empty();
        let save = no_layout(report) && self.report.dataset.as_ref().is_some_and(|d| d.xml);
        let measured = (report.output.is_empty() || save) && !self.has_region(report);
        self.in_unmeasured_culture(started && !measured, f)
    }

    /// Report code runs and no run has started: a procedure of a report variable, or what a call of a report builtin runs before a
    /// run or without one (the request page's OnInit, a [ReportHandler] that answers `RunRequestPage`). It has the session's
    /// culture.
    fn report_code_outside_run(&self) -> bool {
        self.report.report_preview_pinned.is_empty() && self.report_code_runs()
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

    /// OnPreReport or OnAfterGetRecord of a static `Report.Run` without its request page and without an extension, in a session
    /// with the language 1033 (corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion).
    fn pinned_trigger(&self) -> bool {
        let r = &self.report;
        let plain = |run: &crate::state::RunningReport| {
            let report = run.inst.upgrade().and_then(|i| self.report_schema_of(&i).ok());
            !run.shows_page && report.is_some_and(|s| s.report().extensions.is_empty())
        };
        matches!(r.report_preview_pinned[..], [ReportStart::Run])
            && !(r.run_modal || r.run_by_variable)
            && matches!(r.report_trigger, Some((_, TrigKind::Pre | TrigKind::Row)))
            && self.global_language() == 1033
            && r.report_running.last().is_some_and(plain)
    }

    /// `CurrReport.FormatRegion :=` or `CurrReport.Language :=` ran in code of `running`: the rest of the run is not measured,
    /// `en-US` included, which reads back as no region. OnInitReport and the request page end before the run and are noted for it.
    /// Outside a report no caller would end it.
    pub(super) fn report_culture_set(&mut self, running: &Inst) {
        self.report.dotnet_culture_unmeasured |= !self.report.report_preview_pinned.is_empty();
        let noted = &mut self.report.dotnet_culture_set_before_run;
        noted.retain(|w| w.strong_count() > 0 && w.as_ptr() != Rc::as_ptr(running));
        noted.push(Rc::downgrade(running));
    }

    fn has_region(&self, report: &ir::Report) -> bool {
        report.format_region.is_some() || self.region_or_language_now()
    }

    fn region_or_language_now(&self) -> bool {
        let r = &self.report;
        r.format_region.is_some() || r.curr_report_language.is_some() || r.run_language.is_some()
    }

    /// The region whose .NET culture counts in place of the session's.
    pub(crate) fn dotnet_region(&self) -> Option<&'static str> {
        (self.report.dotnet_culture_unmeasured || self.region_or_language_now()).then_some("en-US")
    }
}

fn no_layout(report: &ir::Report) -> bool {
    report.layout_properties.is_empty()
        && report.rendering_layouts.is_empty()
        && report.extension_layouts.is_empty()
        && !report.layout_file_missing
}
