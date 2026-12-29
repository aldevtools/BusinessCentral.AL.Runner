//! The refusals of the query cache's Truncate gate (al-runner issue 9097; `al-vm` query_cache.rs `calc_fields_truncate_reader` and
//! the commit tuple in `note_commit_for_query_cache`). The AL is the neighbor app's
//! (1555-cache-row-commits-review-r2 of runner PR 8932), one copy: each test runs one shape the Truncate cells of
//! BgTaskCacheEdges.al (:958, :1178, :1184, :1190) do not measure and checks that the runner refuses it. Delete this file when
//! the pin is in the corpus.

use crate::outside_fb_8637::outcomes;
use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SRC: &str = include_str!("../fixtures/1555-cache-row-commits-review-r2/TruncateNeighbors.al");
const REASON: &str = "a CalcFields of a page background task after a commit of a Truncate of its row's table";

fn refused(test: &str) {
    refused_after(test, &[]);
}

/// `test` is refused, after it ran through `ran_through`.
fn refused_after(test: &str, ran_through: &[Assumption]) {
    let o = outcomes(SRC, "BCE Review R2 Tests");
    let (_, r, marks) = o.iter().find(|(n, _, _)| n == test).expect("the test");
    assert!(matches!(r, Outcome::NotRun(w) if w.contains(REASON)), "{test}: {r:?}");
    assert_eq!(marks, ran_through, "{test}");
}

#[test]
fn calc_fields_of_a_record_loaded_by_get_is_refused() {
    refused("CalcFieldsRecordLoadedByGetRefused");
}

#[test]
fn calc_fields_of_a_temporary_record_loaded_by_get_is_refused() {
    refused("TemporaryCalcFieldsRecordLoadedByGetRefused");
}

#[test]
fn calc_fields_of_a_temporary_record_after_its_own_insert_is_refused() {
    refused("TemporaryCalcFieldsAfterOwnInsertRefused");
}

#[test]
fn marked_only_truncate_is_refused() {
    // Its Truncate leaves the unmarked row, so the run passes that step before the refusal.
    refused_after("MarkedOnlyTruncateRefused", &[Assumption::MarkedOnlyTruncate]);
}

#[test]
fn truncate_true_is_refused() {
    refused("TruncateResetRefused");
}

#[test]
fn truncate_with_an_explicit_argument_is_refused() {
    refused("ExplicitFalseTruncateRefused");
}
