//! Rows that left the view of the page of `filter_new_line.rs` through a write, after an action stored the line: the table code of
//! the store, or a later write of the test. Business Central's answers differ between the versions there and no rule covers
//! them (the v_ cells of `list-header-filter-new-line`), so every later step but Close has no rule (`step_after_store`). A row
//! that a filter of the action took out of the view is not one of them, and a move in the list of `client_list.rs` has its
//! own rule for a row that left.
//!
//! `step_after_store` is also where any other step without a rule goes after such a store.

use super::*;

/// The page when an action had stored the line.
#[derive(Clone, Debug)]
pub(super) struct StoredAt {
    /// The rows the page holds that were outside its view then: a filter of the action took them out, no later write did.
    outside: Vec<Key>,
    /// The action stored the row with the key the line had when it began. Before these rules the page ran such a store and
    /// every step after it, on the row it stood on; it refused the move after a store with another key.
    kept_key: bool,
}

impl FilterLine {
    /// Whether an action stored the line with its own key (`StoredAt::kept_key`).
    pub(super) fn stored_own_key(&self) -> bool {
        self.stored_at.as_ref().is_some_and(|at| at.kept_key)
    }

    /// Whether a filter of the action that stored the line took a held row out of the view (`StoredAt::outside`).
    pub(super) fn filtered_a_row(&self) -> bool {
        self.stored_at.as_ref().is_some_and(|at| !at.outside.is_empty())
    }
}

impl Session {
    /// The page now, after an action that began at `start` stored the row with key `own`.
    pub(super) fn stored_at(&mut self, st: &St, start: &CallStart, own: &Key) -> Result<StoredAt, Signal> {
        let outside = self.held_rows_outside(st)?;
        let line_key = self.table(&self.page_rec(st))?.primary_key(&start.fields);
        Ok(StoredAt {
            outside,
            kept_key: Self::same_key(&line_key, own),
        })
    }

    /// The rows the page holds that are not in its view.
    fn held_rows_outside(&mut self, st: &St) -> Result<Vec<Key>, Signal> {
        let rec = self.page_rec(st);
        let mut outside = Vec::new();
        for key in super::held_keys(st) {
            if self.row_in_view(&rec, &key)?.is_none() {
                outside.push(key);
            }
        }
        Ok(outside)
    }

    /// Whether the store of the line with key `own` ran table code that wrote another row of `table` and took a row the page
    /// holds out of its view.
    pub(super) fn store_took_a_held_row(
        &mut self,
        st: &St,
        line: &FilterLine,
        table: u32,
        own: &Key,
    ) -> Result<bool, Signal> {
        let written = self.tx.writes_since(line.writes).is_none_or(|writes| {
            let mut own_table = writes.iter().filter(|w| w.table == table);
            own_table.any(|w| !Self::same_key(&w.pk, own))
        });
        Ok(written && !self.held_rows_outside(st)?.is_empty())
    }

    /// Whether a write took a row the page holds out of its view since an action stored the line.
    pub(super) fn held_row_left(&mut self, st: &St, line: &FilterLine) -> Result<bool, Signal> {
        let Some(at) = &line.stored_at else {
            return Ok(false);
        };
        let left = self.held_rows_outside(st)?;
        Ok(left
            .iter()
            .any(|key| !at.outside.iter().any(|o| Self::same_key(o, key))))
    }

    /// A step without a rule after an action stored the line: the answer from before these rules. The page ran the step
    /// after a store that kept the key (`StoredAt::kept_key`), and refused every other one. The page then holds the stored
    /// row behind its other rows, except for a `New()`, which starts from those (the x_NSet_*_New cells).
    pub(super) fn step_after_store(&mut self, st: &St, line: &FilterLine, call: TestCall) -> Result<(), Signal> {
        if !line.stored_own_key() {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        self.leave_filter_line(st)?;
        let window = &mut st.borrow_mut().window;
        if let Some(row) = line.list.as_ref().and_then(ClientList::stored_row) {
            if call != TestCall::Page(PageMethod::New) && window.eof && window.at(&row.key).is_none() {
                window.push(row.clone());
            }
        }
        Ok(())
    }
}
