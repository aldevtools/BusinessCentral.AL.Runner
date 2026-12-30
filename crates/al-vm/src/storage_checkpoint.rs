//! The isolated storage and the number sequences at a test runner's checkpoint (al-testrun `isolation::Checkpoint`), and
//! the keys and sequences whose state after the rollback no probe measures: a later test of the codeunit that reaches one
//! is refused at that call (`refuse_unmeasured_key`, `refuse_unmeasured_sequence`), and every other test runs. A session
//! whose sequences as a whole are not known refuses every NumberSequence call (`mark_numbers_unmeasured`, set by al-testrun
//! `order_hint::mark_unmeasured_numbers`; al-runner issue 8152).
//!
//! What the rollback of a runner codeunit's Function isolation leaves of a key or sequence the test changed is decided by
//! `runner_rollback.rs` from the calls of OnRun and of the test (`begin_runner_log`): a measured one is kept or put back
//! and its later readers pass through the assumption of its cell (`runner-function-storage`, corpus PR 1624;
//! `runner-function-no-commit`, corpus PR 1749, both in the next test only; `runner-function-next-kept`, corpus PR 1884, and
//! `runner-function-range-commit`, corpus PRs 2260 and 2286, in every later test of the codeunit); the rest is put back and refused (al-runner issue 8002). Under BC's TestRunnerHub with
//! RequiredTestIsolation = Function the same log decides which keys the end of a test puts back (`hub_rollback.rs`, assumption
//! `hub-function-storage`, al-runner issue 9815); every other key stays as the test left it. Entry points: `storage_checkpoint`, `begin_runner_log`, `restore_storage_checkpoint`, `restore_hub_keys`,
//! `refuse_unmeasured_key`, `refuse_unmeasured_sequence`, `clear_unmeasured`, `mark_numbers_unmeasured`.

mod hub_rollback;
pub(crate) mod runner_rollback;
pub use runner_rollback::TestEnd;

use crate::caught_errors::TrappedBy;
use crate::{Session, sessionops};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;
pub(crate) use runner_rollback::NotKept;
use runner_rollback::{ReportCall, ReportCaller, ReportStep};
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
/// slots by (scope, key) and number sequences by (company, name), each sequence with the first shape no cell has
/// ([`UnkeptSequence`]). `served_*`: those whose state corpus PR 1624 or 1749 measures for the next test only (assumption
/// `runner-function-storage` or `runner-function-no-commit`); the rest is not measured.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Unkept {
    pub isolated: Vec<Key>,
    pub sequences: Vec<UnkeptSequence>,
    pub served_isolated: Vec<Key>,
    pub served_sequences: Vec<UnkeptSequence>,
    /// Sequences served to every later test (`runner_rollback::RULE_MARKS`) that the test that ended, which failed or did
    /// something else, leaves without a cell: refused from now on, with that shape.
    pub ended_by_test: Vec<UnkeptSequence>,
}

/// A number sequence (company, name) of [`Unkept`], and the first shape of it no cell has (the text of
/// `runner_rollback::NotKept`), for the refusal of a later test.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UnkeptSequence {
    pub key: Key,
    pub shape: String,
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

pub(crate) fn loose(scope: &str, name: &str) -> Key {
    (scope.to_string(), name.trim_end_matches(' ').to_lowercase())
}

/// The report calls the cells of corpus PR 2437 have: the static Report.Run and Report.RunModal, and a static Report.SaveAs
/// without parameters into a stream as Xml or Pdf ("LT SQBR J1 C" to "J8 C", "LT SQSF R1 F").
fn measured_report_call(id: al_ir::BuiltinId, args: &[Value]) -> bool {
    use al_builtins::builtin_id::ids;
    match id {
        ids::REPORT_RUN_3 | ids::REPORT_RUNMODAL_3 => true,
        ids::REPORT_SAVEAS_2 => {
            let no_parameters = matches!(args.get(1), Some(Value::Text(t)) if t.is_empty());
            let format = match args.get(2) {
                Some(Value::Option(n, names)) => names.get(*n as usize).map(|name| name.to_string()),
                _ => None,
            };
            no_parameters && matches!(format.as_deref(), Some("Xml" | "Pdf"))
        }
        _ => false,
    }
}

