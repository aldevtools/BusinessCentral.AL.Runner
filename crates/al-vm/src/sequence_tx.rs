//! The number sequences of a test codeunit under TestIsolation = Codeunit as transactional state (runner issue 9473):
//! the owner of what a commit, a failed test's rollback and the end of the codeunit leave of them. Not here: what an
//! asserterror's rollback undoes of a Restart or Delete (`sequence_start/tx_changes.rs`) and what the codeunit leaves for
//! the later codeunits (al-testrun `runtime/numbers_taken.rs`).
//!
//! The model (corpus PRs 1465, 1468, 1572, 1647, 1713 and 1827, merged, and 1833, open, measured under runner 130450 with
//! discovery and run in one session, the route of BcContainerHelper, on BC 27.5, 28.5 and 29.0; owner decision 2026-12-02):
//! - The existence of a sequence (its Insert, Restart or Delete) is an entry of the open transaction, like a row.
//! - Its counter (`Next`, `Range`) is never rolled back: no entry.
//! - What AL code of the test bodies reached since the last transaction end is one al-vm `Interval` (the runner's own
//!   steps between the bodies do not count, S1R of PR 1572). Each site has its own list of the intervals that open the
//!   transaction, each arm citing its cell: an AL Commit() in a body ([`SequenceTx::opens_at_body_commit`]), the runner's
//!   commit after a passing test ([`SequenceTx::opens_at_runner_commit`]) and a failed test's rollback
//!   ([`SequenceTx::opens_at_failure`]). Any other interval at a site gives up. The reads PR 1827 and 1833 measured (one
//!   Record.FindFirst, one SetFilter alone, RecordRef.FindFirst) are answered at the runner's commit and at a failed test's rollback
//!   under runner 130450 and al-runner's own runner alone ([`SequenceTx::runner_keeps`]).
//! - A commit with the transaction open keeps the entries (C1 SqCommitFail.al:31, S1X SqFailedSeq.al:2451); with none
//!   open it keeps nothing and the entries stay pending (S1R :1411, C2 SqCommitFail.al:64). The runner's commit after a
//!   passing test keeps them as an AL Commit() does, under runner 130450 and al-runner's own runner only (PR 1827 RC1-RC20).
//!   On BC 27 and 28 a commit in a body keeps only where a cell has it (`sequence_tx/commit_site.rs`).
//! - A failed test's rollback with the transaction open undoes the pending entries at once (C2, PB3 SqPlainRow.al:46);
//!   without one they stay pending until the end of the codeunit (C13 SqCommitFail.al:541, B3 :1051, D1 :758).
//!
//! Every shape outside these cells gives up ([`SequenceTx::give_up`]): from then on main's rule answers the codeunit's failed
//! tests (al-testrun `isolation/failed_test.rs`). Given up: an interval no cell measures (al-vm `Interval::Unknown`) with
//! entries pending, a rollback that is not a failed test's (asserterror, AutoRollback) after a table was reached, with
//! entries pending after it, the rollback of a failed run with entries pending or kept, a keeping commit in a body on BC 27
//! or 28 at a site no cell has, a second failed test with entries an earlier one left pending, a sequence changed twice while pending,
//! a Restart or Delete pending from another body than a failed one that reached no table, a Page or TestPage call since the first entry, and
//! what the two readings of a commit no cell measures (the runner's, of the runners PR 1827 does not measure) disagree on.
//!
//! Wired by `sessionops.rs` (the changes), `sequence_start.rs` (`note_body`), `transactions.rs` (commits, Codeunit.Run), `lib.rs`
//! (rollbacks) and al-testrun `isolation/failed_test.rs` (begin, failed tests). Entry points: [`Session::begin_sequence_tx`],
//! [`Session::sequence_tx_failed_test`].

use std::collections::{BTreeSet, HashMap};

use crate::sessionops::Sequence;
use crate::{CommitBy, DataAccess, Interval, Session};
use al_builtins::assumptions::Assumption;

mod commit_site;
use commit_site::{CommitSite, Fit};

type Key = (String, String);

/// A pending change of a sequence: its state before the first change of the transaction, and the body that made it.
#[derive(Debug, Clone)]
struct Entry {
    before: Option<Sequence>,
    body: u32,
}

