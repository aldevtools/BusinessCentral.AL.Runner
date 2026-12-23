//! A stored record of a table with TableType = CRM needs the default table connection at its first use, and a move that makes a new one
//! needs it always (al-vm `crm.rs`, assumption `recordref-gettable-crm-connection`; corpus PRs 2527, 2562, 2581 and 2590), and its rows are
//! those of the connection it was opened under (corpus PRs 2581 and 2598). Al-runner issue 10886.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const MOVES: &str = include_str!("../../../../tests/neighbors/crm-record-by-value-10886/src/Moves.al");
const ORDER: &str = include_str!("../../../../tests/neighbors/crm-record-by-value-10886/src/Order.al");

const ROWS: &str = include_str!("../../../../tests/neighbors/crm-open-record-rows-10886/src/Rows.al");
const REFS: &str = include_str!("../../../../tests/neighbors/crm-record-by-value-10886/src/Refs.al");

fn run(files: Vec<(String, String)>) -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files,
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
}

/// An open record keeps the rows of its connection: without one, under another default, after a move and after a caught error.
#[test]
fn issue_10886_an_open_crm_record_keeps_the_rows_of_its_connection() {
    let rt = run(vec![("rows.al".into(), ROWS.to_string())]);
    let results = rt.results();
    assert_eq!(results.len(), 85);
    let wrong: Vec<_> = (results.iter())
        .filter(|r| !matches!(r.outcome, Outcome::Pass))
        .map(|r| format!("{}: {:?}", r.test, r.outcome))
        .collect();
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

#[test]
fn issue_10886_a_crm_record_that_moves_by_value_needs_a_connection() {
    let rt = run(vec![
        ("moves.al".into(), MOVES.to_string()),
        ("order.al".into(), ORDER.to_string()),
        ("refs.al".into(), REFS.to_string()),
    ]);
    let id = "recordref-gettable-crm-connection";
    // No connection is needed, or the answer is main's.
    let clean = [
        "V3_FilledToVarParameter",
        "V20_TemporaryRecord",
        "V25_TemporaryRecordToPublisher",
        "W10_TemporaryToTemporaryParameter",
        "W12_VarPublisher_VarSubscriber",
        "W15_RecordsToVarArrayParameter",
        "W21_NamedRecordResultDiscarded",
        "W22_BareExitDiscarded",
        "W34_ExitTemporaryFromTemporaryResult",
        "W36_TemporaryToTemporary",
        "W37_NamedVariantResultDiscarded",
        "W39_CopyTemporaryIntoTemporary",
        "Connected_ToLocalVariant",
        "Connected_ToOtherCodeunit",
        "Connected_RecordToRecord",
        "Connected_RecordResultToRecord",
        "Connected_RecordsToValueArrayParameter",
        "Copy_Connected_FreshIntoTemporary",
        "E1_RecordsToPublisherNoSubscriber",
        "E2_VariantsToPublisherNoSubscriber",
        "E6_RecordToPublisherNoSubscriber",
        "E7_FilledToPublisherNoSubscriber",
        "E8_TemporaryToPublisherNoSubscriber",
        "T1_FilledToOtherTable",
        "T2_FilledToOtherTable_Connected",
        "T3_TemporaryInVariantToOtherTable",
        "T4_TemporaryInVariantToOtherTable_Connected",
        "T6_FilledToFresh_Connected",
        "T7_OtherTableInVariantToFresh",
        "T8_OtherTableInVariantToFresh_Connected",
        "B25_WriteFresh",
        "B27_ReadFresh",
        "B28_FilterFresh",
        "C7_ValidateOpen",
        "C17_ModifyOpen",
        "R1_OpenRef_FieldRead",
        "Copy_TemporaryIntoTemporary",
        "Copy_TemporaryIntoFresh",
        "Copy_FreshIntoFresh",
        "Copy_OpenIntoFresh",
        "RefCopy_Temporary_FromTemporary",
        "RefCopy_Temporary_FromTemporary_Share",
        "RefCopy_Temporary_FromRefTemporary",
        "RefCopy_Temporary_FromRefTemporary_Share",
        "Ref_GetView",
        "Ref_SetView",
        "Ref_FieldValue",
        "Ref_Close",
        "Ref_FieldValidate",
        "Ref_Modify",
    ];
    let results = rt.results();
    assert_eq!(results.len(), 245);
    let mut wrong = Vec::new();
    for r in results {
        let flagged = r.assumptions.iter().any(|a| a.info().id == id);
        if !matches!(r.outcome, Outcome::Pass) || flagged == clean.contains(&r.test.as_str()) {
            wrong.push(format!("{}: {:?} flagged={flagged}", r.test, r.outcome));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
