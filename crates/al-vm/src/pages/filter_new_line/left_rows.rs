//! Rows that left the view of the page of `filter_new_line.rs` through a write, after an action stored the line: the table code of
//! the store, or a later write of the test. Business Central's answers differ between the versions there and no rule covers
//! them (the v_ cells of `list-header-filter-new-line`), so every later step but Close is refused, as before these rules. A row
//! that a filter of the action took out of the view is not one of them (`client_list.rs`).

use super::*;

/// The page when an action had stored the line.
#[derive(Clone, Debug)]
pub(super) struct StoredAt {
    writes: WriteLogMark,
    /// The rows the page holds that were outside its view then: a filter of the action took them out, no later write did.
    outside: Vec<Key>,
}

impl Session {
    /// The page now, after the store of an action; `keeps`: it keeps the rows it holds, it does not read its list again.
    pub(super) fn stored_at(&mut self, st: &St, keeps: bool) -> Result<StoredAt, Signal> {
        let outside = if keeps { self.held_rows_outside(st)? } else { Vec::new() };
        Ok(StoredAt {
            writes: self.tx.write_log_mark(),
            outside,
        })
    }

    /// Whether every write to `table` since `mark` modified one row through a Record variable (the q_ cells).
    pub(super) fn only_modified_since(&self, mark: WriteLogMark, table: u32) -> bool {
        self.tx.writes_since(mark).is_some_and(|writes| {
            let mut own_table = writes.iter().filter(|w| w.table == table);
            own_table.all(|w| w.kind == crate::state::TxWriteKind::Modify && w.by.is_some() && !w.through_recordref)
        })
    }

    /// The rows the page holds that are not in its view; the rows of its list where it moves in one (`client_list.rs`).
    fn held_rows_outside(&mut self, st: &St) -> Result<Vec<Key>, Signal> {
        let rec = self.page_rec(st);
        let mut outside = Vec::new();
        let listed = st
            .borrow()
            .filter_line
            .as_ref()
            .and_then(|line| Some(line.list.as_ref()?.keys()));
        for key in listed.unwrap_or_else(|| super::held_keys(st)) {
            if self.row_in_view(&rec, &key)?.is_none() {
                outside.push(key);
            }
        }
        Ok(outside)
    }

    /// Whether the page's table was written since `mark`, other than the row with key `own`, and a row the page holds is no longer
    /// in its view, one of `outside` aside.
    pub(super) fn held_row_left(
        &mut self,
        st: &St,
        mark: WriteLogMark,
        own: Option<&Key>,
        outside: &[Key],
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let written = self.tx.writes_since(mark).is_none_or(|writes| {
            let mut own_table = writes.iter().filter(|w| w.table == table);
            own_table.any(|w| own.is_none_or(|own| !Self::same_key(&w.pk, own)))
        });
        if !written {
            return Ok(false);
        }
        let left = self.held_rows_outside(st)?;
        Ok(left.iter().any(|key| !outside.iter().any(|o| Self::same_key(o, key))))
    }

    /// Before a step of the test on a page whose action stored the line.
    pub(super) fn refuse_left_rows(&mut self, st: &St, line: &FilterLine) -> Result<(), Signal> {
        match &line.stored_at {
            Some(at) if self.held_row_left(st, at.writes, None, &at.outside)? => unsupported(UPDATE_ON_NO_ROW),
            _ => Ok(()),
        }
    }
}
