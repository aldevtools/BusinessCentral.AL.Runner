//! The .NET culture of a report's code. `Session::dotnet_ready` tells the .NET host before a call.
//!
//! Three kinds of code:
//!
//! - The session's culture, en-US with BC's space before AM and PM: outside a report
//!   (corpus:"LT DotNet DtAmPmSpace"/AmPm_ObjectNowAndCulture), in report code outside a started run, and in a started run of a
//!   report without a region: its triggers for the starts of [`Session::measured_run`], its request page, shown or not, and the
//!   handler. Also in the OnInitReport of any report. The merged corpus pins the triggers of [`Session::pinned_trigger`];
//!   `Session::assumed_time_text` names the assumption for the rest.
//! - The triggers of a started run of a report without output, with the region de-DE from its property or with a region that a
//!   trigger sets ([`RegionRun`]). corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion pins OnPreReport and OnAfterGetRecord in
//!   a static `Report.Run`; the rest runs on the assumption `dotnet-report-region-culture` (`dotnet/region_text.rs`).
//! - Not measured: the triggers, request page and handler of every other report with a `FormatRegion` or `Language`, a report that
//!   a trigger of it starts, and every other start. .NET's own en-US texts stay there, with U+202F.

use super::*;
use al_builtins::assumptions::Assumption;
use al_builtins::builtin_id::{BuiltinId, ids};

/// A culture that the .NET host can switch to: a region, or [`UNMEASURED`]. `None` is the session's.
type Culture = Option<&'static str>;

/// .NET's own en-US texts.
const UNMEASURED: Culture = Some("en-US");

/// What set a region in a run.
#[derive(Clone, Copy, PartialEq)]
enum Setter {
    None,
    /// One in OnPreReport, of a region that corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion sets there.
    Pinned,
    Other,
}

/// The cultures of a started run.
pub(crate) struct RegionRun {
    /// The region of the property: every trigger starts in it.
    property: Culture,
    /// The region AL's own texts have now: the property's, or the one a trigger set last.
    texts: Culture,
    /// What set a region so far.
    setter: Setter,
    /// The frames that changed the culture, by call depth. It counts in the frames they call, and ends with them
    /// (corpus-pr2908:"DOT RcConv Tests"/ReportCulture_ScopeOfFormat).
    frames: Vec<(usize, Culture)>,
    /// Started by the static `Report.Run` without its request page.
    static_run: bool,
}

impl RegionRun {
    fn culture(&self) -> Culture {
        self.frames.last().map_or(self.property, |f| f.1)
    }

    fn change(&mut self, depth: usize, to: Culture) {
        self.left(depth - 1);
        self.frames.push((depth, to));
    }

    /// The call at `depth + 1` ended.
    #[inline]
    pub(crate) fn left(&mut self, depth: usize) {
        while self.frames.last().is_some_and(|f| f.0 > depth) {
            self.frames.pop();
        }
    }
}

impl Session {
    /// The triggers and data items of a run (`report_triggers_and_items`), with .NET's own time texts when the report has a
    /// region or a language that is not measured: its own, its variable's, or one that OnInitReport or the request page set. A
    /// report that a trigger starts takes them over from that trigger.
    pub(crate) fn report_in_its_culture(&mut self, run: &Run, schema: &Schema, at: Since) -> Result<bool, Signal> {
        let of_run = |w: &std::rc::Weak<_>| {
            let is = |i: &Inst| w.as_ptr() == Rc::as_ptr(i);
            is(&run.base) || run.exts.iter().any(|(i, _)| is(i))
        };
        let set_before = self.report.dotnet_culture_set_before_run.iter().any(of_run);
        let in_region = self.region_run(run, schema).filter(|_| !set_before);
        let unmeasured = in_region.is_none()
            && (!self.measured_run(run, schema.report())
                || self.has_region(schema.report())
                || set_before
                || self
                    .report
                    .dotnet_region_run
                    .as_ref()
                    .is_some_and(RegionRun::any_region));
        let outer = std::mem::replace(&mut self.report.dotnet_region_run, in_region);
        let done = self.in_unmeasured_culture(unmeasured, |s| s.report_triggers_and_items(run, schema, at));
        self.report.dotnet_region_run = outer;
        done
    }

