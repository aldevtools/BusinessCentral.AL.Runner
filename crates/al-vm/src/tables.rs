//! The store schema of every table object, and the mark of a table whose every use rests on an assumption.
//!
//! `Tables` is the one place where a table's object index becomes its definition, so the assumption of
//! `ir::Program::assumed_objects` is marked here: a relation, a FlowField, a query, a rename and a RecordRef all look
//! the definition up. A record state is made without that look-up, so `Session::fresh_record` calls `Session::mark_record_of`.
//! A page, report, query or XmlPort whose property holds such a table's number is marked where it opens or runs.
//! The later tests of a codeunit start with the marks of its tests, its OnRun and its data sources
//! (`Session::take_marks_for_later`): a global may hold a record or a value read from a marked row. A later codeunit carries
//! them from its first use of a single instance that codeunit used (`Session::claim_single_marks`).
//! What install code, a Disabled codeunit, OnRun and the login leave are rows: there the marks stay with the tables that were
//! written (`RowMarks`, raised by the store at every access), and a test that touches one carries them. Isolated storage and
//! the number sequences carry marks the same way (`Session::use_kept_state`), and a table an install routine wrote from a
//! single instance carries the instance's (`Session::claim_install_single_marks`), or from a subscriber an earlier routine
//! left bound those of every single instance used so far (`Session::claim_carried_binding`).
//! Entry points: `Index`, `Tables::get`, `Session::mark_record_of`, `Session::take_kept_hit_bits`,
//! `Session::take_marks_for_later`, `Session::mark_tables_written_by`,
//! `Session::use_kept_state`.

use crate::Session;
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits, assume, hit_bits, take_hit_bits};
use al_builtins::value::Instance;
use al_data::TableDef;
use al_data::memory::KeptState;
use std::cell::RefCell;
use std::collections::{BTreeMap, BTreeSet};
use std::rc::Rc;
use std::sync::Arc;

/// Per object of the program: its definition when it is a table.
#[derive(Debug, Clone, PartialEq)]
pub struct Tables {
    defs: Arc<[Option<Arc<TableDef>>]>,
    /// `Program::assumed_objects`; `None` when it is empty, so a look-up in nearly every program costs one check.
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

