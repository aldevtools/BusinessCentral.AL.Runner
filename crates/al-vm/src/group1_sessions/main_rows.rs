//! Two facts of a test session about filter group 1, and the refusal where both hold. Assumption
//! `group-one-filter-forms-other-variable` serves calls that are refused without it. After one, the test has no answer without
//! the assumption, so a read that ignores the table's set (main's answer) must not stand beside it: its rows are not BC's.
//! - Fact A, `refused_call`: such a call ran. It holds until the test or install routine ends ([`Session::group1_part_ended`]).
//!   One of a test codeunit's OnRun holds for all its tests, which do not run without the assumption either
//!   ([`Session::group1_on_run_ended`]).
//! - Fact B, `kept_rows`: the runtime read rows without the set of their table, or an export goes on after its set changed. What
//!   it read can stay in a global, a single instance or a table, so it holds for the rest of the session, and in each later
//!   session that takes over its single instances ([`MovedGroup1`]), its login image (`ImagedEntries`) or its stored rows
//!   (`Baseline::group1_kept_rows`: what install code or a test codeunit left, also from the disk cache). It ends where a
//!   session starts without all of these.
//!
//! Every site that reads rows says so here: a record method and a row scan with a record ([`Session::group1_record_reads`]: data
//! items, table elements, pages, dataset header, DataTransfer), a read of a table without one ([`Session::group1_table_read`]:
//! FlowField, TableRelation, query). A Get is none: it ignores the set in Business Central too (the assumption's `Get`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use std::cell::Cell;

#[derive(Default)]
pub(super) struct MainRows {
    refused_call: Cell<bool>,
    /// Fact A at the end of the codeunit's OnRun: what each of its tests starts with.
    refused_call_in_on_run: Cell<bool>,
    kept_rows: Cell<bool>,
}

impl MainRows {
    /// Whether a login image can be thawed over the facts: fact B may hold, the thaw only adds to it ([`Self::take_over`]).
    pub(super) fn as_new(&self) -> bool {
        !self.refused_call.get() && !self.refused_call_in_on_run.get()
    }

    /// Fact B: what a session image, the stored rows and the next test codeunit's session take over. Fact A reaches none.
    pub(super) fn kept(&self) -> bool {
        self.kept_rows.get()
    }

    pub(super) fn take_over(&self, kept: bool) {
        self.kept_rows.set(self.kept_rows.get() || kept);
    }
}

/// What the next test codeunit's session takes over: the sets and fact B.
pub(crate) struct MovedGroup1(Filters, bool);

impl Group1Filters {
    pub(crate) fn move_on(&mut self) -> MovedGroup1 {
        MovedGroup1(std::mem::take(&mut self.filters), self.main_rows.kept())
    }

    pub(crate) fn continue_from(&mut self, MovedGroup1(filters, kept): MovedGroup1) {
        self.filters.continue_from(filters);
        self.main_rows.take_over(kept);
    }

    /// Fact B, for the rows a baseline captures.
    pub(crate) fn kept_rows(&self) -> bool {
        self.main_rows.kept()
    }

    /// The session starts from stored rows that came with fact B, or without it.
    pub(crate) fn restored_rows(&self, kept: bool) {
        self.main_rows.take_over(kept);
    }
}

impl Session {
    /// Runs `op` through the assumption, which is refused without it; refused where rows were read without a set before.
    pub(super) fn serve_refused_call(&self, op: Group1Op) -> Result<(), Signal> {
        let facts = &self.global_group1.main_rows;
        facts.refused_call.set(true);
        if facts.kept_rows.get() {
            return self.group1_refusal(false, op);
        }
        assume(Assumption::GroupOneFilterFormsOtherVariable);
        Ok(())
    }

    /// Rows were read without the set of their table, or are from now on; refused after a call that is refused without the
    /// assumption.
    pub(super) fn keep_main_rows(&self, op: Group1Op) -> Result<(), Signal> {
        let facts = &self.global_group1.main_rows;
        facts.kept_rows.set(true);
        match facts.refused_call.get() {
            true => self.group1_refusal(false, op),
            false => Ok(()),
        }
    }

    /// [`drop_old_group1`] for the call `op` of AL code, which is refused without the assumption after another variable took the
    /// set back.
    pub(super) fn drop_old_group1_for_call(&self, rec: &Rec, entry: &Entry, op: Group1Op) -> Result<(), Signal> {
        if entry.cleared_by_another && !group1_signature(&rec.borrow()).is_empty() {
            self.serve_refused_call(op)?;
        }
        drop_old_group1(rec);
        Ok(())
    }

    /// `rec` reads rows with the filters it holds now.
    pub(crate) fn group1_record_reads(&self, rec: &Rec) -> Result<(), Signal> {
        let sets = &self.global_group1.filters.by_table;
        if sets.is_empty() {
            return Ok(());
        }
        let in_set = {
            let r = rec.borrow();
            (sets.get(&r.table)).is_none_or(|e| e.signature == group1_signature(&r))
        };
        if in_set {
            return Ok(());
        }
        self.keep_main_rows(Group1Op::OwnRead)
    }

    /// The runtime reads rows of `table` for a FlowField, a TableRelation or a query, which ask no set.
    pub(crate) fn group1_table_read(&self, table: u32) -> Result<(), Signal> {
        match self.global_group1.filters.by_table.get(&table) {
            Some(e) if !e.signature.is_empty() => self.keep_main_rows(Group1Op::OwnRead),
            _ => Ok(()),
        }
    }

    /// [`Self::group1_table_read`] for the tables of query `def`.
    pub(crate) fn query_tables_group1(&self, def: &al_ir::Query) -> Result<(), Signal> {
        if self.global_group1.filters.by_table.is_empty() {
            return Ok(());
        }
        (def.items.iter())
            .filter_map(|item| self.engine.tables[item.table].as_ref())
            .try_for_each(|t| self.group1_table_read(t.object))
    }

    /// The test or install routine that ran has ended: fact A is again what the codeunit's OnRun left.
    pub fn group1_part_ended(&self) {
        let facts = &self.global_group1.main_rows;
        facts.refused_call.set(facts.refused_call_in_on_run.get());
    }

    /// The OnRun of the test codeunit has ended and its tests follow in this session.
    pub(crate) fn group1_on_run_ended(&self) {
        let facts = &self.global_group1.main_rows;
        facts.refused_call_in_on_run.set(facts.refused_call.get());
    }
}
