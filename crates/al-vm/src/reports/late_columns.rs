//! When the columns of a data item record that has nested data items are read for the Xml dataset of `Report.SaveAs`:
//! when its `DataItem` element is written, not when the record was read. `dataset_begin` opens a row, `write_late_rows`
//! writes the rows that wait.
//!
//! The element is written at the first record written below it, else at the end of its first child data item: before that
//! child's `OnPostDataItem` when the child found no record, after it when the child's records wrote nothing. Measured on
//! report "P75 Tree" (assumption `report-parent-columns-read-late`); the call form of the `SaveAs` does not change it.
//! Every other consumer of the dataset keeps the read right after `OnAfterGetRecord`.

use super::*;
use crate::effects::reads_only;
use al_builtins::assumptions::{Assumption, assume};

/// A row that is open but whose `DataItem` element is not written yet.
#[derive(Clone)]
pub(crate) struct Waiting {
    item: ItemRef,
    rec: Rec,
    identity: Option<(u32, String)>,
    declares_children: bool,
    /// Per column whose source can be read twice, its read right after `OnAfterGetRecord` (`Some(None)`: that read
    /// failed). It only decides the flag: the value and the error are the late read's.
    early: Vec<Option<Option<Column>>>,
    /// Whether AL code of a nested data item ran since then.
    code_ran: bool,
}

/// Whether the items nested in `r` are the measured ones: all have columns and none is `PrintOnlyIfDetail`.
fn nested_items_measured(run: &Run, r: ItemRef) -> bool {
    run.children(r).into_iter().all(|c| {
        let item = run.item(c);
        !item.columns.is_empty() && !item.print_only_if_detail && nested_items_measured(run, c)
    })
}

/// The one gate of the late read and of the measured column errors, for a dataset that lets columns wait
/// (`Dataset::columns_late`): a report without extensions whose whole tree around `r` (its top-level item and all
/// below) is measured. In such a tree a row with nested items waits (the shapes of report "P75 Tree"), and every
/// column error is measured, also of a source that calls no procedure (corpus-pr3142:"PColE Tests",
/// corpus-pr3142:"PColN Tests", corpus-pr3142:"PColS Tests"). One unmeasured item keeps the whole tree on the early
/// read.
fn tree_measured(run: &Run, r: ItemRef) -> bool {
    let mut top = r;
    while let Some(parent) = run.item(top).parent {
        top = ItemRef::Base(parent);
    }
    run.exts.is_empty() && nested_items_measured(run, top)
}

impl Session {
    /// Opens the `DataItem` element of the current row of item `r`, after `OnAfterGetRecord` and before the nested items.
    pub(super) fn dataset_begin(&mut self, run: &Run, r: ItemRef, rec: &Rec) -> Result<(), Signal> {
        // The row above a written row is written first.
        let late = self.report.dataset.as_ref().is_some_and(|d| d.columns_late)
            && !run.children(r).is_empty()
            && tree_measured(run, r);
        if !late {
            self.write_late_rows(run)?;
        }
        // From BC 28 each DataItem names its table and a GUID that differs per element
        // (corpus:"Probe Report SaveAs Dataset"/SaveAs_Xml_DataItemIdentity_IsAbsentOrAPairOfTableIdAndGuid, corpus:"Probe Report SaveAs Dataset"/SaveAs_Xml_DataItemIdentity_PresenceFollowsTheVersion, `#if BC28PLUS`). Whether the GUID is the
        // record's SystemId is not pinned; the record's own is used, which is distinct per row.
        let identity = if al_version::gate_on(
            self.engine.target.as_ref(),
            al_version::Gate::ReportSaveAsDataItemIdentity,
        ) {
            Some(self.dataset_identity(rec)?)
        } else {
            None
        };
        // An item that declares nested items writes its `DataItems` element even when no row reaches them
        // (corpus:"W3 Dataset Probe"/Rows_ParentsWithoutChildRows, Rows_ParentsWithChildRowsAndSiblingItem).
        let declares_children = match r {
            ItemRef::Base(i) => run.report().items.iter().any(|it| it.parent == Some(i)),
            ItemRef::Added(..) => false,
        };
        let mut row = Waiting {
            item: r,
            rec: rec.clone(),
            identity,
            declares_children,
            early: Vec::new(),
            code_ran: false,
        };
        if !late {
            return self.write_row(run, row);
        }
        let (owner, object) = run.owner(r);
        let table = rec.borrow().table as usize;
        for c in &run.item(r).columns {
            // A failure here is not the run's: the columns of this row run in declared order when it is written.
            let early = self
                .column_read_twice(c, object)
                .then(|| self.dataset_column(c, owner, object, table, rec, false).ok());
            row.early.push(early);
        }
        if let Some(ds) = self.report.dataset.as_mut() {
            ds.late.push(row);
        }
        Ok(())
    }

