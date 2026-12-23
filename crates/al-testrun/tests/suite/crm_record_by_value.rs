//! A record of a table with TableType = CRM that moves by value needs a default table connection (al-vm `crm.rs`
//! `handover_connection_check`, assumption `recordref-gettable-crm-connection`; corpus PRs 2527 and 2562). Al-runner issue 10886.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const APP: &str = include_str!("../../../../tests/neighbors/crm-record-by-value-10886/src/Moves.al");

#[test]
fn issue_10886_a_crm_record_that_moves_by_value_needs_a_connection() {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), APP.to_string())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    );
    let id = "recordref-gettable-crm-connection";
    let clean = [
        "V3_FilledToVarParameter",
        "V20_TemporaryRecord",
        "V25_TemporaryRecordToPublisher",
        "Connected_ToLocalVariant",
        "Connected_ToOtherCodeunit",
        "W10_TemporaryToTemporaryParameter",
        "W12_VarPublisher_VarSubscriber",
        "W15_RecordsToVarArrayParameter",
        "W21_NamedRecordResultDiscarded",
        "W22_BareExitDiscarded",
        "W34_ExitTemporaryFromTemporaryResult",
        "W36_TemporaryToTemporary",
        "W37_NamedVariantResultDiscarded",
        "W39_CopyTemporaryIntoTemporary",
        "Connected_RecordToRecord",
        "Connected_RecordResultToRecord",
        "Connected_RecordsToValueArrayParameter",
    ];
    let results = rt.results();
    assert_eq!(results.len(), 67);
    let mut wrong = Vec::new();
    for r in results {
        let flagged = r.assumptions.iter().any(|a| a.info().id == id);
        if !matches!(r.outcome, Outcome::Pass) || flagged == clean.contains(&r.test.as_str()) {
            wrong.push(format!("{}: {:?} flagged={flagged}", r.test, r.outcome));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
