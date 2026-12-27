//! What a failed test of a codeunit under TestIsolation = Codeunit leaves of the number sequences for the later tests of
//! the codeunit ([`CodeunitSequences::after_test`]).
//!
//! Main's rule: a failed test takes back every NumberSequence.Insert since the codeunit's tests began
//! (tests/al-language-isolation-probe/src/IsolProbeAfterRollback.Codeunit.al:58-69 S3 inserts, :72-79 S4 fails after a
//! Get, :117-123 S8 finds the sequence gone, under runner 61301). After a Commit() in a test method body of the codeunit
//! the new sequences are refused for the later tests, and a sequence that existed when the tests began and was changed is
//! refused too. Without a Commit(), the take-back runs only after a failed test that reached no table or reached tables
//! through Record reads and writes alone ([`Reached`]); after any other access the new sequences are refused.
//!
//! Under the runners of [`failed_test_runner_measured`] the one-owner model of al-vm `sequence_tx.rs` answers instead
//! (corpus PRs 1465, 1468, 1572, 1647, 1713 and 1827; assumption `sequence-after-failed-test`) for a trusted failure its body
//! raised under TransactionModel AutoCommit, when every new sequence was inserted under AutoCommit; main's rule answers
//! the rest. The bindings a failed test leaves on a global of the test codeunit are kept in `runtime/run.rs`
//! `left_bindings` (assumption `binding-after-failed-test`). Entry points: `CodeunitSequences`, `noting_body`,
//! `failed_test_runner_measured`.

use al_builtins::native::Signal;
use al_vm::{DataAccess, Reached, SequenceStart, Session, TxModel};

use super::TestIsolation;

/// The runner codeunit of corpus PR 1465 with TestIsolation = Codeunit (tests/al-language-isolation-probe/src/
/// corpus:"Isol Probe Runner Codeunit"), matched by object id and name.
const PROBE_CODEUNIT_RUNNER: (u32, &str) = (61_301, "Isol Probe Runner Codeunit");

/// Whether corpus PR 1465 measured what a failed test leaves under this runner: TestIsolation = Codeunit, not on the
/// TestRunnerHub (`hub`) and not in a scratch run (`execute`), under runner codeunit 130450 (by object id), the probe's
/// runner 61301 (`runner`: object id and name), or al-runner's own runner (`runner` `None`). The own runner replays the
/// steps of runner 130450 around each test (ADR-066 decision 6, `TestRunner::Builtin`), so the cells measured under 130450
/// hold for it.
pub fn failed_test_runner_measured(
    isolation: TestIsolation,
    runner: Option<(u32, &str)>,
    hub: bool,
    execute: bool,
) -> bool {
    let runner_measured = match runner {
        None => true,
        Some((id, _)) if id == crate::runtime::MICROSOFT_ISOL_CODEUNIT => true,
        Some((id, name)) => id == PROBE_CODEUNIT_RUNNER.0 && name.eq_ignore_ascii_case(PROBE_CODEUNIT_RUNNER.1),
    };
    isolation == TestIsolation::Codeunit && !hub && !execute && runner_measured
}

/// Whether corpus PR 1827 measured the commit runner 130450 runs after a passing test (RcFixture.al header, RC1-RC20, BC
/// 27.5, 28.5 and 29.0, BcContainerHelper's route): runner codeunit 130450 by object id, or al-runner's own runner, which
/// replays its steps (ADR-066 decision 6). Runner 61301 and the other runners are not measured. Read only on that route
/// (`runtime/run.rs` begins the model with it there); elsewhere [`CodeunitSequences::begin`] begins it after OnRun with
/// the runner's commit not measured.
pub fn runner_commit_measured(runner: Option<(u32, &str)>) -> bool {
    match runner {
        None => true,
        Some((id, _)) => id == crate::runtime::MICROSOFT_ISOL_CODEUNIT,
    }
}

