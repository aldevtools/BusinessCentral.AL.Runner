//! GetTable on a RecordRef handed on through `var` parameters (al-runner issue 8991): the write-back of a `var` RecordRef
//! parameter hands the callee's RecordRef back as it is (al-vm `recordref_variant::hands_back_handle`), under the assumption
//! var-recordref-writeback-same-handle (probe RecordRefVarWriteBack.al, observed on a local BC 29).

use crate::user_reports::run_with_deps;
use al_test_cli::report::Outcome;

/// The Microsoft shape of issue 8991 (Purchase Batch Post Mgt., job queue batch posting): a filtered RecordRef handed through
/// nested `var` procedures to a `var` event subscriber that runs SetTable and GetTable with a filtered Record. The caller reads
/// the new row and filters (probe VarChainEventGetTableFilteredSeenByCaller: `1/7/Id: 2/1`). Main refused it as a GetTable on
/// a RecordRef that shares its row with another handle, a copy of its own write-back.
#[test]
fn var_chain_event_get_table_is_read_by_the_caller() {
    let results = run_with_deps(&[], include_str!("../fixtures/recordref-var-writeback.al"));
    let outcome = results
        .iter()
        .find(|(n, _)| n == "VarChainEventGetTableFilteredSeenByCaller")
        .map(|(_, o)| o.clone());
    assert_eq!(outcome, Some(Outcome::Pass), "{results:?}");
}

/// An assigned alias of the caller's RecordRef reads the row the `var` event subscriber's GetTable gave (probe
/// VarChainEventGetTableAssignedAliasOfCaller: 7); a buffer of the receiver's own would leave it on the old row, so it
/// refuses, as main did.
#[test]
fn var_chain_event_get_table_with_an_alias_of_the_source_is_refused() {
    let results = run_with_deps(&[], include_str!("../fixtures/recordref-var-writeback.al"));
    let outcome = results
        .iter()
        .find(|(n, _)| n == "VarChainEventGetTableAssignedAliasOfCaller")
        .map(|(_, o)| o.clone());
    assert!(
        matches!(&outcome, Some(Outcome::NotRun(reason)) if reason.contains("GetTable on a RecordRef a var parameter handed back")),
        "{results:?}"
    );
}