/// Which of [`measured_report_call`] it is, for the steps its report may have (assumption `runner-function-report-steps`).
fn report_call(id: al_ir::BuiltinId, args: &[Value]) -> ReportCall {
    use al_builtins::builtin_id::ids;
    let xml = |v: &Value| matches!(v, Value::Option(n, names) if names.get(*n as usize).is_some_and(|name| name.to_string() == "Xml"));
    match id {
        ids::REPORT_RUN_3 => ReportCall::Run,
        ids::REPORT_RUNMODAL_3 => ReportCall::RunModal,
        ids::REPORT_SAVEAS_2 if measured_report_call(id, args) && args.get(2).is_some_and(xml) => ReportCall::SaveAsXml,
        _ => ReportCall::Other,
    }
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

    /// A test codeunit begins (before its OnRun). Under a test runner codeunit or BC's TestRunnerHub with TestIsolation =
    /// Function (`on`) the NumberSequence and IsolatedStorage calls of its OnRun and of each test are logged until the
    /// codeunit ends, for [`Session::restore_storage_checkpoint`] or [`Session::restore_hub_keys`]; otherwise no log is
    /// kept, also none an earlier codeunit left. The caller
    /// passes `on` only when the tests that run are the codeunit's `[Test]` methods in declaration order from its first one,
    /// none left out between them (al-testrun `run.rs` `runs_from_the_first_test`), so test a is the codeunit's first test.
    pub fn begin_runner_log(&mut self, on: bool) {
        let form_cells = al_version::runner_function_forms_measured(self.engine.target.as_ref());
        self.unmeasured.runner_log = on.then(|| runner_rollback::Log::of_runner(form_cells));
    }

    /// As [`Session::begin_runner_log`] for a test codeunit under BC's TestRunnerHub with Function isolation: only the
    /// IsolatedStorage calls are logged (the hub's NumberSequence calls have their own log, `hub_sequences.rs`).
    pub fn begin_storage_log(&mut self, on: bool) {
        self.unmeasured.runner_log = on.then(runner_rollback::Log::storage_only);
    }

    /// A test method begins under the TransactionModel `model`. It is noted here, at the test's entry (pull request 10827, review
    /// round 2): None is a step no cell has, and of AutoRollback the cells have only a test that does nothing the log sees
    /// (`runner_rollback::Log::begins_auto_rollback`).
    pub fn begin_test_model(&mut self, model: crate::transactions::TxModel) {
        self.tx_model = model;
        let changes = self.store.change_counter();
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.begins_test(changes);
            match model {
                crate::transactions::TxModel::AutoCommit => {}
                crate::transactions::TxModel::AutoRollback => log.begins_auto_rollback(),
                crate::transactions::TxModel::None => log.other_step(NotKept::TransactionModel),
            }
        }
    }

    /// Logs the NumberSequence or IsolatedStorage (`kind`) call `method` on `key` ([`Session::begin_runner_log`]).
    pub(crate) fn runner_log_call(&mut self, kind: runner_rollback::Kind, method: &'static str, key: &Key) {
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.call(kind, method, loose(&key.0, &key.1));
        }
    }

    /// The running NumberSequence.Next or Range took its numbers ([`Session::begin_runner_log`]), from a sequence with a
    /// negative increment when `descending`: no cell of corpus PRs 2260 and 2286 draws from one (I10 varies a positive
    /// increment), so that draw is a step no cell has (pull request 10827, review round 2).
    pub(crate) fn runner_log_drew(&mut self, descending: bool) {
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.drew();
            if descending {
                log.other_step(NotKept::Descending);
            }
        }
    }

    /// The test codeunit's code begins a step that is neither a draw nor an AL Commit() (`runner_rollback::Log::other_step`).
    pub(crate) fn runner_log_other_step(&mut self, why: NotKept) {
        let own = self.outside_uncounted_step();
        if let (Some(log), true) = (&mut self.unmeasured.runner_log, own) {
            log.other_step(why);
        }
    }

    /// A Codeunit.Run begins (`runner_rollback::Beyond::Run`). Inside a TryFunction whose result is used, and under a
    /// TransactionModel other than AutoCommit, no cell has one: there it is another step.
    pub(crate) fn runner_log_run(&mut self, guarded: bool) {
        let not_measured = if self.used_try_running() {
            Some(NotKept::RunInTryFunction)
        } else {
            self.other_transaction_model()
        };
        let step = if guarded {
            ReportStep::GuardedRun
        } else {
            ReportStep::Run
        };
        self.runner_log_beyond(not_measured, runner_rollback::Beyond::Run, step);
    }

    /// Runs `body`, the OnRun of a Codeunit.Run, and notes a run that ended well, wrote rows and did nothing else
    /// (`runner_rollback::Log::cell_step`).
    pub(crate) fn runner_logged_run<T>(
        &mut self,
        body: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let own = self.outside_uncounted_step();
        let rows = self.store.change_counter();
        let done = self.runner_log_done();
        let result = body(self);
        let ended_with_rows = own && result.is_ok() && self.store.change_counter() != rows;
        if let (Some(log), true) = (&mut self.unmeasured.runner_log, ended_with_rows) {
            if Some(log.done()) == done {
                log.cell_step();
            }
        }
        result
    }

    /// [`NotKept::TransactionModel`] under a TransactionModel other than AutoCommit.
    fn other_transaction_model(&self) -> Option<NotKept> {
        (self.tx_model != crate::transactions::TxModel::AutoCommit).then_some(NotKept::TransactionModel)
    }

    /// Runs `body`, the report method `id` with `args`: a report run it starts is one the cells have only when the method is
    /// ([`measured_report_call`]). The outer call's answer comes back after it.
    pub(crate) fn runner_logged_report_call<T>(
        &mut self,
        (id, args): (al_ir::BuiltinId, &[Value]),
        body: impl FnOnce(&mut Self) -> T,
    ) -> T {
        let set = |s: &mut Self, (measured, call)| match &mut s.unmeasured.runner_log {
            Some(log) => (
                std::mem::replace(&mut log.measured_report_call, measured),
                std::mem::replace(&mut log.report_call, call),
            ),
            None => (false, ReportCall::Other),
        };
        let outer = set(self, (measured_report_call(id, args), report_call(id, args)));
        let result = body(self);
        set(self, outer);
        result
    }

    /// Runs `body`, a report run, between its begin and its end in the log (`runner_rollback::Log::report_begins`).
    pub(crate) fn runner_logged_report<T>(
        &mut self,
        body: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let not_measured = self.used_try_running().then_some(NotKept::ReportInTryFunction);
        let own = self.outside_uncounted_step();
        // The report has its transaction world already (`report_in_world`).
        let world = self.tx.tx_world;
        let guarded = !self.tx.guarded_runs.is_empty();
        let mut done = None;
        if let (Some(log), true) = (&mut self.unmeasured.runner_log, own) {
            let caller = match world {
                1 => ReportCaller::Test,
                2 if log.in_outer_report(1) => ReportCaller::Report,
                2 if log.outside_reports() && !guarded => ReportCaller::UnguardedRun,
                _ => ReportCaller::Other,
            };
            log.report_begins(not_measured, caller, world);
            let as_in_a_cell =
                caller == ReportCaller::Test && matches!(log.report_call, ReportCall::Run | ReportCall::SaveAsXml);
            done = as_in_a_cell.then(|| log.done());
        }
        let result = body(self);
        if let (Some(log), true) = (&mut self.unmeasured.runner_log, own) {
            log.report_ended(result.is_err());
            if Some(log.done()) == done {
                log.cell_step();
            }
        }
        result
    }

    /// AL code trapped an error (`runner_rollback::Beyond::TrappedError`). The cells have an asserterror directly in the test or
    /// inside another asserterror, and a failed guarded run in either place or inside another run. An asserterror inside a
    /// run, a trap in a TryFunction whose result is used, one under a TransactionModel other than AutoCommit, and any other
    /// trap are another step. The run has lowered `tx_world` before its catch, so inside another run it is not 0. A TryFunction
    /// that fails rolls nothing back and is no step of its own (`runner_rollback::statements_kept`).
    pub(crate) fn runner_log_trapped(&mut self, by: TrappedBy) {
        let not_measured = match by {
            TrappedBy::TryFunction => return,
            TrappedBy::AssertError if self.tx.tx_world != 0 && !self.directly_in_report() => {
                Some(NotKept::TrapInsideRun)
            }
            TrappedBy::AssertError | TrappedBy::GuardedRun if self.used_try_running() => {
                Some(NotKept::TrapInTryFunction)
            }
            TrappedBy::AssertError | TrappedBy::GuardedRun => self.other_transaction_model(),
            TrappedBy::IsolatedSubscriber => Some(NotKept::IsolatedEvent),
            TrappedBy::TryArguments => Some(NotKept::TrapInArguments),
            TrappedBy::FailedCommit => Some(NotKept::RunFailedAtCommit),
        };
        self.runner_log_beyond(not_measured, runner_rollback::Beyond::TrappedError, ReportStep::Other);
    }

    /// What the running stretch did so far (`runner_rollback::Log::done`), for [`Session::runner_logged_run`] and
    /// [`Session::runner_log_lone_trap`].
    pub(crate) fn runner_log_done(&mut self) -> Option<runner_rollback::Done> {
        self.unmeasured.runner_log.as_mut().map(|log| log.done())
    }

    /// An asserterror that began at `before` trapped its error ([`Session::runner_log_trapped`]): as in a cell with a failed test when
    /// that is all it did (`runner_rollback::Log::cell_step`).
    pub(crate) fn runner_log_lone_trap(&mut self, before: Option<runner_rollback::Done>) {
        if let (Some(log), Some((calls, commits, steps, other))) = (&mut self.unmeasured.runner_log, before) {
            if log.done() == (calls, commits, steps + 1, other) {
                log.cell_step();
            }
        }
    }

    /// The code of the outermost report runs, not a run, a page or another report inside it: each begins a transaction world.
    fn directly_in_report(&self) -> bool {
        (self.unmeasured.runner_log.as_ref()).is_some_and(|log| log.in_outer_report(self.tx.tx_world))
    }

    /// Notes `step` of the test codeunit's own code, as another step when no cell has it there (`not_measured`, why).
    /// `in_report`: which step of a report it is.
    fn runner_log_beyond(
        &mut self,
        not_measured: Option<NotKept>,
        step: runner_rollback::Beyond,
        in_report: ReportStep,
    ) {
        let own = self.outside_uncounted_step();
        let in_report = self.directly_in_report().then_some(in_report);
        if let (Some(log), true) = (&mut self.unmeasured.runner_log, own) {
            log.went_beyond(step, in_report);
            if let Some(why) = not_measured {
                log.other_step(why);
            }
        }
    }

    /// The test that ends now is `name` (al-testrun `isolation.rs` `after_test`): a later refusal names it when it did a
    /// step no cell has ([`NotKept::EarlierTest`]).
    pub fn runner_log_ending_test(&mut self, name: &str) {
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.ending_test(name);
        }
    }

    /// The test codeunit's OnRun ran, from `writes` writes of the session.
    pub(crate) fn runner_log_on_run(&mut self, writes: u64) {
        if let (Some(log), true) = (&mut self.unmeasured.runner_log, self.tx.write_counts.all != writes) {
            log.on_run_wrote();
        }
    }

    /// AL code committed, by any kind of commit (`Session::commit_as`, `Session::commit_world`)
    /// ([`Session::begin_runner_log`]).
    pub(crate) fn runner_log_commit(&mut self, committed: runner_rollback::Committed) {
        let in_report = self.directly_in_report();
        if let Some(log) = &mut self.unmeasured.runner_log {
            log.commit(committed, in_report);
        }
    }

    /// An event subscriber begins (`begins`) or ends; `isolated`: it runs in its own transaction (an isolated event with
    /// nothing pending) ([`Session::begin_runner_log`]).
    pub(crate) fn runner_log_subscriber(&mut self, isolated: bool, begins: bool) {
        if let (Some(log), true) = (&mut self.unmeasured.runner_log, isolated) {
            log.isolated_subscriber(begins);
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
        if let Some(log) = &mut self.unmeasured.runner_log {
            sequences.extend(log.kept_values().map(|(k, now, _)| (k.clone(), now.clone())));
            log.note_rows(self.store.change_counter());
            test = Some(log.end_test());
        }
        let mut changes = Unkept::default();
        // The sequences the test that ended served for the later tests: their marks of the test before stay.
        let mut served_again = Vec::new();
        if self.isolated_storage != cp.isolated || self.sequences != sequences {
            changes.isolated = unkept(&cp.isolated, &self.isolated_storage);
            let changed = unkept(&sequences, &self.sequences);
            // corpus PR 1624 ran on BC 28.4 alone (assumption `runner-function-storage`), corpus PR 1749 on BC 28.4 and 29
            // (assumption `runner-function-no-commit`), corpus PR 1884 on BC 27.5, 28.5 and 29.0 (assumption
            // `runner-function-next-kept`), as corpus PRs 2260 and 2286 (`runner-function-range-commit`); another major inherits them (`serve_measured`). No target: none is served.
            let target = self.engine.target.as_ref();
            if let (Some(end), Some(test), true) = (end, &test, target.is_some()) {
                served_again = self.serve_measured(&mut changes, changed, &mut sequences, &cp.isolated, end, test);
            } else {
                let shape = NotKept::outside(end.is_some(), test.is_some(), target.is_some()).to_string();
                let of_key = |key| UnkeptSequence {
                    key,
                    shape: shape.clone(),
                };
                changes.sequences = changed.into_iter().map(of_key).collect();
            }
        }
        served_again.extend(changes.served_sequences.iter().map(|s| s.key.clone()));
        let log = self.unmeasured.runner_log.as_mut();
        let (failed_unread, other) = log.map_or((false, None), |log| {
            (log.failed_unread(test.as_ref(), end), log.note_ended(test, end))
        });
        self.end_next_test_marks(ending, &served_again, other.is_some());
        if failed_unread {
            self.assume_rule_marked(Assumption::RunnerFunctionFailedTest);
        }
        if let Some(other) = other {
            let shape = other.to_string();
            let ended = |key| UnkeptSequence {
                key,
                shape: shape.clone(),
            };
            changes.ended_by_test = self.end_rule_marks(&served_again).into_iter().map(ended).collect();
        }
        self.isolated_storage = cp.isolated.clone();
        self.isolated_committed = cp.isolated.clone();
        self.sequences = sequences;
        (changes != Unkept::default()).then_some(changes)
    }

    /// Sorts the slots of `changes` and the sequences the test changed (`changed`) by what the corpus PRs of
    /// `runner_rollback::left` measure: a kept sequence goes into `sequences` as the test left it, and every served key and
    /// sequence gets the assumption of its cell; an unmeasured sequence goes into `changes.sequences`. Those of
    /// `runner-function-storage` and `runner-function-no-commit` go into the `served_*` lists (read in the next test only);
    /// those of `runner-function-next-kept` and of `runner_rollback::RULE_MARKS` keep their marks until the codeunit ends, and are returned. `checkpoint`: the
    /// slots at the checkpoint. On a major that inherits a probe's answer, a served cell's reader takes the inherited mark too.
    fn serve_measured(
        &mut self,
        changes: &mut Unkept,
        changed: Vec<Key>,
        sequences: &mut HashMap<Key, sessionops::Sequence>,
        checkpoint: &HashMap<Key, (String, bool, bool)>,
        end: TestEnd,
        test: &runner_rollback::Stretch,
    ) -> Vec<Key> {
        use runner_rollback::{Facts, Kind, Left, Scope};
        let target = self.engine.target.as_ref();
        // Where the target stands to the majors each probe ran on (`None`: not served).
        let measured = |a: Assumption| match a {
            Assumption::RunnerFunctionStorage => al_version::runner_function_storage_measured(target),
            Assumption::RunnerFunctionNoCommit => al_version::runner_function_no_commit_measured(target),
            Assumption::RunnerFunctionNextKept => al_version::runner_function_next_kept_measured(target),
            Assumption::RunnerFunctionRangeCommit
            | Assumption::RunnerFunctionCodeunitRun
            | Assumption::RunnerFunctionTrappedError
            | Assumption::RunnerFunctionReportRun => al_version::runner_function_range_commit_measured(target),
            _ => None,
        };
        let (e_cells, no_commit_cells, next_kept_cells, range_commit_cells) = (
            measured(Assumption::RunnerFunctionStorage).is_some(),
            measured(Assumption::RunnerFunctionNoCommit).is_some(),
            measured(Assumption::RunnerFunctionNextKept).is_some(),
            measured(Assumption::RunnerFunctionRangeCommit).is_some(),
        );
        let company = self.cx.company.to_string();
        let Some(log) = &mut self.unmeasured.runner_log else {
            return Vec::new();
        };
        // `present`: the key is there after the test, and was there at the checkpoint. With what the rule leaves, why it
        // does not keep the draws for every later test (`runner_rollback::not_kept`): read by a refusal only.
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
                other_before: log.other_before(),
                beyond_before: log.beyond_before(),
                end,
                e_cells,
                no_commit_cells,
                next_kept_cells,
                range_commit_cells,
                form_cells: log.form_cells(),
                now_present: present.0,
                then_present: present.1,
            };
            let left = runner_rollback::left(&facts, log.on_run(), test);
            (left, runner_rollback::not_kept(&facts, log.on_run(), test))
        };
        // A slot's scope: Module, or Company of the session's company (sessionops `storage_scope`).
        let company_scope = format!("company:{company}");
        let scope_of = |scope: &str| match scope.split_once(':') {
            _ if Session::module_scope(scope) => Scope::Module,
            Some((_, rest)) if rest == company_scope => Scope::Company,
            _ => Scope::Other,
        };
        let (mut served_sequences, mut served_slots) = (Vec::new(), Vec::new());
        let mut ran_now = Vec::new();
        // The forms beside the rule, for the sequences the rule serves.
        let shapes = log.shapes_with(test, end);
        for key in changed {
            let present = (self.sequences.contains_key(&key), sequences.contains_key(&key));
            let (left, not_kept) = left(log, Kind::Sequence, &key, Scope::Other, false, present);
            // A kept-on sequence is refused only when the next test ends its second assumption (`end_next_test_marks`).
            let not_kept = match left {
                Left::KeptOn(..) => NotKept::OtherBetween,
                _ => not_kept,
            };
            let shape = not_kept.to_string();
            if left.by_rule() {
                ran_now.extend(shapes.iter().map(|&a| (key.clone(), a)));
            }
            if let Left::KeptOn(_, on) = left {
                log.kept_on.insert(loose(&key.0, &key.1), on);
                // The first assumption's cells have no Codeunit.Run and no report: the assumption of either marks the next
                // reader too (review of PR 10901, round 1).
                if matches!(
                    on,
                    Assumption::RunnerFunctionCodeunitRun | Assumption::RunnerFunctionReportRun
                ) {
                    ran_now.push((key.clone(), on));
                }
            }
            match left {
                // `left` serves a kept or put-back sequence only when it was there at the checkpoint and is there
                // after the test (gone after its own Delete for E5): a missing value is no cell's shape.
                Left::Kept(a) | Left::KeptOn(a, _) => {
                    if let (Some(now), Some(then)) = (self.sequences.get(&key), sequences.get(&key)) {
                        log.keep(key.clone(), now.clone(), then.clone());
                        sequences.insert(key.clone(), now.clone());
                    }
                    served_sequences.push((UnkeptSequence { key, shape }, a));
                }
                Left::Restored(a) => served_sequences.push((UnkeptSequence { key, shape }, a)),
                Left::Unmeasured => changes.sequences.push(UnkeptSequence { key, shape }),
            }
        }
        changes.isolated.retain(|slot| {
            let plain = plain_at(checkpoint, slot);
            let present = (self.isolated_storage.contains_key(slot), checkpoint.contains_key(slot));
            match left(log, Kind::Storage, slot, scope_of(&slot.0), plain, present).0 {
                Left::Restored(a) => {
                    served_slots.push((slot.clone(), a));
                    false
                }
                Left::Kept(_) | Left::KeptOn(..) | Left::Unmeasured => true,
            }
        });
        // A served cell of a major that inherits the answer: its reader takes the inherited mark too.
        let inherited =
            |a: Assumption| measured(a).is_some_and(|r| al_builtins::assumptions::inherited_noted(target, r.source));
        let sequence_marks: Vec<bool> = served_sequences.iter().map(|(_, a)| inherited(*a)).collect();
        let slot_marks: Vec<bool> = served_slots.iter().map(|(_, a)| inherited(*a)).collect();
        for ((sequence, a), inherits) in served_sequences.iter().zip(sequence_marks) {
            self.assume_sequence(&sequence.key, *a);
            if inherits {
                self.assume_sequence(&sequence.key, Assumption::VersionInheritsNearestMeasured);
            }
        }
        for (key, on) in &ran_now {
            self.assume_kept_on(key, *on);
        }
        for ((slot, a), inherits) in served_slots.iter().zip(slot_marks) {
            self.unmeasured
                .assumed_keys
                .insert(loose(&slot.0, &slot.1), (*a, inherits));
        }
        let (lasting, next_test): (Vec<_>, Vec<_>) = served_sequences.into_iter().partition(|(_, a)| {
            matches!(
                a,
                Assumption::RunnerFunctionNextKept
                    | Assumption::RunnerFunctionRangeCommit
                    | Assumption::RunnerFunctionCodeunitRun
                    | Assumption::RunnerFunctionTrappedError
                    | Assumption::RunnerFunctionReportRun
            )
        });
        changes.served_sequences = next_test.into_iter().map(|(s, _)| s).collect();
        changes.served_isolated = served_slots.into_iter().map(|(k, _)| k).collect();
        lasting.into_iter().map(|(s, _)| s.key).collect()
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
    /// `served_again`: the sequences the test that ended served for the tests after it, whose marks last on.
    /// `other`: the test that ended failed or did something else, so a sequence it read keeps no second assumption.
    fn end_next_test_marks(
        &mut self,
        ending: Vec<(runner_rollback::Kind, Key, String)>,
        served_again: &[Key],
        other: bool,
    ) {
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
                    let log = self.unmeasured.runner_log.as_mut();
                    if let Some(on) = log.and_then(|log| log.kept_on.remove(&key)).filter(|_| !other) {
                        self.assume_kept_on(&key, on);
                    } else {
                        self.unmeasured.sequences.insert(key, reason);
                    }
                }
            }
        }
    }

    /// The sequences served to every later test (`runner_rollback::RULE_MARKS`) pass through `a` too.
    fn assume_rule_marked(&mut self, a: Assumption) {
        for marks in self.unmeasured.assumed.values_mut() {
            if runner_rollback::RULE_MARKS.iter().any(|rule| marks.contains(rule)) {
                marks.insert(a);
            }
        }
    }

    /// The sequences served to every later test (`runner_rollback::RULE_MARKS`), but those in `served_again`, lose their marks;
    /// the caller refuses them (`Unkept::ended_by_test`).
    fn end_rule_marks(&mut self, served_again: &[Key]) -> Vec<Key> {
        let again: Vec<Key> = served_again.iter().map(|k| loose(&k.0, &k.1)).collect();
        let ended: Vec<Key> = self
            .unmeasured
            .assumed
            .iter()
            .filter(|(key, marks)| {
                !again.contains(*key) && runner_rollback::RULE_MARKS.iter().any(|a| marks.contains(a))
            })
            .map(|(key, _)| key.clone())
            .collect();
        for key in &ended {
            self.unmeasured.assumed.remove(key);
        }
        ended
    }

    /// From now on the calls on sequence `key` pass through `a`, the second assumption of `Left::KeptOn`.
    fn assume_kept_on(&mut self, key: &Key, a: Assumption) {
        let target = self.engine.target.as_ref();
        let inherited = al_version::runner_function_range_commit_measured(target)
            .is_some_and(|r| al_builtins::assumptions::inherited_noted(target, r.source));
        self.assume_sequence(key, a);
        if inherited {
            self.assume_sequence(key, Assumption::VersionInheritsNearestMeasured);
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
        self.mark_later_codeunit_sequences();
    }

    /// What earlier codeunits' rules decided for the sequences this session holds (`restore_baseline`): every call on
    /// them passes through the assumption noted beside them, in the codeunit's OnRun and in its tests.
    pub(crate) fn mark_later_codeunit_sequences(&mut self) {
        for (k, a) in self.later_codeunit_sequences.clone() {
            self.assume_sequence(&k, a);
        }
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
        if self.access_notes.from_tests.contains(&key) {
            assume(Assumption::DisabledTestSequenceNextCodeunit);
        }
        Ok(())
    }
}
