//! GetTable on a RecordRef handed on through `var` parameters (al-runner issue 8991): the write-back of a `var` RecordRef
//! parameter hands the callee's RecordRef back as it is (al-vm `recordref_variant::hands_back_handle`), under the assumption
//! var-recordref-writeback-same-handle (probe RecordRefVarWriteBack.al, observed on local BC 27.5, 28.5 and 29.0).

use crate::user_reports::run_with_deps;
use al_test_cli::report::Outcome;

const FIXTURE: &str = include_str!("../fixtures/recordref-var-writeback.al");

/// The outcome of test `name` of codeunit T in `fixture`, with every outcome for the failure message.
fn outcome_of(fixture: &str, name: &str) -> (Option<Outcome>, Vec<(String, Outcome)>) {
    let results = run_with_deps(&[], fixture);
    let outcome = results.iter().find(|(n, _)| n == name).map(|(_, o)| o.clone());
    (outcome, results)
}

/// The Microsoft shape of issue 8991 (Purchase Batch Post Mgt., job queue batch posting): a filtered RecordRef handed through
/// nested `var` procedures to a `var` event subscriber that runs SetTable and GetTable with a filtered Record. The caller reads
/// the new row and filters (probe VarChainEventGetTableFilteredSeenByCaller: `1/7/Id: 2/1`). Main refused it as a GetTable on
/// a RecordRef that shares its row with another handle, a copy of its own write-back.
#[test]
fn var_chain_event_get_table_is_read_by_the_caller() {
    let (outcome, results) = outcome_of(FIXTURE, "VarChainEventGetTableFilteredSeenByCaller");
    assert_eq!(outcome, Some(Outcome::Pass), "{results:?}");
}

/// An assigned alias of the caller's RecordRef reads the row the `var` event subscriber's GetTable gave (probe
/// VarChainEventGetTableAssignedAliasOfCaller: 7); a buffer of the receiver's own would leave it on the old row, so it
/// refuses, as main did.
#[test]
fn var_chain_event_get_table_with_an_alias_of_the_source_is_refused() {
    let (outcome, results) = outcome_of(FIXTURE, "VarChainEventGetTableAssignedAliasOfCaller");
    assert!(
        matches!(&outcome, Some(Outcome::NotRun(reason)) if reason.contains("GetTable on a RecordRef a var parameter handed back")),
        "{results:?}"
    );
}

/// A RecordRef passed to a `var Variant` parameter comes back as main's write-back copy, not as the Variant-held handle: an
/// assigned alias then makes a typed pair and the pinned alias rule applies (corpus:"REC RecordRefGetTable Tests"/GetTableUpdatesAnAssignedAliasOfTheSameTable).
#[test]
fn var_variant_write_back_keeps_the_pinned_alias_rule() {
    let (outcome, results) = outcome_of(
        include_str!("../fixtures/recordref-var-writeback-variant.al"),
        "VarVariantThenAssignedAliasGetTable",
    );
    assert_eq!(outcome, Some(Outcome::Pass), "{results:?}");
}

/// A typed pair a by-value event argument made, handed on through a `var` procedure with an inner `var` call, then GetTable:
/// no probe cell measures it, so it keeps main's answer. Main's write-back copy left the subscriber's handle on the row, a
/// third holder, and main refused it with the pinned check's text (`main_holders`).
#[test]
fn by_value_event_argument_pair_handed_back_is_refused() {
    let (outcome, results) = outcome_of(FIXTURE, "ByValueEventArgumentVarHopGetTable");
    assert!(
        matches!(&outcome, Some(Outcome::NotRun(reason)) if reason.contains("shares its row with another handle, outside the pinned shape")),
        "{results:?}"
    );
}

/// The `var` procedure gives its RecordRef a new buffer after the inner `var` call, then raises a by-value event whose
/// subscriber runs GetTable: main's left handle holds the old buffer, so main saw the two handles of the pinned pair and
/// passed (corpus:"REC RecordRefGetTable Tests"/GetTableInByValueSubscriberChangesPublisherRow). Head keeps that answer, flagged.
#[test]
fn var_hop_then_reopen_then_by_value_subscriber_get_table_keeps_main_answer() {
    let (outcome, results) = outcome_of(FIXTURE, "VarHopThenReopenThenSubscriberGetTable");
    assert_eq!(outcome, Some(Outcome::Pass), "{results:?}");
}

/// The same pair, but the subscriber itself hands its RecordRef to a `var` procedure, which hands it back into the by-value
/// parameter: the receiver is outside the `var` chain, so main's path runs (a buffer of its own, not flagged) and the
/// subscriber reads its new row, as on main.
#[test]
fn by_value_subscriber_own_var_hop_keeps_main_path() {
    let (outcome, results) = outcome_of(FIXTURE, "ByValueSubscriberHopReturnsGetTable");
    assert_eq!(outcome, Some(Outcome::Pass), "{results:?}");
}
