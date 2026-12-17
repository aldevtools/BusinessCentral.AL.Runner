//! Test isolation: what the test runner resets between the test methods of a test codeunit.
//!
//! BC's test runner codeunits carry a `TestIsolation` property. The corpus nightly pins two of its three
//! values; all three and a runner without the property are the probe of corpus writer SD (tests/al-language-isolation-probe,
//! runners 61300, 61301, 61304 and 61305, measured on real BC 27.5, 28.5 and 29.0 on Windows containers).
//!
//! | Value | Database between test methods | Pinned by |
//! |---|---|---|
//! | `Codeunit` | kept, and undone when the codeunit ends | the whole corpus runs under it (Microsoft's `Test Runner - Isol. Codeunit`, 130450); `T5` of the isolation probe fails under it |
//! | `Function` | returned to its state after `OnRun` | isolation probe `T5` and `T6` |
//! | `Disabled` | nothing is undone, not even across codeunits, but a failed test's writes since its last `Commit()` | corpus PR 735 (IsolProbeWriter, IsolProbeReader, SdIsolCommitError, SdIsolCommitReader under runner 61304) |
//!
//! BC's TestRunnerHub (the corpus CI on BC 28 and later, for a codeunit without handlers) takes the isolation from the
//! test codeunit's `RequiredTestIsolation` instead (`RunOptions::required_isolation`). There a `Commit()` inside a test
//! is an inner commit: Function still returns the next test to the start, Codeunit still undoes everything when the
//! codeunit ends, and Disabled keeps everything for the later codeunits (corpus
//! the file header of corpus:"LT QU Codeunit A").
//!
//! Under every value the test codeunit's instance is reused across its methods: AL globals and
//! single-instance codeunits keep their values from one test to the next (probe `T2` to `T4`), and
//! `OnRun` runs once on that instance (`T7`). That is why a test codeunit, never a single test
//! method, is the **unit** of scheduling: methods of one codeunit see each other's AL state, so
//! they cannot run in parallel on forks of it. Only the database is reset per method, and that is
//! a restore of a persistent-map root (ADR-004), O(1).
//!
//! A unit starts from a fork of the shared install baseline ([`al_vm::Baseline`], also O(1)) and
//! shares nothing mutable with another unit; the parallel scheduler (not built yet) runs units on
//! threads and needs nothing else from this module.
//!
//! TestIsolation of the runner codeunit; Checkpoint for Function isolation (it also puts back what SaveValues pages
//! stored, `Checkpoint::put_back_page_values`); `after_test` hands keys
//! and sequences whose rollback is not measured to the session (al-vm `storage_checkpoint.rs`). Entry
//! points: `TestIsolation`, `runner_isolation`, `Checkpoint`, `after_test`.

mod failed_test;

use al_vm::Session;
pub use failed_test::{CodeunitSequences, failed_test_runner_measured, noting_body, runner_commit_measured};

/// The `TestIsolation` property of a test runner codeunit.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Default)]
pub enum TestIsolation {
    /// Nothing is rolled back between tests or test codeunits.
    Disabled,
    /// The database is rolled back when the test codeunit ends. The default of this runner,
    /// because every corpus oracle was recorded under `Test Runner - Isol. Codeunit`.
    #[default]
    Codeunit,
    /// The database is rolled back to its state after `OnRun` when each test method ends.
    Function,
}

impl TestIsolation {
    /// The value a `TestIsolation = X;` property or a `--isolation` flag names.
    pub fn parse(text: &str) -> Option<TestIsolation> {
        match text.trim().trim_matches(['"', '\'']).to_ascii_lowercase().as_str() {
            "disabled" => Some(TestIsolation::Disabled),
            "codeunit" => Some(TestIsolation::Codeunit),
            "function" => Some(TestIsolation::Function),
            _ => None,
        }
    }

    pub fn name(self) -> &'static str {
        match self {
            TestIsolation::Disabled => "Disabled",
            TestIsolation::Codeunit => "Codeunit",
            TestIsolation::Function => "Function",
        }
    }
}

