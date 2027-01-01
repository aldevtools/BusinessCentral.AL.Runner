//! Which code runs with BC's space before AM and PM in .NET texts and which keeps the U+202F of .NET's own en-US data, because no
//! corpus test measures BC there. `Session::dotnet_ready` tells the .NET host before a call.
//!
//! Pinned with a plain space: the session (corpus:"LT DotNet DtAmPmSpace"/AmPm_ObjectNowAndCulture) and a report without a region
//! (corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion). Not measured, so .NET's text stays: a report with a `FormatRegion`
//! or `Language`, from the property, the variable or a trigger (its OnInitReport too), a request page, shown or not, and the
//! handlers of both. Report code outside a started run is the session's, on an assumption (`dotnet/time_text.rs`).

use super::*;

impl Session {
    /// The triggers and data items of a run (`report_triggers_and_items`), with .NET's own time texts when the report has a
    /// region or a language: its own, its variable's, or one that OnInitReport or the request page set. A report that a trigger
    /// starts takes them over from that trigger.
    pub(crate) fn report_in_its_culture(&mut self, run: &Run, schema: &Schema, at: Since) -> Result<bool, Signal> {
        let of_run = |w: &std::rc::Weak<_>| {
            let is = |i: &Inst| w.as_ptr() == Rc::as_ptr(i);
            is(&run.base) || run.exts.iter().any(|(i, _)| is(i))
        };
        let unmeasured = schema.report().format_region.is_some()
            || self.region_or_language_now()
            || self.report.dotnet_culture_set_before_run.iter().any(of_run);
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

    /// `f`, OnInitReport of the report whose `FormatRegion` property is in `region_in_init`.
    pub(super) fn init_report_in_its_culture<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> T {
        self.in_unmeasured_culture(self.report.region_in_init.is_some(), f)
    }

    /// `f`, code of a report beside its triggers: the triggers of a request page that is not shown, or a [ReportHandler]. Outside a
    /// started run the code is the session's (`report_code_outside_run`).
    pub(crate) fn beside_report_in_its_culture<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> T {
        self.in_unmeasured_culture(!self.report.report_preview_pinned.is_empty(), f)
    }

    /// Report code runs and no run has started: a procedure of a report variable, or what a call of a report builtin runs before a
    /// run or without one (the request page's OnInit, a [ReportHandler] that answers `RunRequestPage`). It has the session's
    /// culture, a time text there on an assumption (`dotnet/time_text.rs`).
    pub(crate) fn report_code_outside_run(&self) -> bool {
        self.report.report_preview_pinned.is_empty() && self.report_code_runs()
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

    fn region_or_language_now(&self) -> bool {
        let r = &self.report;
        r.format_region.is_some() || r.curr_report_language.is_some() || r.run_language.is_some()
    }

    /// The region whose .NET culture counts in place of the session's.
    pub(crate) fn dotnet_region(&self) -> Option<&'static str> {
        (self.report.dotnet_culture_unmeasured || self.region_or_language_now()).then_some("en-US")
    }
}
