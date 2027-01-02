//! The forms beside the draws ([`Stretch::forms`]) and what stands beside each: a test that fails, steps inside a report, and a row
//! under TransactionModel::AutoRollback. The whole runs are in alrunner-cli `tests/cli/sequence_after_failed_test.rs`.

use super::tests::{facts, key, stretch};
use super::*;

const FAILED: TestEnd = TestEnd::FailedTrusted;
const RULE: Assumption = Assumption::RunnerFunctionRangeCommit;
const FAILED_TEST: Assumption = Assumption::RunnerFunctionFailedTest;
const STEPS: Assumption = Assumption::RunnerFunctionReportSteps;
const ROW: Assumption = Assumption::RunnerFunctionAutoRollbackRow;

/// What a test does, on its log.
type Step<'a> = &'a dyn Fn(&mut Log);

/// A log in its first test, with `key("c")` kept by an earlier one.
fn log() -> Log {
    let mut log = Log::default();
    log.begin_tests();
    log.begins_test(5);
    log.note_rows(5);
    let kept = Sequence {
        increment: 1,
        seed: 100,
        last: Some(103),
    };
    log.keep(key("c"), kept.clone(), kept);
    log
}

fn range(log: &mut Log) {
    log.call(Kind::Sequence, "Range", key("c"));
    log.drew();
}

fn commit(log: &mut Log) {
    log.commit(Committed::Statement);
}

/// The test `body` ended with `end`: what ends the earlier draws, the assumptions a read of them passes through because of it, and those
/// a read of later draws does.
fn ended(end: TestEnd, body: &dyn Fn(&mut Log)) -> (Option<NotKept>, Vec<Assumption>, Vec<Assumption>) {
    let mut log = log();
    body(&mut log);
    let test = log.end_test();
    let between = log.forms_between(&test, end).into_iter().collect();
    let why = log.note_ended(Some(test), Some(end));
    assert_eq!(log.other_before().is_some(), why.is_some());
    let after = log.forms_with(&Stretch::default(), TestEnd::Passed);
    (why, between, after.into_iter().collect())
}

fn sorted(marks: &[Assumption]) -> Vec<Assumption> {
    marks.iter().copied().collect::<BTreeSet<_>>().into_iter().collect()
}

#[test]
fn a_failed_test_keeps_its_draws_with_any_step_a_passing_one_may_have() {
    let own = key("c");
    let found = stretch(Kind::Sequence, &own, &[("Exists", 0)], 0);
    let of = |end, change: &dyn Fn(&mut Stretch)| {
        let mut test = stretch(Kind::Sequence, &own, &[("Range", 0)], 0);
        change(&mut test);
        let facts = Facts {
            range_commit_cells: true,
            first_test: false,
            ..facts(Kind::Sequence, &own, end)
        };
        let kept = left(&facts, &found, &test);
        (kept, not_kept(&facts, &found, &test))
    };
    for step in [Beyond::Nothing, Beyond::Run, Beyond::TrappedError, Beyond::Report] {
        let kept = of(FAILED, &|t| (t.beyond, t.wrote) = (step, true)).0;
        assert_eq!(kept, Left::Kept(step.assumption()), "{step:?}");
        assert!(kept.by_rule());
    }
    let refused = |end, why, change: &dyn Fn(&mut Stretch)| assert_eq!(of(end, change), (Left::Unmeasured, why));
    refused(TestEnd::Other, NotKept::TestFailed, &|_| {});
    refused(FAILED, NotKept::FailedDraw, &|t| t.open_draws = 1);
    refused(FAILED, NotKept::XmlPort, &|t| t.other = Some(NotKept::XmlPort));
    refused(FAILED, NotKept::TransactionModel, &|t| t.auto_rollback = true);
}

#[test]
fn a_failed_test_ends_no_draws_and_its_readers_carry_the_mark() {
    let marks = sorted(&[RULE, FAILED_TEST]);
    let steps: [&dyn Fn(&mut Log); 6] = [
        &|_| {},
        &|log| log.note_rows(6),
        &range,
        &commit,
        &|log| (log.went_beyond(Beyond::Run), log.went_beyond(Beyond::Run)).1,
        &|log| (log.went_beyond(Beyond::TrappedError), range(log)).1,
    ];
    for step in steps {
        assert_eq!(ended(FAILED, step), (None, vec![FAILED_TEST], marks.clone()));
        assert_eq!(ended(TestEnd::Passed, step), (None, vec![], vec![]));
        assert_eq!(ended(TestEnd::Other, step).0, Some(NotKept::TestFailed));
    }
    // One that read the kept sequence and changed nothing is pinned (M1 of corpus PR 2379).
    let read = |log: &mut Log| log.call(Kind::Sequence, "Current", key("c"));
    assert_eq!(ended(FAILED, &read), (None, vec![], marks));
    let page = |log: &mut Log| log.other_step(NotKept::PageOperation);
    assert_eq!(ended(FAILED, &page).0, Some(NotKept::PageOperation));
    let rollback = |log: &mut Log| log.begins_auto_rollback();
    assert_eq!(ended(FAILED, &rollback).0, Some(NotKept::TransactionModel));
}

