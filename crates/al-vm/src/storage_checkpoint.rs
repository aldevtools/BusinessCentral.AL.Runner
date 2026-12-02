//! The isolated storage and the number sequences at a test runner's checkpoint (al-testrun `isolation::Checkpoint`), and
//! the keys and sequences whose state after the rollback no probe measures: a later test of the codeunit that reaches one
//! is refused at that call (`refuse_unmeasured_key`, `refuse_unmeasured_sequence`), and every other test runs. A session
//! whose sequences as a whole are not known refuses every NumberSequence call (`mark_numbers_unmeasured`, set by al-testrun
//! `order_hint::mark_unmeasured_numbers`; al-runner issue 8152).
//!
//! What the rollback of a runner codeunit's Function isolation leaves of a key or sequence the test changed is decided by
//! `runner_rollback.rs` from the calls of OnRun and of the test (`begin_runner_log`): a measured one is kept or put back
//! and its later readers pass through the assumption of its cell (`runner-function-storage`, corpus PR 1624;
//! `runner-function-no-commit`, corpus PR 1749; `runner-function-company-three-nexts`, corpus PR 1841); the rest is put back and refused (al-runner issue 8002). Under BC's TestRunnerHub with
//! RequiredTestIsolation = Function the same log decides which keys the end of a test puts back (`hub_rollback.rs`, assumption
//! `hub-function-storage`, al-runner issue 9815); every other key stays as the test left it. Entry points: `storage_checkpoint`, `begin_runner_log`, `restore_storage_checkpoint`, `restore_hub_keys`,
//! `refuse_unmeasured_key`, `refuse_unmeasured_sequence`, `clear_unmeasured`, `mark_numbers_unmeasured`.

mod hub_rollback;
pub(crate) mod runner_rollback;
pub use runner_rollback::TestEnd;

use crate::{Session, sessionops};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use std::collections::{BTreeSet, HashMap};
use std::rc::Rc;

type Key = (String, String);

/// The isolated storage and the number sequences of a session at a test runner's checkpoint
/// ([`Session::storage_checkpoint`]).
#[derive(Debug, Clone, Default)]
pub struct StorageCheckpoint {
    isolated: HashMap<Key, (String, bool, bool)>,
    sequences: HashMap<Key, sessionops::Sequence>,
}

/// What a checkpoint held and a test changed or removed ([`Session::restore_storage_checkpoint`]): isolated storage
/// slots by (scope, key) and number sequences by (company, name). `served_*`: those whose state corpus PR 1624 or 1749
/// measures for the next test only (assumption `runner-function-storage` or `runner-function-no-commit`); the rest is not
/// measured.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Unkept {
    pub isolated: Vec<Key>,
    pub sequences: Vec<Key>,
    pub served_isolated: Vec<Key>,
    pub served_sequences: Vec<Key>,
}

/// Isolated storage slots and number sequences a later test of the running codeunit may not reach, each with the reason
/// of its refusal. Matched by the slot's scope or the sequence's company, and by the name without trailing spaces and in
/// any case: a lookup that finds a stored name by a looser match (`trailing_twin`) is refused too.
#[derive(Debug, Default)]
pub(crate) struct Unmeasured {
    isolated: HashMap<Key, String>,
    sequences: HashMap<Key, String>,
    /// Number sequences whose state runs on an assumption, with each assumption (`assume_sequence`): after a failed test
    /// (`SequenceAfterFailedTest`) or after an asserterror (`ExistingSequenceAsserterror`, `sequence_start/tx_changes.rs`).
    assumed: HashMap<Key, BTreeSet<Assumption>>,
    /// Number sequences refused until the running test body ends (`refuse_sequence_in_body`).
    in_body: HashMap<Key, String>,
    /// The NumberSequence log of a test codeunit under the hub's Function isolation (`hub_sequences.rs`).
    pub(crate) hub_log: Option<crate::hub_sequences::Log>,
    /// Isolated storage slots whose state runs on an assumption (`runner-function-storage`, `runner-function-no-commit`, `hub-function-storage`),
    /// and whether the run's major inherits its answer (`version-inherits-nearest-measured`, marked with it at each call).
    assumed_keys: HashMap<Key, (Assumption, bool)>,
    /// The calls of a test codeunit under a runner codeunit's Function isolation or the hub's (`runner_rollback.rs`, `hub_rollback.rs`).
    runner_log: Option<runner_rollback::Log>,
    /// Refusals that begin when the next test ends ([`Session::end_next_test_marks`]): of the slots and sequences served
    /// by assumption `runner-function-storage` or `runner-function-no-commit`, whose cells read them in the next test only.
    next_refusals: Vec<(runner_rollback::Kind, Key, String)>,
    /// Isolated storage slots `hub-function-storage` served up to the last test it measured, with the reason a later
    /// read of their value is refused (`hub_rollback.rs`, [`Session::check_unmeasured_key`]).
    past_hub_keys: HashMap<Key, String>,
    /// Keys of `assumed_keys` served by `hub-function-storage` that a test after the first one wrote
    /// ([`Session::note_hub_key_written`]): the store holds main's value, so they never enter `past_hub_keys`.
    hub_rewritten: BTreeSet<Key>,
}

