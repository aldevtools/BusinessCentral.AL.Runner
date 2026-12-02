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
//! - What the codeunit leaves for the later codeunits is the carry's (al-testrun `runtime/numbers_taken.rs`): its new
//!   sequences go, the numbers taken stay.
//! - Not measured, refused: the runner's commit after a passing test that changed a sequence and reached a table with no
//!   Commit() after (probe cell P-RC). Every later call on a sequence a failed test's rollback decided passes through
//!   assumption `sequence-after-failed-test`.
//!
//! Wired by `sessionops.rs` (the changes), `sequence_start.rs` (tables reached, bodies), `transactions.rs` (commits) and
//! al-testrun `isolation/failed_test.rs` (begin, failed tests). Entry points: [`Session::begin_sequence_tx`],
//! [`Session::sequence_tx_failed_test`].

use std::collections::HashMap;

use crate::Session;
use crate::sessionops::Sequence;
use al_builtins::assumptions::Assumption;

type Key = (String, String);

/// The transactional state of the number sequences of one test codeunit.
#[derive(Debug, Default)]
pub(crate) struct SequenceTx {
    /// The codeunit's transaction began ([`Session::begin_sequence_tx`]); outside it nothing is noted.
    active: bool,
    /// Each sequence changed since the last end that kept it, with its state before the first change (`None`: it did
    /// not exist).
    pending: HashMap<Key, Option<Sequence>>,
    /// AL code of a test body reached a table since the last transaction end.
    open: bool,
    /// AL code of a test body reached data in a way no cell measures since the last transaction end (a temporary record,
    /// a Query, a page, a session builtin other than NumberSequence, a RecordRef call corpus PR 1468 does not make).
    other: bool,
    /// The sequences a commit kept since the codeunit began: a later failed test leaves them as the model says.
    kept: std::collections::BTreeSet<Key>,
    /// A test method body is running.
    in_body: bool,
}

/// What a commit leaves of the pending entries.
#[derive(Debug, PartialEq, Eq)]
pub(crate) enum Commit {
    /// The model answers (kept, or still pending).
    Measured,
    /// A commit outside the test bodies with a transaction open and entries pending: the runner's commit after a passing
    /// test that inserted, restarted or deleted a sequence and reached a table, with no Commit() after. No cell measures
    /// it (probe cell P-RC); these sequences are refused.
    Unmeasured(Vec<Key>),
}

/// What the rollback of a failed test leaves of the entries.
#[derive(Debug, PartialEq, Eq)]
pub(crate) enum Rollback {
    /// The model answers for `keys`; `new_undone`: every one was new and is undone.
    Measured { keys: Vec<Key>, new_undone: bool },
    /// Access no cell measures since the last end, with these entries pending: refused.
    Unmeasured(Vec<Key>),
}

impl SequenceTx {
    /// An Insert, Restart or Delete is about to change `key`, which is `before` now.
    pub(crate) fn note_change(&mut self, key: &Key, before: Option<&Sequence>) {
        if self.active && !self.pending.contains_key(key) {
            self.pending.insert(key.clone(), before.cloned());
        }
    }

    /// AL code reached a table; it counts inside a test body only (the runner's steps between bodies do not, S1R).
    pub(crate) fn note_table_reached(&mut self) {
        self.open |= self.active && self.in_body;
    }

    /// AL code reached data in a way no cell measures; it counts inside a test body only.
    pub(crate) fn note_other(&mut self) {
        self.other |= self.active && self.in_body;
    }

    /// A commit: keeps the pending entries when a transaction is open.
    pub(crate) fn commit(&mut self) -> Commit {
        let other = std::mem::take(&mut self.other);
        let out = match (self.open, self.in_body) {
            _ if other && !self.pending.is_empty() => Commit::Unmeasured(self.drain_pending()),
            (true, false) if !self.pending.is_empty() => {
                let mut keys: Vec<Key> = self.pending.drain().map(|(k, _)| k).collect();
                keys.sort();
                Commit::Unmeasured(keys)
            }
            _ => {
                if self.open {
                    self.kept.extend(self.pending.drain().map(|(k, _)| k));
                }
                Commit::Measured
            }
        };
        self.open = false;
        out
    }

    fn drain_pending(&mut self) -> Vec<Key> {
        let mut keys: Vec<Key> = self.pending.drain().map(|(k, _)| k).collect();
        keys.sort();
        keys
    }