/// The transactional state of the number sequences of one test codeunit.
#[derive(Debug, Default)]
pub(crate) struct SequenceTx {
    /// Between [`Session::begin_sequence_tx`] and [`Session::end_sequence_tx`].
    active: bool,
    /// The changes of the open transaction.
    pending: HashMap<Key, Entry>,
    /// The sequences a commit kept since the codeunit began.
    kept: BTreeSet<Key>,
    /// AL code of a test method body runs.
    in_body: bool,
    /// The bodies begun since the codeunit began.
    body: u32,
    /// What the bodies reached since the last transaction end.
    reached: Interval,
    /// The access when the running part of the current body began (its start, or its last commit or rollback).
    chunk_from: Option<DataAccess>,
    /// What the bodies reached up to the last rollback.
    rollback_reached: Interval,
    /// The rollbacks since a failed test or a commit last read them; `true`: it ended a transaction that reached nothing,
    /// and left the pending entries as they were (RE3, RE4 of corpus PR 1573, SqExistingRestart.al:1059).
    unanswered: Vec<bool>,
    /// A rollback that is not a failed test's ran since the codeunit began.
    foreign_rollback: bool,
    /// A failed test left entries pending.
    left_by_failure: bool,
    /// A pending sequence was changed again.
    rechanged: bool,
    /// [`DataAccess::page_calls`] at the first change since the codeunit began.
    pages_at_first: Option<u64>,
    /// An unmeasured shape was met: main's rule answers from now on.
    gave_up: bool,
    /// The runner's commit after a passing test is measured (PR 1827: runner 130450 and al-runner's own).
    runner_commit_measured: bool,
    /// A pending entry came from outside a body, or stayed pending through a Commit() in a body (PR 1827 measures neither
    /// before the runner's commit).
    pending_unmeasured_origin: bool,
    /// A commit no cell measures ended an open transaction with entries pending: it kept them, or it kept nothing and they
    /// stay pending. Only what both readings agree on is answered.
    ambiguous: bool,
    /// The pending entries went through a transaction end that kept nothing.
    through_end: bool,
    /// AL code of a body committed since the codeunit began.
    body_commit: bool,
    /// The sequences when the model began after the codeunit's OnRun (`None`: it began before, BcContainerHelper's route).
    /// What a failed test that reached a table leaves of a Restart or Delete of one of them depends on whether OnRun's
    /// transaction kept it (PB3, PB3n SqPlainRow.al:46-48), which the model did not see: main's rule answers.
    late_existing: Option<BTreeSet<Key>>,
    /// The target is BC 29 (`Session::sequence_cells_measured_major`): PR 1572 measured there alone.
    newest: bool,
    /// What each commit outside a body reached that came after a rollback not yet answered: runner 130450 commits after a
    /// failed test's rollback before al-testrun reports the failure (`isolation/failed_test.rs` `after_test`). They are
    /// replayed in their order after the answer ([`SequenceTx::replay_deferred`]).
    deferred: Vec<Interval>,
    /// The call stack's length and the guarded runs running when the current body began ([`Session::commit_site`]).
    body_base: (usize, usize),
    /// The `Codeunit.Run` calls begun, and the ones of them that ended, since the first pending change ([`CommitSite::fit`]).
    runs: Option<(u64, u64)>,
    /// A commit inside one guarded run kept on BC 27 or 28: the frames its own commit must end the next transaction at
    /// ([`Fit::WhenRunEndsAt`]).
    run_end_due: Option<&'static str>,
}

/// What a failed test's rollback leaves.
#[derive(Debug, PartialEq, Eq)]
pub(crate) enum Rollback {
    /// The model answers: `keys` the sequences it decided; `new_undone`: it undid new sequences alone.
    Measured { keys: Vec<Key>, new_undone: bool },
    /// Main's rule answers.
    Mains,
}

impl SequenceTx {
    /// Whether `reached` had opened the transaction at an AL Commit() in a body; `None`: no cell measures it. Nothing does
    /// not (S1R SqFailedSeq.al:1411); a Record write does (C1 SqCommitFail.al:31), on BC 27.5, 28.5 and 29.0; one
    /// Record.FindFirst alone or after ReadIsolation(UpdLock) (S1X :2451, S1Y :2519) and the helper (S1V :2232) do,
    /// measured on BC 29.0 alone.
    fn opens_at_body_commit(&self, reached: Interval) -> Option<bool> {
        match reached {
            Interval::Untouched => Some(false),
            Interval::RecordWrite => Some(true),
            Interval::FindFirst {
                set_filters: 0,
                finds: 1,
                ..
            }
            | Interval::Helper { .. } => self.newest.then_some(true),
            _ => None,
        }
    }