impl Unmeasured {
    /// Holds what a new session holds (`install_left.rs`). Every field is named: a new one does not compile here until
    /// it is decided.
    pub(crate) fn as_new(&self) -> bool {
        let Unmeasured {
            isolated,
            sequences,
            assumed,
            in_body,
            hub_log,
            assumed_keys,
            runner_log,
            next_refusals,
            past_hub_keys,
            hub_rewritten,
        } = self;
        isolated.is_empty()
            && sequences.is_empty()
            && assumed.is_empty()
            && in_body.is_empty()
            && hub_log.is_none()
            && assumed_keys.is_empty()
            && runner_log.is_none()
            && next_refusals.is_empty()
            && past_hub_keys.is_empty()
            && hub_rewritten.is_empty()
    }
}

/// The keys of `then` whose value `now` does not hold, sorted.
fn unkept<V: PartialEq>(then: &HashMap<Key, V>, now: &HashMap<Key, V>) -> Vec<Key> {
    let mut keys: Vec<Key> = then
        .iter()
        .filter(|&(k, v)| now.get(k) != Some(v))
        .map(|(k, _)| k.clone())
        .collect();
    keys.sort();
    keys
}

/// The checkpoint holds `slot` with a value set with a plain Set (not SetEncrypted, not a SecretText).
fn plain_at(checkpoint: &HashMap<Key, (String, bool, bool)>, slot: &Key) -> bool {
    checkpoint
        .get(slot)
        .is_some_and(|(_, enc, secret)| (*enc, *secret) == (false, false))
}

fn loose(scope: &str, name: &str) -> Key {
    (scope.to_string(), name.trim_end_matches(' ').to_lowercase())
}

