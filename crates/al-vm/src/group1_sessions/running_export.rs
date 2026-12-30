//! The passes of XmlPort table elements that run now, and what a change of their table's group 1 set does to them. A pass reads
//! its rows in the set (assumption `group-one-filter-forms-other-variable`). A set of views is read as it is at each row
//! (assumption `group-one-set-every-call`). Any other set counts only while it stays as it was when the pass began. Any change
//! of it, from a trigger, code it calls, a subscriber or a second export, also one that is taken back later:
//! a change of a variable that does not hold the set is refused as without the assumption ([`Session::group1_set`]); after
//! any other change the pass is refused where its rows came from the set, or goes on with the record's own filters and says so
//! ([`Session::group1_changed_in_export`], [`Session::keep_main_rows`]).
//! The passes are part of [`Filters`]: a started session and a page background task's worker have sets of their own.
//! Entry points: `Session::enter_export_pass`, `leave_export_pass`, `group1_export_view`.

use super::*;

/// One pass that runs.
pub(super) struct RunningExport {
    table: u32,
    /// The set gave the pass's record filters it did not hold, or took old ones away.
    reads_set: bool,
    /// The set changed since the pass began.
    changed: bool,
    /// A set of views was written since the pass read its rows ([`Session::take_export_reread`]).
    reread: bool,
}

impl Filters {
    /// A pass over `table` runs.
    pub(super) fn export_runs(&self, table: u32) -> bool {
        self.exports.iter().any(|p| p.table == table)
    }
}

impl Session {
    /// A pass over the rows of `table` begins, before its OnPreXmlItem.
    pub(crate) fn enter_export_pass(&mut self, table: u32) {
        self.global_group1.filters.exports.push(RunningExport {
            table,
            reads_set: false,
            changed: false,
            reread: false,
        });
    }

    /// A write changed the set of views of `table` ([`MadeIn::View`]): a running pass reads its next row in the new set.
    pub(super) fn views_changed_in_export(&mut self, table: u32) {
        for pass in self.global_group1.filters.exports.iter_mut() {
            pass.reread |= pass.table == table;
        }
    }

    /// Whether the set of views of the pass begun last was written since it last asked.
    pub(crate) fn take_export_reread(&mut self) -> bool {
        let pass = self.global_group1.filters.exports.last_mut();
        pass.is_some_and(|p| std::mem::take(&mut p.reread))
    }

    /// The pass begun last ends.
    pub(crate) fn leave_export_pass(&mut self) {
        self.global_group1.filters.exports.pop();
    }

    /// Before the pass begun last reads a row with its record `rec`: the record gets the set of its table
    /// ([`Session::group1_view_now`]), unless the set changed since the pass began.
    pub(crate) fn group1_export_view(&mut self, rec: &Rec) -> Result<(), Signal> {
        if !self.global_group1.has_tables() || self.global_group1.filters.exports.last().is_some_and(|p| p.changed) {
            return Ok(());
        }
        let before = group1_signature(&rec.borrow());
        self.group1_view_now(rec, RowReader::ItemOrElement)?;
        let from_set = {
            let r = rec.borrow();
            r.filters.group1_from_set.is_some() || group1_signature(&r) != before
        };
        if let Some(pass) = self.global_group1.filters.exports.last_mut() {
            pass.reads_set |= from_set;
        }
        Ok(())
    }

    /// `method` changed the set of `table`. Refused where a running pass got its rows from the set as it was: without the
    /// assumption those are other rows. Any other running pass goes on without the set ([`Session::keep_main_rows`]).
    pub(super) fn group1_changed_in_export(&mut self, table: u32, method: RecordOp) -> Result<(), Signal> {
        let op = Group1Op::Record(method);
        let (mut runs, mut refused) = (false, false);
        for pass in self
            .global_group1
            .filters
            .exports
            .iter_mut()
            .filter(|p| p.table == table)
        {
            pass.changed = true;
            runs = true;
            refused |= pass.reads_set;
        }
        match (refused, runs) {
            (true, _) => self.group1_refusal(false, op),
            (false, true) => self.keep_main_rows(op),
            (false, false) => Ok(()),
        }
    }
}
