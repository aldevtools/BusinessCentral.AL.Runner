//! The store schema of every table object, and the mark of a table whose every use rests on an assumption.
//!
//! `Tables` is the one place where a table's object index becomes its definition, so the assumption of
//! `ir::Program::assumed_tables` is marked here: a relation, a FlowField, a query, a rename and a RecordRef all look
//! the definition up. A record state is made without that look-up, so `Session::fresh_record` calls `Tables::mark` itself.
//! A mark is never dropped while the session lives: it keeps it for its later tests. What goes on to another session are
//! rows, so there the mark stays with the tables that were written (`RowMarks`), and a test that touches one carries it.
//! Entry points: `Index`, `Tables::get`, `Tables::mark`, `Session::take_kept_hit_bits`, `Session::mark_tables_written_by`.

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
#[derive(Debug, Clone, Default)]
pub(crate) struct RowMarks {
    tables: BTreeMap<u32, HitBits>,
    /// The store's change counter when the session took its data: what changed later the session itself wrote.
    since: u64,
}

impl RowMarks {
    /// Those of a baseline a session starts from; `since`: its store's change counter.
    pub(crate) fn restored(tables: BTreeMap<u32, HitBits>, since: u64) -> RowMarks {
        RowMarks { tables, since }
    }

    /// The marks on table `object`.
    pub(crate) fn of(&self, object: u32) -> impl Iterator<Item = Assumption> + use<> {
        let marks = self.tables.get(&object).copied();
        marks.into_iter().flat_map(al_builtins::assumptions::listed)
    }

    fn add(&mut self, tables: BTreeSet<u32>, marks: HitBits) {
        for t in tables {
            let on = self.tables.entry(t).or_insert(HitBits::EMPTY);
            *on = *on | marks;
        }
    }
}

impl Session {
    /// Runs `routine`, install code: the tables it changed carry the marks of the assumed tables it used, and nothing else
    /// does. Its hits stay in the thread, for the note of the run.
    pub fn mark_tables_written_by<T>(&mut self, routine: impl FnOnce(&mut Session) -> T) -> T {
        let before = take_hit_bits();
        let counter = self.store.change_counter();
        let out = routine(self);
        let marks = self.engine.tables.own(hit_bits());
        if marks != HitBits::EMPTY {
            self.row_marks.add(self.store.tables_changed_since(counter), marks);
        }
        add_hit_bits(before);
        out
    }

    /// What the rows of the session's data rest on now: what it started from, and on each table it changed since the marks of
    /// every assumed table it used.
    pub(crate) fn marked_tables_now(&self) -> BTreeMap<u32, HitBits> {
        let mut now = self.row_marks.clone();
        let marks = self.table_marks_now();
        if marks != HitBits::EMPTY {
            now.add(self.store.tables_changed_since(now.since), marks);
        }
        now.tables
    }

    /// Whether a read of some table can mark its reader ([`Session::install_assumed`]).
    pub fn rows_are_assumed(&self) -> bool {
        let facts = self.engine.install_facts.get();
        facts.is_some_and(|f| !f.assumed.is_empty()) || !self.row_marks.tables.is_empty()
    }

    /// The hits of the part of the run that ended ([`take_hit_bits`]), those of an assumed table kept: the runner takes its
    /// marks between two parts only through this and [`Session::take_test_marks`]. A record of an assumed table can stay in
    /// a global of the codeunit or of a single instance, and a later read of its fields looks no definition up: the marks of
    /// such a table stay for the later tests ([`Session::kept_table_marks`]) and move with the single instances.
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
        self.table_marks = self.table_marks_now();
    }

    /// The marks of every assumed table the session used so far.
    fn table_marks_now(&self) -> HitBits {
        self.table_marks | self.engine.tables.own(hit_bits())
    }

    /// The marks a later test of the session starts with.
    pub fn kept_table_marks(&self) -> HitBits {
        self.table_marks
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