/// A report whose call may have steps (`steps`), with `body` in it.
fn report(log: &mut Log, steps: bool, body: &dyn Fn(&mut Log)) {
    let outer = (log.measured_report_call, log.steps_report_call);
    (log.measured_report_call, log.steps_report_call) = (true, log.inner_steps(steps));
    log.report_begins(None);
    body(log);
    log.report_ended(false);
    (log.measured_report_call, log.steps_report_call) = outer;
}

#[test]
fn steps_inside_a_report_at_any_depth_but_not_as_pdf() {
    let marks = sorted(&[RULE, STEPS]);
    let ran = |steps, body: &dyn Fn(&mut Log)| ended(TestEnd::Passed, &|log| report(log, steps, body));
    let steps: [&dyn Fn(&mut Log); 5] = [
        &commit,
        &|log| (log.went_beyond(Beyond::Run), log.went_beyond(Beyond::Run)).1,
        &|log| log.went_beyond(Beyond::TrappedError),
        &|log| report(log, true, &commit),
        &|log| report(log, true, &|log| report(log, true, &commit)),
    ];
    for step in steps {
        assert_eq!(ran(true, step), (None, vec![STEPS], marks.clone()));
        assert_eq!(ran(false, step).0, Some(NotKept::InsideReport));
    }
    // A Pdf inside a report, and a report inside a Pdf.
    assert_eq!(
        ran(true, &|log| report(log, false, &commit)).0,
        Some(NotKept::InsideReport)
    );
    assert_eq!(
        ran(false, &|log| report(log, true, &|_| {})).0,
        Some(NotKept::InsideReport)
    );
    // A plain report has no form before the draws, and has one between them and a read ("LT SQRL M4 C").
    for steps in [true, false] {
        assert_eq!(ran(steps, &range), (None, vec![STEPS], vec![]));
    }
    // After the report a step is no step of it.
    let after = |log: &mut Log| (report(log, false, &|_| {}), commit(log)).1;
    assert_eq!(ended(TestEnd::Passed, &after).0, None);
}

#[test]
fn a_test_under_auto_rollback_may_read_and_write_rows_only() {
    let under = |body: &dyn Fn(&mut Log)| {
        ended(TestEnd::Passed, &|log| {
            log.begins_auto_rollback();
            body(log);
        })
    };
    let rows = |log: &mut Log| log.note_rows(6);
    assert_eq!(under(&rows), (None, vec![ROW], sorted(&[RULE, ROW])));
    let read = |log: &mut Log| (log.call(Kind::Sequence, "Current", key("c")), rows(log)).1;
    assert_eq!(under(&read), (None, vec![ROW], sorted(&[RULE, ROW])));
    // An empty one is no form before the draws (corpus PR 2437).
    assert_eq!(under(&|_| {}), (None, vec![ROW], vec![]));
    let refused: [&dyn Fn(&mut Log); 3] = [&range, &commit, &|log| log.went_beyond(Beyond::Run)];
    for step in refused {
        assert_eq!(under(step).0, Some(NotKept::TransactionModel));
    }
}

#[test]
fn a_run_that_leaves_a_test_out_marks_every_draw_and_has_no_other_step() {
    let left_out = || {
        let mut log = Log::of(LoggedTests::SomeLeftOut);
        log.begin_tests();
        log
    };
    let mut log = left_out();
    range(&mut log);
    commit(&mut log);
    let test = log.end_test();
    let marks = log.forms_with(&test, TestEnd::Passed).into_iter().collect::<Vec<_>>();
    assert_eq!(marks, sorted(&[RULE, Assumption::RunnerFunctionLeftOutTest]));
    assert_eq!(log.note_ended(Some(test), Some(TestEnd::Passed)), None);
    let steps: [(Step, NotKept); 4] = [
        (&|log| log.went_beyond(Beyond::Run), NotKept::BesideLeftOut),
        (&|log| log.went_beyond(Beyond::TrappedError), NotKept::BesideLeftOut),
        (&|log| report(log, true, &|_| {}), NotKept::BesideLeftOut),
        // It did a step, so it is not the idle test the cells have.
        (&|log| log.begins_auto_rollback(), NotKept::TransactionModel),
    ];
    for (step, why) in steps {
        let mut log = left_out();
        step(&mut log);
        let test = log.end_test();
        assert_eq!(log.note_ended(Some(test), Some(TestEnd::Passed)), Some(why));
    }
    let whole = Log::of(LoggedTests::FromTheFirst);
    assert!(whole.forms_with(&Stretch::default(), TestEnd::Passed).is_empty());
}
