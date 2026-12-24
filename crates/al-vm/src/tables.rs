//! The store schema of every table object, and the mark of a table whose every use rests on an assumption.
//!
//! `Tables` is the one place where a table's object index becomes its definition, so the assumption of
//! `ir::Program::assumed_tables` is marked here: a relation, a FlowField, a query, a rename and a RecordRef all look
//! the definition up. A record state is made without that look-up, so `Session::fresh_record` calls `Session::mark_record_of`.
//! A later test of the session starts with the marks of the tables a record was made for, for a global may hold the record.
//! The later tests of a codeunit start with the marks its tests carried too (`Session::table_marks_among`): a global or a
//! single instance may hold a plain value read from a marked row.
//! What install code, a Disabled codeunit, OnRun and the login leave are rows: there the marks stay with the tables that were
//! written (`RowMarks`), and a test that touches one carries them.
//! Entry points: `Index`, `Tables::get`, `Session::mark_record_of`, `Session::take_kept_hit_bits`,
//! `Session::mark_tables_written_by`.

use crate::Session;
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits, assume, hit_bits, take_hit_bits, take_hits};
use al_data::TableDef;
use std::collections::{BTreeMap, BTreeSet};
use std::sync::Arc;

/// Per object of the program: its definition when it is a table.
#[derive(Debug, Clone, PartialEq)]
pub struct Tables {
    defs: Arc<[Option<Arc<TableDef>>]>,
    /// `Program::assumed_tables`; `None` when it is empty, so a look-up in nearly every program costs one check.
    assumed: Option<Arc<[(u32, Assumption)]>>,
}

impl Tables {
    pub(crate) fn new(defs: Vec<Option<Arc<TableDef>>>, assumed: &[(u32, Assumption)]) -> Tables {
        Tables {
            defs: defs.into(),
            assumed: (!assumed.is_empty()).then(|| assumed.into()),
        }
    }

    /// The definition of object `i`, as a use of the table; `None` past the end.
    #[inline]
    pub fn get(&self, i: usize) -> Option<&Option<Arc<TableDef>>> {
        self.mark(i);
        self.defs.get(i)
    }

    /// Every definition, by object index: a pass over the whole program uses no table.
    pub fn iter(&self) -> std::slice::Iter<'_, Option<Arc<TableDef>>> {
        self.defs.iter()
    }

    /// A test uses the table with object index `i`: marks what that rests on.
    #[inline]
    pub(crate) fn mark(&self, i: usize) {
        if let Some(assumed) = &self.assumed {
            mark_of(assumed, i);
        }
    }

    /// The marks of the table with object index `i`.
    #[inline]
    fn marks_of(&self, i: u32) -> HitBits {
        let own = self.assumed().iter().filter(|&&(t, _)| t == i);
        own.fold(HitBits::EMPTY, |marks, &(_, a)| marks.with(a))
    }

    /// The assumed tables, by object index, ascending.
    pub(crate) fn assumed(&self) -> &[(u32, Assumption)] {
        self.assumed.as_deref().unwrap_or_default()
    }

    /// The marks of `marks` that a use of one of these tables made.
    fn own(&self, marks: HitBits) -> HitBits {
        self.assumed().iter().fold(
            HitBits::EMPTY,
            |own, &(_, a)| if marks.has(a) { own.with(a) } else { own },
        )
    }
}

/// Table object -> the marks of the assumed tables its rows rest on: code that used such a table, or rows marked so, wrote
/// it. A read of the table marks the reader ([`Session::install_assumed`]).
pub(crate) type RowMarks = BTreeMap<u32, HitBits>;

/// The marks of one session (`Session::marks`).
#[derive(Clone, Debug, Default)]
pub(crate) struct SessionMarks {
    /// Of the tables a record was made for: a later test of the session starts with them.
    pub(crate) record: HitBits,
    /// Of every assumed table the session used, for the rows it leaves.
    pub(crate) used: HitBits,
    /// On the rows of the session's data.
    pub(crate) rows: RowMarks,
}

fn add_marks(on: &mut RowMarks, tables: BTreeSet<u32>, marks: HitBits) {
    for t in tables {
        let of = on.entry(t).or_insert(HitBits::EMPTY);
        *of = *of | marks;
    }
}

