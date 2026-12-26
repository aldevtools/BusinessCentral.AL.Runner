//! The .NET current culture inside a report trigger: BC switches it to the report's format region, the runner's .NET host
//! starts in en-US. Owns which triggers and regions are measured; `Session::dotnet_ready` tells the host before a call.
//!
//! Measured (corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion, a processing-only report started by `Report.Run`, the
//! .NET calls in a codeunit the trigger calls):
//!
//! | place | culture |
//! |---|---|
//! | OnPreReport and OnAfterGetRecord with `FormatRegion = 'de-DE'` | de-DE |
//! | the same triggers without the property | en-US |
//! | OnPreReport after `CurrReport.FormatRegion := 'en-GB'` or `'de-DE'` | that region |
//! | OnAfterGetRecord after such an OnPreReport | the property's again, though AL `Format` keeps the new region |
//! | after the report | en-US |
//!
//! Every other trigger, region and way to start a report keeps the host's own culture: no pinned test measures it.

use super::*;

/// What `Session::dotnet_region` reads while a measured trigger runs.
#[derive(Clone, Copy)]
pub(crate) struct TriggerCulture {
    /// How many reports ran when the trigger started: a report it starts has its own culture.
    reports: usize,
    /// The region, `None` for the host's own culture.
    region: Option<&'static str>,
    /// The call depth at which `CurrReport.FormatRegion :=` is measured to set the region: the OnPreReport trigger itself.
    set_at: Option<usize>,
}

/// The regions whose .NET culture is measured, as the property or the setter spells them.
fn measured_region(region: &str) -> Option<&'static str> {
    ["de-DE", "en-GB"].into_iter().find(|r| *r == region)
}

impl Session {
    /// The culture a trigger of report object `object` starts with, `None` where no pinned test measures it.
    pub(super) fn trigger_dotnet_culture(&self, object: usize, kind: TrigKind) -> Option<TriggerCulture> {
        let o = &self.engine.program.objects[object];
        // A trigger of a report extension belongs to another object: not measured.
        let report = o.report.as_ref().filter(|_| o.is_kind(al_ir::ObjKind::Report))?;
        if self.report.report_preview_pinned.last() != Some(&ReportStart::Run) || !report.output.is_empty() {
            return None;
        }
        let set_at = match kind {
            TrigKind::Pre => Some(self.depth + 1),
            TrigKind::Row => None,
            _ => return None,
        };
        Some(TriggerCulture {
            reports: self.report.report_preview_pinned.len(),
            region: report.format_region.as_deref().and_then(measured_region),
            set_at,
        })
    }

    /// `CurrReport.FormatRegion := region` ran: the .NET culture follows it until the trigger ends.
    pub(super) fn set_dotnet_region(&mut self, region: &str) {
        let depth = self.depth;
        let language_set = self.report.curr_report_language.is_some();
        if let Some(culture) = self.report.dotnet_culture.as_mut() {
            culture.region = measured_region(region).filter(|_| culture.set_at == Some(depth) && !language_set);
        }
    }

    /// The region whose culture .NET code runs in now, `None` for the host's own. A background session or page background
    /// task the trigger starts is a session of its own.
    pub(crate) fn dotnet_region(&self) -> Option<&'static str> {
        let culture = self.report.dotnet_culture?;
        let same_report = culture.reports == self.report.report_preview_pinned.len();
        let own_session = self.background_session || self.pages.bg_worker.is_some();
        culture.region.filter(|_| same_report && !own_session)
    }
}
