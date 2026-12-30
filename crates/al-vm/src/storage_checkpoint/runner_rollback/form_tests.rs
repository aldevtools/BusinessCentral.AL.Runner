//! The forms of [`Log::form_cells`] and what stands beside each: a test that fails, steps inside a report, and a row under
//! TransactionModel::AutoRollback. The whole runs are in alrunner-cli `tests/cli/sequence_after_failed_test.rs`.

use super::tests::{facts, key, stretch};
use super::*;

const FAILED: TestEnd = TestEnd::FailedTrusted;
const KEPT_RC: Left = Left::Kept(Assumption::RunnerFunctionRangeCommit);

fn failing(k: &Key, form_cells: bool) -> Facts<'_> {
    Facts {
        range_commit_cells: true,
        first_test: false,
        form_cells,
        ..facts(Kind::Sequence, k, FAILED)
    }
}

fn found(k: &Key) -> Stretch {
    stretch(Kind::Sequence, k, &[("Exists", 0)], 0)
}

/// A log in its first test, on a version with the cells (`form_cells`) or without.
fn log(form_cells: bool) -> Log {
    let mut log = Log::of_runner(form_cells);
    log.begin_tests();
    log.begins_test(5);
    log.note_rows(5);
    log
}

fn range(log: &mut Log) {
    log.call(Kind::Sequence, "Range", key("c"));
    log.drew();
}

#[test]
fn a_failed_test_keeps_its_draws_and_one_fact_flipped_each() {
    let own = key("c");
    for (calls, commits) in [
        (vec![("Next", 0)], 0),
        (vec![("Next", 1), ("Next", 2)], 2),
        (vec![("Range", 0)], 0),
    ] {
        let mut test = stretch(Kind::Sequence, &own, &calls, commits);
        test.wrote = true;
        assert_eq!(left(&failing(&own, true), &found(&own), &test), KEPT_RC, "{calls:?}");
        assert_eq!(left(&failing(&own, false), &found(&own), &test), Left::Unmeasured);
        let untrusted = Facts {
            end: TestEnd::Other,
            ..failing(&own, true)
        };
        assert_eq!(left(&untrusted, &found(&own), &test), Left::Unmeasured);
    }
    let why = |f: &dyn Fn(&mut Stretch)| {
        let mut test = stretch(Kind::Sequence, &own, &[("Range", 0)], 0);
        f(&mut test);
        assert_eq!(left(&failing(&own, true), &found(&own), &test), Left::Unmeasured);
        not_kept(&failing(&own, true), &found(&own), &test).to_string()
    };
    assert_eq!(why(&|t| t.beyond = Beyond::Run), "a failed test that ran a codeunit");
    assert_eq!(
        why(&|t| t.beyond = Beyond::TrappedError),
        "a failed test that trapped an error before"
    );
    assert_eq!(why(&|t| t.beyond = Beyond::Report), "a failed test that ran a report");
    assert_eq!(why(&|t| t.open_draws = 1), "a Next or Range that took no number");
    assert_eq!(why(&|t| t.other = Some(NotKept::XmlPort)), "an XMLport run");
    assert_eq!(
        why(&|t| t.auto_rollback = true),
        "a step under a TransactionModel other than AutoCommit"
    );
}

/// F3: what a failed test tells the tests after it, and the form their readers pass through.
#[test]
fn a_failed_test_before_the_draws_is_no_other_step() {
    let after = |form_cells, body: &dyn Fn(&mut Log)| {
        let mut log = log(form_cells);
        body(&mut log);
        let test = log.end_test();
        log.note_ended(Some(test), Some(FAILED));
        let shapes = log.shapes_with(&Stretch::default(), TestEnd::Passed);
        (log.other_before().is_none(), shapes.into_iter().collect::<Vec<_>>())
    };
    let failed = vec![Assumption::RunnerFunctionFailedTest];
    assert_eq!(after(true, &|_| {}), (true, failed.clone()));
    assert_eq!(after(true, &|log| log.note_rows(6)), (true, failed.clone()));
    assert_eq!(after(true, &range), (true, failed));
    assert_eq!(after(false, &|_| {}), (false, vec![]));
    assert!(!after(true, &|log| log.went_beyond(Beyond::Run, false)).0);
    assert!(!after(true, &|log| log.other_step(NotKept::PageOperation)).0);
}

