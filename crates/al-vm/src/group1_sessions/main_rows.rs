//! Two facts of a test session about filter group 1, and the refusal where both hold. Assumption
//! `group-one-filter-forms-other-variable` serves calls that are refused without it. After one, the test has no answer without
//! the assumption, so a read that ignores the table's set (main's answer) must not stand beside it: its rows are not BC's.
//! - Fact A, `refused_in`: the outermost [`Part`] of the run that made such a call. Without the assumption that part is not run,
//!   and neither is what it holds. So the fact holds until a part of the same level, or of an outer one, begins
//!   ([`Session::group1_part_begins`], the one place that ends it). It is no field of a set: main runs the next test although
//!   the set of the test before still stands, a served read changes no set, and a started session drops its sets while its
//!   test goes on. A session image of the login carries it (`ImagedEntries`).
//! - Fact B, `kept_rows`: the runtime read rows without the set of their table, or an export goes on after its set changed. What
//!   it read can stay in a global, a single instance or a table, so it holds for the rest of the test codeunit's session. A
//!   login image carries it (`ImagedEntries`), and so do the rows install code stored (`Baseline::group1_kept_rows`, also from
//!   the disk cache). What a test codeunit's session read ends with that codeunit: neither the rows it stored nor its single
//!   instances and sets ([`MovedGroup1`]) hand it to the next one, whose calls have BC's answer for the data they find.
//!
//! Every site that reads rows says so here: a record method and a row scan with a record ([`Session::group1_record_reads`]: data
//! items, table elements, pages, dataset header, DataTransfer), a read of a table without one ([`Session::group1_table_read`]:
//! FlowField, TableRelation, query). A Get is none: it ignores the set in Business Central too (the assumption's `Get`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use std::cell::Cell;

/// A part of the run, from the outermost: a refusal in one leaves all it holds not run.
#[derive(Clone, Copy, Default, PartialEq, Eq, PartialOrd, Ord)]
pub enum Part {
    /// The login and company-open code, which every test of the session follows; or one install routine.
    #[default]
    Open,
    /// The test codeunit's OnRun, which its tests follow.
    OnRun,
    /// A test procedure, or the data source of a data-driven one, which its cases follow.
    Method,
    /// One case of a data-driven test procedure.
    Case,
}

impl Part {
    /// The part a test is: one case of a data-driven procedure, or a test procedure.
    pub fn of_test(case: bool) -> Part {
        if case { Part::Case } else { Part::Method }
    }
}

#[derive(Clone, Copy, Default)]
pub(super) struct Facts {
    refused_in: Option<Part>,
    kept_rows: bool,
}

#[derive(Default)]
pub(super) struct MainRows {
    facts: Cell<Facts>,
    /// The stored rows the session started from came with fact B.
    restored: Cell<bool>,
    /// The part that runs now.
    part: Cell<Part>,
    /// A page's open asks whether its table holds a row ([`Session::key_entry_open_asks`], which sets and clears it).
    pub(super) open_asks: Cell<bool>,
}

impl MainRows {
    pub(super) fn facts(&self) -> Facts {
        self.facts.get()
    }

    /// Whether a login image can be thawed over the facts: fact B may hold, the thaw only adds to it ([`Self::thaw`]).
    pub(super) fn as_new(&self) -> bool {
        self.facts().refused_in.is_none()
    }

    /// The session starts from an image of a login that left `image`.
    pub(super) fn thaw(&self, image: Facts) {
        let kept_rows = self.facts().kept_rows || image.kept_rows;
        self.facts.set(Facts { kept_rows, ..image });
    }

    fn keep_rows(&self) {
        let facts = self.facts();
        self.facts.set(Facts {
            kept_rows: true,
            ..facts
        });
    }

    /// A call that is refused without the assumption runs in the part that runs now.
    fn refused_call(&self) {
        let facts = self.facts();
        let part = self.part.get();
        let refused_in = Some(facts.refused_in.map_or(part, |outer| outer.min(part)));
        self.facts.set(Facts { refused_in, ..facts });
    }

    /// The refused calls of `part`'s level and of the levels in it count for nothing from here; an outer one stays.
    fn end(&self, part: Part) {
        let facts = self.facts();
        let refused_in = facts.refused_in.filter(|&refused| refused < part);
        self.facts.set(Facts { refused_in, ..facts });
    }

    fn begin(&self, part: Part) {
        self.end(part);
        self.part.set(part);
    }
}

/// What the next test codeunit's session takes over: the sets. Neither fact: without the assumption that codeunit runs too,
/// after a login of its own, and fact B ends with the codeunit that read the rows.
pub(crate) struct MovedGroup1(Filters);

impl Group1Filters {
    pub(crate) fn move_on(&mut self) -> MovedGroup1 {
        MovedGroup1(std::mem::take(&mut self.filters))
    }

    pub(crate) fn continue_from(&mut self, MovedGroup1(filters): MovedGroup1) {
        self.filters.continue_from(filters);
    }