impl Session {
    /// The isolated storage and the number sequences now, for [`Session::restore_storage_checkpoint`] (a test runner's
    /// TestIsolation = Function, al-testrun `isolation::Checkpoint`).
    pub fn storage_checkpoint(&mut self) -> StorageCheckpoint {
        self.hub_log_checkpoint();
        let rows = self.runner_log_rows();
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.begin_tests(rows);
        }
        StorageCheckpoint {
            isolated: self.isolated_storage.clone(),
            sequences: self.sequences.clone(),
        }
    }

    /// A test codeunit begins (before its OnRun). Under a test runner codeunit or BC's TestRunnerHub with TestIsolation =
    /// Function (`on`) the NumberSequence and IsolatedStorage calls of its OnRun and of each test are logged until the
    /// codeunit ends, for [`Session::restore_storage_checkpoint`] or [`Session::restore_hub_keys`]; otherwise no log is
    /// kept, also none an earlier codeunit left. The caller
    /// passes `on` only when the tests that run are the codeunit's `[Test]` methods in declaration order from its first one,
    /// none left out between them (al-testrun `run.rs` `runs_from_the_first_test`), so test a is the codeunit's first test.
    pub fn begin_runner_log(&mut self, on: bool) {
        let rows = self.runner_log_rows();
        self.unmeasured.runner_log = on.then(|| runner_rollback::Log::default().begin(rows));
    }

    /// As [`Session::begin_runner_log`] for a test codeunit under BC's TestRunnerHub with Function isolation: only the
    /// IsolatedStorage calls are logged (the hub's NumberSequence calls have their own log, `hub_sequences.rs`).
    pub fn begin_storage_log(&mut self, on: bool) {
        let rows = self.runner_log_rows();
        self.unmeasured.runner_log = on.then(|| runner_rollback::Log::storage_only().begin(rows));
    }

    /// Logs the NumberSequence or IsolatedStorage (`kind`) call `method` on `key` ([`Session::begin_runner_log`]).
    pub(crate) fn runner_log_call(&mut self, kind: runner_rollback::Kind, method: &'static str, key: &Key) {
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.call(kind, method, loose(&key.0, &key.1));
        }
    }

    /// An AL `Commit()` statement ran ([`Session::begin_runner_log`]); every other commit shows in `runner_log_rows`.
    pub(crate) fn runner_log_commit(&mut self) {
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.commit();
        }
    }

    /// What the code under test changed so far besides number sequences, for the log's stretches
    /// ([`runner_rollback::Rows`]).
    fn runner_log_rows(&self) -> runner_rollback::Rows {
        let access = self.data_access();
        runner_rollback::Rows {
            table_writes: self.store.writes(),
            temporary_record_calls: access.temporary_record_calls,
            commits: self.commits_by_code(),
            crm_writes: self.crm_writes(),
            worlds_entered: self.tx.worlds_entered,
            page_calls: access.page_calls,
        }
    }

    /// A run that failed was rolled back ([`Session::begin_runner_log`]).
    pub(crate) fn runner_log_failed_run(&mut self) {
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.failed_run();
        }
    }

    /// Puts the isolated storage and the number sequences back as they were at `cp`, but a sequence corpus PR 1624 or 1749
    /// measured as kept (`runner_rollback.rs`). `end`: how the test ended, under a runner the probes ran (`None` otherwise,
    /// and then nothing is measured). A key or sequence `cp` already held that the test changed in a measured way gets the
    /// assumption of its cell (`runner-function-storage` or `runner-function-no-commit`) for the next test (`served_*`). `None`: nothing else changed since `cp`; otherwise the keys
    /// and sequences `cp` already held that changed or went away in a way no cell measures (put back too). Then the marks
    /// the test before this one served end ([`Session::end_next_test_marks`]), but on a sequence this test served again.
    pub fn restore_storage_checkpoint(&mut self, cp: &StorageCheckpoint, end: Option<TestEnd>) -> Option<Unkept> {
        let ending = std::mem::take(&mut self.unmeasured.next_refusals);
        // What the later tests start from: the checkpoint, with the sequences earlier tests kept.
        let mut sequences = cp.sequences.clone();
        let mut test = None;
        let rows = self.runner_log_rows();
        if let Some(log) = &mut self.unmeasured.runner_log {
            sequences.extend(log.kept_values().map(|(k, now, _)| (k.clone(), now.clone())));
            test = Some(log.end_test(rows));
        }
        let mut changes = Unkept::default();
        if self.isolated_storage != cp.isolated || self.sequences != sequences {
            changes.isolated = unkept(&cp.isolated, &self.isolated_storage);
            changes.sequences = unkept(&sequences, &self.sequences);
            // corpus PR 1624 ran on BC 28.4 alone (assumption `runner-function-storage`), corpus PR 1749 on BC 28.4 and 29
            // (assumption `runner-function-no-commit`); another major inherits them (`serve_measured`).
            let target = self.engine.target.as_ref();
            let measured = (
                al_version::runner_function_storage_measured(target),
                al_version::runner_function_no_commit_measured(target),
            );
            if let (Some(end), Some(test), true) = (end, &test, measured.0.is_some() || measured.1.is_some()) {
                self.serve_measured(&mut changes, &mut sequences, &cp.isolated, end, test, measured);
            }
        }
        self.end_next_test_marks(ending, &changes.served_sequences);
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.note_ended(test);
        }
        self.isolated_storage = cp.isolated.clone();
        self.isolated_committed = cp.isolated.clone();
        self.sequences = sequences;
        (changes != Unkept::default()).then_some(changes)
    }

    /// Moves out of `changes` into its `served_*` lists what corpus PRs 1624 and 1749 measure (`runner_rollback::left`): a
    /// kept sequence goes into `sequences` as the test left it, and every served key and sequence gets the assumption of its
    /// cell. `checkpoint`: the slots at the checkpoint; `e_measured`, `no_commit_measured`: where the target stands to the
    /// majors each PR ran on (`None`: not served); on a major that inherits it, a served cell's reader takes the inherited
    /// mark too.
    fn serve_measured(
        &mut self,
        changes: &mut Unkept,
        sequences: &mut HashMap<Key, sessionops::Sequence>,
        checkpoint: &HashMap<Key, (String, bool, bool)>,
        end: TestEnd,
        test: &runner_rollback::Stretch,
        (e_measured, no_commit_measured): (Option<al_version::Resolved<()>>, Option<al_version::Resolved<()>>),
    ) {
        let (e_cells, no_commit_cells) = (e_measured.is_some(), no_commit_measured.is_some());
        use runner_rollback::{Facts, Kind, Left, Scope};
        let company = self.cx.company.to_string();
        let Some(log) = &mut self.unmeasured.runner_log else {
            return;
        };
        // `present`: the key is there after the test, and was there at the checkpoint.
        let left = |log: &runner_rollback::Log, kind, key: &Key, scope, plain, present: (bool, bool)| {
            let loose = loose(&key.0, &key.1);
            let facts = Facts {
                kind,
                key: &loose,
                company: &company,
                scope,
                plain,
                first_test: log.first_test(),
                first: log.first_when_second(),
                kept_before: log.kept(key),
                end,
                e_cells,
                no_commit_cells,
                now_present: present.0,
                then_present: present.1,
            };
            runner_rollback::left(&facts, log.on_run(), test)
        };
        // A slot's scope: Module, or Company of the session's company (sessionops `storage_scope`).
        let company_scope = format!("company:{company}");
        let scope_of = |scope: &str| match scope.split_once(':') {
            _ if Session::module_scope(scope) => Scope::Module,
            Some((_, rest)) if rest == company_scope => Scope::Company,
            _ => Scope::Other,
        };
        let (mut served_sequences, mut served_slots) = (Vec::new(), Vec::new());
        changes.sequences.retain(|key| {
            let present = (self.sequences.contains_key(key), sequences.contains_key(key));
            match left(log, Kind::Sequence, key, Scope::Other, false, present) {
                // `left` serves a kept or put-back sequence only when it was there at the checkpoint and is there
                // after the test (gone after its own Delete for E5): a missing value is no cell's shape.
                Left::Kept(a) => {
                    if let (Some(now), Some(then)) = (self.sequences.get(key), sequences.get(key)) {
                        log.keep(key.clone(), now.clone(), then.clone());
                        sequences.insert(key.clone(), now.clone());
                    }
                    served_sequences.push((key.clone(), a));
                    false
                }
                Left::Restored(a) => {
                    served_sequences.push((key.clone(), a));
                    false
                }
                Left::Unmeasured => true,
            }
        });
        changes.isolated.retain(|slot| {
            let plain = plain_at(checkpoint, slot);
            let present = (self.isolated_storage.contains_key(slot), checkpoint.contains_key(slot));
            match left(log, Kind::Storage, slot, scope_of(&slot.0), plain, present) {
                Left::Restored(a) => {
                    served_slots.push((slot.clone(), a));
                    false
                }
                Left::Kept(_) | Left::Unmeasured => true,
            }
        });
        // A served cell of a major that inherits the answer: its reader in the next test takes the inherited mark too.
        let (e_inherited, no_commit_inherited) = {
            let target = self.engine.target.as_ref();
            let served = |a| served_sequences.iter().chain(&served_slots).any(|(_, x)| *x == a);
            let noted = |r: Option<al_version::Resolved<()>>| {
                r.is_some_and(|r| al_builtins::assumptions::inherited_noted(target, r.source))
            };
            (
                served(Assumption::RunnerFunctionStorage) && noted(e_measured),
                runner_rollback::NO_COMMIT_MAJORS.into_iter().any(served) && noted(no_commit_measured),
            )
        };
        let inherited = |a: Assumption| {
            if runner_rollback::NO_COMMIT_MAJORS.contains(&a) {
                no_commit_inherited
            } else {
                e_inherited
            }
        };
        for (key, a) in &served_sequences {
            self.assume_sequence(key, *a);
            if inherited(*a) {
                self.assume_sequence(key, Assumption::VersionInheritsNearestMeasured);
            }
        }
        for (slot, a) in &served_slots {
            let marks = (*a, inherited(*a));
            self.unmeasured.assumed_keys.insert(loose(&slot.0, &slot.1), marks);
        }
        let (served_sequences, served_slots) = (
            served_sequences.into_iter().map(|(k, _)| k).collect(),
            served_slots.into_iter().map(|(k, _)| k).collect(),
        );
        changes.served_sequences = served_sequences;
        changes.served_isolated = served_slots;
    }

    /// From the end of the next test on, a call on isolated storage slot `slot` (scope, key), served by
    /// [`Session::restore_storage_checkpoint`], is refused with `reason`: the cells read it in the next test only.
    pub fn refuse_key_after_next_test(&mut self, slot: &Key, reason: String) {
        let key = loose(&slot.0, &slot.1);
        self.unmeasured
            .next_refusals
            .push((runner_rollback::Kind::Storage, key, reason));
    }

    /// As [`Session::refuse_key_after_next_test`], for number sequence `key` (company, name).
    pub fn refuse_sequence_after_next_test(&mut self, key: &Key, reason: String) {
        let key = loose(&key.0, &key.1);
        self.unmeasured
            .next_refusals
            .push((runner_rollback::Kind::Sequence, key, reason));
    }

    /// A test of the running codeunit ended: what the test before it served for the next test only
    /// ([`Session::refuse_key_after_next_test`]) loses its assumption and is refused from now on. Only al-runner's own
    /// runner is served (al-testrun `isolation::runner_function_measured`), and it skips no test, so each test ends here.
    /// `served_again`: the sequences the test that ended served for the test after it (C1 of corpus PR 1749), whose marks
    /// last one more test.
    fn end_next_test_marks(&mut self, ending: Vec<(runner_rollback::Kind, Key, String)>, served_again: &[Key]) {
        let again: Vec<Key> = served_again.iter().map(|k| loose(&k.0, &k.1)).collect();
        for (kind, key, reason) in ending {
            match kind {
                runner_rollback::Kind::Sequence if again.contains(&key) => {}
                runner_rollback::Kind::Storage => {
                    self.unmeasured.assumed_keys.remove(&key);
                    self.unmeasured.isolated.insert(key, reason);
                }
                runner_rollback::Kind::Sequence => {
                    if let Some(marks) = self.unmeasured.assumed.get_mut(&key) {
                        for a in &runner_rollback::NEXT_TEST_MARKS {
                            marks.remove(a);
                        }
                        if marks.is_empty() {
                            self.unmeasured.assumed.remove(&key);
                        }
                    }
                    self.unmeasured.sequences.insert(key, reason);
                }
            }
        }
    }

    /// A later test of the running codeunit that reaches isolated storage slot `slot` (scope, key) is refused with
    /// `reason`.
    pub fn refuse_unmeasured_key(&mut self, slot: &Key, reason: String) {
        self.unmeasured.isolated.insert(loose(&slot.0, &slot.1), reason);
    }

    /// A later test of the running codeunit that reaches number sequence `key` (company, name) is refused with `reason`.
    pub fn refuse_unmeasured_sequence(&mut self, key: &Key, reason: String) {
        self.unmeasured.sequences.insert(loose(&key.0, &key.1), reason);
    }

    /// Refuses every call on the sequence `key` until the running test body ends ([`Session::end_body_refusals`]).
    pub(crate) fn refuse_sequence_in_body(&mut self, key: &Key, reason: String) {
        self.unmeasured.in_body.insert(loose(&key.0, &key.1), reason);
    }

    /// A test body began or ended: the refusals of [`Session::refuse_sequence_in_body`] end.
    pub(crate) fn end_body_refusals(&mut self) {
        self.unmeasured.in_body.clear();
    }

    /// Every later NumberSequence call of the running codeunit on number sequence `key` (company, name) passes through
    /// assumption `a`.
    pub(crate) fn assume_sequence(&mut self, key: &Key, a: Assumption) {
        self.unmeasured
            .assumed
            .entry(loose(&key.0, &key.1))
            .or_default()
            .insert(a);
    }

    /// Whether an earlier failed test of the running codeunit left number sequence `key` (company, name) on that
    /// assumption ([`Session::assume_sequences_after_failure`]).
    pub fn sequence_left_by_failure(&self, key: &Key) -> bool {
        (self.unmeasured.assumed.get(&loose(&key.0, &key.1)))
            .is_some_and(|a| a.contains(&Assumption::SequenceAfterFailedTest))
    }

    /// No refusal and no assumption is on number sequence `key` (company, name) for the running codeunit.
    pub(crate) fn sequence_unmarked(&self, key: &Key) -> bool {
        let key = loose(&key.0, &key.1);
        self.numbers_unmeasured.is_none()
            && !self.unmeasured.sequences.contains_key(&key)
            && !self.unmeasured.assumed.contains_key(&key)
    }

    /// The running codeunit's tests ended: the refusals of `refuse_unmeasured_key` and `refuse_unmeasured_sequence`, and
    /// the marks of `assume_sequences_after_failure`, end.
    /// A sequence a test kept goes back to its state at the checkpoint, as main left it for the later codeunits: what
    /// they see of it is not measured (corpus PR 1624 reads it in the same codeunit only).
    pub fn clear_unmeasured(&mut self) {
        if let Some(log) = &self.unmeasured.runner_log {
            for (key, now, then) in log.kept_values() {
                if self.sequences.get(key) == Some(now) {
                    self.sequences.insert(key.clone(), then.clone());
                }
            }
        }
        self.unmeasured = Unmeasured::default();
    }

    /// The running codeunit's tests begin: the refusals and marks an earlier codeunit's tests left end, as in
    /// [`Session::clear_unmeasured`]; the running codeunit's own hub NumberSequence log (`hub_sequences.rs`), begun before
    /// its OnRun, stays.
    pub fn clear_earlier_unmeasured(&mut self) {
        let hub_log = self.unmeasured.hub_log.take();
        let runner_log = self.unmeasured.runner_log.take();
        self.unmeasured = Unmeasured {
            hub_log,
            runner_log,
            ..Unmeasured::default()
        };
    }

    /// Refuses an `IsolatedStorage` call on `key` in `scope` that an earlier test of the codeunit left unmeasured.
    /// Every call on a slot [`Session::restore_storage_checkpoint`] served passes through its assumption.
    pub(crate) fn check_unmeasured_key(&self, scope: &str, key: &str, method: &str) -> Result<(), Signal> {
        let key = loose(scope, key);
        if let Some(reason) = self.unmeasured.isolated.get(&key) {
            return unsupported(reason.clone());
        }
        // Past the last test `hub-function-storage` measured: a Get of a key that still holds the put-back value is not
        // measured; every other call keeps main's result (`hub_rollback.rs`).
        if let (Some(reason), "Get") = (self.unmeasured.past_hub_keys.get(&key), method) {
            return unsupported(reason.clone());
        }
        if let Some(&(a, inherited)) = self.unmeasured.assumed_keys.get(&key) {
            assume(a);
            if inherited {
                assume(Assumption::VersionInheritsNearestMeasured);
            }
        }
        Ok(())
    }

    /// From now on every NumberSequence call of this session is refused with `reason` (al-testrun
    /// `order_hint::mark_unmeasured_numbers`). Not ended by [`Session::clear_unmeasured`]: it holds for the session.
    pub fn mark_numbers_unmeasured(&mut self, reason: Rc<str>) {
        self.numbers_unmeasured = Some(reason);
    }

    /// Refuses a `NumberSequence` call on `key` that an earlier test of the codeunit left unmeasured, and every call in a
    /// session marked by [`Session::mark_numbers_unmeasured`].
    pub(crate) fn check_unmeasured_sequence(&self, key: &Key) -> Result<(), Signal> {
        if let Some(reason) = &self.numbers_unmeasured {
            return unsupported(reason.to_string());
        }
        let key = loose(&key.0, &key.1);
        if let Some(reason) = self
            .unmeasured
            .sequences
            .get(&key)
            .or(self.unmeasured.in_body.get(&key))
        {
            return unsupported(reason.clone());
        }
        for a in self.unmeasured.assumed.get(&key).into_iter().flatten() {
            assume(*a);
        }
        Ok(())
    }
}
