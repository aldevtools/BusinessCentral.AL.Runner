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
    assert!(why(&|t| t.beyond = Beyond::Run).starts_with("a failed test with a Codeunit.Run, but one run"));
    assert!(why(&|t| t.beyond = Beyond::TrappedError).starts_with("a failed test with a trapped error, but a test"));
    assert!(why(&|t| t.beyond = Beyond::Report).starts_with("a failed test with a report run, but a test"));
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
    assert!(!after(true, &|log| log.went_beyond(Beyond::Run, None)).0);
    assert!(!after(true, &|log| log.other_step(NotKept::PageOperation)).0);
}

/// X7 of corpus PR 3105: a run that ended well and only wrote rows, before a test that draws, and what stands beside it.
#[test]
fn a_failed_test_with_one_run_that_only_wrote_rows() {
    let after = |body: &dyn Fn(&mut Log)| {
        let mut log = log(true);
        body(&mut log);
        let test = log.end_test();
        log.note_ended(Some(test), Some(FAILED));
        (log.other_before().is_none(), log.beyond_before())
    };
    // A run whose body is `inside`; the caller notes the run as `Session::runner_logged_run` does, when nothing else was done.
    let run = |log: &mut Log, inside: &dyn Fn(&mut Log)| {
        log.went_beyond(Beyond::Run, None);
        let done = log.done();
        inside(log);
        if log.done() == done {
            log.cell_step();
        }
    };
    let rows = |log: &mut Log| log.note_rows(6);
    assert_eq!(after(&|log| run(log, &rows)), (true, Beyond::Run));
    assert_eq!(after(&|log| (range(log), run(log, &rows)).1), (true, Beyond::Run));
    assert_eq!(after(&|log| (run(log, &rows), range(log)).1), (true, Beyond::Run));
    // A run that did not end well, or wrote nothing: nobody notes it.
    assert!(!after(&|log| log.went_beyond(Beyond::Run, None)).0);
    // Two runs, and a Commit() in the test.
    assert!(!after(&|log| (run(log, &rows), run(log, &rows)).1).0);
    assert!(!after(&|log| (run(log, &rows), log.commit(Committed::Statement, false)).1).0);
    // Another step inside the run.
    let inside: [&dyn Fn(&mut Log); 6] = [
        &range,
        &|log| log.call(Kind::Sequence, "Current", key("c")),
        &|log| log.call(Kind::Storage, "Get", key("c")),
        &|log| log.commit(Committed::Statement, false),
        &|log| run(log, &rows),
        &|log| log.other_step(NotKept::PageOperation),
    ];
    for step in inside {
        assert!(!after(&|log| run(log, step)).0);
    }
}

/// X8 C and X9 C of corpus PR 3105: a draw beside one asserterror or one report that only reads, and one fact flipped each.
#[test]
fn a_failed_test_with_a_draw_and_one_trapped_error_or_report() {
    let served = |step, body: &dyn Fn(&mut Log)| {
        let mut log = log(true);
        body(&mut log);
        log.went_beyond(step, None);
        log.cell_step();
        log.end_test().failed_steps().is_ok()
    };
    for step in [Beyond::TrappedError, Beyond::Report] {
        assert!(served(step, &range));
        // No draw, a row, a Commit(), and a step before it.
        assert!(!served(step, &|_| {}));
        assert!(!served(step, &|log| (range(log), log.note_rows(6)).1));
        assert!(!served(step, &|log| (
            range(log),
            log.commit(Committed::Statement, false)
        )
            .1));
        assert!(!served(step, &|log| (range(log), log.went_beyond(Beyond::Run, None)).1));
        // A step that is as in no cell: it did more, or a report began by another call.
        let mut log = log(true);
        range(&mut log);
        log.went_beyond(step, None);
        assert!(log.end_test().failed_steps().is_err());
    }
}

/// The cells of corpus PR 3105 by the call, the place it is made and the step.
#[test]
fn the_steps_of_a_report_by_its_call_and_its_caller() {
    let steps = [
        ReportStep::Commit,
        ReportStep::Run,
        ReportStep::GuardedRun,
        ReportStep::Other,
    ];
    let of = |caller, call| steps.map(|step| report_has(caller, call, step));
    let commit = [true, false, false, false];
    assert_eq!(of(ReportCaller::Test, ReportCall::Run), [true; 4]);
    assert_eq!(
        of(ReportCaller::Test, ReportCall::SaveAsXml),
        [false, true, false, false]
    );
    assert_eq!(of(ReportCaller::Test, ReportCall::RunModal), commit);
    assert_eq!(of(ReportCaller::UnguardedRun, ReportCall::Run), commit);
    for (caller, call) in [
        (ReportCaller::Test, ReportCall::Other),
        (ReportCaller::UnguardedRun, ReportCall::RunModal),
        (ReportCaller::UnguardedRun, ReportCall::SaveAsXml),
        (ReportCaller::Other, ReportCall::Run),
    ] {
        assert_eq!(of(caller, call), [false; 4]);
    }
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
    assert_eq!(
        ends(true, FAILED, &|log| log.commit(Committed::Statement, false)),
        ended
    );
    assert_eq!(ends(true, FAILED, &range), ended);
    assert!(ends(true, FAILED, &|log| log.begins_auto_rollback()).1.is_some());
}

