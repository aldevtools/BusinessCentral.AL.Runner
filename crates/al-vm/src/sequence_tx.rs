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
    /// A transaction of the codeunit ended in a shape no cell measures with entries pending, or a failed test the model
    /// does not answer ran: until the codeunit ends, main's rule answers every failed test (al-testrun
    /// `isolation/failed_test.rs` `mains_rule`).
    gave_up: bool,
    /// The runner's commit after a passing test is measured (corpus PR 1827, runner 130450 on BcContainerHelper's route):
    /// it keeps the entries when that test's body reached a table ([`SequenceTx::commit`]).
    runner_commit_measured: bool,
    /// The pending entries have a shape no cell of corpus PR 1827 measures for the runner's commit: one was made outside a
    /// test body (OnRun, a runner step), or they stayed pending through a Commit() in a body. Cleared with `pending`.
    pending_unmeasured_origin: bool,
    /// [`al_data::MemStore::accesses`] when the running body began or last committed, and how many of the accesses since
    /// came from AL table calls ([`Session::al_table_call`]); the rest (a report, an XmlPort, a page's FlowField, anything
    /// not a Record or RecordRef call) is reach no cell measures.
    body_store: (u64, u64),
}

/// What the rollback of a failed test leaves of the entries.
#[derive(Debug, PartialEq, Eq)]
pub(crate) enum Rollback {
    /// The model answers for `keys`; `new_undone`: every one was new and is undone.
    Measured { keys: Vec<Key>, new_undone: bool },
    /// The model gave up ([`SequenceTx::gave_up`]): main's rule answers.
    Mains,
}

