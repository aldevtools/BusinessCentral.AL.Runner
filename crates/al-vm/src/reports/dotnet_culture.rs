//! The .NET culture of a report's code. `Session::dotnet_ready` tells the .NET host before a call.
//!
//! Three kinds of code:
//!
//! - The session's culture, en-US with BC's space before AM and PM: outside a report
//!   (corpus:"LT DotNet DtAmPmSpace"/AmPm_ObjectNowAndCulture), in report code outside a started run, in the OnInitReport, the
//!   OnInit of a request page that is not shown and the [ReportHandler] of any report, and in a started run of a report without a
//!   region: its triggers, its shown request page and the handler, however the run starts and whatever its layout. The merged
//!   corpus pins the triggers of [`Session::pinned_trigger`]; `Session::assumed_time_text` names the assumption for the rest.
//! - The triggers of a started run of a report without output, with the region de-DE from its property or with a region that a
//!   trigger sets ([`RegionRun`]). corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion pins OnPreReport and OnAfterGetRecord in
//!   a static `Report.Run`; the rest runs on the assumption `dotnet-report-region-culture` (`dotnet/region_text.rs`).
//! - Every other trigger, shown request page and handler of a report with a region, and a report that a trigger of it starts:
//!   .NET's own en-US texts stay there, with U+202F.
//!
//! A region comes from the property `FormatRegion`, from the variable, or from code of the report. A language, of the session, the
//! variable or the report, does not count (corpus-pr2908:"DOT RcTimes Tests"/RcTimes_LanguageSet_Run, RcTimes_Languages_Run,
//! corpus-pr2908:"DOT ReportCulture Tests"/ReportCulture_LanguageThenSetter).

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
    /// `GlobalLanguage` when the run started. The probes change it only before a run.
    language: i32,
    /// An operation ran that only the probe has in a trigger after the setter's ([`After::KeptInProbe`]).
    by_probe: bool,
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
    /// region that is not measured: its own, its variable's, or one that OnInitReport or the request page set. A report that a
    /// trigger starts has one when that trigger's report has.
    pub(crate) fn report_in_its_culture(&mut self, run: &Run, schema: &Schema, at: Since) -> Result<bool, Signal> {
        let set = std::iter::once(&run.base)
            .chain(run.exts.iter().map(|(i, _)| i))
            .any(|i| self.region_set_on(i));
        let in_region = self.region_run(run, schema).filter(|_| !set);
        let unmeasured =
            in_region.is_none() && (set || self.has_region(schema.report()) || self.started_by_region_run());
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
        let static_run = matches!(r.report_preview_pinned[..], [ReportStart::Run])
            && !(r.run_modal || r.run_by_variable)
            && !r.report_running.last().is_some_and(|x| x.shows_page);
        // Another session language is measured in a static `Report.Run` (corpus-pr2908:"DOT RcTimes Tests"/RcTimes_Languages_Run_PropertyDe).
        let measured = (static_run || self.global_language() == 1033)
            && !run.dataset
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
            static_run,
            language: self.global_language(),
            by_probe: false,
        })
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
        let unmeasured = self.has_region(report) || self.region_set_on(inst);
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

    /// `CurrReport.FormatRegion := region` ran in code of `running`. A measured
    /// region counts until the procedure or trigger ends. After any other one the rest of the run is not measured, `en-US`
    /// included, which reads back as no region. OnInitReport and the request page end before the run and are noted for it; a
    /// later run of the same variable keeps .NET's text too.
    /// Outside a report no caller would end it.
    pub(super) fn report_culture_set(&mut self, running: &Inst, region: &Value) {
        if let (Value::Text(t) | Value::Code(t), true) = (region, self.in_region_run()) {
            let set = self.measured_setter(t.as_str());
            let depth = self.depth;
            // In the trigger itself: the merged corpus sets none in a procedure.
            let in_pre = matches!(self.report.report_trigger, Some((d, TrigKind::Pre)) if d == depth);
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
            // A text that the code writes now must read back the same in a later trigger.
            self.report.dotnet_culture_unmeasured |= set == UNMEASURED;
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
            && !(self.report.run_modal || self.report.run_by_variable)
            && self.global_language() == 1033;
        match (t, self.report.report_trigger.map(|(_, kind)| kind)) {
            ("de-DE", Some(TrigKind::Pre)) if by_run => Some("de-DE"),
            ("en-GB", Some(TrigKind::Pre | TrigKind::PreItem | TrigKind::Row | TrigKind::PostItem)) if by_run => {
                Some("en-GB")
            }
            _ => UNMEASURED,
        }
    }

    /// A builtin runs in a trigger after one that set a region ([`after_builtin`]).
    #[inline]
    pub(crate) fn culture_after_builtin(&mut self, id: BuiltinId, values: &[Value]) {
        if let Some(run) = &mut self.report.dotnet_region_run
            && run.texts != run.culture()
        {
            let to = match after_builtin(id, values) {
                After::Kept => return,
                After::KeptInProbe => {
                    run.by_probe = true;
                    return;
                }
                // AL's own texts follow a language that is set; which culture .NET gets then is not measured.
                After::OfTexts if self.report.curr_report_language.is_none() => run.texts,
                After::OfTexts | After::Unmeasured => UNMEASURED,
            };
            run.change(self.depth, to);
        }
    }

    /// The report has a region now: the property, one that a SaveAs gave it, or one that a trigger set.
    fn has_region(&self, report: &ir::Report) -> bool {
        report.format_region.is_some() || self.report.format_region.is_some()
    }

    /// The variable of report `inst`, its OnInitReport, its request page or an earlier run set a region.
    fn region_set_on(&self, inst: &Inst) -> bool {
        let noted = &self.report.dotnet_culture_set_before_run;
        noted.iter().any(|w| w.as_ptr() == Rc::as_ptr(inst))
            || self
                .variable_culture_of(inst)
                .is_some_and(|(_, _, region)| region.is_some())
    }

    /// A trigger of a measured run with a region started the code: another report, or a session.
    fn started_by_region_run(&self) -> bool {
        let run = self.report.dotnet_region_run.as_ref();
        run.is_some_and(RegionRun::any_region)
            && (self.report.report_preview_pinned.len() > 1 || self.in_started_session())
    }

    fn in_started_session(&self) -> bool {
        self.background_session || self.pages.bg_worker.is_some()
    }

    /// The code running now belongs to the triggers of `dotnet_region_run`: not to OnInitReport or the
    /// request page of a report that one starts, and not to a background session or page background task, which is a session of its own.
    fn in_region_run(&self) -> bool {
        self.report.dotnet_region_run.is_some()
            && self.report.report_preview_pinned.len() == 1
            && !self.report.dotnet_culture_unmeasured
            && !self.in_started_session()
    }

    /// The region whose .NET culture counts in place of the session's; `en-US` stands for .NET's own en-US texts.
    pub(crate) fn dotnet_region(&self) -> Option<&'static str> {
        match &self.report.dotnet_region_run {
            Some(run) if self.in_region_run() => {
                if run.any_region() && run.language != self.global_language() {
                    return UNMEASURED;
                }
                run.culture()
            }
            _ if self.report.dotnet_culture_unmeasured || self.started_by_region_run() => UNMEASURED,
            _ => None,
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
                && !run.by_probe
                && self.global_language() == 1033
                && self.report.curr_report_language.is_none()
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

/// What a builtin does to the .NET culture when AL's own texts have another region.
#[derive(Debug, PartialEq)]
enum After {
    Kept,
    /// Kept too, but only the probe has the operation there.
    KeptInProbe,
    /// The region of AL's texts, for the rest of the procedure.
    OfTexts,
    /// Not measured: .NET's own en-US texts.
    Unmeasured,
}

/// The two lists of corpus-pr2908:"DOT RcConv Tests"/ReportCulture_RowAfterOperation_RegionSetInOnPreReport and
/// _PropertyAndOtherRegionSet, each operation with the values it has there. `Evaluate` with format 9 is measured into a Date, and
/// into a DateTime by corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion.
fn after_builtin(id: BuiltinId, values: &[Value]) -> After {
    let number = |v: &Value| matches!(v, Value::Integer(_) | Value::Decimal(_));
    let text = |v: &Value| matches!(v, Value::Text(_));
    let when = |measured: bool, then: After| if measured { then } else { After::Unmeasured };
    match id {
        ids::SYSTEM_FORMATXMLNODE_1 => After::Unmeasured,
        ids::SYSTEM_EVALUATEDATEVARIABLE_1 => when(matches!(values.last(), Some(Value::Integer(9))), After::Kept),
        ids::SYSTEM_CALCDATE_1 | ids::SYSTEM_CALCDATE_2 => {
            when(matches!(values, [Value::Text(_), Value::Date(..)]), After::OfTexts)
        }
        ids::TEXT_STRSUBSTNO_1 => match values {
            [_] => After::KeptInProbe,
            [_, v] if text(v) => After::KeptInProbe,
            [_, v] => when(number(v), After::OfTexts),
            _ => After::Unmeasured,
        },
        ids::RECORD_SETRANGE_1 => when(matches!(values, [_, Value::Integer(_)]), After::KeptInProbe),
        ids::RECORD_SETFILTER_1 => when(
            matches!(values, [_, Value::Text(_)] | [_, Value::Text(_), Value::Integer(_)]),
            After::KeptInProbe,
        ),
        // The reads, not the assignments.
        ids::SYSTEM_GLOBALLANGUAGE_1
        | ids::SYSTEM_WORKDATE_1
        | ids::REPORT_LANGUAGE_1
        | ids::REPORT_FORMATREGION_1
        | ids::RECORD_NEXT_1
        | ids::RECORD_FINDSET_1 => when(values.is_empty(), After::KeptInProbe),
        // Without the argument: an invariant text leaves the culture (measured for a Decimal).
        ids::INTEGER_TOTEXT_1
        | ids::DECIMAL_TOTEXT_1
        | ids::DATE_TOTEXT_1
        | ids::BOOLEAN_TOTEXT_1
        | ids::GUID_TOTEXT_1
        | ids::RECORD_GETPOSITION_1 => when(values.is_empty(), After::OfTexts),
        ids::TEXT_STRLEN_1
        | ids::TEXT_STRPOS_1
        | ids::TEXT_COPYSTR_1
        | ids::TEXT_UPPERCASE_1
        | ids::TEXT_CONVERTSTR_1
        | ids::TEXT_DELCHR_1
        | ids::TEXT_PADSTR_1
        | ids::TEXT_REPLACE_1
        | ids::TEXT_CONTAINS_1 => After::Kept,
        ids::TEXT_INCSTR_1
        | ids::TEXT_SELECTSTR_1
        | ids::SYSTEM_DATE2DMY_1
        | ids::SYSTEM_CREATEDATETIME_1
        | ids::SYSTEM_DT2DATE_1
        | ids::SYSTEM_TODAY_1
        | ids::SYSTEM_CURRENTDATETIME_1
        | ids::SYSTEM_ROUND_1
        | ids::SYSTEM_CREATEGUID_1
        | ids::SYSTEM_SLEEP_1
        | ids::SYSTEM_RANDOM_1
        | ids::DATABASE_COMPANYNAME_1
        | ids::DATABASE_USERID_1
        | ids::RECORD_FINDFIRST_1
        | ids::RECORD_GET_1
        | ids::RECORD_COUNT_1
        | ids::RECORD_FIELDCAPTION_1
        | ids::RECORD_TABLECAPTION_1 => After::KeptInProbe,
        _ => when(
            matches!(id.written_base(), ids::SYSTEM_FORMAT_1 | ids::SYSTEM_FORMAT_2),
            After::OfTexts,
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
            language: 1033,
            by_probe: false,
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
    fn an_operation_counts_only_with_the_values_it_is_measured_with() {
        let text = || Value::Text("1".into());
        let nine = Value::Integer(9);
        for (id, values, after) in [
            (
                ids::SYSTEM_EVALUATEDATEVARIABLE_1,
                vec![text(), nine.clone()],
                After::Kept,
            ),
            (ids::SYSTEM_EVALUATEDATEVARIABLE_1, vec![text()], After::Unmeasured),
            (ids::SYSTEM_FORMAT_1, vec![nine.clone()], After::OfTexts),
            (ids::TEXT_STRSUBSTNO_1, vec![text(), text()], After::KeptInProbe),
            (ids::TEXT_STRSUBSTNO_1, vec![text(), nine.clone()], After::OfTexts),
            (
                ids::TEXT_STRSUBSTNO_1,
                vec![text(), nine.clone(), text()],
                After::Unmeasured,
            ),
            (ids::SYSTEM_WORKDATE_1, vec![], After::KeptInProbe),
            (ids::SYSTEM_WORKDATE_1, vec![nine], After::Unmeasured),
            (ids::RECORD_GETFILTER_1, vec![], After::Unmeasured),
            (ids::DATE_TOTEXT_1, vec![], After::OfTexts),
            (ids::DATE_TOTEXT_1, vec![Value::Boolean(true)], After::Unmeasured),
            (ids::RECORD_GETPOSITION_1, vec![], After::OfTexts),
            (
                ids::RECORD_GETPOSITION_1,
                vec![Value::Boolean(false)],
                After::Unmeasured,
            ),
        ] {
            assert_eq!(after_builtin(id, &values), after, "{id} {values:?}");
        }
    }
}
