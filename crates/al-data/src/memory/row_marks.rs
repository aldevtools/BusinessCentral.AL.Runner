//! The marks of the rows of a table: what the code that wrote them rests on (al-vm `tables.rs`). Every read and write of a
//! table passes `MemStore::seen`, so a marked row reaches no test without its marks, whatever reads it. A read of the whole
//! store (`seen_all`) is the runtime's own and raises none.
//! The store holds the marks of the two states that are no table too ([`KeptState`]: isolated storage and the number
//! sequences, each as one unit): they go with the rows into every baseline.
//! Entry points: `MemStore::mark_rows`, `hold_row_marks`.

use super::MemStore;
use al_builtins::assumptions::{HitBits, add_hit_bits};
use std::cell::Cell;
use std::collections::BTreeMap;

/// Table object -> the marks of its rows; the last keys are those of [`KeptState`].
pub type RowMarks = BTreeMap<u32, HitBits>;

/// A state that is no table and lasts into a later codeunit. Its key in [`RowMarks`] names no object.
#[derive(Clone, Copy, Debug)]
pub enum KeptState {
    IsolatedStorage,
    NumberSequences,
}

impl KeptState {
    const fn key(self) -> u32 {
        match self {
            KeptState::IsolatedStorage => u32::MAX - 1,
            KeptState::NumberSequences => u32::MAX,
        }
    }
}

/// Adds the marks `from` holds of each [`KeptState`] to `into`: a baseline that takes its rows from elsewhere keeps the
/// states, and so their marks.
pub fn add_kept_marks(into: &mut RowMarks, from: &RowMarks) {
    for state in [KeptState::IsolatedStorage, KeptState::NumberSequences] {
        add_state_marks(state, into, from);
    }
}

/// [`add_kept_marks`] for one state: a baseline that takes only that state's values from elsewhere.
pub fn add_state_marks(state: KeptState, into: &mut RowMarks, from: &RowMarks) {
    if let Some(&marks) = from.get(&state.key()) {
        let of = into.entry(state.key()).or_insert(HitBits::EMPTY);
        *of = *of | marks;
    }
}

thread_local! {
    /// While [`hold_row_marks`] runs: the marks raised since the last [`take_held_row_marks`]. Of the thread, not of a
    /// store: a baseline or a login image puts another store in while the company opens.
    static HELD: Cell<Option<HitBits>> = const { Cell::new(None) };
}

/// Runs `f` with the marks that an access raises held apart from the thread's; `f` takes them with [`take_held_row_marks`].
/// What is still held when `f` ends, by a panic too, is raised.
pub fn hold_row_marks<R>(f: impl FnOnce() -> R) -> R {
    struct Around(Option<HitBits>);
    impl Drop for Around {
        fn drop(&mut self) {
            raise(HELD.replace(self.0).unwrap_or(HitBits::EMPTY));
        }
    }
    let _around = Around(HELD.replace(Some(HitBits::EMPTY)));
    f()
}

/// The marks held since the last call; none outside [`hold_row_marks`].
pub fn take_held_row_marks() -> HitBits {
    let held = HELD.get();
    HELD.set(held.map(|_| HitBits::EMPTY));
    held.unwrap_or(HitBits::EMPTY)
}

fn raise(marks: HitBits) {
    match HELD.get() {
        Some(held) => HELD.set(Some(held | marks)),
        None => add_hit_bits(marks),
    }
}

impl MemStore {
    /// The rows of each table carry `marks` from now on, in this store and its later clones.
    pub fn mark_rows(&mut self, marks: RowMarks) {
        self.row_marks = (!marks.is_empty()).then(|| std::rc::Rc::new(marks));
    }

    /// The marks of the rows, by table.
    pub fn row_marks(&self) -> RowMarks {
        self.row_marks.as_deref().cloned().unwrap_or_default()
    }

    /// Whether the rows of some table, or a [`KeptState`], are marked.
    pub fn has_row_marks(&self) -> bool {
        self.row_marks.is_some()
    }

