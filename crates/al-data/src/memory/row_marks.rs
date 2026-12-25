//! The marks of the rows of a table: what the code that wrote them rests on (al-vm `tables.rs`). Every read and write of a
//! table passes `MemStore::seen`, so a marked row reaches no test without its marks, whatever reads it. A read of the whole
//! store (`seen_all`) is the runtime's own and raises none.
//! Entry points: `MemStore::mark_rows`, `MemStore::hold_row_marks`.

use super::MemStore;
use al_builtins::assumptions::{HitBits, add_hit_bits};
use std::collections::BTreeMap;

/// Table object -> the marks of its rows.
pub type RowMarks = BTreeMap<u32, HitBits>;

impl MemStore {
    /// The rows of each table carry `marks` from now on, in this store and its later clones.
    pub fn mark_rows(&mut self, marks: RowMarks) {
        self.row_marks = (!marks.is_empty()).then(|| std::rc::Rc::new(marks));
    }

    /// The marks of the rows, by table.
    pub fn row_marks(&self) -> RowMarks {
        self.row_marks.as_deref().cloned().unwrap_or_default()
    }

    /// Whether the rows of some table are marked.
    pub fn has_row_marks(&self) -> bool {
        self.row_marks.is_some()
    }

    /// From now on the marks an access raises are held apart from the thread's, until [`MemStore::release_row_marks`]. Gives
    /// what was held since the call before.
    pub fn hold_row_marks(&self) -> HitBits {
        self.counts
            .held_marks
            .replace(Some(HitBits::EMPTY))
            .unwrap_or(HitBits::EMPTY)
    }

    /// Ends [`MemStore::hold_row_marks`]: what is still held goes to the thread's marks.
    pub fn release_row_marks(&self) {
        add_hit_bits(self.counts.held_marks.take().unwrap_or(HitBits::EMPTY));
    }

    /// Code reads or writes table `object`: raises the marks of its rows.
    #[inline]
    pub(super) fn raise_row_marks(&self, object: u32) {
        let Some(&marks) = self.row_marks.as_ref().and_then(|m| m.get(&object)) else {
            return;
        };
        match self.counts.held_marks.get() {
            Some(held) => self.counts.held_marks.set(Some(held | marks)),
            None => add_hit_bits(marks),
        }
    }
}
