//! `MaximumDatasetSize`: the dataset rows of a report run are counted over all data items, and the row over the limit cancels
//! the run (corpus-pr2582:"LT MDS Tests"). A record of a data item with columns gives one row unless rows of its child items
//! carry it; skipped records and items without columns give none; 0 is no limit. Every run of a report with the property runs
//! through [`Assumption::ReportMaximumDatasetSize`].

use al_builtins::assumptions::{self, Assumption, inherited_in};
use al_ir as ir;

use super::{Run, Schema};
use crate::{Session, Signal};

/// The refusal of a limit in a shape without a cell (the text main answers for the property).
const REFUSED: &str = "report property maximumdatasetsize is not supported yet";

impl Session {
    /// At the start of the data items of every report run: the cancel an earlier run left pending, then the shapes of a
    /// limit without a cell (a run that renders, columns or data items of a reportextension, a `PrintOnlyIfDetail` item
    /// whose child has no columns).
    pub(super) fn dataset_limit_start(&mut self, run: &Run, schema: &Schema) -> Result<(), Signal> {
        self.report.limit_canceled = false;
        if let Some(limit) = self.report.pending_dataset_cancel.take() {
            assumptions::assume(Assumption::ReportMaximumDatasetSize);
            return cancel(limit);
        }
        let report = schema.report();
        let Some(limit) = report.dataset_limit else {
            return Ok(());
        };
        assumptions::assume(Assumption::ReportMaximumDatasetSize);
        let extended =
            (0..run.exts.len()).any(|k| run.ext_ir(k).is_some_and(|x| !x.adds.is_empty() || !x.added.is_empty()));
        let detail_only = report.items.iter().enumerate().any(|(i, item)| {
            item.print_only_if_detail && report.items.iter().any(|c| c.parent == Some(i) && c.columns.is_empty())
        });
        if (!run.dataset && !report.output.is_empty()) || extended || detail_only {
            return Err(Signal::unsupported(format!(
                "Report \"{}\" (limit {limit}): {REFUSED}",
                schema.name()
            )));
        }
        Ok(())
    }

    /// The output forms of a report with a limit that no cell ran: a rendered format, a data file (`SaveAsXml`) and the
    /// `SaveAs*` methods of a request page.
    pub(crate) fn dataset_limit_refuses_output(&self, schema: &Schema) -> Result<(), Signal> {
        match schema.report().dataset_limit {
            Some(_) => Err(Signal::unsupported(format!("Report \"{}\": {REFUSED}", schema.name()))),
            None => Ok(()),
        }
    }

    /// One more dataset row of `run`.
    fn count_dataset_row(&mut self, run: &Run) -> Result<(), Signal> {
        let Some(limit) = run.report().dataset_limit else {
            return Ok(());
        };
        run.rows.set(run.rows.get() + 1);
        if limit > 0 && run.rows.get() > u64::from(limit) {
            self.report.limit_canceled = true;
            return cancel(limit);
        }
        Ok(())
    }

    /// A record of an item with columns gives a row of its own when no row was counted since it was read (`before`).
    pub(super) fn count_uncarried_row(&mut self, run: &Run, before: u64) -> Result<(), Signal> {
        if run.rows.get() == before {
            self.count_dataset_row(run)?;
        }
        Ok(())
    }

    /// A `SaveAs` with its result used, or a `Run`, ended: on the 27 series a cancel of the limit that ended it fails the
    /// next report run of the session once more (corpus-pr2582:"LT MDS Tests", `next report`; not after a `SaveAs` whose
    /// result is dropped).
    pub(super) fn keep_dataset_cancel(&mut self, report: &ir::Report) {
        let canceled = std::mem::take(&mut self.report.limit_canceled);
        let major = self.engine.target.as_ref().map_or(29, |t| t.bc.major);
        let stays = al_version::report_dataset_cancel_stays_pending(major);
        if canceled && inherited_in(self.engine.target.as_ref(), stays) {
            self.report.pending_dataset_cancel = report.dataset_limit;
        }
    }
}

/// Whether `code` is the error code of the cancel.
pub(super) fn is_cancel(code: &str) -> bool {
    code == "AL:OperationCanceled"
}

fn cancel(limit: u32) -> Result<(), Signal> {
    al_builtins::native::raise(
        format!(
            "The operation has been canceled because the number of processed rows exceeded the maximum allowed number of \
             rows ({limit}). Refine your filters to include less data and try again."
        ),
        "AL:OperationCanceled",
    )
}
