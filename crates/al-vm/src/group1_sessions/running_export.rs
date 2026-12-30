//! The passes of XmlPort table elements that run now, and what a change of their table's group 1 set does to them. A pass reads
//! its rows in the set (assumption `group-one-filter-forms-other-variable`). A pass that began over a set of views reads the
//! set as it is at each row, whatever changed it; one that began with no set does so once a SetView makes one
//! (assumption `group-one-set-every-call`). Any other set counts only while it stays as it was when the pass began. Any change
//! of it, from a trigger, code it calls, a subscriber or a second export, also one that is taken back later:
//! a change of a variable that does not hold the set is refused as without the assumption ([`Session::group1_set`]); after
//! any other change the pass is refused where its rows came from the set, or goes on with the record's own filters and says so
//! ([`Session::group1_changed_in_export`], [`Session::keep_main_rows`]).
//! The passes are part of [`Filters`]: a started session and a page background task's worker have sets of their own.
//! Entry points: `Session::enter_export_pass`, `leave_export_pass`, `group1_export_view`.

use super::every_call::SetUse;
use super::*;

/// One pass that runs.
pub(super) struct RunningExport {
    table: u32,
    /// The set gave the pass's record filters it did not hold, or took old ones away.
    reads_set: bool,
    /// The set changed since the pass began.
    changed: bool,
    /// The set was written since the pass read its rows, and it reads on in it ([`Session::take_export_reread`]).
    reread: bool,
    began: Began,
}

/// What the table's set was when a pass began.
#[derive(Clone, Copy)]
enum Began {
    Views,
    NoSet,
    Other,
}

impl Filters {
    /// A pass over `table` runs.
    pub(super) fn export_runs(&self, table: u32) -> bool {
        self.exports.iter().any(|p| p.table == table)
    }

    /// Passes over `table` run, and every one reads its next row in the set that `method` just changed: one that began over a
    /// set of views after any change (cells X_*, X_Back), one that began with no set where SetView made one (cells XN_SVTag,
    /// XN_SVDec). `had_set`: the table held a filter before the change.
    pub(super) fn exports_read_on(&self, table: u32, method: RecordOp, had_set: bool) -> bool {
        let mut passes = self.exports.iter().filter(|p| p.table == table).peekable();
        passes.peek().is_some()
            && passes.all(|p| match p.began {
                Began::Views => true,
                Began::NoSet => method == RecordOp::SetView && !had_set,
                Began::Other => false,
            })
    }
}

impl Session {
    /// A pass over the rows of `table` begins, before its OnPreXmlItem.
    pub(crate) fn enter_export_pass(&mut self, table: u32) {
        let filters = &mut self.global_group1.filters;
        let began = match filters.by_table.get(&table) {
            Some(e) if e.by_view() && !e.taken_back() => Began::Views,
            Some(e) if !e.signature.is_empty() => Began::Other,
            _ => Began::NoSet,
        };
        filters.exports.push(RunningExport {
            table,
            reads_set: false,
            changed: false,
            reread: false,
            began,
        });
    }

    /// A write changed a set of `table` that running passes read on in ([`Filters::exports_read_on`], or a set of views,
    /// [`MadeIn::View`]): a running pass reads its next row in the new set.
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

    /// The pass begun last dropped the rows it read ahead because its set was written: its record `rec` gets the set as it is
    /// now. Where no cell has an export read on in this set ([`SetUse::ExportReread`]), a pass that never read under a set
    /// keeps the rows it read ahead (`false`), and one that did reads the rows after its key without the set.
    pub(crate) fn group1_export_reread(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let table = rec.borrow().table;
        let filters = &self.global_group1.filters;
        let entry = filters.by_table.get(&table).filter(|e| !e.taken_back());
        let pass = filters.exports.last();
        let (Some(e), false) = (entry, pass.is_some_and(|p| p.changed)) else {
            self.group1_export_view(rec)?;
            return Ok(true);
        };
        let database = !rec.borrow().temporary && primary_order(&rec.borrow());
        if !database || self.set_is_measured(rec, &e.filters, SetUse::ExportReread).is_err() {
            if !pass.is_some_and(|p| p.reads_set) {
                return Ok(false);
            }
            let mut r = rec.borrow_mut();
            // Marked as from the set, so the pass gives the record its own filters back when it ends.
            if r.filters.group1_from_set.is_some() {
                r.filters.retain(|f| f.group != 1);
                r.filters.group1_from_set = Some("".into());
            }
            drop(r);
            if let Some(pass) = self.global_group1.filters.exports.last_mut() {
                pass.changed = true;
                pass.reads_set = false;
            }
            return Ok(true);
        }
        let mut r = rec.borrow_mut();
        r.filters.retain(|f| f.group != 1);
        r.filters.extend(e.filters.iter().cloned());
        r.filters.group1_from_set = Some(e.signature.as_str().into());
        drop(r);
        if let Some(pass) = self.global_group1.filters.exports.last_mut() {
            pass.reads_set = true;
        }
        Ok(true)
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