/// The number sequences of one test codeunit under TestIsolation = Codeunit when its tests began (after OnRun), and what
/// its tests did since.
pub struct CodeunitSequences {
    start: SequenceStart,
    /// The runner is one [`failed_test_runner_measured`] names.
    measured: bool,
    /// A commit ran inside a test method body of the codeunit (its AL Commit(), or one its code causes); the runner's own
    /// commits around the method do not count.
    committed: bool,
    /// Every sequence a test body inserted since `start` was inserted under TransactionModel AutoCommit.
    autocommit_inserts: bool,
    /// The last test method body ([`noting_body`]), until [`CodeunitSequences::after_test`] reads it.
    body: Option<Body>,
}

/// What one test method body did.
struct Body {
    /// It ran under TransactionModel AutoCommit.
    autocommit: bool,
    /// Its call returned an AL error (an `Error()` or a runtime error it did not catch).
    raised: bool,
    /// [`Session::data_access`] when it began and when it ended.
    access: (DataAccess, DataAccess),
}

impl Body {
    fn reached(&self) -> Reached {
        Reached::of(&self.access.0, &self.access.1)
    }

    /// Every cell of corpus PR 1465 fails by an error its body raised, in a test with TransactionModel AutoCommit.
    fn measured_failure(&self) -> bool {
        self.raised && self.autocommit
    }
}

/// Runs `body`, a test method's body under TransactionModel `model`, and notes in `sequences` what it did.
pub fn noting_body<V>(
    session: &mut Session,
    sequences: Option<&mut CodeunitSequences>,
    model: TxModel,
    body: impl FnOnce(&mut Session) -> Result<V, Signal>,
) -> Result<V, Signal> {
    // Where a NumberSequence.Insert and its Commit ran decides what the next codeunit finds (runtime/numbers_taken.rs).
    let body = |s: &mut Session| s.at_sequence_site(al_vm::SequenceSite::TestBody, body);
    let body = |session: &mut Session| crate::effect_check::checked(session, body);
    let Some(sequences) = sequences else {
        // Under Disabled isolation the transaction ends and bodies are noted alone (`runtime/run.rs` `start_isolation`).
        session.note_body(true);
        let out = body(session);
        session.note_body(false);
        return out;
    };
    let before = session.sequences_at_start();
    let (commits, access) = (session.commits, session.data_access());
    session.note_body(true);
    let out = body(session);
    session.note_body(false);
    let autocommit = model == TxModel::AutoCommit;
    sequences.committed |= session.commits > commits;
    sequences.autocommit_inserts &= autocommit || session.sequences_inserted_since(&before).is_empty();
    sequences.body = Some(Body {
        autocommit,
        raised: out.as_ref().is_err_and(|e| e.raised().is_some()),
        access: (access, session.data_access()),
    });
    out
}

impl CodeunitSequences {
    /// The sequences now, as the codeunit's tests begin; `measured`: [`failed_test_runner_measured`].
    pub fn begin(session: &mut Session, measured: bool) -> CodeunitSequences {
        session.note_tx_ends(measured);
        // Under BcContainerHelper's route the run begins the codeunit's transaction before OnRun (`runtime/run.rs`).
        if measured && !session.sequence_tx_active() {
            session.begin_sequence_tx(false, true);
        }
        CodeunitSequences {
            start: session.sequences_at_start(),
            measured,
            committed: false,
            autocommit_inserts: true,
            body: None,
        }
    }

    /// The last test method body failed the way every cell of corpus PR 1465 does: by an error it raised, under
    /// TransactionModel AutoCommit (al-testrun `runtime/run.rs` `left_bindings` reads it too).
    pub fn body_failed_as_measured(&self) -> bool {
        self.body.as_ref().is_some_and(Body::measured_failure)
    }

