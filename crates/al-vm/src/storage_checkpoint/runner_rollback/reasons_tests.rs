//! The reasons of [`NotKept`] that only a log reaches: AL code cannot take these shapes before another one is found, or
//! the runner sets them up. The shapes AL code takes are read through a whole run in al-testrun
//! `tests/suite/sequence_refusal_reasons.rs`. Each test sets up the log and reads the text.

use super::tests::{facts, key, stretch};
use super::*;

/// The facts of a sequence of every company under a target with the cells, after a test that passed.
fn served<'a>(k: &'a Key) -> Facts<'a> {
    Facts {
        range_commit_cells: true,
        first_test: false,
        ..facts(Kind::Sequence, k, TestEnd::Passed)
    }
}

/// OnRun only read it.
fn found(k: &Key) -> Stretch {
    stretch(Kind::Sequence, k, &[("Exists", 0)], 0)
}

/// A test that took a Range on `k`.
fn range(k: &Key) -> Stretch {
    stretch(Kind::Sequence, k, &[("Range", 0)], 0)
}

fn text(f: &Facts, on_run: &Stretch, test: &Stretch) -> String {
    assert_eq!(left(f, on_run, test), Left::Unmeasured);
    not_kept(f, on_run, test).to_string()
}

#[test]
fn the_end_of_a_transaction_world() {
    let all = key("");
    let mut test = range(&all);
    test.world_commits = 1;
    assert_eq!(
        text(&served(&all), &found(&all), &test),
        "the end of a transaction that a report, an XMLport or a page began"
    );
}

#[test]
fn a_sequence_of_another_company() {
    let other = key("d");
    assert_eq!(
        text(&served(&other), &found(&other), &range(&other)),
        "a sequence of another company"
    );
}

#[test]
fn an_isolated_storage_key() {
    let slot = key("");
    let f = Facts {
        kind: Kind::Storage,
        ..served(&slot)
    };
    let set = stretch(Kind::Storage, &slot, &[("Set", 0)], 0);
    assert_eq!(
        text(&f, &stretch(Kind::Storage, &slot, &[], 0), &set),
        "an isolated storage key"
    );
}

#[test]
fn a_sequence_gone_after_the_test() {
    let all = key("");
    let f = Facts {
        now_present: false,
        ..served(&all)
    };
    assert_eq!(
        text(&f, &found(&all), &range(&all)),
        "a sequence that is gone after the test, or there after its Delete"
    );
}

#[test]
fn a_change_of_no_call_of_the_test() {
    let all = key("");
    let read = stretch(Kind::Sequence, &all, &[("Current", 0)], 0);
    assert_eq!(
        text(&served(&all), &found(&all), &read),
        "a change that the test made by no call of its own"
    );
}

#[test]
fn a_run_without_a_target() {
    let all = key("");
    let f = Facts {
        range_commit_cells: false,
        ..served(&all)
    };
    // The version has no measurement of the rule; a run with no version at all is named by `outside` (review of PR 10910,
    // LOW 3).
    assert_eq!(
        text(&f, &found(&all), &range(&all)),
        "a BC version without a measurement"
    );
    assert_eq!(
        NotKept::outside(true, true, false).to_string(),
        "a run without a BC version"
    );
}

#[test]
fn another_test_runner() {
    assert_eq!(NotKept::outside(false, true, true).to_string(), "this test runner");
}

#[test]
fn a_run_that_leaves_out_tests() {
    assert_eq!(
        NotKept::outside(true, false, true).to_string(),
        "a run that does not start with the codeunit's first test, or leaves one out"
    );
}

#[test]
fn an_earlier_test_names_itself_and_its_first_shape() {
    let all = key("");
    let mut log = Log::default();
    log.begin_tests();
    log.ending_test("A0_Opens");
    log.other_step(NotKept::PageOperation);
    log.other_step(NotKept::Report);
    let first = log.end_test();
    log.note_ended(Some(first), Some(TestEnd::Passed));
    log.ending_test("A1_Fails");
    let second = log.end_test();
    log.note_ended(Some(second), Some(TestEnd::FailedTrusted));
    let f = Facts {
        other_before: log.other_before(),
        ..served(&all)
    };
    assert_eq!(
        text(&f, &found(&all), &range(&all)),
        "a page or TestPage operation, in an earlier test, A0_Opens"
    );
}

/// A test that ended under a runner no probe ran (`end` is `None`) is named as such, not as a test that did not pass (review
/// of PR 10910, LOW 2).
#[test]
fn an_earlier_test_under_another_runner_is_not_a_failed_one() {
    let all = key("");
    let mut log = Log::default();
    log.begin_tests();
    log.ending_test("A0_Draws");
    let first = log.end_test();
    log.note_ended(Some(first), None);
    let f = Facts {
        other_before: log.other_before(),
        ..served(&all)
    };
    assert_eq!(
        text(&f, &found(&all), &range(&all)),
        "this test runner, in an earlier test, A0_Draws"
    );
}

#[test]
fn a_served_cell_is_read_in_the_next_test_only() {
    // R1 of corpus PR 1749 under a target without the cells of the rule: kept for the next test, by its cell alone.
    let all = key("");
    let f = Facts {
        first_test: true,
        ..facts(Kind::Sequence, &all, TestEnd::Passed)
    };
    let r1 = stretch(Kind::Sequence, &all, &[("Range", 1)], 1);
    assert_eq!(
        left(&f, &found(&all), &r1),
        Left::Kept(Assumption::RunnerFunctionNoCommit)
    );
    assert_eq!(
        not_kept(&f, &found(&all), &r1).to_string(),
        "a BC version without a measurement"
    );
    // With the cells of the rule, too: the rule keeps it, and the text has no reason but a later test.
    let both = Facts {
        range_commit_cells: true,
        ..f
    };
    assert_eq!(
        not_kept(&both, &found(&all), &r1).to_string(),
        "a test after the next one"
    );
}

/// Every trapped-error cell of corpus PR 2342 draws on the sequence exactly one Range(3) and then one Next, in the test or in
/// the run it makes (SqTrappedErrorFunction.al:11-30): a trap beside other draws is no cell's (review of PR 10949, LOW 1).
#[test]
fn a_trap_beside_other_draws_than_one_range_and_then_one_next() {
    let all = key("");
    let trapped = |calls: &[(&'static str, u32)]| {
        let mut test = stretch(Kind::Sequence, &all, calls, 0);
        test.beyond = Beyond::TrappedError;
        test
    };
    let measured = trapped(&[("Range", 0), ("Next", 0)]);
    assert_eq!(
        left(&served(&all), &found(&all), &measured),
        Left::Kept(Assumption::RunnerFunctionTrappedError)
    );
    // Two Ranges and a Next, a Next before the Range, two Nexts beside a Range, a Range alone.
    for calls in [
        &[("Range", 0), ("Range", 0), ("Next", 0)][..],
        &[("Next", 0), ("Range", 0)][..],
        &[("Range", 0), ("Next", 0), ("Next", 0)][..],
        &[("Range", 0)][..],
    ] {
        assert_eq!(
            text(&served(&all), &found(&all), &trapped(calls)),
            "a trapped error beside draws other than one Range of 3 and then one Next",
            "{calls:?}"
        );
    }
    // A Range of 2 and then a Next.
    let mut range_of_two = trapped(&[("Range", 0), ("Next", 0)]);
    range_of_two.calls.get_mut(&(Kind::Sequence, all.clone())).unwrap()[0].taken = 2;
    assert_eq!(
        text(&served(&all), &found(&all), &range_of_two),
        "a trapped error beside draws other than one Range of 3 and then one Next"
    );
}
