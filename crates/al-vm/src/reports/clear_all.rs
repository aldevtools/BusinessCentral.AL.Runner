//! A data item whose record a `ClearAll()` in a trigger of the report replaced: the run goes on with the fresh record.
//! After OnPreReport the item gets the view it had before the trigger back. After OnAfterGetRecord the next row is the
//! first one of the whole table, with no filter, and the rows go on from there to the last one. Assumption
//! clear-all-shared-instance (al-runner issue 12493).

use super::{ItemRef, Rec, Run, Session, Signal, unsupported};
use crate::records::View;
use al_builtins::assumptions::{Assumption, assume};
use std::rc::Rc;

/// The first object id of the platform's own tables, whose rows no cell reads after a `ClearAll()`.
const FIRST_PLATFORM_TABLE: u32 = 2_000_000_000;

impl Session {
    /// Gives data item `r`, which held `rec` with the view `before` when OnPreReport started, that view back (`whole`: see
    /// `Session::after_pre_report`), on the fresh record when a `ClearAll()` replaced `rec` (cell B10). It rests on the
    /// assumption only when the view shows: a fresh record that runs the same rows needs none.
    pub(super) fn item_after_pre_report(
        &mut self,
        run: &Run,
        r: ItemRef,
        rec: Rec,
        before: View,
        whole: bool,
    ) -> Result<(), Signal> {
        let now = self.report_item_record(run, r)?;
        let fresh = View::of(&now.borrow());
        self.after_pre_report(&run.base, &now, before, whole)?;
        if !Rc::ptr_eq(&now, &rec) && !View::of(&now.borrow()).runs_as(&fresh, &*self.table(&now)?) {
            assume(Assumption::ClearAllSharedInstance);
        }
        Ok(())
    }

    /// Points `rec`, the record data item `r` reads its rows into, at the fresh one when a `ClearAll()` in the row's
    /// triggers replaced it (cells B02 and B04). `cleared`: whether one did so before in this run of the item. Then every
    /// row is one the first `ClearAll()` brought back, and Business Central never ends the run when it is called there again
    /// (cells B01 and B03): refused. Measured for a top-level item of the report itself over a table of an app that is not
    /// temporary; every other item goes on with the record it reads.
    pub(super) fn item_after_row(
        &self,
        run: &Run,
        r: ItemRef,
        rec: &mut Rec,
        cleared: &mut bool,
    ) -> Result<(), Signal> {
        let now = self.report_item_record(run, r)?;
        if Rc::ptr_eq(&now, rec) || !self.row_reset_measured(run, r, rec) {
            return Ok(());
        }
        if *cleared {
            return unsupported(format!(
                "ClearAll in OnAfterGetRecord of dataitem {} on a row an earlier ClearAll brought back: each one starts \
                 the item at the first row again, and Business Central does not end such a run",
                run.item(r).name
            ));
        }
        assume(Assumption::ClearAllSharedInstance);
        *cleared = true;
        *rec = now;
        Ok(())
    }

    fn row_reset_measured(&self, run: &Run, r: ItemRef, rec: &Rec) -> bool {
        let rec = rec.borrow();
        let table = self.engine.program.objects[rec.table as usize].id;
        matches!(r, ItemRef::Base(_))
            && run.item(r).parent.is_none()
            && !rec.temporary
            && table.is_some_and(|id| id < FIRST_PLATFORM_TABLE)
    }
}
