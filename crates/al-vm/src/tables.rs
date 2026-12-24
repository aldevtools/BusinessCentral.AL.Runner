//! The store schema of every table object, and the mark of a table whose every use rests on an assumption.
//!
//! `Tables` is the one place where a table's object index becomes its definition, so the assumption of
//! `ir::Program::assumed_tables` is marked here: a relation, a FlowField, a query, a rename and a RecordRef all look
//! the definition up. A record state is made without that look-up, so `Session::fresh_record` calls `Tables::mark` itself.
//! A mark is never dropped while the data lives: the session keeps it for its later tests, and a `Baseline` made from its
//! data (`Baseline::table_marks`) gives it to every session that starts from it.
//! Entry points: `Index`, `Tables::get`, `Tables::mark`, `Session::take_kept_hit_bits`.

use crate::Session;
use al_builtins::assumptions::{Assumption, HitBits, assume, hit_bits, take_hit_bits, take_hits};
use al_data::TableDef;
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

impl Session {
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

    /// The marks of every assumed table the session used so far: what its data rests on.
    pub(crate) fn table_marks_now(&self) -> HitBits {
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