    /// A test ended; `failed`: it failed, `trusted`: and its failure ran after no refused step (ADR-083).
    pub(super) fn after_test(&mut self, session: &mut Session, failed: bool, trusted: bool, routine: &str) {
        let body = self.body.take();
        // DE (corpus PR 1573, SqExistingRestart.al:2487) measures the Delete an asserterror undid only in a test that fails.
        let deletes_undone = session.take_deletes_undone();
        if !failed {
            for key in deletes_undone {
                let why = format!(
                    "a test of this codeunit, {routine}, passed after an asserterror undid the Delete of number \
                     sequence '{}': what that leaves of the sequence is measured only in a test that fails after the asserterror",
                    key.1
                );
                session.refuse_unmeasured_sequence(&key, why);
            }
            return;
        }
        // The one-owner model (al-vm `sequence_tx.rs`) answers a trusted failure raised by the body under AutoCommit, with
        // every new sequence inserted under AutoCommit, under the runners of `failed_test_runner_measured`.
        let measured = body
            .as_ref()
            .filter(|b| self.measured && self.autocommit_inserts && trusted && b.measured_failure());
        let reached = body.as_ref().map(Body::reached);
        let mains_pinned = !self.committed && matches!(reached, Some(Reached::RecordReads | Reached::RecordWrites));
        if measured.is_some() && session.sequence_tx_failed_test(mains_pinned) {
            return;
        }
        // The model gave up or does not answer this failure: main's rule, from now on to the codeunit's end.
        session.sequence_tx_give_up();
        self.mains_rule(session, reached, routine);
    }

    /// Main's rule (module doc); `reached`: what the failed test's body reached, `None` when no body ran.
    fn mains_rule(&self, session: &mut Session, reached: Option<Reached>, routine: &str) {
        let start = &self.start;
        let new = session.sequences_inserted_since(start);
        for key in &new {
            let why = if self.committed {
                format!(
                    "a test of this codeunit, {routine}, failed after number sequence '{}' was inserted and a test of the \
                     codeunit ran a Commit() since its tests began: what the rollback of the failed test leaves of it under \
                     TestIsolation = Codeunit is not measured for what the tests reached around their commits (only the \
                     shapes of corpus PRs 1465, 1468 and 1572 are)",
                    key.1
                )
            } else if matches!(
                reached,
                Some(Reached::Other | Reached::RefOpenOnly | Reached::RefReads | Reached::RefWrites)
            ) {
                format!(
                    "a test of this codeunit, {routine}, failed after number sequence '{}' was inserted, and it reached the \
                     database other than by Record reads and writes (a temporary record, a RecordRef, a Query, a page, \
                     IsolatedStorage or another session builtin): what the rollback of the failed test leaves of the sequence \
                     under TestIsolation = Codeunit is not measured (only no table access, or Record reads and writes, is)",
                    key.1
                )
            } else if session.sequence_left_by_failure(key) {
                format!(
                    "a test of this codeunit, {routine}, failed after an earlier failed test of the codeunit left number \
                     sequence '{}': what a second failed test leaves of it under TestIsolation = Codeunit is not measured",
                    key.1
                )
            } else {
                continue;
            };
            session.refuse_unmeasured_sequence(key, why);
        }
        if session.drop_sequences_inserted_since(start) != Some(false) {
            return;
        }
        for key in session.unkept_sequences_since(start) {
            let why = format!(
                "a test of this codeunit, {routine}, failed after number sequence '{}', which existed when the codeunit's \
                 tests began, was restarted, deleted or changed: what the rollback of the failed test leaves of it under \
                 TestIsolation = Codeunit is not measured (only a new NumberSequence.Insert is)",
                key.1
            );
            session.refuse_unmeasured_sequence(&key, why);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_runners_of_the_probe_are_measured() {
        let m = |iso, runner, hub, execute| failed_test_runner_measured(iso, runner, hub, execute);
        let probe = Some((61_301, "Isol Probe Runner Codeunit"));
        assert!(m(TestIsolation::Codeunit, None, false, false));
        assert!(m(
            TestIsolation::Codeunit,
            Some((130_450, "Test Runner - Isol. Codeunit")),
            false,
            false
        ));
        assert!(m(TestIsolation::Codeunit, probe, false, false));
        assert!(!m(
            TestIsolation::Codeunit,
            Some((61_301, "Another Runner")),
            false,
            false
        ));
        assert!(!m(
            TestIsolation::Codeunit,
            Some((50_999, "Isol Probe Runner Codeunit")),
            false,
            false
        ));
        assert!(!m(TestIsolation::Codeunit, None, true, false));
        assert!(!m(TestIsolation::Codeunit, None, false, true));
        assert!(!m(TestIsolation::Function, None, false, false));
        assert!(!m(TestIsolation::Disabled, probe, false, false));
    }
}