    /// Whether `reached` had opened the transaction at the runner's commit after a passing test; `None`: no cell measures
    /// it. Nothing does not (RC7 of corpus PR 1827, D1 SqCommitFail.al:758), nor RecordRef.Open and Close (RC28,
    /// Rc28.Codeunit.al:21 of corpus PR 1833); a Record write does (RC1-RC3, RC8-RC11, RC18). Under the runners PR 1827
    /// measures (`runner_keeps`) also: a temporary Record insert (RC6) or one Record.SetFilter (RC21, Rc21.Codeunit.al:21)
    /// does not; Record.FindFirst, found or not, with one SetFilter or none (RC4 Rc04.Codeunit.al:21, RC22 :21, RC23 :21), one
    /// SetFilter and two FindFirst (RC24 :21), RecordRef.Open and FindFirst with Close (RC5 Rc05.Codeunit.al:21) or without
    /// (RC29 :22) do. All on BC 27.5, 28.5 and 29.0.
    fn opens_at_runner_commit(&self, reached: Interval, runner_keeps: bool) -> Option<bool> {
        match reached {
            Interval::Untouched | Interval::OpenClose => Some(false),
            Interval::RecordWrite => Some(true),
            Interval::TemporaryInsert | Interval::FilterOnly => runner_keeps.then_some(false),
            Interval::FindFirst {
                set_filters: 0 | 1,
                finds: 1,
                upd_lock: false,
            }
            | Interval::FindFirst {
                set_filters: 1,
                finds: 2,
                upd_lock: false,
            }
            | Interval::RefFindFirst { .. } => runner_keeps.then_some(true),
            _ => None,
        }
    }

    /// Whether `reached` had opened the transaction at a failed test's rollback; `None`: no cell measures it. Nothing (C13
    /// SqCommitFail.al:541), RecordRef.Open and Close alone (R14N, R2N of PR 1468; RC31 Rc31.Codeunit.al:25 of corpus PR
    /// 1833) and one Record.SetFilter (RC26 :25) do not; a Record write (C2 SqCommitFail.al:64), Record.SetRange and FindLast
    /// (R14R, R2R), RecordRef table calls (PR 1468), one Record.FindFirst, found or not, with one SetFilter or none (RC15
    /// Rc15.Codeunit.al:27 of PR 1827; RC25 Rc25.Codeunit.al:25, RC27 :25 of PR 1833) and RecordRef.Open, FindFirst and
    /// Close (RC30 Rc30.Codeunit.al:25) do; all on BC 27.5, 28.5 and 29.0. One Record.FindFirst, one SetFilter alone and the
    /// RecordRef.FindFirst (RC15, RC25-RC27, RC30) are measured under runner 130450 and al-runner's own runner alone (`runner_keeps`). The helper and a Record write do, measured on BC
    /// 29.0 alone (S2E SqFailedSeq.al:2031).
    fn opens_at_failure(&self, reached: Interval) -> Option<bool> {
        let runner_keeps = self.runner_keeps();
        match reached {
            Interval::Untouched | Interval::OpenClose => Some(false),
            Interval::FilterOnly => runner_keeps.then_some(false),
            Interval::RecordWrite | Interval::FindLast | Interval::Ref => Some(true),
            Interval::FindFirst {
                set_filters: 0 | 1,
                finds: 1,
                upd_lock: false,
            }
            | Interval::RefFindFirst { closed: true } => runner_keeps.then_some(true),
            Interval::Helper { writes: true } => self.newest.then_some(true),
            _ => None,
        }
    }

    /// Whether the runner is one PR 1827 and PR 1833 measured (runner 130450, al-runner's own runner), for entries made inside
    /// bodies: the reads they measured are answered under it alone.
    fn runner_keeps(&self) -> bool {
        self.runner_commit_measured && !self.pending_unmeasured_origin
    }

    /// A change of `key`, whose state was `before`; `pages`: [`DataAccess::page_calls`] now.
    fn note_change(&mut self, key: &Key, before: Option<&Sequence>, pages: u64) {
        if !self.active {
            return;
        }
        match self.pending.contains_key(key) {
            true => self.rechanged = true,
            false => {
                self.runs.get_or_insert((0, 0));
                let entry = Entry {
                    before: before.cloned(),
                    body: self.body,
                };
                self.pending.insert(key.clone(), entry);
            }
        }
        self.pages_at_first.get_or_insert(pages);
        self.pending_unmeasured_origin |= !self.in_body;
    }

    /// A `Codeunit.Run` began or ended ([`SequenceTx::runs`]).
    fn note_run(&mut self, begun: bool, ended: bool) {
        if let Some((b, e)) = &mut self.runs {
            (*b, *e) = (*b + u64::from(begun), *e + u64::from(ended));
        }
    }