    /// A test uses the object with index `i` (a table, or a page, report, query or XmlPort that opens or runs): marks what that rests on.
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
    pub(crate) fn assumed_tables(&self) -> impl Iterator<Item = (u32, Assumption)> + '_ {
        let all = self.assumed().iter().copied();
        all.filter(|&(i, _)| self.defs.get(i as usize).is_some_and(Option::is_some))
    }

    /// The objects whose every use rests on an assumption, by object index, ascending.
    fn assumed(&self) -> &[(u32, Assumption)] {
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

/// The marks of the assumed tables the rows of a table rest on: code that used such a table, or rows marked so, wrote it.
/// The store raises them at every access (al-data `memory/row_marks.rs`).
pub(crate) use al_data::memory::RowMarks;

/// The marks of one session (`Session::marks`).
#[derive(Clone, Debug, Default)]
pub(crate) struct SessionMarks {
    /// What the later tests of the session start with: of the tables a record was made for, and of every test, OnRun and data
    /// source that ended ([`Session::take_marks_for_later`]).
    pub(crate) later: HitBits,
    /// Of every assumed table the session used, for the rows it leaves.
    pub(crate) used: HitBits,
    /// Per single instance an earlier codeunit left: what that codeunit's tests carried. Its first use in this session raises
    /// them ([`Session::claim_single_marks`]).
    pub(crate) singles: BTreeMap<usize, HitBits>,
    /// Per single instance the install routines used: the marks of the routines that did.
    install_singles: BTreeMap<usize, HitBits>,
    /// An install routine runs: a single instance it first uses is one of an earlier routine.
    pub(crate) in_install_routine: bool,
    /// While an install routine runs: the instances an earlier routine left bound ([`Session::bound_subscriptions`]).
    carried_bindings: Vec<usize>,
    /// The routine that runs took one of them for an event.
    ran_carried_binding: bool,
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
        let (before, records) = (take_hit_bits(), self.marks.later);
        let counter = self.store.change_counter();
        // Every instance an earlier routine left counts as unused until this one uses it.
        self.singles_unclaimed.extend(self.singletons.keys().copied());
        self.marks.in_install_routine = true;
        self.marks.carried_bindings = self.bound_subscriptions();
        let out = routine(self);
        self.marks.in_install_routine = false;
        self.marks.carried_bindings.clear();
        // An event argument may have reached state that any single instance holds.
        let ran_bound = std::mem::take(&mut self.marks.ran_carried_binding);
        let marks = self.engine.tables.own(hit_bits());
        for &o in self.singletons.keys() {
            if marks != HitBits::EMPTY && (ran_bound || !self.singles_unclaimed.contains(&o)) {
                let of = self.marks.install_singles.entry(o).or_insert(HitBits::EMPTY);
                *of = *of | marks;
            }
        }
        self.singles_unclaimed.clear();
        if marks != HitBits::EMPTY {
            self.mark_tables_changed_since(counter, marks);
        }
        self.marks.later = records;
        add_hit_bits(before);
        out
    }

    /// The rows of every table changed since `counter` (`MemStore::change_counter`) carry `marks` too.
    pub(crate) fn mark_tables_changed_since(&mut self, counter: u64, marks: HitBits) {
        let mut rows = self.store.row_marks();
        add_marks(&mut rows, self.store.tables_changed_since(counter), marks);
        self.store.mark_rows(rows);
    }

    /// What the rows of the session's data rest on now: what it started from, and on each table it changed since the marks of
    /// every assumed table it used.
    pub(crate) fn marked_tables_now(&self) -> RowMarks {
        let mut now = self.store.row_marks();
        let marks = self.table_marks_now();
        if marks != HitBits::EMPTY {
            // Without a baseline's origin every change of the store counts.
            let start = self.baseline_origin.map_or(0, |(_, counter)| counter);
            add_marks(&mut now, self.store.tables_changed_since(start), marks);
        }
        now
    }

    /// The marks of the rows read since the last call by the code that opens the company, kept apart from every test's: what
    /// that code wrote carries them (al-testrun `company_open_marks.rs`).
    pub fn take_company_open_marks(&mut self) -> HitBits {
        self.company_open_assumed.replace(HitBits::EMPTY) | al_data::memory::take_held_row_marks()
    }

    /// Whether a read of some table can mark its reader ([`Session::install_assumed`], [`RowMarks`]).
    pub fn rows_are_assumed(&self) -> bool {
        let facts = self.engine.install_facts.get();
        facts.is_some_and(|f| !f.assumed.is_empty()) || self.store.has_row_marks()
    }

    /// A record state of `table` is made: a use of the table. The record can stay in a global of the codeunit or of a single
    /// instance, and a later read of its fields looks no definition up: the marks stay for the later tests
    /// ([`Session::later_marks`]) and move with the single instances.
    pub(crate) fn mark_record_of(&mut self, table: u32) {
        self.engine.tables.mark(table as usize);
        self.marks.later = self.marks.later | self.engine.tables.marks_of(table);
    }

    /// The hits of the part of the run that ended ([`take_hit_bits`]), those of an assumed table kept for the rows the session
    /// leaves (`Session::marked_tables_now`): the runner takes its marks between two parts only through this and
    /// [`Session::take_marks_for_later`].
    pub fn take_kept_hit_bits(&mut self) -> HitBits {
        self.keep_table_marks();
        take_hit_bits()
    }

    /// `part` of the run begins: the hits before it are not its own, nor is an earlier part's refused call.
    pub fn part_begins(&mut self, part: crate::group1_sessions::Part) {
        self.group1_part_begins(part);
        self.take_kept_hit_bits();
    }

    /// The marks of the test, OnRun or data source that ended. The later tests start with those of an assumed table: a plain
    /// value it read can stay in a global, a single instance, isolated storage or a number sequence, and a read of that value
    /// looks no definition up.
    pub fn take_marks_for_later(&mut self) -> HitBits {
        self.keep_table_marks();
        let hits = take_hit_bits();
        self.marks.later = self.marks.later | self.engine.tables.own(hits);
        hits
    }

    /// Per single instance of the session: what a later codeunit that uses it carries. One this session did not use keeps
    /// what it came with.
    pub(crate) fn marks_of_singles(&self) -> BTreeMap<usize, HitBits> {
        let of = |&o: &usize| {
            let came = self.marks.singles.get(&o).copied().unwrap_or(HitBits::EMPTY);
            let own = (!self.singles_unclaimed.contains(&o)).then_some(self.marks.later);
            (o, came | own.unwrap_or(HitBits::EMPTY))
        };
        let all = self.singletons.keys().map(of);
        all.filter(|&(_, marks)| marks != HitBits::EMPTY).collect()
    }

    /// The first use in this session of single instance `object` that an earlier codeunit left.
    pub(crate) fn claim_single_marks(&mut self, object: usize) {
        let marks = self.marks.singles.get(&object).copied().unwrap_or(HitBits::EMPTY);
        add_hit_bits(marks);
        self.marks.later = self.marks.later | marks;
    }

    /// The first use in this install routine of single instance `object` that an earlier routine left.
    pub(crate) fn claim_install_single_marks(&mut self, object: usize) {
        add_hit_bits(
            self.marks
                .install_singles
                .get(&object)
                .copied()
                .unwrap_or(HitBits::EMPTY),
        );
    }

    /// An event takes `instance` as a bound manual subscriber. One an earlier install routine left bound holds what that
    /// routine, or one after it, put there, and only a single instance can have kept it alive: the running routine carries
    /// the marks of every single instance an earlier routine used.
    pub(crate) fn claim_carried_binding(&mut self, instance: &Rc<RefCell<Instance>>) {
        if self.marks.carried_bindings.contains(&(Rc::as_ptr(instance) as usize)) {
            add_hit_bits((self.marks.install_singles.values()).fold(HitBits::EMPTY, |all, &m| all | m));
            self.marks.ran_carried_binding = true;
        }
    }

    /// Code calls isolated storage or a number sequence (`state`): it reads the state, and with `writes` it may change it.
    pub(crate) fn use_kept_state(&mut self, state: KeptState, writes: bool) {
        self.store.read_kept(state);
        if writes {
            // No write cell of a guarded run writes either state (`consistent_marks/write_cells.rs`).
            self.note_outside_write_cells();
            let marks = self.marks.later | self.table_marks_now();
            self.store.write_kept(state, marks);
        }
    }

    fn keep_table_marks(&mut self) {
        self.marks.used = self.table_marks_now();
    }

    /// The marks of every assumed table the session used so far.
    fn table_marks_now(&self) -> HitBits {
        self.marks.used | self.engine.tables.own(hit_bits())
    }

    /// The marks a later test of the session starts with.
    pub fn later_marks(&self) -> HitBits {
        self.marks.later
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
