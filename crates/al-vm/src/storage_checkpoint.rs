//! The isolated storage and the number sequences at a test runner's checkpoint (al-testrun `isolation::Checkpoint`), and
//! the keys and sequences whose state after the rollback no probe measures: a later test of the codeunit that reaches one
//! is refused at that call (`refuse_unmeasured_key`, `refuse_unmeasured_sequence`), and every other test runs. A session
//! whose sequences as a whole are not known refuses every NumberSequence call (`mark_numbers_unmeasured`, set by al-testrun
//! `order_hint::mark_unmeasured_numbers`; al-runner issue 8152).
//!
//! What the rollback of a runner codeunit's Function isolation leaves of a key or sequence the test changed is decided by
//! `runner_rollback.rs` from the calls of OnRun and of the test (`begin_runner_log`): a measured one is kept or put back
//! and its later readers pass through assumption `runner-function-storage`; the rest is put back and refused (al-runner
//! issue 8002). Entry points: `storage_checkpoint`, `begin_runner_log`, `restore_storage_checkpoint`,
//! `refuse_unmeasured_key`, `refuse_unmeasured_sequence`, `clear_unmeasured`, `mark_numbers_unmeasured`.

mod runner_rollback;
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
/// slots by (scope, key) and number sequences by (company, name).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Unkept {
    pub isolated: Vec<Key>,
    pub sequences: Vec<Key>,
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
    /// Isolated storage slots whose state runs on an assumption (`runner-function-storage`).
    assumed_keys: HashMap<Key, Assumption>,
    /// The calls of a test codeunit under a runner codeunit's Function isolation (`runner_rollback.rs`).
    runner_log: Option<runner_rollback::Log>,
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
        } = self;
        isolated.is_empty()
            && sequences.is_empty()
            && assumed.is_empty()
            && in_body.is_empty()
            && hub_log.is_none()
            && assumed_keys.is_empty()
            && runner_log.is_none()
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

fn loose(scope: &str, name: &str) -> Key {
    (scope.to_string(), name.trim_end_matches(' ').to_lowercase())
}