/// F4: a failed test between the draws and a read ends nothing when it changed nothing.
#[test]
fn a_failed_test_that_changed_nothing_ends_no_draws() {
    let ends = |form_cells, end, body: &dyn Fn(&mut Log)| {
        let mut log = log(form_cells);
        let kept = Sequence {
            increment: 1,
            seed: 100,
            last: Some(103),
        };
        log.keep(key("c"), kept.clone(), kept);
        body(&mut log);
        let test = log.end_test();
        let unread = log.failed_unread(Some(&test), Some(end));
        (unread, log.note_ended(Some(test), Some(end)))
    };
    assert_eq!(ends(true, FAILED, &|_| {}), (true, None));
    // A read of the kept sequence: M1 of corpus PR 2379, on every version, without the form's mark.
    let read = |log: &mut Log| log.call(Kind::Sequence, "Current", key("c"));
    assert_eq!(ends(true, FAILED, &read), (false, None));
    assert_eq!(ends(false, FAILED, &read), (false, None));
    let ended = (false, Some(NotKept::TestFailed));
    assert_eq!(ends(false, FAILED, &|_| {}), ended);
    assert_eq!(ends(true, TestEnd::Other, &|_| {}), ended);
    assert_eq!(ends(true, FAILED, &|log| log.note_rows(6)), ended);
    assert_eq!(ends(true, FAILED, &|log| log.commit(Committed::Statement)), ended);
    assert_eq!(ends(true, FAILED, &range), ended);
    assert!(ends(true, FAILED, &|log| log.begins_auto_rollback()).1.is_some());
}

/// R: a report the test starts, with `body` in it.
#[test]
fn steps_inside_a_report_and_one_fact_flipped_each() {
    let ran = |form_cells, steps_call, caller, body: &dyn Fn(&mut Log)| {
        let mut log = log(form_cells);
        (log.measured_report_call, log.steps_report_call) = (true, steps_call);
        log.report_begins(None, caller);
        body(&mut log);
        log.report_ended(false);
        let test = log.end_test();
        let shaped = test.shapes.contains(&Assumption::RunnerFunctionReportSteps);
        (shaped, test.only_draws_and_rows().err())
    };
    let (test, inside) = (ReportCaller::Test, Some(NotKept::InsideReport));
    let commit = |log: &mut Log| log.commit(Committed::Statement);
    let steps: [&dyn Fn(&mut Log); 4] = [
        &commit,
        &|log| log.went_beyond(Beyond::Run, true),
        &|log| log.went_beyond(Beyond::TrappedError, true),
        &|log| {
            log.report_begins(None, ReportCaller::Report);
            log.commit(Committed::Statement);
            log.report_ended(false);
        },
    ];
    for step in steps {
        assert_eq!(ran(true, true, test, step), (true, None));
        assert_eq!(ran(false, true, test, step), (false, inside.clone()));
        assert_eq!(ran(true, false, test, step), (false, inside.clone()));
        assert_eq!(ran(true, true, ReportCaller::Other, step), (false, inside.clone()));
    }
    // A plain report has no form.
    assert_eq!(ran(true, true, test, &|_| {}), (false, None));
    // Inside the codeunit or the inner report that the report runs.
    for step in [Beyond::Run, Beyond::TrappedError, Beyond::Report] {
        assert_eq!(ran(true, true, test, &|log| log.went_beyond(step, false)).1, inside);
    }
    // An inner report by a call whose report may have no steps.
    let modal = |log: &mut Log| {
        log.steps_report_call = false;
        log.report_begins(None, ReportCaller::Report);
    };
    assert_eq!(ran(true, true, test, &modal).1, inside);
}

/// M: a test under AutoRollback that wrote a row.
#[test]
fn a_row_under_auto_rollback_is_no_other_step_for_the_draws_after_it() {
    let after = |form_cells, body: &dyn Fn(&mut Log)| {
        let mut log = log(form_cells);
        log.begins_auto_rollback();
        log.note_rows(6);
        body(&mut log);
        let test = log.end_test();
        let ends = log.note_ended(Some(test), Some(TestEnd::Passed));
        assert_eq!(ends, Some(NotKept::TransactionModel));
        log.other_before().is_none()
    };
    assert!(after(true, &|_| {}));
    assert!(!after(false, &|_| {}));
    assert!(!after(true, &range));
    assert!(!after(true, &|log| log.call(Kind::Sequence, "Current", key("c"))));
    assert!(!after(true, &|log| log.commit(Committed::Statement)));
    assert!(!after(true, &|log| log.went_beyond(Beyond::Run, false)));
}