/// The isolation a test runner codeunit of the compiled program asks for: its `TestIsolation`
/// property. The runner's AL (it calls the platform's test tool) is never run; only the property
/// is read, because this harness is the runner (corpus tests/al-language-isolation-probe, whose
/// `-testRunnerCodeunitId` runners differ from each other in nothing but this property).
///
/// A runner without the property runs as `Disabled`, as Microsoft's documentation says and the probe measured.
pub fn runner_isolation(lowered: &al_sema::lower::Lowered, runner: u32) -> Result<TestIsolation, String> {
    let Some(o) = lowered
        .program
        .objects
        .heads()
        .iter()
        .find(|o| o.is_kind(al_ir::ObjKind::Codeunit) && o.id == Some(runner))
    else {
        return Err(format!("test runner codeunit {runner} is not in the compiled apps"));
    };
    let property = |name: &str| {
        o.properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case(name))
            .map(|(_, v)| v.as_str())
    };
    if !property("Subtype").is_some_and(|v| v.trim().eq_ignore_ascii_case("TestRunner")) {
        return Err(format!(
            "codeunit {runner} {} is not a test runner (Subtype = TestRunner)",
            o.name
        ));
    }
    match property("TestIsolation") {
        Some(v) => TestIsolation::parse(v)
            .ok_or_else(|| format!("test runner {runner} {}: unknown TestIsolation `{v}`", o.name)),
        // A runner without the property gave exactly the rows of the Disabled runner on BC 27.5, 28.5 and 29.0 (corpus PR
        // 735, corpus:"LT DJ Isol Runner No Property", runner 61305 against 61304;
        // measured on Windows containers by writer SD; the nightly does not run it yet).
        None => Ok(TestIsolation::Disabled),
    }
}

/// Where a unit's database returns to when a test method ends. Cheap: the clone of a persistent
/// map. Taken once per unit, after `OnRun` (probe `T6`: the rollback target is the state after
/// `OnRun`, not before it).
pub struct Checkpoint {
    data: al_data::memory::MemStore,
    storage: al_vm::StorageCheckpoint,
    /// What the SaveValues pages had stored at the checkpoint ([`Checkpoint::put_back_page_values`]); `None` in a scratch
    /// run and outside the tests of a codeunit (`baseline_roots.rs`).
    page_values: Option<al_vm::PageValuesCheckpoint>,
}

impl Checkpoint {
    /// The session's committed data now.
    pub fn take(session: &mut Session) -> Checkpoint {
        session.commit_transaction();
        session.media_checkpoint();
        let storage = session.storage_checkpoint();
        Checkpoint {
            data: al_data::SnapshotStore::snapshot(session.store_mut()),
            storage,
            page_values: None,
        }
    }

    /// The checkpoint of a codeunit's tests, with what its SaveValues pages hold (al-vm `Session::begin_page_values`).
    pub fn with_page_values(self, page_values: Option<al_vm::PageValuesCheckpoint>) -> Checkpoint {
        Checkpoint { page_values, ..self }
    }

    /// What the pages with SaveValues stored during a test goes back to the checkpoint when the test ends, under `runner`
    /// (assumption `page-save-values-function-isolation`, corpus PR 2030; al-vm `pages/open/values_test_end.rs` holds the
    /// measured shapes).
    fn put_back_page_values(&self, session: &mut Session, runner: al_vm::FunctionRunner, end: al_vm::TestEnd) {
        if let Some(page_values) = &self.page_values {
            session.put_back_page_values(page_values, runner, end);
        }
    }

    /// Discards everything since: the open transaction, and any commit the test made. The isolated storage and the
    /// number sequences stay as the test left them.
    pub fn restore(&self, session: &mut Session) {
        session.rollback_transaction();
        session.crm_restored();
        al_data::SnapshotStore::restore(session.store_mut(), self.data.clone());
        session.restore_media_checkpoint();
    }

    /// [`Checkpoint::restore`] as a test runner codeunit with TestIsolation = Function does it: the isolated storage and
    /// the number sequences go back too. Measured for a new key's `IsolatedStorage.Set` and a new sequence's
    /// `NumberSequence.Insert` (corpus PR 735, corpus:"LT DJ Isol After Rollback"
    /// S7-S9 fail under runner 61300), while AutoIncrement counters and row versions are not reset (S5, S6 pass: the
    /// store's counters are not part of the snapshot). `None`: neither changed; otherwise the keys and sequences that
    /// were there before the test and changed, which the probe does not measure.
    /// `end`: how the test ended, under a runner corpus PR 1624 ran (`runner_rollback.rs` in al-vm); `None` otherwise.
    pub fn restore_for_runner(&self, session: &mut Session, end: Option<al_vm::TestEnd>) -> Option<al_vm::Unkept> {
        self.restore(session);
        session.restore_storage_checkpoint(&self.storage, end)
    }