    /// Reads the rollbacks since the last answer: any of them is not a failed test's.
    fn settle_rollbacks(&mut self) {
        self.foreign_rollback |= std::mem::take(&mut self.unanswered).contains(&false);
    }

    /// A commit, inside a body (`site`: where it ran) or the runner's (`None`).
    fn commit(&mut self, site: Option<CommitSite>) {
        if !self.in_body && !self.unanswered.is_empty() {
            let reached = std::mem::take(&mut self.reached);
            return self.deferred.push(reached);
        }
        if let Some(end) = self.run_end_due.take()
            && !site.as_ref().is_some_and(|s| s.ends_guarded_run_at(end))
        {
            return self.give_up();
        }
        self.settle_rollbacks();
        let reached = std::mem::take(&mut self.reached);
        self.body_commit |= self.in_body;
        if self.pending.is_empty() {
            return;
        }
        let runner_keeps = self.runner_keeps();
        if self.foreign_rollback || self.rechanged {
            return self.give_up();
        }
        // After an end that kept nothing, an AL Commit() keeps after a Record write alone (S1J SqFailedSeq.al:1118, S1I
        // :1034, S1K :1192), measured on BC 29.0 alone.
        let body_keeps = !(self.through_end || self.ambiguous) || (reached == Interval::RecordWrite && self.newest);
        let opens = match self.in_body {
            true => self.opens_at_body_commit(reached),
            false => self.opens_at_runner_commit(reached, runner_keeps),
        };
        match opens {
            Some(true) if self.in_body && !body_keeps => self.give_up(),
            Some(true) if self.in_body => self.keep_in_body(site),
            Some(true) if runner_keeps => self.keep(),
            Some(true) => self.ambiguous = true,
            None => self.give_up(),
            Some(false) => {
                self.pending_unmeasured_origin |= self.in_body;
                self.through_end = true;
            }
        }
    }

    /// An AL commit in a body at `site` keeps every pending entry: on BC 29 wherever it ran (the earlier tests' commits of
    /// corpus PR 1572), on BC 27 and 28 where a cell measures it ([`CommitSite::fit`]); else main's rule answers. A commit
    /// in a body by anything else (an unguarded run under TransactionModel None) no cell measures.
    fn keep_in_body(&mut self, site: Option<CommitSite>) {
        let Some(site) = site.filter(|s| {
            matches!(
                s.by,
                CommitBy::Statement | CommitBy::GuardedRun | CommitBy::IsolatedEvent
            )
        }) else {
            return self.give_up();
        };
        if self.newest {
            return self.keep();
        }
        match site.fit(self.runs.unwrap_or_default()) {
            Fit::Measured => self.keep(),
            Fit::WhenRunEndsAt(end) => {
                self.keep();
                self.run_end_due = Some(end);
            }
            Fit::Unmeasured => self.give_up(),
        }
    }

    /// The commit keeps every pending entry.
    fn keep(&mut self) {
        self.kept.extend(self.pending.drain().map(|(k, _)| k));
        self.clear_pending_marks();
    }

    fn clear_pending_marks(&mut self) {
        (self.pending_unmeasured_origin, self.ambiguous, self.through_end) = (false, false, false);
        self.runs = None;
    }

    /// Main's rule answers the codeunit's failed tests from now on.
    pub(crate) fn give_up(&mut self) {
        self.gave_up = true;
        self.pending.clear();
        self.clear_pending_marks();
    }

    /// The commits [`SequenceTx::commit`] put off, in their order, after what the rollback before them left was decided.
    /// Called with rollbacks still unanswered, it reads them as not a failed test's first, as the commits came after them.
    fn replay_deferred(&mut self) {
        if self.deferred.is_empty() {
            return;
        }
        self.settle_rollbacks();
        let now = std::mem::take(&mut self.reached);
        for reached in std::mem::take(&mut self.deferred) {
            self.reached = reached;
            self.commit(None);
        }
        self.reached = now;
    }

    /// A rollback of the session's transaction (the failed test's, or another); `failed_run`: a failed run's
    /// ([`Session::rollback_by_failed_run`]), which no cell measures after a sequence change.
    fn rollback_seen(&mut self, failed_run: bool) {
        self.replay_deferred();
        let run_end_due = self.run_end_due.take().is_some();
        if self.active && (run_end_due || failed_run && !(self.pending.is_empty() && self.kept.is_empty())) {
            self.give_up();
        }
        if self.active {
            self.rollback_reached = std::mem::take(&mut self.reached);
            let left = matches!(self.rollback_reached, Interval::Untouched | Interval::OpenClose);
            self.unanswered.push(left);
        }
    }