impl Session {
    /// The isolated storage and the number sequences now, for [`Session::restore_storage_checkpoint`] (a test runner's
    /// TestIsolation = Function, al-testrun `isolation::Checkpoint`).
    pub fn storage_checkpoint(&mut self) -> StorageCheckpoint {
        self.hub_log_checkpoint();
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.begin_tests();
        }
        StorageCheckpoint {
            isolated: self.isolated_storage.clone(),
            sequences: self.sequences.clone(),
        }
    }

    /// A test codeunit under a test runner codeunit with TestIsolation = Function begins (before its OnRun): the
    /// NumberSequence and IsolatedStorage calls of its OnRun and of each test are logged until the codeunit ends, for
    /// [`Session::restore_storage_checkpoint`].
    pub fn begin_runner_log(&mut self) {
        self.unmeasured.runner_log = Some(runner_rollback::Log::default());
    }

    /// Logs the NumberSequence (`storage` false) or IsolatedStorage call `method` on `key` ([`Session::begin_runner_log`]).
    pub(crate) fn runner_log_call(&mut self, storage: bool, method: &'static str, key: &Key) {
        if let Some(log) = &mut self.unmeasured.runner_log {
            let kind = match storage {
                true => runner_rollback::Kind::Storage,
                false => runner_rollback::Kind::Sequence,
            };
            log.call(kind, method, loose(&key.0, &key.1));
        }
    }

    /// An AL `Commit()` statement ran ([`Session::begin_runner_log`]).
    pub(crate) fn runner_log_commit(&mut self) {
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.commit();
        }
    }

    /// Puts the isolated storage and the number sequences back as they were at `cp`, but a sequence corpus PR 1624 measured
    /// as kept (`runner_rollback.rs`). `end`: how the test ended, under a runner the probe ran (`None` otherwise, and then
    /// nothing is measured). A key or sequence `cp` already held that the test changed in a measured way gets assumption
    /// `runner-function-storage` for its later readers. `None`: nothing else changed since `cp`; otherwise the keys and
    /// sequences `cp` already held that changed or went away in a way no cell measures (put back too).
    pub fn restore_storage_checkpoint(&mut self, cp: &StorageCheckpoint, end: Option<TestEnd>) -> Option<Unkept> {
        // What the later tests start from: the checkpoint, with the sequences earlier tests kept.
        let mut sequences = cp.sequences.clone();
        let mut test = None;
        if let Some(log) = &mut self.unmeasured.runner_log {
            sequences.extend(log.kept_values().map(|(k, now, _)| (k.clone(), now.clone())));
            test = Some(log.end_test());
        }
        if self.isolated_storage == cp.isolated && self.sequences == sequences {
            return None;
        }
        let mut changes = Unkept {
            isolated: unkept(&cp.isolated, &self.isolated_storage),
            sequences: unkept(&sequences, &self.sequences),
        };
        // corpus PR 1624 ran on BC 28.4 alone (assumption `runner-function-storage`).
        let measured = self.engine.target.as_ref().map(|t| t.bc.major) == Some(28);
        if let (Some(end), Some(test), true) = (end, test, measured) {
            self.serve_measured(&mut changes, &mut sequences, end, &test);
        }
        self.isolated_storage = cp.isolated.clone();
        self.isolated_committed = cp.isolated.clone();
        self.sequences = sequences;
        (!changes.isolated.is_empty() || !changes.sequences.is_empty()).then_some(changes)
    }

    /// Takes out of `changes` what corpus PR 1624 measures (`runner_rollback::left`): a kept sequence goes into
    /// `sequences` as the test left it, and every served key and sequence gets assumption `runner-function-storage`.
    fn serve_measured(
        &mut self,
        changes: &mut Unkept,
        sequences: &mut HashMap<Key, sessionops::Sequence>,
        end: TestEnd,
        test: &runner_rollback::Stretch,
    ) {
        use runner_rollback::{Facts, Kind, Left};
        let company = self.cx.company.to_string();
        let Some(log) = &mut self.unmeasured.runner_log else {
            return;
        };
        let left = |log: &runner_rollback::Log, kind, key: &Key, module_scope| {
            let loose = loose(&key.0, &key.1);
            let kept_before = log.was_kept(&loose);
            let facts = Facts {
                kind,
                key: &loose,
                company: &company,
                module_scope,
                kept_before,
                end,
            };
            runner_rollback::left(&facts, log.on_run(), test)
        };
        let mut served_sequences = Vec::new();
        changes.sequences.retain(|key| {
            let answer = left(log, Kind::Sequence, key, false);
            if answer == Left::Kept {
                if let (Some(now), Some(then)) = (self.sequences.get(key), sequences.get(key)) {
                    log.keep(loose(&key.0, &key.1), key.clone(), now.clone(), then.clone());
                    sequences.insert(key.clone(), now.clone());
                }
            }
            if answer != Left::Unmeasured {
                served_sequences.push(key.clone());
            }
            answer == Left::Unmeasured
        });
        let mut served_slots = Vec::new();
        changes.isolated.retain(|slot| {
            let answer = left(log, Kind::Storage, slot, Session::module_scope(&slot.0));
            if answer == Left::Restored {
                served_slots.push(loose(&slot.0, &slot.1));
            }
            answer != Left::Restored
        });
        for key in &served_sequences {
            self.assume_sequence(key, Assumption::RunnerFunctionStorage);
        }
        for slot in served_slots {
            self.unmeasured
                .assumed_keys
                .insert(slot, Assumption::RunnerFunctionStorage);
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

    /// What a failed test of the running codeunit left of number sequences `keys` (company, name) runs on assumption
    /// `SequenceAfterFailedTest` (al-testrun `isolation::after_test`): every later NumberSequence call of the codeunit on
    /// one of them passes through it.
    pub fn assume_sequences_after_failure(&mut self, keys: &[Key]) {
        for key in keys {
            self.assume_sequence(key, Assumption::SequenceAfterFailedTest);
        }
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
    pub(crate) fn check_unmeasured_key(&self, scope: &str, key: &str) -> Result<(), Signal> {
        let key = loose(scope, key);
        if let Some(reason) = self.unmeasured.isolated.get(&key) {
            return unsupported(reason.clone());
        }
        if let Some(a) = self.unmeasured.assumed_keys.get(&key) {
            assume(*a);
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
