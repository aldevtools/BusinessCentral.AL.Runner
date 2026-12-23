//! The name in a TryFunctionWrite text (al-vm `used_try_name.rs`, assumption `try-function-write-caller-name`) and the further
//! handlers a request page handler reaches (al-vm `reports/request_handler.rs`). Al-runner issue 11124.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const APP: &str = include_str!("../../../../tests/neighbors/request-handler-transaction-11124/src/TryNames.al");

/// Corpus PR 2523, ReportHandlerTryNames.al, codeunit "RPT HTN Tests": S1 to S9, H1, H3 and H4. A caller of another kind keeps the refusal
/// of `main`.
#[test]
fn issue_11124_the_try_write_text_names_the_caller_of_the_procedure_that_uses_the_try() {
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
    let (name, handler) = ("try-function-write-caller-name", "request-page-handler-no-transaction");
    let mut wrong = Vec::new();
    for (test, want) in [
        ("Handler_TwoDeep", vec![handler, name]),
        ("Handler_ThreeDeep", vec![handler, name]),
        ("Handler_OtherCodeunit", vec![handler, name]),
        ("Handler_Subscriber", vec![handler, name]),
        ("Handler_IsolatedSubscriber", vec![name]),
        ("Handler_MessageHandler", vec![handler, name]),
        ("Test_TwoDeep", vec![name]),
        ("Test_CodeunitRun", vec![name]),
        ("Test_FieldTrigger", vec![name]),
        ("Database_InsertByTestMethod", vec![name]),
        ("Database_InsertByHelper", vec![name]),
        ("Database_ValidateByTestMethod", vec![name]),
        ("Database_Modify", vec![name]),
        ("Database_Delete", vec![name]),
        ("Database_Rename", vec![name]),
        ("Test_MessageHandler", vec![name]),
        ("Database_InsertByHandler", vec![handler, name]),
        ("Handler_ConfirmHandler", vec![handler, name]),
        ("Test_ConfirmHandler", vec![name]),
        ("Unread_TwoDeep", vec![]),
        ("Unread_GuardedRun", vec![name]),
        ("Handler_FilterPage", vec![handler]),
        ("Handler_SessionSettings", vec![handler]),
        ("Handler_ReportHandler", vec![handler]),
    ] {
        let results = rt.results();
        let r = results.iter().find(|r| r.test == test).expect(test);
        let mut ids: Vec<&str> = r.assumptions.iter().map(|a| a.info().id).collect();
        ids.sort_unstable();
        if !matches!(r.outcome, Outcome::Pass) || ids != want {
            wrong.push(format!("{test}: {:?} {ids:?}", r.outcome));
        }
    }
    let results = rt.results();
    let r = results
        .iter()
        .find(|r| r.test == "Unmeasured_TableTrigger")
        .expect("Unmeasured_TableTrigger");
    if matches!(r.outcome, Outcome::Pass | Outcome::Fail(_)) {
        wrong.push(format!("Unmeasured_TableTrigger: {:?}", r.outcome));
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