    /// The cultures of a run that is measured: a report without output and without an extension, outside any other report, whose
    /// region is its property de-DE or none (corpus-pr2908:"DOT ReportCulture Tests"/ReportCulture_Starts, _Triggers).
    fn region_run(&self, run: &Run, schema: &Schema) -> Option<RegionRun> {
        let (r, report) = (&self.report, schema.report());
        let property = match report.format_region.as_deref() {
            None => None,
            Some("de-DE") => Some("de-DE"),
            Some(_) => return None,
        };
        let measured = !run.dataset
            && run.exts.is_empty()
            && report.output.is_empty()
            && r.report_preview_pinned.len() == 1
            && !(r.dotnet_culture_unmeasured || r.variable_region)
            && r.curr_report_language.is_none()
            && r.run_language.is_none();
        measured.then(|| RegionRun {
            property,
            texts: property,
            setter: Setter::None,
            frames: Vec::new(),
            static_run: matches!(r.report_preview_pinned[..], [ReportStart::Run])
                && !(r.run_modal || r.run_by_variable)
                && !r.report_running.last().is_some_and(|x| x.shows_page),
        })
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

    /// The assumption on which the code running now has the session's culture; `None` where the merged corpus pins it, where .NET's
    /// own texts stay, and in a run with a region (`dotnet/region_text.rs`).
    pub(crate) fn assumed_time_text(&self) -> Option<Assumption> {
        if self.report_code_outside_run() {
            return Some(Assumption::DotnetTimeTextOutsideReportRun);
        }
        let in_run = !self.report.report_preview_pinned.is_empty()
            && self.dotnet_region().is_none()
            && self.region_culture_pinned().is_none();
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

    /// `CurrReport.FormatRegion := region` or, without a region, `CurrReport.Language :=` ran in code of `running`. A measured
    /// region counts until the procedure or trigger ends. After any other one the rest of the run is not measured, `en-US`
    /// included, which reads back as no region. OnInitReport and the request page end before the run and are noted for it.
    /// Outside a report no caller would end it.
    pub(super) fn report_culture_set(&mut self, running: &Inst, region: Option<&Value>) {
        if let (Some(Value::Text(t) | Value::Code(t)), true) = (region, self.in_region_run()) {
            let set = self.measured_setter(t.as_str());
            let depth = self.depth;
            let in_pre = matches!(self.report.report_trigger, Some((_, TrigKind::Pre)));
            if let Some(run) = &mut self.report.dotnet_region_run {
                run.texts = set;
                let pinned = matches!(
                    (run.property, set),
                    (None, Some("de-DE")) | (Some("de-DE"), Some("en-GB"))
                );
                run.setter = match run.setter {
                    Setter::None if in_pre && pinned => Setter::Pinned,
                    _ => Setter::Other,
                };
                run.change(depth, set);
            }
            return;
        }
        self.report.dotnet_culture_unmeasured |= !self.report.report_preview_pinned.is_empty();
        let noted = &mut self.report.dotnet_culture_set_before_run;
        noted.retain(|w| w.strong_count() > 0 && w.as_ptr() != Rc::as_ptr(running));
        noted.push(Rc::downgrade(running));
    }

    /// The region `t` set in the running trigger of a static `Report.Run`, or [`UNMEASURED`].
    /// corpus-pr2908:"DOT ReportCulture Tests"/ReportCulture_SetterInOnPreReport (_SetterInOnPreDataItem,
    /// _SetterInOnAfterGetRecord, _SetterInOnPostDataItem, _SetterInProcedure) set en-GB,
    /// corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Date_SetterdeDE sets de-DE in OnPreReport.
    fn measured_setter(&self, t: &str) -> Culture {
        let by_run = matches!(self.report.report_preview_pinned[..], [ReportStart::Run])
            && !(self.report.run_modal || self.report.run_by_variable);
        match (t, self.report.report_trigger.map(|(_, kind)| kind)) {
            ("de-DE", Some(TrigKind::Pre)) if by_run => Some("de-DE"),
            ("en-GB", Some(TrigKind::Pre | TrigKind::PreItem | TrigKind::Row | TrigKind::PostItem)) if by_run => {
                Some("en-GB")
            }
            _ => UNMEASURED,
        }
    }

    /// A builtin runs in a trigger after one that set a region: `Format` puts .NET into that region for the rest of the
    /// procedure, and the operations of [`keeps_culture`] leave it. Any other one may do either
    /// (corpus-pr2908:"DOT RcConv Tests"/ReportCulture_RowAfterOperation_RegionSetInOnPreReport).
    #[inline]
    pub(crate) fn culture_after_builtin(&mut self, id: BuiltinId, values: &[Value]) {
        if let Some(run) = &mut self.report.dotnet_region_run
            && run.texts != run.culture()
            && !keeps_culture(id, values)
        {
            let format = matches!(id.written_base(), ids::SYSTEM_FORMAT_1 | ids::SYSTEM_FORMAT_2);
            let to = if format && id != ids::SYSTEM_FORMATXMLNODE_1 {
                run.texts
            } else {
                UNMEASURED
            };
            run.change(self.depth, to);
        }
    }

    fn has_region(&self, report: &ir::Report) -> bool {
        report.format_region.is_some() || self.region_or_language_now()
    }

    fn region_or_language_now(&self) -> bool {
        let r = &self.report;
        r.format_region.is_some() || r.curr_report_language.is_some() || r.run_language.is_some()
    }

    /// The code running now belongs to the triggers of `dotnet_region_run`, in a session without another language: not to OnInitReport or the
    /// request page of a report that one starts, and not to a background session or page background task, which is a session of its own.
    fn in_region_run(&self) -> bool {
        self.report.dotnet_region_run.is_some()
            && self.report.report_preview_pinned.len() == 1
            && !self.report.dotnet_culture_unmeasured
            && self.global_language() == 1033
            && !self.background_session
            && self.pages.bg_worker.is_none()
    }

    /// The region whose .NET culture counts in place of the session's; `en-US` stands for .NET's own en-US texts.
    pub(crate) fn dotnet_region(&self) -> Option<&'static str> {
        match &self.report.dotnet_region_run {
            Some(run) if self.in_region_run() => run.culture(),
            _ => (self.report.dotnet_culture_unmeasured || self.region_or_language_now()).then_some("en-US"),
        }
    }

    /// The code runs in a measured run of a report with a region, and whether the merged corpus pins the culture there:
    /// OnPreReport, and OnAfterGetRecord in the culture of the property, with de-DE as the property and en-GB set, and with de-DE
    /// set alone (corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion).
    pub(crate) fn region_culture_pinned(&self) -> Option<bool> {
        let run = self
            .report
            .dotnet_region_run
            .as_ref()
            .filter(|r| r.any_region() && self.in_region_run())?;
        Some(
            run.static_run
                && match self.report.report_trigger.map(|(_, kind)| kind) {
                    Some(TrigKind::Pre) => {
                        run.setter == Setter::None || (run.setter == Setter::Pinned && !run.frames.is_empty())
                    }
                    Some(TrigKind::Row) => run.setter != Setter::Other && run.frames.is_empty(),
                    _ => false,
                },
        )
    }
}

impl RegionRun {
    fn any_region(&self) -> bool {
        self.property.is_some() || self.texts.is_some()
    }
}

fn no_layout(report: &ir::Report) -> bool {
    report.layout_properties.is_empty()
        && report.rendering_layouts.is_empty()
        && report.extension_layouts.is_empty()
        && !report.layout_file_missing
}

/// Operations after which .NET has the culture it had before
/// (corpus-pr2908:"DOT RcConv Tests"/ReportCulture_RowAfterOperation_PropertyAndOtherRegionSet). `Evaluate` with format 9 is measured into a Date, and into a
/// DateTime by corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion.
fn keeps_culture(id: BuiltinId, values: &[Value]) -> bool {
    match id {
        ids::SYSTEM_EVALUATEDATEVARIABLE_1 => matches!(values.last(), Some(Value::Integer(9))),
        _ => matches!(
            id,
            ids::TEXT_STRLEN_1
                | ids::TEXT_STRPOS_1
                | ids::TEXT_COPYSTR_1
                | ids::TEXT_UPPERCASE_1
                | ids::TEXT_CONVERTSTR_1
                | ids::TEXT_DELCHR_1
                | ids::TEXT_PADSTR_1
                | ids::TEXT_REPLACE_1
                | ids::TEXT_CONTAINS_1
        ),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_changed_culture_ends_with_its_frame() {
        let mut run = RegionRun {
            property: None,
            texts: Some("de-DE"),
            setter: Setter::Pinned,
            frames: Vec::new(),
            static_run: true,
        };
        run.change(5, Some("de-DE"));
        run.change(5, UNMEASURED);
        assert_eq!(run.frames, [(5, UNMEASURED)], "one entry for a frame");
        run.left(4);
        assert_eq!(run.culture(), None);
        run.change(3, Some("de-DE"));
        run.change(5, Some("en-GB"));
        run.left(4);
        assert_eq!(run.culture(), Some("de-DE"), "the caller keeps what it set");
        run.left(2);
        assert_eq!(run.culture(), None);
    }

    #[test]
    fn evaluate_keeps_the_culture_only_with_format_9() {
        assert!(keeps_culture(
            ids::SYSTEM_EVALUATEDATEVARIABLE_1,
            &[Value::Text("1".into()), Value::Integer(9)]
        ));
        assert!(!keeps_culture(
            ids::SYSTEM_EVALUATEDATEVARIABLE_1,
            &[Value::Text("1".into())]
        ));
        assert!(!keeps_culture(ids::SYSTEM_FORMAT_1, &[Value::Integer(9)]));
    }
}
