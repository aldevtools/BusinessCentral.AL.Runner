//! The end of a report run, for a run and a save alike: the one step list after the data items (`Session::end_of_run`).
//! The order was measured for every start and output (corpus-pr3091:"Test Report Ready Matrix", assumption
//! `report-document-ready-event`): the document and its event, OnPostReport of the report, OnPostReport of its extensions.

use super::{Flow, Run, Schema, Session, Signal, TrigKind};
use crate::dataset::Dataset;
use crate::dispatch::BoundAt;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// `at`: the bindings when the run started. An error the subscriber of the event raises ends the run at the first step:
    /// `items_done` is not set, so nobody takes it for an error of OnPostReport.
    pub(super) fn end_of_run(&mut self, run: &Run, schema: &Schema, at: BoundAt) -> Result<(), Signal> {
        let unheard = self.document_without_subscriber(run, schema, at);
        // Neither ReportManagement's event nor the platform's has a subscriber yet.
        let quiet = unheard && !self.document_ready_is_seen(at);
        // BC makes the document here: what OnPostReport removes was there for its subscribers.
        let since = self.since(at, false);
        let before = self.note_report_management_state(schema)?;
        self.hand_over_document(run, schema, at)?;
        let after = self.note_report_management_state(schema)?;
        // A run has no later check when OnPostReport errors; a save keeps the answer for the row it ends in.
        if (before || after) && !run.dataset {
            self.refuse_rebound_run_events(schema, since)?;
        }
        // A raise still to come calls whoever is bound then, so it leaves nobody out.
        let late = run.dataset && self.report.dataset.as_ref().is_some_and(Dataset::raises_after_run);
        self.save_items_done(run);
        if let Some(r) = schema.report().on_post {
            let flow = self.report_trigger_call(run.object, r, run.base.clone(), TrigKind::PostReport)?;
            // A Quit there skips OnPostReport of the extensions; the document stays
            // (corpus-pr3091:"Test Report Ready Matrix"/QuitInOnPostReport_ExtendedReport_SkipsExtensionOnPostReport).
            if flow == Some(Flow::Quit) && extension_has_on_post(run) {
                assume(Assumption::ReportDocumentReadyEvent);
                return Ok(());
            }
        }
        for k in 0..run.exts.len() {
            let (ext_inst, e) = &run.exts[k];
            if let Some(r) = run.ext_ir(k).and_then(|x| x.on_post) {
                self.call_ext_post_report(*e, r, ext_inst.clone())?;
            }
        }
        // A subscriber bound since the event's place: not called, which only the assumption measures
        // (corpus-pr3091:"Test Report Ready Matrix"/BoundInOnPostReport_IsNotCalled).
        if !late && (unheard && self.after_document_ready_is_seen(at) || quiet && self.document_ready_is_seen(at)) {
            assume(Assumption::ReportDocumentReadyEvent);
        }
        Ok(())
    }
}

/// Whether an OnPostReport can run after the event, so that a test can see the order of the two.
pub(crate) fn has_on_post(run: &Run, schema: &Schema) -> bool {
    schema.report().on_post.is_some() || extension_has_on_post(run)
}

fn extension_has_on_post(run: &Run) -> bool {
    (0..run.exts.len()).any(|k| run.ext_ir(k).is_some_and(|x| x.on_post.is_some()))
}