    /// Fact B.
    pub(crate) fn kept_rows(&self) -> bool {
        self.main_rows.facts().kept_rows
    }

    /// Fact B for the rows a baseline captures: in the session of a test codeunit, what the rows it started from came with.
    pub(crate) fn stored_kept_rows(&self, in_test_codeunit: bool) -> bool {
        if in_test_codeunit {
            self.main_rows.restored.get()
        } else {
            self.kept_rows()
        }
    }

    /// The session enters its test codeunit: fact B that holds now came with the rows the codeunit starts from, as it
    /// is install code's where that ran in this session.
    pub(crate) fn install_ended(&self) {
        self.restored_rows(self.kept_rows());
    }

    /// The session starts from stored rows that came with fact B, or without it.
    pub(crate) fn restored_rows(&self, kept: bool) {
        if kept {
            self.main_rows.restored.set(true);
            self.main_rows.keep_rows();
        }
    }
}

impl Session {
    /// Runs `op` through the assumption, which is refused without it; refused where rows were read without a set before.
    pub(super) fn serve_refused_call(&self, op: Group1Op) -> Result<(), Signal> {
        self.global_group1.main_rows.refused_call();
        if self.global_group1.kept_rows() {
            return self.group1_refusal(false, op);
        }
        assume(Assumption::GroupOneFilterFormsOtherVariable);
        Ok(())
    }

    /// Rows were read without the set of their table, or are from now on; refused after a call that is refused without the
    /// assumption.
    pub(super) fn keep_main_rows(&self, op: Group1Op) -> Result<(), Signal> {
        let main_rows = &self.global_group1.main_rows;
        main_rows.keep_rows();
        match main_rows.facts().refused_in {
            Some(_) => self.group1_refusal(false, op),
            None => Ok(()),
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
        if self.global_group1.main_rows.open_asks.get() {
            self.global_group1.main_rows.keep_rows();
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

    /// `part` of the run begins: fact A of the last part of its level, and of what that part held, ends.
    pub fn group1_part_begins(&self, part: Part) {
        self.global_group1.main_rows.begin(part);
    }

    /// `part` was refused, also without the assumption: its own call counts for nothing after it. The caller names the
    /// part, as it may be refused before it began, while the part before it still runs.
    pub fn group1_part_refused(&self, part: Part) {
        self.global_group1.main_rows.end(part);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const PARTS: [Part; 4] = [Part::Open, Part::OnRun, Part::Method, Part::Case];

    /// The login is frozen, stored and thawed (`map` twice): the session it starts has the login's refused call, which
    /// every part that follows the login keeps.
    #[test]
    fn a_login_image_carries_the_refused_call_to_the_session_it_starts() {
        let login = Group1Filters::default();
        login.main_rows.begin(Part::Open);
        login.main_rows.refused_call();
        let frozen = login.image().and_then(|i| i.map(|f| Some(f.clone())));
        let thawed = frozen.and_then(|i| i.map(|f| Some(f.clone())));
        let mut session = Group1Filters::default();
        assert!(session.main_rows.as_new());
        session.give(&thawed.expect("the login holds no reader"));
        assert!(!session.main_rows.as_new());
        for part in [Part::OnRun, Part::Method, Part::Case] {
            session.main_rows.begin(part);
            assert!(session.main_rows.facts().refused_in == Some(Part::Open));
        }
    }

    /// What a test codeunit read does not go with its rows; what install code read does, through any test codeunit.
    #[test]
    fn a_test_codeunit_hands_on_only_what_its_rows_came_with() {
        for installed in [true, false] {
            let session = Group1Filters::default();
            session.restored_rows(installed);
            session.main_rows.keep_rows();
            assert!(session.kept_rows());
            assert_eq!(session.stored_kept_rows(true), installed);
            assert!(session.stored_kept_rows(false), "install code");
        }
    }

    #[test]
    fn a_part_ends_the_refused_call_of_its_own_level_and_of_the_levels_in_it() {
        for called in PARTS {
            for next in PARTS {
                let rows = MainRows::default();
                rows.begin(called);
                rows.refused_call();
                rows.begin(next);
                let kept = (called < next).then_some(called);
                assert!(
                    rows.facts().refused_in == kept,
                    "called in {}, then {}",
                    called as u8,
                    next as u8
                );
            }
        }
    }

    // A part refused before it began (an OnRun) while the login is still the part that runs.
    #[test]
    fn a_refused_part_that_never_began_keeps_the_calls_of_the_part_before_it() {
        for called in PARTS {
            for refused in PARTS {
                let rows = MainRows::default();
                rows.begin(called);
                rows.refused_call();
                rows.end(refused);
                assert!(rows.facts().refused_in == (called < refused).then_some(called));
            }
        }
    }

    #[test]
    fn the_outermost_refused_call_counts() {
        let rows = MainRows::default();
        rows.begin(Part::Method);
        rows.refused_call();
        rows.begin(Part::Case);
        rows.refused_call();
        assert!(rows.facts().refused_in == Some(Part::Method));
    }
}
