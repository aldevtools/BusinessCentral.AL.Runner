//! When the columns of a data item record that has nested data items are read for the Xml dataset of `Report.SaveAs`:
//! when its `DataItem` element is written, not when the record was read. `dataset_begin` opens a row, `write_late_rows`
//! writes the rows that wait.
//!
//! The element is written at the first record written below it, else at the end of its first child data item: before that
//! child's `OnPostDataItem` when the child found no record, after it when the child's records wrote nothing. Measured on
//! report "P75 Tree" (assumption `report-parent-columns-read-late`); the call form of the `SaveAs` does not change it.
//! Every other consumer of the dataset keeps the read right after `OnAfterGetRecord`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::ids;
use al_builtins::native::AlError;

/// A row that is open but whose `DataItem` element is not written yet.
#[derive(Clone)]
pub(crate) struct Waiting {
    item: ItemRef,
    rec: Rec,
    identity: Option<(u32, String)>,
    declares_children: bool,
    /// The values read right after `OnAfterGetRecord`, for the columns whose source can be read twice.
    early: Vec<Option<Column>>,
    /// Whether AL code of a nested data item ran since then.
    code_ran: bool,
}

/// Whether reading `e` runs no AL code and changes nothing: variables, fields, constants, operators and `Format` over them.
fn read_twice(e: &ir::Expr) -> bool {
    use ir::Expr as E;
    match e {
        E::Const(_) => true,
        E::Load(p) => place_read_twice(p),
        E::Unary(_, a) | E::Convert(_, a) | E::FieldOf(a, _) => read_twice(a),
        E::Binary(_, a, b) => read_twice(a) && read_twice(b),
        // The builtins that only read. Base report columns use them (a caption, a filter text, the company's name).
        E::Builtin { id, receiver, args, .. }
            if [
                ids::SYSTEM_FORMAT_1,
                ids::SYSTEM_FORMAT_2,
                ids::TEXT_STRSUBSTNO_1,
                ids::RECORD_FIELDCAPTION_1,
                ids::RECORD_GETFILTERS_1,
                ids::COMPANYPROPERTY_DISPLAYNAME_1,
            ]
            .contains(id) =>
        {
            receiver.iter().map(|r| &**r).chain(args).all(|a| match a {
                ir::Arg::Value(e) => read_twice(e),
                ir::Arg::Ref(p) => place_read_twice(p),
            })
        }
        _ => false,
    }
}

/// Whether the late read of a waiting row raises this error of a source without a procedure call as the column's error,
/// as BC does: a division by zero and an array index out of range (assumption `report-parent-columns-read-late`).
pub(super) fn late_read_error_measured(e: &AlError) -> bool {
    matches!(e.code.as_str(), "AL:DivideByZero" | "IndexOutOfBounds")
}

fn place_read_twice(p: &ir::Place) -> bool {
    use ir::Place as P;
    match p {
        P::Local(_) | P::Global(_) | P::BaseGlobal(_) | P::ExtGlobal(..) => true,
        P::RecGlobal(a, ..) | P::Field(a, _) => place_read_twice(a),
        P::Index(a, index) => place_read_twice(a) && index.iter().all(read_twice),
    }
}

/// Whether the columns of a row of `r` wait in a dataset that lets them (`Dataset::columns_late`): a report without
/// extensions, an item with nested items that all have columns and none `PrintOnlyIfDetail` (the shapes of report
/// "P75 Tree").
fn waits(run: &Run, r: ItemRef) -> bool {
    fn below(run: &Run, r: ItemRef) -> bool {
        run.children(r).into_iter().all(|c| {
            let item = run.item(c);
            !item.columns.is_empty() && !item.print_only_if_detail && below(run, c)
        })
    }
    run.exts.is_empty() && !run.children(r).is_empty() && below(run, r)
}

impl Session {
    /// Opens the `DataItem` element of the current row of item `r`, after `OnAfterGetRecord` and before the nested items.
    pub(super) fn dataset_begin(&mut self, run: &Run, r: ItemRef, rec: &Rec) -> Result<(), Signal> {
        // The row above a written row is written first.
        let late = self.report.dataset.as_ref().is_some_and(|d| d.columns_late) && waits(run, r);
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
            let early = if self.column_read_twice(c, object) {
                Some(self.dataset_column(c, owner, object, table, rec, false)?)
            } else {
                None
            };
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
        matches!((stmts.next(), stmts.next()), (Some(ir::Stmt::Exit(Some(e))), None) if read_twice(e))
    }

    /// AL code of a data item is about to run: every waiting row is above it. A column that was not read yet now runs
    /// after that code, or not at all when the code raises.
    pub(super) fn late_rows_saw_code(&mut self) {
        for row in self.report.dataset.iter_mut().flat_map(|d| d.late.iter_mut()) {
            row.code_ran = true;
            if row.early.iter().any(Option::is_none) {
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
        // A row that did not wait has no early value.
        let waited = early.len() > 0;
        let once = waited && early.as_slice().iter().any(Option::is_none);
        let mut columns = Vec::new();
        for c in &item.columns {
            let late = self.dataset_column(c, &owner, object, table, rec, waited);
            columns.push(match early.next().flatten() {
                // An error or a refusal of the late read is the run's: BC raises the column's error then.
                Some(early) => {
                    if !matches!(&late, Ok(late) if *late == early) && (row.code_ran || !once) {
                        assume(Assumption::ReportParentColumnsReadLate);
                    }
                    late?
                }
                None => late?,
            });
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