/// R: a report the test starts, with `body` in it.
#[test]
fn steps_inside_a_report_and_one_fact_flipped_each() {
    let ran = |form_cells, call, caller, body: &dyn Fn(&mut Log)| {
        let mut log = log(form_cells);
        (log.measured_report_call, log.report_call) = (true, call);
        log.report_begins(None, caller, 1);
        body(&mut log);
        log.report_ended(false);
        let test = log.end_test();
        let shaped = test.shapes.contains(&Assumption::RunnerFunctionReportSteps);
        (shaped, test.only_draws_and_rows().err())
    };
    let (test, by_run, inside) = (ReportCaller::Test, ReportCall::Run, Some(NotKept::InsideReport));
    let commit = |log: &mut Log| log.commit(Committed::Statement, true);
    let steps: [&dyn Fn(&mut Log); 4] = [
        &commit,
        &|log| log.went_beyond(Beyond::Run, Some(ReportStep::Run)),
        &|log| log.went_beyond(Beyond::TrappedError, Some(ReportStep::Other)),
        &|log| {
            log.report_begins(None, ReportCaller::Report, 2);
            log.commit(Committed::Statement, false);
            log.report_ended(false);
        },
    ];
    for step in steps {
        assert_eq!(ran(true, by_run, test, step), (true, None));
        assert_eq!(ran(false, by_run, test, step), (false, inside.clone()));
        assert_eq!(ran(true, ReportCall::Other, test, step), (false, inside.clone()));
        assert_eq!(ran(true, by_run, ReportCaller::Other, step), (false, inside.clone()));
    }
    // By Report.RunModal, and in an unguarded run: a Commit() only.
    for (call, caller) in [(ReportCall::RunModal, test), (by_run, ReportCaller::UnguardedRun)] {
        assert_eq!(ran(true, call, caller, &commit), (true, None));
        for &step in &steps[1..] {
            assert_eq!(ran(true, call, caller, step).1, inside);
        }
    }
    // A plain report has no form.
    assert_eq!(ran(true, by_run, test, &|_| {}), (false, None));
    // Inside the codeunit or the inner report that the report runs.
    for step in [Beyond::Run, Beyond::TrappedError, Beyond::Report] {
        assert_eq!(ran(true, by_run, test, &|log| log.went_beyond(step, None)).1, inside);
    }
    // An inner report by a call whose report may have no steps.
    for call in [ReportCall::RunModal, ReportCall::SaveAsXml] {
        let inner = |log: &mut Log| {
            log.report_call = call;
            log.report_begins(None, ReportCaller::Report, 2);
        };
        assert_eq!(ran(true, by_run, test, &inner).1, inside);
    }
}

/// M1 F: the draws after a row under AutoRollback come after a Commit().
#[test]
fn a_draw_after_a_row_under_auto_rollback_needs_a_commit_before_it() {
    let draws = |form_cells, body: &dyn Fn(&mut Log)| {
        let mut log = log(form_cells);
        log.begins_auto_rollback();
        log.note_rows(6);
        let test = log.end_test();
        log.note_ended(Some(test), Some(TestEnd::Passed));
        body(&mut log);
        log.end_test().only_draws_and_rows().err()
    };
    let commit = |log: &mut Log| log.commit(Committed::Statement, false);
    assert_eq!(draws(true, &|log| (commit(log), range(log)).1), None);
    assert_eq!(draws(true, &range), Some(NotKept::DrawAfterRolledBackRow));
    let late = |log: &mut Log| (range(log), commit(log)).1;
    assert_eq!(draws(true, &late), Some(NotKept::DrawAfterRolledBackRow));
    let of_a_run = |log: &mut Log| (log.commit(Committed::Run, false), range(log)).1;
    assert_eq!(draws(true, &of_a_run), Some(NotKept::DrawAfterRolledBackRow));
    // Without the cells the test itself is the other step.
    assert_eq!(draws(false, &range), None);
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
    assert!(!after(true, &|log| log.commit(Committed::Statement, false)));
    assert!(!after(true, &|log| log.went_beyond(Beyond::Run, None)));
}