    /// What the rollback of the failed test that just ended leaves; `pages`: [`DataAccess::page_calls`] now.
    fn failed_test(&mut self, sequences: &mut HashMap<Key, Sequence>, pages: u64) -> Rollback {
        let answer = self.failed_test_rollback(sequences, pages);
        self.replay_deferred();
        answer
    }

    /// [`SequenceTx::failed_test`] before the commits that came after the rollback.
    fn failed_test_rollback(&mut self, sequences: &mut HashMap<Key, Sequence>, pages: u64) -> Rollback {
        // The failed test's own rollback is the last one; any earlier is another's.
        self.unanswered.pop();
        self.settle_rollbacks();
        let reached = std::mem::take(&mut self.rollback_reached);
        let pending = !self.pending.is_empty();
        let failed_body = self.body;
        let opens = self.opens_at_failure(reached);
        let unmeasured = (pending
            && (self.foreign_rollback
                || self.rechanged
                || self.left_by_failure
                || opens.is_none()
                || (self.ambiguous && opens == Some(true))
                // The RecordRef cells of PR 1468 follow a Commit() (SqRecordRefFail.al); without one main's rule answers.
                || (matches!(reached, Interval::Ref | Interval::OpenClose | Interval::RefFindFirst { .. }) && !self.body_commit)
                || (opens == Some(true)
                    && self.late_existing.as_ref().is_some_and(|e| self.pending.keys().any(|k| e.contains(k))))
                // S2G (SqFailedSeq.al:2383): an insert, the failed test's own Commit() that kept nothing, then nothing;
                // measured on BC 29.0 alone.
                || (!self.newest
                    && self.through_end
                    && opens == Some(false)
                    && self.pending.values().any(|e| e.body == failed_body))
                // RC16, RC17 of PR 1827 measure a Restart or Delete of an earlier body only before a failed test that
                // reached a table.
                || (opens == Some(false)
                    && self.pending.values().any(|e| e.before.is_some() && e.body != failed_body))))
            || self.pages_at_first.is_some_and(|p| pages > p);
        if unmeasured {
            self.give_up();
        }
        if self.gave_up {
            return Rollback::Mains;
        }
        let mut keys: Vec<Key> = self.pending.keys().chain(&self.kept).cloned().collect();
        keys.sort();
        let open = opens == Some(true);
        let new_undone = open && self.kept.is_empty() && self.pending.values().all(|e| e.before.is_none());
        match open {
            true => {
                undo(std::mem::take(&mut self.pending), sequences);
                self.clear_pending_marks();
            }
            false => self.left_by_failure |= pending,
        }
        Rollback::Measured { keys, new_undone }
    }
}

/// Puts each pending sequence back to its state before the transaction.
fn undo(pending: HashMap<Key, Entry>, sequences: &mut HashMap<Key, Sequence>) {
    for (key, entry) in pending {
        match entry.before {
            Some(s) => sequences.insert(key, s),
            None => sequences.remove(&key),
        };
    }
}

impl Session {
    /// Begins the transactional state of a test codeunit's sequences; `runner_commit_measured`: PR 1827 measured the
    /// runner's commit after a passing test (al-testrun `isolation::runner_commit_measured`).
    pub fn begin_sequence_tx(&mut self, runner_commit_measured: bool, after_onrun: bool) {
        let late_existing = after_onrun.then(|| self.sequences.keys().cloned().collect());
        self.sequence_tx = SequenceTx {
            active: true,
            runner_commit_measured,
            late_existing,
            newest: self.sequence_cells_measured_major(),
            ..SequenceTx::default()
        };
    }

    /// Ends it at the end of the codeunit.
    pub fn end_sequence_tx(&mut self) {
        self.sequence_tx = SequenceTx::default();
    }

    /// Between [`Session::begin_sequence_tx`] and [`Session::end_sequence_tx`].
    pub fn sequence_tx_active(&self) -> bool {
        self.sequence_tx.active
    }

    /// `sessionops.rs`: `key` is about to be inserted, restarted or deleted.
    pub(crate) fn note_sequence_tx_change(&mut self, key: &Key) {
        let before = self.sequences.get(key);
        let pages = self.data_access().page_calls;
        self.sequence_tx.note_change(key, before, pages);
    }

    /// Adds what the running part of the body reached to the interval; it goes on from here while `in_body`.
    fn fold_sequence_tx_chunk(&mut self) {
        let now = self.data_access();
        let tx = &mut self.sequence_tx;
        if let Some(from) = tx.chunk_from.take() {
            tx.reached = tx.reached.then(Interval::of(&from, &now));
        }
        if tx.in_body {
            tx.chunk_from = Some(now);
        }
    }

