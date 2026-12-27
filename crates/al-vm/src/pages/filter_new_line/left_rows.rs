//! Rows that left the view of the page of `filter_new_line.rs` through a write, after an action stored the line: the table code of
//! the store, or a later write of the test. Business Central's answers differ between the versions there and no rule covers
//! them (the v_ cells of `list-header-filter-new-line`), so every later step but Close is refused, as before these rules. A row
//! that a filter of the action took out of the view is not one of them (`move_over_kept_rows`).

use super::*;

impl Session {
    /// Whether the page's table was written since `mark`, other than the row with key `own`, and a row the page holds is no longer
    /// in its view.
    pub(super) fn held_row_left(&mut self, st: &St, mark: WriteLogMark, own: Option<&Key>) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let written = self.tx.writes_since(mark).is_none_or(|writes| {
            let mut own_table = writes.iter().filter(|w| w.table == table);
            own_table.any(|w| own.is_none_or(|own| !Self::same_key(&w.pk, own)))
        });
        if !written {
            return Ok(false);
        }
        for key in super::held_keys(st) {
            if self.row_in_view(&rec, &key)?.is_none() {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// Before a step of the test on a page whose action stored the line.
    pub(super) fn refuse_left_rows(&mut self, st: &St, line: &FilterLine) -> Result<(), Signal> {
        match line.stored_at {
            Some(mark) if self.held_row_left(st, mark, None)? => unsupported(UPDATE_ON_NO_ROW),
            _ => Ok(()),
        }
    }
}
