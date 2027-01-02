//! The state a started report runs in: its language, region, format and place among the running reports, set before its code
//! and put back after it. Entry point: `report_in_setup`, for every start that is not a SaveAs, the run inside a
//! `RunRequestPage` whose request page refused to close included.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Runs `body` as the report `inst` that `entry` starts; it gets whether the run shows its request page. `enters`: the run
    /// enters a transaction world. The world of an `Entry::Vetoed` run is the one its `RunRequestPage` is in already.
    pub(super) fn report_in_setup(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        entry: Entry,
        window: bool,
        enters: bool,
        body: impl FnOnce(&mut Self, bool) -> Result<bool, Signal>,
    ) -> Result<bool, Signal> {
        self.report.print_only_if_detail = false;
        let variable_language = self.run_variable_language(inst)?;
        let shows_page = self.note_report_start(entry == Entry::Run, window);
        self.report.report_preview_pinned.push(match entry {
            Entry::Run | Entry::Vetoed => crate::state::ReportStart::Run,
            Entry::Execute(_) | Entry::Print => crate::state::ReportStart::Execute,
        });
        self.push_run_format(inst, &entry, shows_page);
        let outer_region = self.enter_report_region(schema);
        let run_language = variable_language.or(self.report.run_language);
        let outer_language = self.begin_report_language(inst, run_language, variable_language.is_some());
        let world = self.tx.tx_world + usize::from(entry != Entry::Vetoed);
        // Only a Run or RunModal is pinned as running for a nested RunModal (corpus:"LT Y40 BRR Tests"/Y40_BareRequestOptionsPage_Caption).
        self.report.report_running.push(crate::state::RunningReport {
            inst: Rc::downgrade(inst),
            by_run: matches!(entry, Entry::Run | Entry::Vetoed),
            shows_page,
            answers_getter: matches!(entry, Entry::Run | Entry::Execute(_)),
            depth: self.depth,
            page_triggers: self.pages.trigger_kinds.len(),
            typed_world: transaction_world::typed_world(schema, enters, world),
            request_page: Default::default(),
            preview_action: None,
        });
        let ran = body(self, shows_page);
        self.report.report_running.pop();
        self.leave_report_region(outer_region);
        self.end_report_language(outer_language);
        self.report.report_preview_pinned.pop();
        self.pop_format();
        self.ext_close_run_ended(inst, &ran)?;
        ran
    }

    /// Puts the region of the FormatRegion property of `schema` in force and gives the region before it, for
    /// `leave_report_region`. The language and region a trigger sets belong to this run (corpus:"LT PnC Report Language"/Language_Invalid
    /// starts three runs with no language set after Language_SetAndRead set one).
    fn enter_report_region(&mut self, schema: &Schema) -> OuterRegion {
        let outer = OuterRegion {
            region: self.report.format_region.take(),
            property: std::mem::take(&mut self.report.region_property),
        };
        // A report without output (a processing-only one) with `FormatRegion = 'de-DE'` formats in that region in its triggers when
        // Run, RunModal or Execute starts it, as a SaveAs does (corpus:"BD Region Tests"/BdProperty_De_RunRunModalExecute, corpus:"BD Region Tests"/BdProperty_De_SaveAsPdfWord
        // BdProperty_De_RunRunModalExecute), and as its RunRequestPage does (`request_page_in_region`, and the run after a refused
        // close: corpus-pr3257:"QCL View Tests"/Region_Params); no other region is pinned for a run.
        if let Some(r) = pinned_region(schema) {
            self.report.format_region = Some(r.to_string());
            self.report.region_property = true;
        }
        outer
    }

    fn leave_report_region(&mut self, outer: OuterRegion) {
        self.report.format_region = outer.region;
        self.report.region_property = outer.property;
    }

    /// Runs `page`, the request page of a `RunRequestPage`, in the region of the report's FormatRegion property: its triggers and
    /// its handler format in it, however the page closes; OnInitReport ran before it in the caller's region
    /// (corpus-pr3257:"QCL View Tests"/Region_Params, corpus-pr3257:"QCL Region Tests"/Region_Static_Ok,
    /// corpus-pr3257:"QCL Region Tests"/Region_Static_Cancel, corpus-pr3257:"QCL Region Tests"/Region_Static_Error). A report without the measured
    /// region keeps the region it has.
    pub(super) fn request_page_in_region<T>(&mut self, schema: &Schema, page: impl FnOnce(&mut Self) -> T) -> T {
        if pinned_region(schema).is_none() {
            return page(self);
        }
        assume(Assumption::RequestPageQueryCloseFalseHandler);
        let outer = self.enter_report_region(schema);
        let closed = page(self);
        self.leave_report_region(outer);
        closed
    }
}

/// The region in force before a report's own (`Session::enter_report_region`).
struct OuterRegion {
    region: Option<String>,
    property: bool,
}

/// The FormatRegion property of `schema` where a run without output is measured with it.
fn pinned_region(schema: &Schema) -> Option<&str> {
    let report = schema.report();
    (report.format_region.as_deref()).filter(|r| *r == "de-DE" && report.output.is_empty())
}