    fn column_read_twice(&self, c: &ir::ReportColumn, object: usize) -> bool {
        let Some(routine) = c.routine.filter(|_| c.format_routine.is_none()) else {
            return false;
        };
        let body = self.engine.program.objects[object].routines[routine].body.stmts();
        let mut stmts = body.as_slice().iter().filter(|s| !matches!(s, ir::Stmt::Pos(_)));
        matches!((stmts.next(), stmts.next()), (Some(ir::Stmt::Exit(Some(e))), None) if reads_only(e))
    }

    /// AL code of a data item is about to run: every waiting row is above it. A column that was not read yet now runs
    /// after that code, or not at all when the code raises.
    pub(super) fn late_rows_saw_code(&mut self) {
        for row in self.report.dataset.iter_mut().flat_map(|d| d.late.iter_mut()) {
            row.code_ran = true;
            if !row.early.iter().all(|early| matches!(early, Some(Some(_)))) {
                assume(Assumption::ReportParentColumnsReadLate);
            }
        }
    }

    /// Writes the waiting rows, the outermost first.
    pub(super) fn write_late_rows(&mut self, run: &Run) -> Result<(), Signal> {
        let waiting = match self.report.dataset.as_mut() {
            Some(d) if run.dataset => std::mem::take(&mut d.late),
            _ => return Ok(()),
        };
        for row in waiting {
            self.write_row(run, row)?;
        }
        Ok(())
    }

    /// Reads the columns of `row` now and writes its `DataItem` element. The assumption is taken only where the row may
    /// differ from the read after `OnAfterGetRecord`.
    fn write_row(&mut self, run: &Run, row: Waiting) -> Result<(), Signal> {
        let r = row.item;
        let item = run.item(r);
        let name = Self::dataset_item_name(run, r)?;
        let (owner, object) = run.owner(r);
        let owner = owner.clone();
        let rec = &row.rec;
        let table = rec.borrow().table as usize;
        let mut early = row.early.into_iter();
        // A row that did not wait has no early read.
        let once = early.as_slice().iter().any(Option::is_none);
        let measured = self.report.dataset.as_ref().is_some_and(|d| d.columns_late) && tree_measured(run, r);
        let mut columns = Vec::new();
        for c in &item.columns {
            let late = self.dataset_column(c, &owner, object, table, rec, measured);
            if let Some(early) = early.next().flatten() {
                let same = match (&late, &early) {
                    (Ok(late), Some(early)) => late == early,
                    (Err(_), None) => !row.code_ran,
                    _ => false,
                };
                if !same && (row.code_ran || !once) {
                    assume(Assumption::ReportParentColumnsReadLate);
                }
            }
            columns.push(late?);
        }
        for (k, add) in run.item_additions(r) {
            let (ext_inst, e) = &run.exts[k];
            for c in &add.columns {
                columns.push(self.dataset_column(c, ext_inst, *e, table, rec, false)?);
            }
        }
        let has_children = !run.children(r).is_empty();
        self.report.dataset.as_mut().expect("a SaveAs run has a dataset").begin(
            &name,
            row.identity.as_ref().map(|(t, g)| (*t, g.as_str())),
            &columns,
            row.declares_children,
            has_children,
        );
        Ok(())
    }
}
