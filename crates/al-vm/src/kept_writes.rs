//! The writes to one table since a mark, also when a Commit ended the transaction in between. `OpenTx::writes` starts empty
//! after each Commit, so a `WriteLogMark` answers nothing there; a page that must know what a test wrote to its table since a
//! point asks here. Entry points: `TxState::keep_writes` takes the mark, `TxState::kept_since` reads the writes since it. The log
//! holds only the tables of a mark, from their first mark on, and starts empty for each test method.

use crate::state::{TxState, TxWrite};

/// [`TxState::kept_writes`].
#[derive(Debug, Default)]
pub(crate) struct KeptWrites {
    /// Per table of a mark, its writes that a Commit made durable since the first mark.
    committed: Vec<(u32, Vec<TxWrite>)>,
    /// The transactions a rollback ended, by the `TxState::ended` they ran under.
    rolled_back: Vec<u64>,
    /// How many test methods have started: a mark of an earlier one answers nothing.
    methods: u64,
}

/// A position among the writes to one table ([`TxState::keep_writes`]).
#[derive(Clone, Copy, Debug)]
pub(crate) struct TableMark {
    table: u32,
    /// How many writes of the log are before the mark.
    before: usize,
    /// The transaction the mark was taken in had written to the table before it: its rollback takes those writes back.
    after_open_write: bool,
    /// `TxState::ended` at the mark.
    ended: u64,
    /// `KeptWrites::methods` at the mark.
    method: u64,
}

impl KeptWrites {
    /// A Commit made `open`, the writes of the open transaction, durable.
    pub(crate) fn commit(&mut self, open: &[TxWrite]) {
        for (table, kept) in &mut self.committed {
            kept.extend(open.iter().filter(|w| w.table == *table).cloned());
        }
    }

    /// A rollback ended the transaction that ran under `ended`.
    pub(crate) fn roll_back(&mut self, ended: u64) {
        if !self.committed.is_empty() {
            self.rolled_back.push(ended);
        }
    }

    /// A test method starts.
    pub(crate) fn start_method(&mut self) {
        self.committed.clear();
        self.rolled_back.clear();
        self.methods += 1;
    }
}

impl TxState {
    /// The end of the writes to `table` now; they are kept from here on.
    pub(crate) fn keep_writes(&mut self, table: u32) -> TableMark {
        let open = self.open.writes.iter().filter(|w| w.table == table).count();
        let kept = &mut self.kept_writes;
        let committed = match kept.committed.iter().find(|(t, _)| *t == table) {
            Some((_, writes)) => writes.len(),
            None => {
                kept.committed.push((table, Vec::new()));
                0
            }
        };
        TableMark {
            table,
            before: committed + open,
            after_open_write: open > 0,
            ended: self.ended,
            method: kept.methods,
        }
    }

    /// The writes to the table of `mark` since it, in their order; a write that a rollback took back is not one of them. `None`
    /// when a rollback took back a write from before the mark, or another test method has started.
    pub(crate) fn kept_since(&self, mark: TableMark) -> Option<Vec<&TxWrite>> {
        let kept = &self.kept_writes;
        if mark.method != kept.methods || mark.after_open_write && kept.rolled_back.contains(&mark.ended) {
            return None;
        }
        let (_, committed) = kept.committed.iter().find(|(t, _)| *t == mark.table)?;
        let open = self.open.writes.iter().filter(|w| w.table == mark.table);
        Some(committed.iter().chain(open).skip(mark.before).collect())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::state::{BulkShape, TxWriteKind};

    /// Notes a Modify of `table`; `id` tells the writes apart.
    fn write(tx: &mut TxState, table: u32, id: u64) {
        tx.open.writes.push(TxWrite {
            table,
            company: None,
            kind: TxWriteKind::Modify,
            pk: Vec::new(),
            before: id,
            after: id + 1,
            bulk: None,
            through_recordref: false,
            failed_insert_source_version: None,
            bulk_shape: BulkShape::default(),
            by: None,
            writer_ref: None,
        });
    }

    /// Ends the open transaction as `Session::commit_transaction` does.
    fn commit(tx: &mut TxState) {
        tx.kept_writes.commit(&tx.open.writes);
        tx.open.writes.clear();
        tx.ended += 1;
    }

    /// Ends the open transaction as `Session::rollback_transaction` does.
    fn roll_back(tx: &mut TxState) {
        tx.kept_writes.roll_back(tx.ended);
        tx.open.writes.clear();
        tx.ended += 1;
    }

    fn since(tx: &TxState, mark: TableMark) -> Option<Vec<u64>> {
        Some(tx.kept_since(mark)?.iter().map(|w| w.before).collect())
    }

    #[test]
    fn a_commit_keeps_the_writes_since_the_mark() {
        let mut tx = TxState::fresh();
        write(&mut tx, 7, 1);
        let mark = tx.keep_writes(7);
        assert_eq!(since(&tx, mark), Some(vec![]));
        commit(&mut tx);
        assert_eq!(since(&tx, mark), Some(vec![]), "a Commit is not a write");
        write(&mut tx, 7, 2);
        write(&mut tx, 8, 3);
        commit(&mut tx);
        commit(&mut tx);
        write(&mut tx, 7, 4);
        assert_eq!(since(&tx, mark), Some(vec![2, 4]), "in order, without the other table");
        let later = tx.keep_writes(7);
        write(&mut tx, 7, 5);
        commit(&mut tx);
        assert_eq!(since(&tx, later), Some(vec![5]));
        assert_eq!(since(&tx, mark), Some(vec![2, 4, 5]));
    }

    #[test]
    fn a_rollback_ends_a_mark_only_with_a_write_from_before_it() {
        let mut tx = TxState::fresh();
        write(&mut tx, 7, 1);
        let mark = tx.keep_writes(7);
        roll_back(&mut tx);
        assert_eq!(
            since(&tx, mark),
            None,
            "the rollback took back the write before the mark"
        );
        write(&mut tx, 7, 2);
        commit(&mut tx);
        assert_eq!(since(&tx, mark), None, "a later Commit does not bring it back");

        write(&mut tx, 7, 3);
        let committed = tx.keep_writes(7);
        commit(&mut tx);
        write(&mut tx, 7, 4);
        roll_back(&mut tx);
        assert_eq!(
            since(&tx, committed),
            Some(vec![]),
            "a write that was taken back is none"
        );
        let clean = tx.keep_writes(7);
        write(&mut tx, 7, 5);
        roll_back(&mut tx);
        write(&mut tx, 7, 6);
        assert_eq!(since(&tx, clean), Some(vec![6]));
    }

    #[test]
    fn a_mark_ends_with_its_test_method() {
        let mut tx = TxState::fresh();
        let mark = tx.keep_writes(7);
        tx.kept_writes.start_method();
        tx.keep_writes(7);
        assert_eq!(since(&tx, mark), None);
    }
}
