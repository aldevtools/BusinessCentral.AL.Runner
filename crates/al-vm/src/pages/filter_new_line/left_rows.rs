//! Rows that left the view of the page of `filter_new_line.rs` through a write, after an action stored the line: the table code of
//! the store, or a later write of the test. Business Central's answers differ between the versions there and no rule covers
//! them (the v_ cells of `list-header-filter-new-line`), so every later step but Close is refused, as before these rules. A row
//! that a filter of the action took out of the view is not one of them (`client_list.rs`).

use super::*;

/// The page when an action had stored the line.
#[derive(Clone, Debug)]
pub(super) struct StoredAt {
    pub(super) writes: WriteLogMark,
    /// The key of the stored row.
    pub(super) own: Key,
    /// The rows the page holds that were outside its view then: a filter of the action took them out, no later write did.
    outside: Vec<Key>,
}

impl Session {
    /// The page now, after the store of an action; `keeps`: it keeps the rows it holds, it does not read its list again.
    pub(super) fn stored_at(&mut self, st: &St, keeps: bool, own: Key) -> Result<StoredAt, Signal> {
        let outside = if keeps { self.held_rows_outside(st)? } else { Vec::new() };
        Ok(StoredAt {
            writes: self.tx.write_log_mark(),
            outside,
            own,
        })
    }

    /// Whether no write to `table` since `mark` went past what the cells measured. Without `rows`: every one was a Modify
    /// through a Record variable (the q_ cells). With `rows`, the rows of a list: every one modified or deleted one of
    /// those rows, one by one or in bulk (the q_*D*, v_TMown and v_TDown cells). `false` when the writes are not known.
    pub(super) fn only_measured_writes_since(&self, mark: WriteLogMark, table: u32, rows: Option<&[&Key]>) -> bool {
        use crate::state::TxWriteKind::{Delete, DeleteAll, Modify, ModifyAll};
        self.tx.writes_since(mark).is_some_and(|writes| {
            let mut own_table = writes.iter().filter(|w| w.table == table);
            own_table.all(|w| {
                !w.through_recordref
                    && match rows {
                        None => w.kind == Modify && w.by.is_some(),
                        Some(rows) => {
                            // The entry of a ModifyAll or DeleteAll itself has no row: its rows follow it.
                            let bulk_head = w.bulk.is_some_and(|bulk| bulk.entries > 0);
                            matches!(w.kind, Modify | Delete | ModifyAll | DeleteAll)
                                && (bulk_head
                                    // A DeleteAll that notes no row (the v_TDown cells).
                                    || w.kind == DeleteAll
                                    || rows.iter().any(|key| Self::same_key(key, &w.pk)))
                        }
                    }
            })
        })
    }

    /// The rows the page holds that are not in its view. The stored row is not one of them: a write that took it out stops only a
    /// step onto it (`Session::land`; the v_NTMown and v_NTDown cells).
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
