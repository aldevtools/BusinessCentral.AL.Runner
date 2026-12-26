//! Which code runs with BC's space before AM and PM in .NET texts and which keeps the U+202F of .NET's own en-US data, because no
//! corpus test measures BC there. `Session::dotnet_ready` tells the .NET host before a call.
//!
//! Pinned with a plain space: the session (corpus:"LT DotNet DtAmPmSpace"/AmPm_ObjectNowAndCulture) and a report without a region
//! (corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion). Not measured, so .NET's text stays: a report with a `FormatRegion`
//! or `Language`, from the property, the variable or a trigger, and a request page with its handler.

use super::*;

impl Session {
    /// The triggers and data items of a run (`report_triggers_and_items`), with .NET's own time texts when the report has a
    /// region. A report that a trigger starts takes them over from that trigger.
    pub(crate) fn report_in_its_culture(&mut self, run: &Run, schema: &Schema) -> Result<bool, Signal> {
        let region = schema.report().format_region.is_some();
        self.in_unmeasured_culture(region, |s| s.report_triggers_and_items(run, schema))
    }

    /// `f`, with .NET's own time texts when `unmeasured`.
    pub(crate) fn in_unmeasured_culture<T>(&mut self, unmeasured: bool, f: impl FnOnce(&mut Self) -> T) -> T {
        let outer = self.report.dotnet_culture_unmeasured;
        self.report.dotnet_culture_unmeasured |= unmeasured;
        let done = f(self);
        self.report.dotnet_culture_unmeasured = outer;
        done
    }

    /// `CurrReport.FormatRegion :=` ran: the rest of the run is not measured, `en-US` included, which reads back as no region.
    /// In OnInitReport no run would end it.
    pub(super) fn report_region_set(&mut self) {
        if self.report.report_init_depth.is_none() {
            self.report.dotnet_culture_unmeasured = true;
        }
    }

    /// The region whose .NET culture counts in place of the session's.
    pub(crate) fn dotnet_region(&self) -> Option<&'static str> {
        let r = &self.report;
        let unmeasured = r.dotnet_culture_unmeasured
            || r.format_region.is_some()
            || r.curr_report_language.is_some()
            || r.run_language.is_some();
        unmeasured.then_some("en-US")
    }
}
