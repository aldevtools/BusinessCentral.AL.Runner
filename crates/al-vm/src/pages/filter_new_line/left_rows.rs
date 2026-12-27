//! Rows that left the view of the page of `filter_new_line.rs` through a write, after an action stored the line: the table code of
//! the store, or a later write of the test. Business Central's answers differ between the versions there and no rule covers
//! them (the v_ cells of `list-header-filter-new-line`), so every later step but Close is refused, as before these rules. A row
//! that a filter of the action took out of the view is not one of them, and a move in the list of `client_list.rs` has its
//! own rule for a row that left.

use super::*;

/// The page when an action had stored the line.
#[derive(Clone, Debug)]
pub(super) struct StoredAt {
    /// The rows the page holds that were outside its view then: a filter of the action took them out, no later write did.
    outside: Vec<Key>,
}

impl Session {
    /// The page now, after the store of an action.
    pub(super) fn stored_at(&mut self, st: &St) -> Result<StoredAt, Signal> {
        let outside = self.held_rows_outside(st)?;
        Ok(StoredAt { outside })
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

    /// Before a step of the test on a page whose action stored the line; not before a move in the list.
    pub(super) fn refuse_left_rows(&mut self, st: &St, line: &FilterLine) -> Result<(), Signal> {
        let Some(at) = &line.stored_at else { return Ok(()) };
        let left = self.held_rows_outside(st)?;
        if left
            .iter()
            .any(|key| !at.outside.iter().any(|o| Self::same_key(o, key)))
        {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        Ok(())
    }
}
