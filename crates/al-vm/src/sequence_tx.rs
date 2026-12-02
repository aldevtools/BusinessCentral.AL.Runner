//! The number sequences of a test codeunit under TestIsolation = Codeunit as transactional state (runner issue 9473):
//! one owner for what a commit, a rollback and the end of the codeunit leave of them.
//!
//! The model (corpus PRs 1465, 1468, 1572, 1647 and 1713, measured under runner 130450 with discovery and run in one
//! session, the route of BcContainerHelper, on BC 27.5, 28.5 and 29.0; owner decision 2026-12-02):
//! - The existence of a sequence (its Insert, Restart or Delete) is an entry of the open transaction, like a row.
//! - Its counter (`Next`, `Range`) is never rolled back: no entry.
//! - A transaction is open once AL code of a test body reached a table since the last transaction end (a read or a
//!   write; RecordRef.Open and Close alone reach none). A commit keeps the entries only when one is open; a commit with
//!   none open keeps nothing and the entries stay pending (S1R of PR 1572).
//! - A rollback with a transaction open undoes the pending entries at once (the failed test wrote: undone at the end of
//!   that test). Without one, they stay pending (undone at the end of the codeunit).
//! - At the end of the codeunit every sequence is as the codeunit's transaction found it. Under runner 130450 that
//!   transaction begins before OnRun.
//!
//! Not wired yet: see the hand-off of runner issue 9473. Entry point: [`SequenceTx`].

use std::collections::HashMap;

use crate::sessionops::Sequence;

type Key = (String, String);

/// The transactional state of the number sequences of one test codeunit.
#[derive(Debug, Default)]
#[allow(dead_code)] // Wired by the follow-up steps of runner issue 9473.
pub(crate) struct SequenceTx {
    /// The sequences as the codeunit's transaction began; `None` outside a codeunit.
    start: Option<HashMap<Key, Sequence>>,
    /// Each sequence changed since the last end that kept it, with its state before the first change (`None`: it did
    /// not exist).
    pending: HashMap<Key, Option<Sequence>>,
    /// AL code of a test body reached a table since the last transaction end.
    open: bool,
}

#[allow(dead_code)] // Wired by the follow-up steps of runner issue 9473.
impl SequenceTx {
    /// The codeunit's transaction begins with the sequences `now`.
    pub(crate) fn begin_codeunit(&mut self, now: &HashMap<Key, Sequence>) {
        *self = SequenceTx {
            start: Some(now.clone()),
            ..SequenceTx::default()
        };
    }

    /// An Insert, Restart or Delete is about to change `key`, which is `before` now.
    pub(crate) fn note_change(&mut self, key: &Key, before: Option<&Sequence>) {
        if self.start.is_some() && !self.pending.contains_key(key) {
            self.pending.insert(key.clone(), before.cloned());
        }
    }

    /// AL code of a test body reached a table.
    pub(crate) fn note_table_reached(&mut self) {
        self.open = true;
    }

    /// A commit: keeps the pending entries when a transaction is open.
    pub(crate) fn commit(&mut self) {
        if self.open {
            self.pending.clear();
        }
        self.open = false;
    }

    /// A rollback: undoes the pending entries in `sequences` when a transaction is open; otherwise they stay pending.
    pub(crate) fn rollback(&mut self, sequences: &mut HashMap<Key, Sequence>) {
        if self.open {
            undo(std::mem::take(&mut self.pending), sequences);
        }
        self.open = false;
    }

    /// The codeunit ends: `sequences` are as its transaction found them.
    pub(crate) fn end_codeunit(&mut self, sequences: &mut HashMap<Key, Sequence>) {
        if let Some(start) = self.start.take() {
            *sequences = start;
        }
        *self = SequenceTx::default();
    }
}

