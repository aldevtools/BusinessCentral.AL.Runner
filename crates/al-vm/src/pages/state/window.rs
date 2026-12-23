//! The rows a list has read (`PageState::window`) and finding one of them by its key (`Window::at`). Entry point: `Window`.
//!
//! A GoToKey walks the view from its first row in blocks, and each new row is looked for in the rows read before it. A search
//! that compared the key with every row made one GoToKey over the 38,000 rows of the Field table cost n² comparisons and take
//! over a minute (al-runner issue 10996). Two things answer it: the place after the row found last is looked at first, and
//! the rows are also found through a hash of their key (`RowKeyed`), built on the first lookup that misses that place. The
//! index finds the row a search over every row by `same_key` finds.
//!
//! `Window` reads as a slice. Every way to change the rows is a method here, so the compiler finds each writer: `push` and
//! `replace` keep the index; a change through the slice (`DerefMut`), `take`, `clear`, `remove`, `pop`, `extend` and `append`
//! drop it, and the next lookup builds it again. Internal (ADR-009): nothing AL code can see changes.

use super::{RowKeyed, WindowRow, same_key};
use al_builtins::value::Value;
use std::cell::{Cell, RefCell};
use std::ops::{Deref, DerefMut};

/// A window of at most this many rows is searched row by row: a page of a few rows builds no index.
const SMALL: usize = 16;

#[derive(Default)]
pub struct Window {
    rows: Vec<WindowRow>,
    /// Where `at` found its last row.
    found: Cell<usize>,
    /// The place of the first row of each key; `None` when it was not built since the rows last changed.
    index: RefCell<Option<RowKeyed<usize>>>,
}

impl From<Vec<WindowRow>> for Window {
    fn from(rows: Vec<WindowRow>) -> Self {
        Window {
            rows,
            ..Window::default()
        }
    }
}

impl Deref for Window {
    type Target = [WindowRow];
    fn deref(&self) -> &[WindowRow] {
        &self.rows
    }
}

impl DerefMut for Window {
    /// A row may change its key through the slice, or rows may swap places: the index is dropped.
    fn deref_mut(&mut self) -> &mut [WindowRow] {
        *self.index.get_mut() = None;
        &mut self.rows
    }
}

impl Window {
    /// Where the row `key` names stands in the rows read, if it was read. The rows of a list have distinct keys.
    pub fn at(&self, key: &[Value]) -> Option<usize> {
        let last = self.found.get();
        let is = |i: usize| self.rows.get(i).is_some_and(|w| same_key(&w.key, key));
        let at = [last + 1, last].into_iter().find(|&i| is(i)).or_else(|| {
            if self.rows.len() <= SMALL {
                return self.rows.iter().position(|w| same_key(&w.key, key));
            }
            let mut index = self.index.borrow_mut();
            let index = index.get_or_insert_with(|| {
                let mut index = RowKeyed::default();
                for (i, w) in self.rows.iter().enumerate() {
                    if !index.contains(&w.key) {
                        index.insert(w.key.clone(), i);
                    }
                }
                index
            });
            index.get(key).copied()
        });
        if let Some(at) = at {
            self.found.set(at);
        }
        at
    }

    /// Adds a row after the rows read.
    pub fn push(&mut self, row: WindowRow) {
        if let Some(index) = self.index.get_mut() {
            if !index.contains(&row.key) {
                index.insert(row.key.clone(), self.rows.len());
            }
        }
        self.rows.push(row);
    }

    /// Puts `row` in the place `at`. The index stays when the row's key names the row the old one did.
    pub fn replace(&mut self, at: usize, row: WindowRow) {
        if !same_key(&self.rows[at].key, &row.key) {
            *self.index.get_mut() = None;
        }
        self.rows[at] = row;
    }

    /// Takes the rows, leaving none.
    pub fn take(&mut self) -> Vec<WindowRow> {
        *self.index.get_mut() = None;
        std::mem::take(&mut self.rows)
    }