impl Session {
    /// Runs `routine`, install code: the tables it changed carry the marks of the assumed tables it used, and nothing else
    /// does: no global of install code reaches a test (`install_left.rs`). Its hits stay in the thread, for the note of the
    /// run.
    pub fn mark_tables_written_by<T>(&mut self, routine: impl FnOnce(&mut Session) -> T) -> T {
        let (before, records) = (take_hit_bits(), self.marks.record);
        let counter = self.store.change_counter();
        let out = routine(self);
        let marks = self.engine.tables.own(hit_bits());
        if marks != HitBits::EMPTY {
            add_marks(&mut self.marks.rows, self.store.tables_changed_since(counter), marks);
        }
        self.marks.record = records;
        add_hit_bits(before);
        out
    }

    /// What the rows of the session's data rest on now: what it started from, and on each table it changed since the marks of
    /// every assumed table it used.
    pub(crate) fn marked_tables_now(&self) -> RowMarks {
        let mut now = self.marks.rows.clone();
        let marks = self.table_marks_now();
        if marks != HitBits::EMPTY {
            // Without a baseline's origin every change of the store counts.
            let start = self.baseline_origin.map_or(0, |(_, counter)| counter);
            add_marks(&mut now, self.store.tables_changed_since(start), marks);
        }
        now
    }

    /// The marks on the rows of table `object`.
    pub(crate) fn row_marks_of(&self, object: u32) -> impl Iterator<Item = Assumption> + use<> {
        let marks = self.marks.rows.get(&object).copied();
        marks.into_iter().flat_map(al_builtins::assumptions::listed)
    }

    /// Whether a read of some table can mark its reader ([`Session::install_assumed`]).
    pub fn rows_are_assumed(&self) -> bool {
        let facts = self.engine.install_facts.get();
        facts.is_some_and(|f| !f.assumed.is_empty()) || !self.marks.rows.is_empty()
    }

    /// A record state of `table` is made: a use of the table. The record can stay in a global of the codeunit or of a single
    /// instance, and a later read of its fields looks no definition up: the marks stay for the later tests
    /// ([`Session::kept_record_marks`]) and move with the single instances.
    pub(crate) fn mark_record_of(&mut self, table: u32) {
        self.engine.tables.mark(table as usize);
        self.marks.record = self.marks.record | self.engine.tables.marks_of(table);
    }

    /// The hits of the part of the run that ended ([`take_hit_bits`]), those of an assumed table kept for the rows the session
    /// leaves (`Session::marked_tables_now`): the runner takes its marks between two parts only through this and
    /// [`Session::take_test_marks`].
    pub fn take_kept_hit_bits(&mut self) -> HitBits {
        self.keep_table_marks();
        take_hit_bits()
    }

    /// The marks of the test that ended ([`take_hits`]), those of an assumed table kept.
    pub fn take_test_marks(&mut self) -> Vec<Assumption> {
        self.keep_table_marks();
        take_hits()
    }

    fn keep_table_marks(&mut self) {
        self.marks.used = self.table_marks_now();
    }

    /// The marks of every assumed table the session used so far.
    fn table_marks_now(&self) -> HitBits {
        self.marks.used | self.engine.tables.own(hit_bits())
    }

    /// Of a test's marks, those of an assumed table: the later tests of its codeunit start with them, since a plain value it
    /// read can stay in a global or a single instance, and a read of that value looks no definition up.
    pub fn table_marks_among(&self, marks: &[Assumption]) -> HitBits {
        let hit = marks.iter().fold(HitBits::EMPTY, |bits, &a| bits.with(a));
        self.engine.tables.own(hit)
    }

    /// The marks a later test of the session starts with.
    pub fn kept_record_marks(&self) -> HitBits {
        self.marks.record
    }
}

/// Out of line: only a program with such a table comes here. The list is short and ascending.
#[cold]
fn mark_of(assumed: &[(u32, Assumption)], i: usize) {
    let from = assumed.partition_point(|&(t, _)| (t as usize) < i);
    for &(_, a) in assumed[from..].iter().take_while(|&&(t, _)| t as usize == i) {
        assume(a);
    }
}

impl std::ops::Index<usize> for Tables {
    type Output = Option<Arc<TableDef>>;

    #[inline]
    fn index(&self, i: usize) -> &Self::Output {
        self.mark(i);
        &self.defs[i]
    }
}