fn undo(pending: HashMap<Key, Option<Sequence>>, sequences: &mut HashMap<Key, Sequence>) {
    for (key, before) in pending {
        match before {
            Some(s) => sequences.insert(key, s),
            None => sequences.remove(&key),
        };
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn key() -> Key {
        ("CRONUS".into(), "S".into())
    }

    fn seq(last: Option<i64>) -> Sequence {
        Sequence {
            increment: 1,
            seed: 1,
            last,
        }
    }

    /// A codeunit began with no sequence; then `steps` ran: `i` insert, `n` next, `r` restart to 500, `d` delete, `w`
    /// a table reached, `c` commit, `x` rollback (a failed test).
    fn run(steps: &str) -> (SequenceTx, HashMap<Key, Sequence>) {
        let (mut tx, mut s) = (SequenceTx::default(), HashMap::new());
        tx.begin_codeunit(&s);
        for step in steps.chars() {
            match step {
                'i' => {
                    tx.note_change(&key(), s.get(&key()));
                    s.insert(key(), seq(None));
                }
                'n' => {
                    let q = s.get_mut(&key()).expect("exists");
                    q.last = Some(q.last.map_or(q.seed, |l| l + q.increment));
                }
                'r' => {
                    tx.note_change(&key(), s.get(&key()));
                    s.insert(key(), Sequence { seed: 500, ..seq(None) });
                }
                'd' => {
                    tx.note_change(&key(), s.get(&key()));
                    s.remove(&key());
                }
                'w' => tx.note_table_reached(),
                'c' => tx.commit(),
                'x' => tx.rollback(&mut s),
                _ => unreachable!(),
            }
        }
        (tx, s)
    }

    #[test]
    fn a_failed_test_that_reached_no_table_leaves_the_insert_until_the_codeunit_ends() {
        // C13 (PR 1465): insert, Next, fail: cur=1 in the next test, missing in a later codeunit.
        let (mut tx, mut s) = run("inx");
        assert_eq!(s.get(&key()), Some(&seq(Some(1))));
        tx.end_codeunit(&mut s);
        assert!(s.is_empty());
    }

    #[test]
    fn a_failed_test_that_reached_a_table_undoes_the_insert() {
        // D7 (PR 1465): insert, write, fail: gone. R14R (PR 1468): a read alone does it too.
        assert!(run("iwx").1.is_empty());
        assert!(run("wix").1.is_empty());
    }

    #[test]
    fn a_commit_after_a_table_keeps_the_insert_and_its_counter() {
        // C1 (PR 1465), S1T (PR 1572), MA (PR 1647), EA-EG and CA-CR (PR 1713): insert, write, Commit(), fail after a write.
        let (_, s) = run("inwcnwx");
        assert_eq!(s.get(&key()), Some(&seq(Some(2))));
    }

    #[test]
    fn a_commit_with_no_table_reached_keeps_nothing() {
        // S1R (PR 1572): insert, Commit() after only NumberSequence calls, the failed test writes: gone.
        assert!(run("icwx").1.is_empty());
        // S2G (PR 1572): the failed test inserts, commits after nothing, reaches nothing: kept.
        assert!(run("icx").1.contains_key(&key()));
        // S1J (PR 1572): pending after an end that kept nothing, then a write and a Commit(): kept.
        assert!(run("icwcx").1.contains_key(&key()));
    }

    #[test]
    fn a_restart_or_delete_is_undone_as_the_insert_is() {
        // PB3, PB4 (PR 1713): undone at the end of a failed test that wrote; PB3o, PB4o: without a write, at the codeunit end.
        let (mut tx, mut s) = run("inwcrwx");
        assert_eq!(s.get(&key()), Some(&seq(Some(1))));
        let (_, d) = run("inwcdwx");
        assert_eq!(d.get(&key()), Some(&seq(Some(1))));
        let (_, kept) = run("inwcrx");
        assert_eq!(kept.get(&key()).map(|q| q.seed), Some(500));
        tx.end_codeunit(&mut s);
        assert!(s.is_empty());
    }

    #[test]
    fn the_codeunit_end_restores_what_its_transaction_found() {
        // A sequence that existed when the codeunit began (before OnRun under runner 130450) is back as it was.
        let (mut tx, mut s) = (SequenceTx::default(), HashMap::from([(key(), seq(Some(1)))]));
        tx.begin_codeunit(&s);
        tx.note_change(&key(), s.get(&key()));
        s.remove(&key());
        tx.note_table_reached();
        tx.commit();
        tx.end_codeunit(&mut s);
        assert_eq!(s.get(&key()), Some(&seq(Some(1))));
    }
}