    /// The rollback of a failed test: undoes the pending entries in `sequences` when a transaction is open; otherwise
    /// they stay pending. Returns the sequences it decided on (those pending and those a commit kept), and whether every
    /// one of them was new and is undone.
    pub(crate) fn rollback(&mut self, sequences: &mut HashMap<Key, Sequence>) -> Rollback {
        let mut keys: Vec<Key> = self.pending.keys().chain(&self.kept).cloned().collect();
        keys.sort();
        keys.dedup();
        if std::mem::take(&mut self.other) && !self.pending.is_empty() {
            self.open = false;
            return Rollback::Unmeasured(self.drain_pending());
        }
        let new_undone = self.open && self.kept.is_empty() && self.pending.values().all(Option::is_none);
        if self.open {
            undo(std::mem::take(&mut self.pending), sequences);
        }
        self.open = false;
        Rollback::Measured { keys, new_undone }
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

impl Session {
    /// The codeunit's transaction begins: from now on Insert, Restart and Delete of a sequence are its entries. Called by
    /// al-testrun under the runners of `failed_test_runner_measured` alone.
    pub fn begin_sequence_tx(&mut self) {
        self.sequence_tx = SequenceTx {
            active: true,
            ..SequenceTx::default()
        };
    }

    /// The codeunit's transaction ends: what it leaves for the later codeunits is the carry's (al-testrun
    /// `runtime/numbers_taken.rs`).
    pub fn end_sequence_tx(&mut self) {
        self.sequence_tx = SequenceTx::default();
    }

    /// The model runs for the running codeunit ([`Session::begin_sequence_tx`]).
    pub fn sequence_tx_active(&self) -> bool {
        self.sequence_tx.active
    }

    /// A NumberSequence Insert, Restart or Delete (or a Next that removes it) is about to change `key`.
    pub(crate) fn note_sequence_tx_change(&mut self, key: &Key) {
        let before = self.sequences.get(key);
        self.sequence_tx.note_change(key, before);
    }

    /// A test method body begins (`start`) or ends.
    pub(crate) fn note_sequence_tx_body(&mut self, start: bool) {
        self.sequence_tx.in_body = start;
    }

    /// AL code read or wrote a table.
    pub(crate) fn note_sequence_tx_table(&mut self) {
        self.sequence_tx.note_table_reached();
    }

    /// The open transaction commits.
    pub(crate) fn sequence_tx_commit(&mut self) {
        if let Commit::Unmeasured(keys) = self.sequence_tx.commit() {
            self.refuse_unmeasured_sequences(keys);
        }
    }

    /// AL code reached data in a way no cell measures ([`SequenceTx::note_other`]).
    pub(crate) fn note_sequence_tx_other(&mut self) {
        self.sequence_tx.note_other();
    }

    fn refuse_unmeasured_sequences(&mut self, keys: Vec<Key>) {
        for key in keys {
            let why = format!(
                "number sequence '{}' was inserted, restarted or deleted under TestIsolation = Codeunit, and the \
                 transaction ended after a shape no cell of corpus PRs 1465, 1468, 1572, 1647 and 1713 measures (the \
                 runner's commit after a passing test that reached a table with no Commit() after, probe cell P-RC; or a \
                 temporary record, a Query, a page, a session builtin or a RecordRef call those PRs do not make)",
                key.1
            );
            self.refuse_unmeasured_sequence(&key, why);
        }
    }

    /// A test failed and its transaction was rolled back (al-testrun `isolation::after_test`): the model's undo. Every
    /// later call on a sequence it decided passes through assumption `sequence-after-failed-test`, but when `mains_pinned`
    /// (no Commit() in a test body since the codeunit began, the failed test reached tables by Record calls alone) and
    /// the undo takes back new sequences alone: main's pinned result (tests/al-language-isolation-probe/src/
    /// IsolProbeAfterRollback.Codeunit.al:58-69 S3 inserts, :72-79 S4 fails after a Get, :117-123 S8 finds it gone).
    pub fn sequence_tx_failed_test(&mut self, mains_pinned: bool) {
        let (keys, new_undone) = match self.sequence_tx.rollback(&mut self.sequences) {
            Rollback::Measured { keys, new_undone } => (keys, new_undone),
            Rollback::Unmeasured(keys) => return self.refuse_unmeasured_sequences(keys),
        };
        if mains_pinned && new_undone {
            return;
        }
        for key in &keys {
            self.assume_sequence(key, Assumption::SequenceAfterFailedTest);
        }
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

    /// A codeunit began with no sequence; then `steps` ran: `(` and `)` a test body begins and ends, `i` insert, `n`
    /// next, `r` restart to 500, `d` delete, `w` a table reached, `c` commit, `x` the rollback of a failed test.
    fn run(steps: &str) -> (SequenceTx, HashMap<Key, Sequence>, Vec<Commit>) {
        let (mut tx, mut s, mut commits) = (
            SequenceTx {
                active: true,
                ..SequenceTx::default()
            },
            HashMap::new(),
            Vec::new(),
        );
        for step in steps.chars() {
            match step {
                '(' => tx.in_body = true,
                ')' => tx.in_body = false,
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
                'c' => commits.push(tx.commit()),
                'x' => {
                    tx.rollback(&mut s);
                }
                'o' => tx.note_other(),
                _ => unreachable!(),
            }
        }
        (tx, s, commits)
    }

    #[test]
    fn a_failed_test_that_reached_no_table_leaves_the_insert_pending() {
        // C13 (PR 1465): insert, Next, fail: cur=1 in the next test.
        let (tx, s, _) = run("(in)x");
        assert_eq!(s.get(&key()), Some(&seq(Some(1))));
        assert!(tx.pending.contains_key(&key()));
    }

    #[test]
    fn a_failed_test_that_reached_a_table_undoes_the_insert() {
        // D7 (PR 1465): insert, write, fail: gone. R14R (PR 1468): a read alone does it too.
        assert!(run("(iw)x").1.is_empty());
        assert!(run("(wi)x").1.is_empty());
    }

    #[test]
    fn a_commit_after_a_table_keeps_the_insert_and_its_counter() {
        // C1 (PR 1465), S1T (PR 1572), MA (PR 1647), EA-EG and CA-CR (PR 1713): insert, write, Commit(), fail after a write.
        let (_, s, _) = run("(inwcnw)x");
        assert_eq!(s.get(&key()), Some(&seq(Some(2))));
    }

    #[test]
    fn a_commit_with_no_table_reached_keeps_nothing() {
        // S1R (PR 1572): insert, Commit() after only NumberSequence calls, the failed test writes: gone.
        assert!(run("(ic)(w)x").1.is_empty());
        // S2G (PR 1572): the failed test inserts, commits after nothing, reaches nothing: kept.
        assert!(run("(ic)x").1.contains_key(&key()));
        // S1J (PR 1572): pending after an end that kept nothing, then a write and a Commit(): kept.
        assert!(run("(ic)c(wc)x").1.contains_key(&key()));
    }

    #[test]
    fn a_table_reached_outside_a_body_opens_nothing() {
        // S1R (PR 1572): runner 130450's steps between the bodies write and commit, and the sequence is gone after all.
        assert!(run("(ic)wc(w)x").1.is_empty());
    }

    #[test]
    fn the_runners_commit_after_a_body_that_reached_a_table_with_an_entry_is_not_measured() {
        // P-RC (not measured): insert and a write in a passing test, no Commit(), the runner's commit.
        let (_, _, commits) = run("(iw)c");
        assert_eq!(commits, vec![Commit::Unmeasured(vec![key()])]);
        // D1 (PR 1465): the passing test wrote and inserted nothing: the runner's commit is measured.
        assert_eq!(run("(w)c").2, vec![Commit::Measured]);
    }

    #[test]
    fn a_restart_or_delete_is_undone_as_the_insert_is() {
        // PB3, PB4 (PR 1713): undone at the end of a failed test that wrote; PB3o, PB4o: without a write, pending.
        let (_, s, _) = run("(inwc)(rw)x");
        assert_eq!(s.get(&key()), Some(&seq(Some(1))));
        let (_, d, _) = run("(inwc)(dw)x");
        assert_eq!(d.get(&key()), Some(&seq(Some(1))));
        let (_, kept, _) = run("(inwc)(r)x");
        assert_eq!(kept.get(&key()).map(|q| q.seed), Some(500));
    }

    #[test]
    fn nothing_is_noted_before_the_codeunit_begins() {
        let mut tx = SequenceTx::default();
        tx.note_change(&key(), None);
        assert!(tx.pending.is_empty());
    }
}