    /// [`Checkpoint::restore`] as BC's TestRunnerHub with RequiredTestIsolation = Function does it: the isolated storage
    /// keys cells K4 and K5 of corpus PR 1749 measure go back too (al-vm `storage_checkpoint/hub_rollback.rs`); every
    /// other key and the number sequences stay as the test left them (not measured there).
    pub fn restore_for_hub(&self, session: &mut Session, end: al_vm::TestEnd) {
        self.restore(session);
        session.restore_hub_keys(&self.storage, end);
    }
}

/// Whether the cells of corpus PR 1624 hold for this runner with TestIsolation = Function: al-runner's own runner
/// (`None`, `--isolation test`), which replays the steps of runner 130450 around each test (ADR-066 decision 6), as the
/// probe's runner 61300 is runner 130450 with TestIsolation = Function
/// (the file header of corpus:"Isol Probe Runner Function"). A runner codeunit of the compiled
/// apps runs its own AL around the tests, which no body comparison checks here: main's refusal.
pub fn runner_function_measured(runner: Option<(u32, &str)>) -> bool {
    runner.is_none()
}

/// How a test ended, for what its end puts back ([`after_test`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TestEnding {
    Passed,
    /// `trusted`: the failure is an error the body raised, after no refused step (ADR-083).
    Failed {
        trusted: bool,
    },
    /// Refused before or while it ran.
    NotRun,
}

