//! `MaximumDatasetSize`: the dataset rows of a report run are counted over all data items, and the row over the limit cancels
//! the run (corpus-pr2582:"LT MDS Tests"). A record of a data item with columns gives one row unless rows of its child items
//! carry it; skipped records and items without columns give none; 0 is no limit. Every run of a report with the property runs
//! through [`Assumption::ReportMaximumDatasetSize`].

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::AlError;

use super::{Run, Schema};
use crate::{Session, Signal};

/// The refusal of a limit in a shape without a cell (the text main answers for the property).
const REFUSED: &str = "report property maximumdatasetsize is not supported yet";

impl Session {
    /// Marks a use of `inst`, a report with the property ([`Session::report_property_uses_assumed`]).
    pub(super) fn dataset_limit_assumed(&self, inst: &super::Inst) {
        let object = inst.borrow().object as usize;
        let declared = self.engine.program.objects[object].report.as_ref();
        if declared.is_some_and(|r| r.dataset_limit.is_some()) {
            assumptions::assume(Assumption::ReportMaximumDatasetSize);
        }
    }

    /// At the start of the data items of every report run: the one shape of a limit without a cell, columns or data items
    /// of a reportextension.
    pub(super) fn dataset_limit_start(&mut self, run: &Run, schema: &Schema) -> Result<(), Signal> {
        let extended =
            (0..run.exts.len()).any(|k| run.ext_ir(k).is_some_and(|x| !x.adds.is_empty() || !x.added.is_empty()));
        if !extended {
            return Ok(());
        }
        refuse_under_limit(schema, |limit| format!("Report \"{}\" (limit {limit})", schema.name()))
    }

    /// The two output forms of a report with a limit that stay refused: a `SaveAs*` to a file (no cell ran one) and the
    /// request page's `SaveAsXml` (its two cells disagree on whether the limit applies).
    pub(crate) fn dataset_limit_refuses_output(&self, schema: &Schema) -> Result<(), Signal> {
        refuse_under_limit(schema, |_| format!("Report \"{}\"", schema.name()))
    }

    /// An AL error of the run of a request page save. The cancel leaves the handler and the run (corpus-pr2582:"LT MDS Tests",
    /// the request page's `SaveAsPdf` and `SaveAsExcel`); what a handler sees of any other error is not pinned.
    pub(crate) fn page_save_error(&mut self, e: Box<AlError>) -> Signal {
        if is_cancel(&e.code) {
            self.report.page_save_cancel = true;
            return Signal::Error(e);
        }
        Signal::unsupported(format!(
            "an error in a request page save run (what the handler sees is not pinned): {}",
            e.message
        ))
    }

    /// At the end of a request page handler: a handler that caught the cancel of its save has no cell.
    pub(crate) fn page_save_cancel_caught<T>(&mut self, handled: &Result<T, Signal>) -> Result<(), Signal> {
        let raised = std::mem::take(&mut self.report.page_save_cancel);
        match handled {
            Err(Signal::Error(e)) if is_cancel(&e.code) => Ok(()),
            _ if raised => Err(Signal::unsupported(format!(
                "a request page handler that catches the cancel of its save: {REFUSED}"
            ))),
            _ => Ok(()),
        }
    }

    /// One more dataset row of `run`.
    fn count_dataset_row(&self, run: &Run) -> Result<(), Signal> {
        let Some(limit) = run.report().dataset_limit else {
            return Ok(());
        };
        run.rows.set(run.rows.get() + 1);
        if limit > 0 && run.rows.get() > u64::from(limit) {
            return cancel(limit);
        }
        Ok(())
    }

    /// A record of an item with columns gives a row of its own when no row was counted since it was read (`before`).
    pub(super) fn count_uncarried_row(&self, run: &Run, before: u64) -> Result<(), Signal> {
        if run.rows.get() == before {
            self.count_dataset_row(run)?;
        }
        Ok(())
    }
}

/// Refuses a report with a limit above 0, named by `at`.
fn refuse_under_limit(schema: &Schema, at: impl FnOnce(u32) -> String) -> Result<(), Signal> {
    match schema.report().dataset_limit {
        Some(limit) if limit > 0 => Err(Signal::unsupported(format!("{}: {REFUSED}", at(limit)))),
        _ => Ok(()),
    }
}

/// A cancel that leaves the OnInitReport of a SaveAs of a processing-only report, or of a rendering SaveAs of a report with
/// no layout: no cell ran one. Every other signal is kept.
pub(super) fn unmeasured_cancel(signal: Signal) -> Signal {
    match signal {
        Signal::Error(e) if is_cancel(&e.code) => refused_cancel(),
        kept => kept,
    }
}

/// The refusal of a cancel that leaves a SaveAs in a shape without a cell.
pub(super) fn refused_cancel() -> Signal {
    Signal::unsupported(format!("a SaveAs that the limit of a report it runs cancels: {REFUSED}"))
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
