//! The .NET culture of a report's code. `Session::dotnet_ready` tells the .NET host before a call.
//!
//! Three kinds of code:
//!
//! - The session's culture, en-US with BC's space before AM and PM: outside a report
//!   (corpus:"LT DotNet DtAmPmSpace"/AmPm_ObjectNowAndCulture) and in a report without a region.
//! - The culture of the region (corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion): a report whose code stands in measured
//!   places only (`ir::Report::region_culture`), started by the static `Report.Run` outside another report ([`RegionRun`]).
//! - Not measured: every other report with a `FormatRegion` or `Language`, from the property, the variable or a trigger, a report
//!   that such a report starts, and a request page with its handler. .NET's own en-US texts stay there, with U+202F.

use super::*;

/// A run in the culture of its region: de-DE from the property, and what OnPreReport set, which ends with that trigger.
pub(crate) struct RegionRun {
    property: Option<&'static str>,
    set: Option<&'static str>,
}

impl Session {
    /// The triggers and data items of a run (`report_triggers_and_items`), with .NET's own time texts when the report has a
    /// region or a language: its own, its variable's, or one that OnInitReport or the request page set. A report that a trigger
    /// starts takes them over from that trigger.
    pub(crate) fn report_in_its_culture(&mut self, run: &Run, schema: &Schema) -> Result<bool, Signal> {
        let of_run = |w: &std::rc::Weak<_>| {
            let is = |i: &Inst| w.as_ptr() == Rc::as_ptr(i);
            is(&run.base) || run.exts.iter().any(|(i, _)| is(i))
        };
        let unmeasured = schema.report().format_region.is_some()
            || self.region_or_language_now()
            || self.report.dotnet_culture_set_before_run.iter().any(of_run)
            || self.report.dotnet_region_run.is_some();
        let in_region = self.runs_in_its_region(run, schema).then(|| RegionRun {
            property: schema.report().format_region.is_some().then_some("de-DE"),
            set: None,
        });
        let unmeasured = unmeasured && in_region.is_none();
        let outer = std::mem::replace(&mut self.report.dotnet_region_run, in_region);
        let done = self.in_unmeasured_culture(unmeasured, |s| s.report_triggers_and_items(run, schema));
        self.report.dotnet_region_run = outer;
        done
    }

    /// The run is the measured one: the static `Report.Run` without a request page, outside any other report, of a report whose
    /// code `region_culture_report` admits.
    fn runs_in_its_region(&self, run: &Run, schema: &Schema) -> bool {
        let r = &self.report;
        schema.report().region_culture
            && !run.dataset
            && run.exts.is_empty()
            && matches!(r.report_preview_pinned[..], [ReportStart::Run])
            && !(r.run_modal || r.run_by_variable || r.dotnet_culture_unmeasured)
            && !r.report_running.last().is_some_and(|x| x.shows_page)
    }

    /// `f`, with .NET's own time texts when `unmeasured`.
    pub(crate) fn in_unmeasured_culture<T>(&mut self, unmeasured: bool, f: impl FnOnce(&mut Self) -> T) -> T {
        let outer = self.report.dotnet_culture_unmeasured;
        self.report.dotnet_culture_unmeasured |= unmeasured;
        let done = f(self);
        self.report.dotnet_culture_unmeasured = outer;
        done
    }

    /// `CurrReport.FormatRegion :=` or `CurrReport.Language :=` ran in code of `running`: the rest of the run is not measured,
    /// `en-US` included, which reads back as no region. OnInitReport and the request page end before the run and are noted for it.
    /// Outside a report no caller would end it.
    pub(super) fn report_culture_set(&mut self, running: &Inst, region: Option<&Value>) {
        if self.runs_measured_code()
            && let (Some(run), Some(Value::Text(t) | Value::Code(t))) = (&mut self.report.dotnet_region_run, region)
        {
            run.set = ["de-DE", "en-GB"].into_iter().find(|r| *r == t.as_str());
            return;
        }
        self.report.dotnet_culture_unmeasured |= !self.report.report_preview_pinned.is_empty();
        let noted = &mut self.report.dotnet_culture_set_before_run;
        noted.retain(|w| w.strong_count() > 0 && w.as_ptr() != Rc::as_ptr(running));
        noted.push(Rc::downgrade(running));
    }

    fn region_or_language_now(&self) -> bool {
        let r = &self.report;
        r.format_region.is_some() || r.curr_report_language.is_some() || r.run_language.is_some()
    }

    /// The code running now belongs to the report of `dotnet_region_run`: not to OnInitReport or the request page of a report that
    /// one starts, and not to a background session or page background task, which is a session of its own.
    fn runs_measured_code(&self) -> bool {
        self.report.dotnet_region_run.is_some()
            && self.report.report_preview_pinned.len() == 1
            && !self.report.dotnet_culture_unmeasured
            && !self.background_session
            && self.pages.bg_worker.is_none()
    }

    /// The region whose .NET culture counts in place of the session's; `en-US` stands for .NET's own en-US texts.
    pub(crate) fn dotnet_region(&self) -> Option<&'static str> {
        if let Some(run) = &self.report.dotnet_region_run
            && self.runs_measured_code()
        {
            let in_pre = matches!(self.report.report_trigger, Some((_, TrigKind::Pre)));
            return run.set.filter(|_| in_pre).or(run.property);
        }
        (self.report.dotnet_culture_unmeasured || self.region_or_language_now()).then_some("en-US")
    }
}