/// What the end of a test puts back besides its transaction, by the runner's TestIsolation. Under Function the
/// checkpoint (with the isolated storage and the number sequences for a runner codeunit, `runner_function`). Under
/// Codeunit (`sequences`) what a failed test leaves of the number sequences (`CodeunitSequences::after_test`;
/// `trusted`: the failure ran after no refused step, ADR-083).
///
/// A key or a sequence whose state after that rollback is not measured (it was there before and the test changed it) is
/// handed to the session: a later test of the codeunit that calls IsolatedStorage or NumberSequence on it is refused at
/// that call, and every other later test runs (al-runner issue 8002). The run ends these refusals when the codeunit's
/// tests end ([`Session::clear_unmeasured`]).
pub fn after_test(
    session: &mut Session,
    checkpoint: Option<&Checkpoint>,
    runner_function: Option<bool>,
    sequences: Option<&mut CodeunitSequences>,
    ending: TestEnding,
    routine: &str,
) {
    if let Some(cp) = checkpoint {
        // How the test ended, for what its end puts back of a key or sequence there before.
        let end = match ending {
            TestEnding::Passed => al_vm::TestEnd::Passed,
            TestEnding::Failed { trusted: true } => al_vm::TestEnd::FailedTrusted,
            TestEnding::Failed { trusted: false } | TestEnding::NotRun => al_vm::TestEnd::Other,
        };
        let Some(probe_ran) = runner_function else {
            // BC's TestRunnerHub: the keys cells K4 and K5 of corpus PR 1749 measure are put back; the tests of the
            // codeunit up to its thirtieth read them through assumption hub-function-storage.
            cp.restore_for_hub(session, end);
            cp.put_back_page_values(session, al_vm::FunctionRunner::Hub, end);
            // BC's TestRunnerHub: the number sequences the later tests may not use (al-vm `hub_sequences.rs`, issue 9250).
            session.refuse_hub_sequences(|key| {
                format!(
                    "number sequence '{}' was inserted or changed by this codeunit's OnRun or changed by an earlier test of it, \
                     {routine}: what BC's TestRunnerHub under RequiredTestIsolation = Function leaves of it is not \
                     stable or not measured (corpus issues 1595 and 1614)",
                    key.1
                )
            });
            return;
        };
        // A new key's IsolatedStorage.Set and a new NumberSequence.Insert are rolled back
        // (corpus:"LT DJ Isol After Rollback" S1-S9 under runner 61300); a key or sequence there before, by the cells of
        // corpus PR 1624 (al-vm `storage_checkpoint/runner_rollback.rs`).
        if probe_ran {
            cp.put_back_page_values(session, al_vm::FunctionRunner::Own, end);
        }
        session.runner_log_ending_test(routine);
        let Some(unkept) = cp.restore_for_runner(session, probe_ran.then_some(end)) else {
            return;
        };
        let why = |name: &str| {
            format!(
                "an earlier test of this codeunit, {routine}, changed isolated storage key '{name}' that existed before \
                 it: what the rollback of TestIsolation = Function leaves of it is not measured (only a new key's \
                 IsolatedStorage.Set and the shapes of assumption runner-function-storage are)"
            )
        };
        // A sequence's refusal names the first shape no cell has (al-vm `storage_checkpoint/runner_rollback.rs` `NotKept`).
        let shape_of = |key: &(String, String)| {
            let shape = unkept.why.iter().find(|(k, _)| k == key).map(|(_, why)| why.as_str());
            // `restore_storage_checkpoint` gives every unkept sequence its reason; the suite runs with this check.
            debug_assert!(shape.is_some(), "no reason for the unkept number sequence '{}'", key.1);
            shape.unwrap_or_default()
        };
        let sequence_why = |key: &(String, String)| {
            let shape = shape_of(key);
            format!(
                "an earlier test of this codeunit, {routine}, changed number sequence '{}' that existed before it: what \
                 the rollback of TestIsolation = Function leaves of it is not measured; no cell has {shape}",
                key.1
            )
        };
        for slot in &unkept.isolated {
            session.refuse_unmeasured_key(slot, why(&slot.1));
        }
        for key in &unkept.sequences {
            session.refuse_unmeasured_sequence(key, sequence_why(key));
        }
        // The cells read a served key or sequence in the next test only: from the test after it on, main's refusal.
        for slot in &unkept.served_isolated {
            session.refuse_key_after_next_test(slot, why(&slot.1));
        }
        for key in &unkept.served_sequences {
            session.refuse_sequence_after_next_test(key, sequence_why(key));
        }
        // No cell has a test between the draws and a read that failed or did another step (review of PR 10908, MED 3).
        for key in &unkept.ended_by_test {
            session.refuse_unmeasured_sequence(
                key,
                format!(
                    "an earlier test of this codeunit changed number sequence '{}', and then {routine} ran: what the \
                     later tests read of it is not measured; no cell of assumption runner-function-range-commit has {} \
                     between the draws and a read",
                    key.1,
                    shape_of(key)
                ),
            );
        }
        return;
    }
    if let Some(sequences) = sequences {
        let failed = matches!(ending, TestEnding::Failed { .. });
        sequences.after_test(session, failed, ending == TestEnding::Failed { trusted: true }, routine);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_the_three_values_in_any_case_and_refuses_the_rest() {
        assert_eq!(TestIsolation::parse("Function"), Some(TestIsolation::Function));
        assert_eq!(TestIsolation::parse(" codeunit "), Some(TestIsolation::Codeunit));
        assert_eq!(TestIsolation::parse("DISABLED"), Some(TestIsolation::Disabled));
        assert_eq!(TestIsolation::parse("Test"), None);
    }

    fn lowered(src: &str) -> al_sema::lower::Lowered {
        al_sema::lower::compile(
            vec![al_sema::workspace::AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), src.into())],
            }],
            &Default::default(),
        )
        .1
    }

    // corpus tests/al-language-isolation-probe/src/IsolProbeRunnerFunction.Codeunit.al:13 and
    // IsolProbeRunnerCodeunit.Codeunit.al:11.
    #[test]
    fn a_runners_isolation_is_its_property() {
        let l = lowered(
            "codeunit 61300 F { Subtype = TestRunner; TestIsolation = Function; }
             codeunit 61301 C { Subtype = TestRunner; TestIsolation = Codeunit; }
             codeunit 61304 D { Subtype = TestRunner; TestIsolation = Disabled; }
             codeunit 61305 N { Subtype = TestRunner; }
             codeunit 61306 T { Subtype = Test; }",
        );
        assert_eq!(runner_isolation(&l, 61300), Ok(TestIsolation::Function));
        assert_eq!(runner_isolation(&l, 61301), Ok(TestIsolation::Codeunit));
        assert_eq!(runner_isolation(&l, 61304), Ok(TestIsolation::Disabled));
        // corpus:"LT DJ Isol Runner No Property" (corpus PR 735): the rows of the Disabled runner.
        assert_eq!(runner_isolation(&l, 61305), Ok(TestIsolation::Disabled));
        assert!(runner_isolation(&l, 61306).unwrap_err().contains("not a test runner"));
        assert!(
            runner_isolation(&l, 1)
                .unwrap_err()
                .contains("not in the compiled apps")
        );
    }

    #[test]
    fn the_default_is_codeunit_isolation() {
        assert_eq!(TestIsolation::default(), TestIsolation::Codeunit);
    }
}