    /// Code reads `state`: raises its marks.
    pub fn read_kept(&self, state: KeptState) {
        self.raise_row_marks(state.key());
    }

    /// Code that carries `marks` changes `state`: a later read of it raises them, and those the code that opens the
    /// company holds.
    pub fn write_kept(&mut self, state: KeptState, marks: HitBits) {
        let marks = marks | HELD.get().unwrap_or(HitBits::EMPTY);
        if marks != HitBits::EMPTY {
            let mut rows = self.row_marks();
            add_kept_marks(&mut rows, &[(state.key(), marks)].into());
            self.mark_rows(rows);
        }
    }

    /// Code reads or writes table `object`: raises the marks of its rows.
    #[inline]
    pub(super) fn raise_row_marks(&self, object: u32) {
        if let Some(&marks) = self.row_marks.as_ref().and_then(|m| m.get(&object)) {
            raise(marks);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_builtins::assumptions::{Assumption, clear_hits, take_hit_bits};

    const FIRST: Assumption = Assumption::MovedTableStubOfDependency;
    const SECOND: Assumption = Assumption::MovedTableWithoutLiveApp;

    fn store(object: u32, mark: Assumption) -> MemStore {
        let mut s = MemStore::default();
        s.mark_rows([(object, HitBits::EMPTY.with(mark))].into());
        s
    }

    #[test]
    fn a_state_keeps_the_marks_of_its_writers_and_of_what_the_company_open_read() {
        clear_hits();
        let mut s = store(1, FIRST);
        s.write_kept(KeptState::NumberSequences, HitBits::EMPTY);
        s.read_kept(KeptState::NumberSequences);
        assert_eq!(take_hit_bits(), HitBits::EMPTY);
        hold_row_marks(|| {
            s.raise_row_marks(1);
            s.write_kept(KeptState::IsolatedStorage, HitBits::EMPTY);
            take_held_row_marks()
        });
        s.write_kept(KeptState::IsolatedStorage, HitBits::EMPTY.with(SECOND));
        s.read_kept(KeptState::IsolatedStorage);
        assert_eq!(take_hit_bits(), HitBits::EMPTY.with(FIRST).with(SECOND));
        let mut other = RowMarks::new();
        add_kept_marks(&mut other, &s.row_marks());
        assert_eq!(other.len(), 1, "the table's marks stay with its rows");
    }

    /// The marks held while the company opens outlive the store: `Session::restore_baseline` and
    /// `Session::thaw_login_image` put another one in.
    #[test]
    fn another_store_put_in_while_marks_are_held_loses_none() {
        clear_hits();
        let held = hold_row_marks(|| {
            let mut s = store(1, FIRST);
            s.raise_row_marks(1);
            s = store(2, SECOND);
            s.raise_row_marks(2);
            take_held_row_marks()
        });
        assert_eq!(held, HitBits::EMPTY.with(FIRST).with(SECOND));
        assert_eq!(take_hit_bits(), HitBits::EMPTY, "held apart from the thread's marks");
    }

    #[test]
    fn what_nobody_took_is_raised_at_the_end_also_after_a_panic() {
        clear_hits();
        let s = store(1, FIRST);
        hold_row_marks(|| {
            s.raise_row_marks(1);
            // Another session opens its company inside: its marks stay in the outer hold.
            hold_row_marks(|| store(2, SECOND).raise_row_marks(2));
        });
        assert_eq!(take_hit_bits(), HitBits::EMPTY.with(FIRST).with(SECOND));
        let run = std::panic::AssertUnwindSafe(|| {
            hold_row_marks(|| {
                s.raise_row_marks(1);
                panic!("in the login")
            })
        });
        assert!(std::panic::catch_unwind(run).is_err());
        assert_eq!(take_hit_bits(), HitBits::EMPTY.with(FIRST));
        // The hold is over: the next access marks the thread.
        s.raise_row_marks(1);
        assert_eq!(take_hit_bits(), HitBits::EMPTY.with(FIRST));
    }
}