    /// `sequence_start.rs` `note_body`: a test method body starts or ends.
    pub(crate) fn note_sequence_tx_body(&mut self, start: bool) {
        self.fold_sequence_tx_chunk();
        let now = self.data_access();
        let base = (self.call_stack.len(), self.tx.guarded_runs.len());
        let tx = &mut self.sequence_tx;
        if start {
            tx.body_base = base;
            tx.replay_deferred();
        }
        tx.in_body = start;
        if start && tx.active {
            tx.body += 1;
            tx.settle_rollbacks();
            if tx.foreign_rollback && !tx.pending.is_empty() {
                tx.give_up();
            }
            tx.chunk_from = Some(now);
        }
    }

    /// `transactions.rs`: the session commits.
    pub(crate) fn sequence_tx_commit(&mut self) {
        self.fold_sequence_tx_chunk();
        let by = self.access_notes.commit_by.unwrap_or(CommitBy::Other);
        let site = (self.sequence_tx.in_body).then(|| self.commit_site(by, self.sequence_tx.body_base));
        self.sequence_tx.commit(site);
    }

    /// `transactions.rs` `codeunit_run`: a `Codeunit.Run` begins (`begun`) or its OnRun returned, normally or by an error; a
    /// codeunit without OnRun ends as it begins ([`CommitSite::fit`]).
    pub(crate) fn note_sequence_tx_run(&mut self, begun: bool, ended: bool) {
        self.sequence_tx.note_run(begun, ended);
    }

    /// `lib.rs` `rollback_transaction`: the session rolls back.
    pub(crate) fn sequence_tx_rollback(&mut self) {
        self.fold_sequence_tx_chunk();
        let failed_run = self.rollback_by_failed_run();
        self.sequence_tx.rollback_seen(failed_run);
    }

    /// Main's rule answers the codeunit's failed tests from now on.
    pub fn sequence_tx_give_up(&mut self) {
        self.sequence_tx.give_up();
    }

