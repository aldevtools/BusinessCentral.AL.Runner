//! The state a started report runs in: its language, region, format and place among the running reports, set before its code
//! and put back after it. Entry point: `report_in_setup`, for every start that is not a SaveAs, the run inside a
//! `RunRequestPage` whose request page refused to close included.

use super::*;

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
        // The language and region a trigger sets belong to this run (corpus:"LT PnC Report Language"/Language_Invalid starts three
        // runs with no language set after Language_SetAndRead set one).
        let outer_region = self.report.format_region.take();
        let outer_property = std::mem::take(&mut self.report.region_property);
        // A report without output (a processing-only one) with `FormatRegion = 'de-DE'` formats in that region in its triggers when
        // Run, RunModal or Execute starts it, as a SaveAs does (corpus:"BD Region Tests"/BdProperty_De_RunRunModalExecute, corpus:"BD Region Tests"/BdProperty_De_SaveAsPdfWord
        // BdProperty_De_RunRunModalExecute); no other region is pinned for a run. After a refused close the property keeps its
        // refusal: its request page formatted in that region too, and here the page has closed.
        if let Some(r) = schema
            .report()
            .format_region
            .as_deref()
            .filter(|r| *r == "de-DE" && schema.report().output.is_empty() && entry != Entry::Vetoed)
        {
            self.report.format_region = Some(r.to_string());
            self.report.region_property = true;
        }
        let run_language = variable_language.or(self.report.run_language);
        let outer_language = self.begin_report_language(inst, run_language, variable_language.is_some());
        let world = self.tx.tx_world + usize::from(entry != Entry::Vetoed);
        // Only a Run or RunModal is pinned as running for a nested RunModal (corpus:"LT Y40 BRR Tests"/Y40_BareRequestOptionsPage_Caption).
        self.report.report_running.push(crate::state::RunningReport {
            inst: Rc::downgrade(inst),
            by_run: matches!(entry, Entry::Run | Entry::Vetoed),
            after_veto: entry == Entry::Vetoed,
            shows_page,
            answers_getter: matches!(entry, Entry::Run | Entry::Execute(_)),
            depth: self.depth,
            page_triggers: self.pages.trigger_kinds.len(),
            typed_world: transaction_world::typed_world(schema, enters, world),
            request_page: Default::default(),
        });
        let ran = body(self, shows_page);
        self.report.report_running.pop();
        self.report.format_region = outer_region;
        self.report.region_property = outer_property;
        self.end_report_language(outer_language);
        self.report.report_preview_pinned.pop();
        self.pop_format();
        self.ext_close_run_ended(inst, &ran)?;
        ran
    }

    /// Whether the innermost run is the one inside a `RunRequestPage` whose close was refused: what its OnPreReport does to the
    /// view of a data item, the key included, is gone at OnPreDataItem (corpus-pr3194:"QCL Run Tests"/View_Key_PreReport,
    /// corpus-pr3194:"QCL Run Tests"/View_Group0_PreReport).
    pub(crate) fn runs_after_veto(&self) -> bool {
        self.report.report_running.last().is_some_and(|r| r.after_veto)
    }
}
