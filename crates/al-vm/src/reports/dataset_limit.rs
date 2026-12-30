//! `MaximumDatasetSize`: the dataset rows of a report run are counted over all data items, and the row over the limit cancels
//! the run (corpus-pr2582:"LT MDS Tests"). A record of a data item with columns gives one row unless rows of its child items
//! carry it; skipped records and items without columns give none; 0 is no limit. Every run of a report with the property runs
//! through [`Assumption::ReportMaximumDatasetSize`].

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::AlError;
use al_builtins::value::Value;

use super::{Run, Schema};
use crate::{Session, Signal};

/// A cancel that BC still holds against the next save of the session.
pub(crate) struct CancelLeft {
    /// The object index of the cancelled report.
    report: usize,
    limit: u32,
    /// A SaveAs run was cancelled, not a Run.
    of_save: bool,
    /// The test and the commit count of the cancel.
    since: (u32, u64),
    rollbacks: u64,
}

/// The refusal of a limit in a shape without a cell (the text main answers for the property).
const REFUSED: &str = "report property maximumdatasetsize is not supported yet";

/// The refusal of what follows a cancel and was not measured.
const AFTER_CANCEL: &str =
    "the first report run or save after a MaximumDatasetSize cancel under a subscriber to ReportManagement's \
     onafterdocumentready, other than a SaveAs as Xml of another report with its result read (not pinned)";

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
            self.report.page_save_raised = Some(e.code.clone());
            return Signal::Error(e);
        }
        Signal::unsupported(format!(
            "an error in a request page save run (what the handler sees is not pinned): {}",
            e.message
        ))
    }

    /// At the end of a request page handler: a handler that caught the error its save raised has no cell.
    pub(crate) fn page_save_error_caught<T>(&mut self, handled: &Result<T, Signal>) -> Result<(), Signal> {
        let Some(raised) = std::mem::take(&mut self.report.page_save_raised) else {
            return Ok(());
        };
        match handled {
            Err(Signal::Error(e)) if e.code == raised => Ok(()),
            _ if is_cancel(&raised) => Err(Signal::unsupported(format!(
                "a request page handler that catches the cancel of its save: {REFUSED}"
            ))),
            _ => Err(Signal::unsupported(
                "a request page handler that catches the error of its save (not pinned)",
            )),
        }
    }

    /// One more dataset row of `run`.
    fn count_dataset_row(&self, run: &Run) -> Result<(), Signal> {
        let Some(limit) = run.report().dataset_limit else {
            return Ok(());
        };
        run.rows.set(run.rows.get() + 1);
        if limit > 0 && run.rows.get() > u64::from(limit) {
            self.leave_cancel(run.object, limit);
            return cancel(limit);
        }
        Ok(())
    }

    /// Records the cancel that starts now, when a subscriber to the document-ready event listens: the next run or save
    /// takes it. Without one, what follows was not measured and keeps the answer it had.
    fn leave_cancel(&self, report: usize, limit: u32) {
        if self.after_document_ready_is_seen(self.bound_at()) {
            *self.report.cancel_left.borrow_mut() = Some(CancelLeft {
                report,
                limit,
                of_save: self.report.save_run.is_some(),
                since: (self.pages.test_methods_started, self.commits),
                rollbacks: self.rollbacks,
            });
        }
    }

    /// The SaveAs that BC fails once after a cancel: `Report.SaveAs(Id, '', ReportFormat::Xml, OutStream)` of another
    /// report, its result read, in the test of the cancel, with no Commit since and no rollback but the one that caught the
    /// cancel of a save (corpus-pr3091:"Test Report Ready Triggers"). It answers false with the cancel text and nothing of
    /// the report runs (whether BC runs its triggers was not measured). Every other SaveAs to a stream is refused here,
    /// every other run or save in [`Session::refuse_after_cancel`]; both take the cancel.
    pub(super) fn save_after_cancel(&mut self, number: Option<&Value>, xml: bool) -> Option<Result<Value, Signal>> {
        let left = self.report.cancel_left.get_mut().take()?;
        let report = match number {
            Some(Value::Integer(n)) if xml && self.ret_used => {
                super::report_numbered(&self.engine.program.objects, *n)
            }
            _ => None,
        };
        let measured = report.is_some_and(|report| {
            let declared = self.engine.program.objects[report].report.as_ref();
            declared.is_some_and(|r| !r.processing_only)
                && left.report != report
                && left.of_save
                && left.since == (self.pages.test_methods_started, self.commits)
                && left.rollbacks + 1 == self.rollbacks
                && self.after_document_ready_is_seen(self.bound_at())
        });
        if !measured {
            return Some(Err(Signal::unsupported(AFTER_CANCEL)));
        }
        assumptions::assume(Assumption::ReportDocumentReadyEvent);
        Some(match cancel(left.limit) {
            Err(Signal::Error(e)) => self.false_or_raise(e, true),
            other => other.map(|()| Value::Boolean(false)),
        })
    }

    /// At the start of every report run and save: the first one after a cancel is refused, once.
    pub(super) fn refuse_after_cancel(&mut self) -> Result<(), Signal> {
        match self.report.cancel_left.get_mut().take() {
            None => Ok(()),
            Some(_) => Err(Signal::unsupported(AFTER_CANCEL)),
        }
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