impl SequenceTx {
    /// An Insert, Restart or Delete is about to change `key`, which is `before` now.
    pub(crate) fn note_change(&mut self, key: &Key, before: Option<&Sequence>) {
        if self.active && !self.pending.contains_key(key) {
            self.pending.insert(key.clone(), before.cloned());
        }
        // RC1-RC20 of corpus PR 1827 make every change inside a test body.
        self.pending_unmeasured_origin |= self.active && !self.in_body;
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
    ///
    /// The runner's commit after a passing test (a commit outside a body with a transaction open) keeps them when the
    /// runner is measured and the entries came from test bodies with no Commit() between: corpus PR 1827 (RC1-RC5, RC8-RC11
    /// and RC18 keep, RcFixture.al header; RC19 and RC20 keep after a later passing test wrote). With entries pending,
    /// another runner's commit, or a commit after other access, gives up.
    pub(crate) fn commit(&mut self) {
        let other = std::mem::take(&mut self.other);
        let pending = !self.pending.is_empty();
        let runner_keeps = self.runner_commit_measured && !self.pending_unmeasured_origin;
        match (pending, other, self.open, self.in_body, runner_keeps) {
            (true, true, ..) | (true, false, true, false, false) => self.give_up(),
            // A Commit() in a body with no table reached: the entries stay pending (S1R, S2G of PR 1572).
            (true, false, false, true, _) => self.pending_unmeasured_origin = true,
            (_, _, true, ..) => {
                self.kept.extend(self.pending.drain().map(|(k, _)| k));
                self.pending_unmeasured_origin = false;
            }
            (_, _, false, ..) => {}
        }
        self.open = false;
    }

    /// Main's rule answers from now on ([`SequenceTx::gave_up`]).
    pub(crate) fn give_up(&mut self) {
        self.gave_up = true;
        self.pending.clear();
        self.pending_unmeasured_origin = false;
    }

    /// The rollback of a failed test: undoes the pending entries in `sequences` when a transaction is open; otherwise
    /// they stay pending. Returns the sequences it decided on (those pending and those a commit kept), and whether every
    /// one of them was new and is undone.
    pub(crate) fn rollback(&mut self, sequences: &mut HashMap<Key, Sequence>) -> Rollback {
        let mut keys: Vec<Key> = self.pending.keys().chain(&self.kept).cloned().collect();
        keys.sort();
        keys.dedup();
        if std::mem::take(&mut self.other) && !self.pending.is_empty() {
            self.give_up();
        }
        if self.gave_up {
            self.open = false;
            return Rollback::Mains;
        }
        let new_undone = self.open && self.kept.is_empty() && self.pending.values().all(Option::is_none);
        if self.open {
            undo(std::mem::take(&mut self.pending), sequences);
            self.pending_unmeasured_origin = false;
        }
        self.open = false;
        Rollback::Measured { keys, new_undone }
    }
}

/// An AL table call as the model tells its reach apart ([`Session::note_sequence_tx_call`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum SeqCall<'a> {
    /// A method of a Record variable.
    Record(al_builtins::record_op::RecordOp),
    /// A RecordRef, FieldRef or KeyRef method by catalog id.
    Ref(&'a str),
}

/// What a table call reached, for the model.
#[derive(Debug, PartialEq, Eq)]
enum Reach {
    /// A table: the transaction opens.
    Table,
    /// Nothing the transaction sees.
    None,
    /// Data in a way no cell measures.
    Other,
}

/// The reach of a table call that read or wrote `read` store accesses. Only the calls the cells make in a test body
/// before the sequence's fate is read count as a table; every other call that reaches the store is other access.
fn reach(call: SeqCall<'_>, temporary: bool, read: u64) -> Reach {
    use al_builtins::record_op::RecordOp;
    match (call, temporary, read) {
        // A temporary record's Init and Insert reach no table: RC6 of corpus PR 1827 (RcFixture.al:103-110, `TempWrite`)
        // leaves the sequence pending as a body with no table access does (RC7).
        (SeqCall::Record(RecordOp::Init | RecordOp::Insert), true, _) => Reach::None,
        (_, true, _) => Reach::Other,
        (_, false, 0) => Reach::None,
        // Record Insert (RC1, RcFixture.al:94-101 `WriteRow`; D7 of PR 1465), FindFirst (RC2, RC4, RC15,
        // RcFixture.al:113-119 `ReadRows`; S1X, S1Y of PR 1572), Get (D5 of PR 1465, SqReader.al:194-195) and FindLast
        // (R14R of PR 1468).
        (SeqCall::Record(RecordOp::Insert | RecordOp::FindFirst | RecordOp::Get | RecordOp::FindLast), false, _) => {
            Reach::Table
        }
        // RecordRef.FindFirst (RC5, RcFixture.al:122-129 `RefRead`) and the RecordRef calls of PR 1468.
        (SeqCall::Ref(id), false, _) if ref_reach_measured(id) => Reach::Table,
        _ => Reach::Other,
    }
}

/// The RecordRef calls of RC5 of corpus PR 1827 (RcFixture.al:126-128) and of PR 1468 (`measured_ref_method`).
fn ref_reach_measured(id: &str) -> bool {
    ref_find_first(id) || crate::sequence_start::measured_ref_method(id)
}

/// RecordRef.FindFirst, the read of RC5 of corpus PR 1827 (RcFixture.al:127) that PR 1468 does not make.
pub(crate) fn ref_find_first(id: &str) -> bool {
    id.split('#').next() == Some("RecordRef.FindFirst")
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
    /// al-testrun under the runners of `failed_test_runner_measured` alone; `runner_commit_measured`: the runner's commit
    /// after a passing test is measured for it ([`SequenceTx::commit`]).
    pub fn begin_sequence_tx(&mut self, runner_commit_measured: bool) {
        self.sequence_tx = SequenceTx {
            active: true,
            runner_commit_measured,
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

    /// A test method body begins (`start`) or ends. A body that reached the store other than by AL table calls reached
    /// data no cell measures.
    pub(crate) fn note_sequence_tx_body(&mut self, start: bool) {
        self.settle_body_store();
        self.sequence_tx.in_body = start;
    }

    /// Notes as other access the store accesses of the running body since it began or last committed that no AL table
    /// call made, and starts counting again.
    fn settle_body_store(&mut self) {
        let now = self.store.accesses();
        let (from, by_calls) = std::mem::replace(&mut self.sequence_tx.body_store, (now, 0));
        if self.sequence_tx.in_body && now.saturating_sub(from) > by_calls {
            self.sequence_tx.note_other();
        }
    }

    /// An outermost AL table call ([`Session::al_table_call`]) `call` on a `temporary` record or not read or wrote `read`
    /// store accesses: a reach a cell measures opens the transaction, any other reach is other access.
    pub(crate) fn note_sequence_tx_call(&mut self, call: SeqCall<'_>, temporary: bool, read: u64) {
        self.sequence_tx.body_store.1 += read;
        match reach(call, temporary, read) {
            Reach::Table => self.sequence_tx.note_table_reached(),
            Reach::None => {}
            Reach::Other => self.sequence_tx.note_other(),
        }
    }

    /// The open transaction commits.
    pub(crate) fn sequence_tx_commit(&mut self) {
        self.settle_body_store();
        self.sequence_tx.commit();
    }

    /// AL code reached data in a way no cell measures ([`SequenceTx::note_other`]).
    pub(crate) fn note_sequence_tx_other(&mut self) {
        self.sequence_tx.note_other();
    }

    /// A failed test the model does not answer ran (al-testrun `isolation/failed_test.rs`): main's rule answers from now on.
    pub fn sequence_tx_give_up(&mut self) {
        self.sequence_tx.give_up();
    }

    /// A test failed and its transaction was rolled back (al-testrun `isolation::after_test`): the model's undo; `false`
    /// when the model gave up and main's rule answers. Every later call on a sequence it decided passes through assumption
    /// `sequence-after-failed-test`, but when `mains_pinned` (no Commit() in a test body since the codeunit began, the
    /// failed test reached tables by Record calls alone) and the undo takes back new sequences alone: main's pinned result
    /// (tests/al-language-isolation-probe/src/IsolProbeAfterRollback.Codeunit.al:58-69 S3 inserts, :72-79 S4 fails after
    /// a Get, :117-123 S8 finds it gone).
    pub fn sequence_tx_failed_test(&mut self, mains_pinned: bool) -> bool {
        let Rollback::Measured { keys, new_undone } = self.sequence_tx.rollback(&mut self.sequences) else {
            return false;
        };
        if !(mains_pinned && new_undone) {
            for key in &keys {
                self.assume_sequence(key, Assumption::SequenceAfterFailedTest);
            }
        }
        true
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
    fn run(steps: &str) -> (SequenceTx, HashMap<Key, Sequence>) {
        run_under(steps, true)
    }

    /// [`run`], under a runner whose commit after a passing test is measured or not.
    fn run_under(steps: &str, runner_commit_measured: bool) -> (SequenceTx, HashMap<Key, Sequence>) {
        let (mut tx, mut s) = (
            SequenceTx {
                active: true,
                runner_commit_measured,
                ..SequenceTx::default()
            },
            HashMap::new(),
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
                'c' => tx.commit(),
                'x' => {
                    tx.rollback(&mut s);
                }
                'o' => tx.note_other(),
                _ => unreachable!(),
            }
        }
        (tx, s)
    }

    #[test]
    fn a_failed_test_that_reached_no_table_leaves_the_insert_pending() {
        // C13 (PR 1465): insert, Next, fail: cur=1 in the next test.
        let (tx, s) = run("(in)x");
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
        let (_, s) = run("(inwcnw)x");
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
    fn the_runners_commit_after_a_body_that_reached_a_table_keeps_the_entries() {
        // Corpus PR 1827 (RcFixture.al header): RC1 insert then a row, RC8 a row then insert, RC4 a read after: kept.
        assert!(run("(iw)c(w)x").1.contains_key(&key()));
        assert!(run("(wi)c(w)x").1.contains_key(&key()));
        // RC7: the passing test reached no table: still pending, undone by the failed test that writes.
        assert!(run("(i)c(w)x").1.is_empty());
        // RC14: the failed test reaches no table either: kept until the codeunit ends.
        assert!(run("(i)c()x").1.contains_key(&key()));
        // RC19: a later passing test writes; the runner's commit after it keeps the entry.
        assert!(run("(i)c(w)c(w)x").1.contains_key(&key()));
        // RC16: a Restart with no table after is undone by the failed test that writes; RC10 with a row after is kept.
        assert_eq!(run("(inwc)(r)c(w)x").1.get(&key()), Some(&seq(Some(1))));
        assert_eq!(run("(inwc)(rw)c(w)x").1.get(&key()).map(|q| q.seed), Some(500));
    }

    #[test]
    fn a_runner_commit_no_cell_measures_gives_up() {
        // Runners other than 130450 and al-runner's own: PR 1827 does not measure their commit.
        let (tx, _) = run_under("(iw)c", false);
        assert!(tx.gave_up);
        // A change outside a body (OnRun), then a passing test that writes: not a shape of PR 1827.
        assert!(run("i(w)c").0.gave_up);
        // Entries kept pending through a Commit() in a body, then a write and the runner's commit.
        assert!(run("(icw)c").0.gave_up);
        // Other access with entries pending.
        assert!(run("(iwo)c").0.gave_up);
        // D1 (PR 1465): the passing test wrote and changed no sequence.
        assert!(!run("(w)c").0.gave_up);
    }

    #[test]
    fn a_restart_or_delete_is_undone_as_the_insert_is() {
        // PB3, PB4 (PR 1713): undone at the end of a failed test that wrote; PB3o, PB4o: without a write, pending.
        let (_, s) = run("(inwc)(rw)x");
        assert_eq!(s.get(&key()), Some(&seq(Some(1))));
        let (_, d) = run("(inwc)(dw)x");
        assert_eq!(d.get(&key()), Some(&seq(Some(1))));
        let (_, kept) = run("(inwc)(r)x");
        assert_eq!(kept.get(&key()).map(|q| q.seed), Some(500));
    }

    #[test]
    fn nothing_is_noted_before_the_codeunit_begins() {
        let mut tx = SequenceTx::default();
        tx.note_change(&key(), None);
        assert!(tx.pending.is_empty());
    }
}
