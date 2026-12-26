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
//! assumption `dotnet-report-region-culture` (corpus-pr2908:"DOT ReportCulture Tests").
//!
//! Not measured ([`Culture::Unknown`]), so the host keeps its own culture as before: another region, OnPreRendering, a run or a
//! save that renders, a background session or page background task that a trigger starts. A text written there and read in a
//! served region (or the other way round) would give a wrong value, so one run with .NET calls in both is refused.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The culture some code of a report runs in.
#[derive(Clone, Copy, PartialEq)]
enum Culture {
    /// The host's own, en-US.
    Host,
    /// A measured region.
    Region(&'static str),
    /// Not measured: the host's own culture stands in for it.
    Unknown,
}

/// What [`Session::dotnet_region`] reads while the triggers of a report run.
pub(crate) struct ReportCulture {
    culture: Culture,
    /// Started by `Report.Run`, without a report extension: the only run a pinned test measures.
    plain: bool,
    /// The report has a region of its own.
    own: bool,
    /// What `CurrReport.FormatRegion :=` set, by the serial of the call that ran it.
    set: Vec<SetRegion>,
    calls: DotNetCalls,
}

/// Where .NET code ran since the outermost report started: in a measured region, and where the culture is unknown.
#[derive(Clone, Copy, Default)]
struct DotNetCalls {
    in_region: bool,
    in_unknown: bool,
}

#[derive(Clone, Copy)]
struct SetRegion {
    call: u64,
    culture: Culture,
    pinned: bool,
}

/// The culture of a region as the property or the setter spells it. The measured ones:
/// corpus-pr2908:"DOT ReportCulture Tests"/ReportCulture_Regions.
fn culture_of(region: &str) -> Culture {
    let measured = [
        "de-DE", "en-GB", "en-AU", "fr-FR", "de-CH", "de-AT", "ja-JP", "es-ES", "da-DK", "nl-NL", "it-IT", "sv-SE",
        "nb-NO", "pt-BR",
    ];
    match measured.into_iter().find(|r| *r == region) {
        Some(region) => Culture::Region(region),
        None if region == "en-US" => Culture::Host,
        None => Culture::Unknown,
    }
}

fn pinned_culture(culture: Culture) -> bool {
    matches!(culture, Culture::Host | Culture::Region("de-DE" | "en-GB"))
}

impl Session {
    /// The triggers and data items of a run (`report_triggers_and_items`) in the report's .NET culture.
    pub(crate) fn report_in_its_culture(&mut self, run: &Run, schema: &Schema) -> Result<bool, Signal> {
        let culture = self.report_dotnet_culture(run, schema);
        let outer = self.report.dotnet_culture.replace(culture);
        let done = self.report_triggers_and_items(run, schema);
        let ended = std::mem::replace(&mut self.report.dotnet_culture, outer);
        if let (Some(outer), Some(ended)) = (self.report.dotnet_culture.as_mut(), ended) {
            outer.calls = ended.calls;
        }
        done
    }

    fn report_dotnet_culture(&self, run: &Run, schema: &Schema) -> ReportCulture {
        let report = schema.report();
        let measured = match run.dataset {
            true => self.report.dataset.as_ref().is_some_and(|d| d.xml),
            false => report.output.is_empty(),
        };
        let of_variable = self.variable_culture_of(&run.base).and_then(|(_, _, region)| region);
        let own = of_variable.or_else(|| report.format_region.clone());
        let culture = match own.as_deref() {
            Some(region) => culture_of(region),
            None => self.current_dotnet_culture().0,
        };
        let by_run = self.report.report_preview_pinned.last() == Some(&ReportStart::Run);
        ReportCulture {
            culture: match culture {
                Culture::Region(_) if !measured => Culture::Unknown,
                culture => culture,
            },
            plain: by_run && !run.dataset && run.exts.is_empty(),
            own: own.is_some(),
            set: Vec::new(),
            calls: self
                .report
                .dotnet_culture
                .as_ref()
                .map_or_else(DotNetCalls::default, |c| c.calls),
        }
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
        let culture = culture_of(region);
        let Some(report) = self.report.dotnet_culture.as_mut() else {
            return;
        };
        report.set.retain(|s| s.call != call);
        report.set.push(SetRegion {
            call,
            culture,
            pinned: in_on_pre_report && report.plain && pinned_culture(culture),
        });
    }

    /// The culture .NET code runs in now, and whether a pinned test measures it here.
    fn current_dotnet_culture(&self) -> (Culture, bool) {
        let Some(report) = &self.report.dotnet_culture else {
            return (Culture::Host, false);
        };
        let set = self
            .call_stack
            .iter()
            .rev()
            .find_map(|f| report.set.iter().find(|s| s.call == f.serial));
        let trigger = self.report.report_trigger.map(|(_, kind)| kind);
        let (culture, pinned) = match set {
            Some(s) => (s.culture, s.pinned),
            None => {
                let in_pinned_trigger = matches!(trigger, Some(TrigKind::Pre | TrigKind::Row));
                (
                    report.culture,
                    report.plain && report.own && in_pinned_trigger && pinned_culture(report.culture),
                )
            }
        };
        // A background session or page background task is a session of its own.
        let unmeasured =
            trigger == Some(TrigKind::PreRendering) || self.background_session || self.pages.bg_worker.is_some();
        match culture {
            Culture::Region(_) if unmeasured => (Culture::Unknown, false),
            culture => (culture, pinned && self.report.curr_report_language.is_none()),
        }
    }

    /// The region whose culture the next .NET call runs in, `None` for the host's own. Refuses a report run with .NET calls in a
    /// measured region and where the culture is unknown.
    pub(crate) fn dotnet_region(&mut self) -> Result<Option<&'static str>, Signal> {
        let (culture, pinned) = self.current_dotnet_culture();
        let Some(report) = self.report.dotnet_culture.as_mut() else {
            return Ok(None);
        };
        report.calls.in_region |= matches!(culture, Culture::Region(_));
        report.calls.in_unknown |= culture == Culture::Unknown;
        if report.calls.in_region && report.calls.in_unknown {
            return unsupported(
                "a DotNet call in a report run that mixes a format region with known .NET texts and one without",
            );
        }
        let Culture::Region(region) = culture else {
            return Ok(None);
        };
        if !pinned {
            assume(Assumption::DotNetReportRegionCulture);
        }
        Ok(Some(region))
    }
}
