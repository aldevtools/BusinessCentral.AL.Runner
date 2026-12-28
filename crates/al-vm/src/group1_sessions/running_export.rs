//! The passes of XmlPort table elements that run now, and what a change of their table's group 1 set does to them. A pass reads
//! its rows in the set (assumption `group-one-filter-forms-other-variable`) only while the set stays as it was when the pass
//! began. Any change, from a trigger, code it calls, a subscriber or a second export, also one that is taken back later:
//! a change of a variable that does not hold the set is refused as without the assumption ([`Session::group1_set`]); after
//! any other change the pass goes on with the record's own filters, or is refused where its rows came from the set or the test
//! already needed the assumption for a call ([`Session::group1_changed_in_export`]).
//! The passes are part of [`Filters`]: a started session and a page background task's worker have sets of their own.
//! Entry points: `Session::enter_export_pass`, `leave_export_pass`, `group1_export_view`.

use super::*;
use al_builtins::assumptions::{Assumption, assume, marked};

/// One pass that runs.
pub(super) struct RunningExport {
    table: u32,
    /// The set gave the pass's record filters it did not hold, or took old ones away.
    reads_set: bool,
    /// The set changed since the pass began.
    changed: bool,
}

impl Filters {
    /// A pass over `table` runs.
    pub(super) fn export_runs(&self, table: u32) -> bool {
        self.exports.iter().any(|p| p.table == table)
    }
}

impl Group1Filters {
    /// Marks a call that runs through the assumption and is refused without it. What the test does after it has no answer
    /// without the assumption, so an export then cannot fall back to one ([`Session::group1_changed_in_export`]).
    pub(super) fn serve_refused_call(&self) {
        self.refused_call_ran.set(true);
        assume(Assumption::GroupOneFilterFormsOtherVariable);
    }

    /// [`drop_old_group1`] for a call of AL code, which is refused without the assumption after another variable took the set back.
    pub(super) fn drop_old_group1_for_call(&self, rec: &Rec, entry: &Entry) {
        if entry.cleared_by_another && !group1_signature(&rec.borrow()).is_empty() {
            self.serve_refused_call();
        }
        drop_old_group1(rec);
    }

    /// The test that runs now made such a call: the marks of the thread are those of one test.
    fn after_refused_call(&self) -> bool {
        self.refused_call_ran.get() && marked(Assumption::GroupOneFilterFormsOtherVariable)
    }
}

impl Session {
    /// A pass over the rows of `table` begins, before its OnPreXmlItem.
    pub(crate) fn enter_export_pass(&mut self, table: u32) {
        self.global_group1.filters.exports.push(RunningExport {
            table,
            reads_set: false,
            changed: false,
        });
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
    /// assumption those are other rows. Also where the test made a call before that is refused without the assumption: the test
    /// has no answer without it.
    pub(super) fn group1_changed_in_export(&mut self, table: u32, method: RecordOp) -> Result<(), Signal> {
        let after_refused_call = self.global_group1.after_refused_call();
        let mut refused = false;
        for pass in self
            .global_group1
            .filters
            .exports
            .iter_mut()
            .filter(|p| p.table == table)
        {
            pass.changed = true;
            refused |= pass.reads_set || after_refused_call;
        }
        match refused {
            true => self.group1_refusal(false, Group1Op::Record(method)),
            false => Ok(()),
        }
    }
}