    /// What the rollback of the failed test that just ended leaves; `false`: main's rule answers. Every sequence the model
    /// decided passes through assumption `sequence-after-failed-test`, but when `mains_pinned` (no Commit() since the tests
    /// began and Record reads and writes alone, main's pinned rule) and only new sequences were undone.
    pub fn sequence_tx_failed_test(&mut self, mains_pinned: bool) -> bool {
        let pages = self.data_access().page_calls;
        let Rollback::Measured { keys, new_undone } = self.sequence_tx.failed_test(&mut self.sequences, pages) else {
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

    use commit_site::tests::site;

    fn seq(last: Option<i64>) -> Sequence {
        Sequence {
            increment: 1,
            seed: 1,
            last,
        }
    }

    /// A codeunit began with no sequence; then `steps` ran: `(` and `)` a test body begins and ends, `i` insert, `n`
    /// next, `r` restart to 500, `d` delete, `w` a table reached, `t` a temporary Record insert, `c` commit, `x` the
    /// rollback of a failed test; `b` that rollback and `f` its answer apart, `o` an access no cell measures; `g` one
    /// Record.FindFirst, `u` one after ReadIsolation(UpdLock), `l` SetRange and FindLast; `F` a failed run's rollback. A
    /// commit in a body is an AL Commit() in the body's own frame; `C` one in a procedure of the OnRun of a codeunit the body
    /// runs (frames PR, no cell), `R` a Codeunit.Run that begins and ends, `G` an AL Commit() inside a guarded run (frames
    /// PPPRPPP, CP), `E` the own commit of that run (frames PPP).
    fn run(steps: &str) -> (SequenceTx, HashMap<Key, Sequence>) {
        run_with(steps, true, true)
    }

    /// [`run`], under a runner whose commit after a passing test is measured or not.
    fn run_under(steps: &str, runner_commit_measured: bool) -> (SequenceTx, HashMap<Key, Sequence>) {
        run_with(steps, runner_commit_measured, true)
    }

    /// [`run`] on BC 29 (`newest`) or on BC 27 or 28.
    fn run_on(steps: &str, newest: bool) -> (SequenceTx, HashMap<Key, Sequence>) {
        run_with(steps, true, newest)
    }

    fn run_with(steps: &str, runner_commit_measured: bool, newest: bool) -> (SequenceTx, HashMap<Key, Sequence>) {
        let (mut tx, mut s) = (
            SequenceTx {
                active: true,
                runner_commit_measured,
                newest,
                ..SequenceTx::default()
            },
            HashMap::new(),
        );
        for step in steps.chars() {
            match step {
                '(' => {
                    tx.in_body = true;
                    tx.body += 1;
                }
                ')' => tx.in_body = false,
                'i' => {
                    tx.note_change(&key(), s.get(&key()), 0);
                    s.insert(key(), seq(None));
                }
                'n' => {
                    let q = s.get_mut(&key()).expect("exists");
                    q.last = Some(q.last.map_or(q.seed, |l| l + q.increment));
                }
                'r' => {
                    tx.note_change(&key(), s.get(&key()), 0);
                    s.insert(key(), Sequence { seed: 500, ..seq(None) });
                }
                'd' => {
                    tx.note_change(&key(), s.get(&key()), 0);
                    s.remove(&key());
                }
                'w' if tx.in_body => tx.reached = tx.reached.then(Interval::RecordWrite),
                'w' => {}
                'c' => {
                    let site = tx.in_body.then(|| site(CommitBy::Statement, 0, "P"));
                    tx.commit(site)
                }
                'C' => tx.commit(Some(site(CommitBy::Statement, 0, "PR"))),
                'G' => tx.commit(Some(site(CommitBy::Statement, 1, "PPPRPPP"))),
                'E' => tx.commit(Some(site(CommitBy::GuardedRun, 1, "PPP"))),
                'R' => tx.note_run(true, true),
                'x' => {
                    tx.rollback_seen(false);
                    tx.failed_test(&mut s, 0);
                }
                'b' => tx.rollback_seen(false),
                'f' => {
                    tx.failed_test(&mut s, 0);
                }
                't' if tx.in_body => tx.reached = tx.reached.then(Interval::TemporaryInsert),
                'g' | 'u' => {
                    let read = Interval::FindFirst {
                        set_filters: 0,
                        finds: 1,
                        upd_lock: step == 'u',
                    };
                    tx.reached = tx.reached.then(read);
                }
                'l' => tx.reached = tx.reached.then(Interval::FindLast),
                'F' => tx.rollback_seen(true),
                'o' => tx.reached = Interval::Unknown,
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
    fn a_failed_tests_find_first_is_answered_under_the_measured_runners_only() {
        // RC15, RC25 (PR 1827, 1833): measured under runner 130450 and the own runner, not under 61301.
        assert!(run_under("(ig)x", true).1.is_empty());
        let (tx, s) = run_under("(ig)x", false);
        assert!(tx.gave_up && s.contains_key(&key()));
        // PR 1465's arm (a Record write) ran under 61301 too.
        assert!(run_under("(iw)x", false).1.is_empty());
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
        // Corpus PR 1827 (RcFixture.al header): RC1 insert then a row, RC8 a row then insert: kept.
        assert!(run("(iw)c(w)x").1.contains_key(&key()));
        assert!(run("(wi)c(w)x").1.contains_key(&key()));
        // RC7: the passing test reached no table: still pending, undone by the failed test that writes.
        assert!(run("(i)c(w)x").1.is_empty());
        // RC6: the passing test inserted into a temporary Record alone: pending, undone by the failed test that writes.
        assert!(run("(it)c(w)x").1.is_empty());
        // RC14: the failed test reaches no table either: kept until the codeunit ends.
        assert!(run("(i)c()x").1.contains_key(&key()));
        // RC19: a later passing test writes; the runner's commit after it keeps the entry.
        assert!(run("(i)c(w)c(w)x").1.contains_key(&key()));
        // RC16: a Restart with no table after is undone by the failed test that writes; RC10 with a row after is kept.
        assert_eq!(run("(inwc)(r)c(w)x").1.get(&key()), Some(&seq(Some(1))));
        assert_eq!(run("(inwc)(rw)c(w)x").1.get(&key()).map(|q| q.seed), Some(500));
    }

    #[test]
    fn a_commit_no_cell_measures_answers_what_both_readings_agree_on() {
        // Runners other than 130450 and al-runner's own: PR 1827 does not measure their commit.
        let (tx, _) = run_under("(iw)c", false);
        assert!(tx.ambiguous && !tx.gave_up);
        // A failed test that reaches a table: kept on one reading, undone on the other.
        assert!(run_under("(iw)c(w)x", false).0.gave_up);
        // One that reaches none: pending on both.
        assert!(run_under("(iw)c()x", false).1.contains_key(&key()));
        // An AL Commit() after a Record write keeps on both (S1J).
        assert!(run_under("(iw)c(wc)(w)x", false).1.contains_key(&key()));
        // A change outside a body (OnRun), then a passing test that writes: not a shape of PR 1827.
        assert!(run("i(w)c").0.ambiguous);
        // Entries kept pending through a Commit() in a body, then a write and the runner's commit.
        assert!(run("(icw)c").0.ambiguous);
        // An interval no cell measures, with entries pending.
        assert!(run("(iwo)c").0.gave_up);
        // D1 (PR 1465): the passing test wrote and changed no sequence.
        assert!(!run("(w)c").0.gave_up);
    }

    #[test]
    fn only_the_measured_reads_open_the_transaction_at_each_site() {
        // The runner's commit: one FindFirst (RC23 of corpus PR 1833) keeps; SetRange and FindLast, or UpdLock and
        // FindFirst, no cell: main's rule.
        assert!(run("(ig)c(w)x").1.contains_key(&key()));
        assert!(run("(il)c(w)x").0.gave_up);
        assert!(run("(iu)c(w)x").0.gave_up);
        // An AL Commit() after one FindFirst keeps on BC 29 alone (S1X of corpus PR 1572).
        assert!(run_on("(igc)(w)x", true).1.contains_key(&key()));
        assert!(run_on("(igc)(w)x", false).0.gave_up);
        // The failed test: one FindFirst undoes (RC27 of corpus PR 1833); UpdLock and FindFirst, no cell: main's rule.
        assert!(run("(i)c(g)x").1.is_empty());
        assert!(run("(i)c(u)x").0.gave_up);
    }

    #[test]
    fn a_failed_run_after_a_sequence_change_gives_up() {
        // FG of the neighbor app 9473-seq-called-commit of runner PR 9982: a guarded run commits, then fails; no cell.
        assert!(run("(iwcF)(w)x").0.gave_up);
        // With no sequence changed, nothing to answer.
        assert!(!run("(F)(iw)x").0.gave_up);
    }

    #[test]
    fn on_bc_27_and_28_an_earlier_tests_commit_keeps_only_where_a_cell_measures_it() {
        // C1 (SqCommitFail.al:31) and the Initialize of RC17 (PR 1827): kept on every major.
        for newest in [true, false] {
            assert!(run_on("(iwc)(w)x", newest).1.contains_key(&key()), "{newest}");
        }
        // UG of the neighbor app 9473-seq-called-commit of runner PR 9982: a Commit() in the OnRun of a codeunit the body runs, no cell on
        // BC 27 and 28; on BC 29 the earlier tests' commits of PR 1572 keep wherever they ran.
        assert!(run_on("(iwC)(w)x", false).0.gave_up);
        assert!(run_on("(iwC)(w)x", true).1.contains_key(&key()));
        // TR, NO, RB, VR, RR: a Codeunit.Run that begins and ends between the change and the Commit().
        assert!(run_on("(iwRc)(w)x", false).0.gave_up);
        assert!(run_on("(iwRRc)(w)x", false).0.gave_up);
        // CP: a Commit() in one guarded run, then the run's own commit at the measured frames: kept.
        assert!(run_on("(iwGE)(w)x", false).1.contains_key(&key()));
        // The same Commit(), then another transaction end: no cell.
        assert!(run_on("(iwGc)(w)x", false).0.gave_up);
        assert!(run_on("(iwG)(w)x", false).0.gave_up);
        // CQ: the own commit of one guarded run at its measured frames.
        assert!(run_on("(iwE)(w)x", false).1.contains_key(&key()));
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
        tx.note_change(&key(), None, 0);
        assert!(tx.pending.is_empty());
    }

    #[test]
    fn a_temporary_insert_is_measured_only_before_the_runners_commit() {
        // RC6 measures the runner 130450's commit alone: an AL Commit() after it, a failed test after it, and another
        // runner's commit give up to main's rule.
        assert!(run("(itc)").0.gave_up);
        assert!(run("(it)x").0.gave_up);
        assert!(run_under("(it)c(w)x", false).0.gave_up);
    }

    #[test]
    fn the_runners_commit_between_a_failed_tests_rollback_and_its_answer_comes_after_the_answer() {
        // RC7, RC1 of corpus PR 1827 as runner 130450 runs them: it commits after the failed test's rollback before
        // al-testrun reports the failure.
        let (tx, s) = run("(i)c(w)bcf");
        assert!(!tx.gave_up && s.is_empty());
        let (tx, s) = run("(iw)c(w)bcf");
        assert!(!tx.gave_up && s.contains_key(&key()));
        // A rollback no failed test answers, then the runner's commit, then the next body: not a failed test's.
        let (mut tx, _) = run("(i)c(w)bc");
        tx.replay_deferred();
        assert!(tx.foreign_rollback && tx.deferred.is_empty());
    }
}