    pub fn clear(&mut self) {
        self.rows.clear();
        *self.index.get_mut() = None;
    }

    pub fn remove(&mut self, at: usize) -> WindowRow {
        *self.index.get_mut() = None;
        self.rows.remove(at)
    }

    pub fn pop(&mut self) {
        *self.index.get_mut() = None;
        self.rows.pop();
    }

    pub fn extend(&mut self, rows: impl IntoIterator<Item = WindowRow>) {
        *self.index.get_mut() = None;
        self.rows.extend(rows);
    }

    pub fn append(&mut self, rows: &mut Vec<WindowRow>) {
        *self.index.get_mut() = None;
        self.rows.append(rows);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::pages::state::row_keyed::compared;

    fn row(k: i32) -> WindowRow {
        WindowRow {
            key: vec![Value::Integer(k)],
            stored: Vec::new(),
            shown: Vec::new(),
        }
    }

    fn read(keys: &[i32]) -> Window {
        keys.iter().map(|&k| row(k)).collect::<Vec<_>>().into()
    }

    fn first_place(w: &Window, k: i32) -> Option<usize> {
        w.iter().position(|r| same_key(&r.key, &[Value::Integer(k)]))
    }

    #[test]
    fn a_row_is_found_wherever_the_last_one_was() {
        let mut st = read(&[10, 20, 30, 40]);
        for k in [10, 20, 40, 10, 30, 30, 99, 40, 20] {
            assert_eq!(st.at(&[Value::Integer(k)]), first_place(&st, k), "{k}");
        }
        // The rows changed: the place remembered is past the end, or holds another row.
        for _ in 1..4 {
            st.remove(1);
        }
        assert_eq!(st.at(&[Value::Integer(20)]), None);
        assert_eq!(st.at(&[Value::Integer(10)]), Some(0));
    }

    /// Each way to change the rows leaves `at` answering what a search over every row answers.
    #[test]
    fn every_change_of_the_rows_keeps_the_answers_of_a_search() {
        let check = |w: &Window| {
            for k in [5, 10, 20, 30, 31, 40, 50, 99, 100, 119] {
                assert_eq!(w.at(&[Value::Integer(k)]), first_place(w, k), "{k}");
            }
        };
        // Filler rows past the size a search goes row by row.
        let mut w = read(&[10, 20, 30]);
        w.extend((100..120).map(row));
        check(&w);
        w.push(row(31));
        check(&w);
        w.push(row(40));
        check(&w);
        w.replace(1, row(20));
        check(&w);
        w.replace(1, row(5));
        check(&w);
        w[2].key = vec![Value::Integer(99)];
        check(&w);
        w.remove(0);
        check(&w);
        w.extend([row(30), row(20)]);
        check(&w);
        w.append(&mut vec![row(50)]);
        check(&w);
        w.take();
        check(&w);
        w.push(row(10));
        check(&w);
        w.extend((100..120).map(row));
        check(&w);
        w.clear();
        check(&w);
    }

    /// Reading a view of n rows block by block (the last rows of the block before, then new rows) compares a few keys per row,
    /// not every row read (n²/2 = 5,000,000 for 3,162 rows). Guards the index without timing.
    #[test]
    fn reading_on_in_blocks_does_not_compare_with_every_row_read() {
        let n = 3_162;
        let mut w = Window::default();
        let before = compared();
        let mut next = 0usize;
        while next < n {
            let from = next.saturating_sub(2);
            for k in from..(next + 20).min(n) {
                let key = [Value::Integer(k as i32)];
                match w.at(&key) {
                    Some(at) => w.replace(at, row(k as i32)),
                    None => w.push(row(k as i32)),
                }
            }
            next += 20;
        }
        assert_eq!(w.len(), n);
        let compared = compared() - before;
        assert!(compared <= 10 * n, "{n} rows compared {compared} keys");
    }
}
