//! The .NET current culture in a report: BC runs the report's code in the culture of its format region, the runner's .NET host
//! starts in en-US. Owns which reports and regions are measured; `Session::dotnet_ready` tells the host before a call.
//!
//! The rule, apart from the region of AL `Format` (`ReportState::format_region`, which a setter changes for the rest of the run):
//!
//! - The triggers after OnInitReport and the column expressions run in the region of the property or of the report variable;
//!   without one in the culture of the trigger that started the report, or en-US. After the report the old culture is back.
//! - `CurrReport.FormatRegion := r` counts until the procedure or trigger that set it ends.
//!
//! Pinned by corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion for OnPreReport and OnAfterGetRecord of a processing-only
//! report started by `Report.Run`, the regions de-DE and en-GB and the setter in OnPreReport itself. The rest runs through the
//! assumption `dotnet-report-region-culture` (corpus-pr@@:"DOT ReportCulture Tests").
//!
//! Not measured, so the host keeps its own culture as before: another region, OnPreRendering, a run or a save that renders, a
//! background session or page background task that a trigger starts.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// What [`Session::dotnet_region`] reads while the triggers of a report run.
pub(crate) struct ReportCulture {
    /// The region of the triggers, `None` for the host's own culture.
    region: Option<&'static str>,
    /// A run of the pinned kind: its OnPreReport and OnAfterGetRecord are clean.
    pinned: bool,
    /// What `CurrReport.FormatRegion :=` set, by the serial of the call that ran it.
    set: Vec<SetRegion>,
}

#[derive(Clone, Copy)]
struct SetRegion {
    call: u64,
    region: Option<&'static str>,
    pinned: bool,
}

/// The regions whose .NET texts are measured (corpus-pr@@:"DOT ReportCulture Tests"/ReportCulture_Regions), as the property or
/// the setter spells them. `None` for en-US, which is the host's own culture, and for any other region.
fn measured_region(region: &str) -> Option<&'static str> {
    [
        "de-DE", "en-GB", "en-AU", "fr-FR", "de-CH", "de-AT", "ja-JP", "es-ES", "da-DK", "nl-NL", "it-IT", "sv-SE",
        "nb-NO", "pt-BR",
    ]
    .into_iter()
    .find(|r| *r == region)
}

fn pinned_region(region: Option<&str>) -> bool {
    matches!(region, None | Some("de-DE" | "en-GB"))
}

impl Session {
    /// The triggers and data items of a run (`report_triggers_and_items`) in the report's .NET culture.
    pub(crate) fn report_in_its_culture(&mut self, run: &Run, schema: &Schema) -> Result<bool, Signal> {
        let culture = self.report_dotnet_culture(run, schema);
        let outer = std::mem::replace(&mut self.report.dotnet_culture, culture);
        let done = self.report_triggers_and_items(run, schema);
        self.report.dotnet_culture = outer;
        done
    }

    fn report_dotnet_culture(&self, run: &Run, schema: &Schema) -> Option<ReportCulture> {
        let report = schema.report();
        let measured = match run.dataset {
            true => self.report.dataset.as_ref().is_some_and(|d| d.xml),
            false => report.output.is_empty(),
        };
        if !measured {
            return None;
        }
        let of_variable = self.variable_culture_of(&run.base).and_then(|(_, _, region)| region);
        let own = of_variable.or_else(|| report.format_region.clone());
        let region = match own.as_deref() {
            Some(region) => measured_region(region),
            None => self.current_dotnet_region().0,
        };
        let by_run = self.report.report_preview_pinned.last() == Some(&ReportStart::Run);
        Some(ReportCulture {
            region,
            pinned: by_run && !run.dataset && run.exts.is_empty() && own.is_some() && pinned_region(region),
            set: Vec::new(),
        })
    }

    /// `CurrReport.FormatRegion := region` ran: .NET code follows it until the running procedure or trigger ends.
    pub(super) fn set_dotnet_region(&mut self, region: &str) {
        let Some(call) = self.call_stack.last().map(|f| f.serial) else {
            return;
        };
        // A nested report's OnInitReport, where `dotnet_culture` is still the outer report's: not measured.
        if self.report.report_init_depth.is_some() {
            return;
        }
        let in_on_pre_report = self.report.report_trigger == Some((self.depth, TrigKind::Pre));
        let by_run = self.report.report_preview_pinned.last() == Some(&ReportStart::Run);
        let language_set = self.report.curr_report_language.is_some();
        let region = measured_region(region);
        let Some(culture) = self.report.dotnet_culture.as_mut() else {
            return;
        };
        culture.set.retain(|s| s.call != call);
        culture.set.push(SetRegion {
            call,
            region,
            pinned: in_on_pre_report && by_run && !language_set && pinned_region(region),
        });
    }

    /// The region .NET code runs in now, and whether a pinned test measures it here.
    fn current_dotnet_region(&self) -> (Option<&'static str>, bool) {
        let Some(culture) = &self.report.dotnet_culture else {
            return (None, false);
        };
        let trigger = self.report.report_trigger.map(|(_, kind)| kind);
        // A background session or page background task is a session of its own.
        if trigger == Some(TrigKind::PreRendering) || self.background_session || self.pages.bg_worker.is_some() {
            return (None, false);
        }
        if !culture.set.is_empty() {
            let calls = self.call_stack.iter().rev();
            if let Some(s) = calls
                .filter_map(|f| culture.set.iter().find(|s| s.call == f.serial))
                .next()
            {
                return (s.region, s.pinned);
            }
        }
        let pinned = culture.pinned && matches!(trigger, Some(TrigKind::Pre | TrigKind::Row));
        (culture.region, pinned)
    }

    /// The region whose culture the next .NET call runs in, `None` for the host's own.
    pub(crate) fn dotnet_region(&self) -> Option<&'static str> {
        let (region, pinned) = self.current_dotnet_region();
        if region.is_some() && !pinned {
            assume(Assumption::DotNetReportRegionCulture);
        }
        region
    }
}
