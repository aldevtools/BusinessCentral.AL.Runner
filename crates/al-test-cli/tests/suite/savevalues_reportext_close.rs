//! Which closes of a SaveValues request page run when a reportextension that changes the run has fields on it (al-vm
//! `pages/open/values.rs` `refuse_ext_save_values_close`). OK with a Boolean and a Text is
//! corpus:"LT CH Report Leads"/SaveValues_ExtensionFields_SecondRun; the other closes, a caller's value and a second RunModal
//! after a handler error are corpus pull request 2736 (assumption `report-ext-save-values`). What it does not measure refuses.

use super::user_reports::run_with_deps;
use al_test_cli::report::Outcome;

#[test]
fn a_close_runs_only_where_its_store_is_measured_or_unseen() {
    let outcomes = run_with_deps(
        &[],
        &include_str!("../fixtures/savevalues-reportext-close.al").replace("\"SVX Tests\"", "T"),
    );
    assert_eq!(outcomes.len(), 24, "{outcomes:?}");
    for (name, outcome) in &outcomes {
        let refused = [
            ("_Ok_TimeSet", "closed by OK (not pinned)"),
            ("_HandlerError_FlagSet", "closed by a handler error (not pinned)"),
            (
                "_LeftOpen_FlagSet",
                "closed by a handler that left it open (not pinned)",
            ),
            (
                "_RunAfterAHandlerError",
                "a second run of a report variable after an error",
            ),
            (
                "_RunModalAfterAnErrorInTheRun",
                "a second run of a report variable after an error",
            ),
            ("_RunWithoutThePage_OverAStoredValue", "a run without its request page"),
            ("_SaveAs_AfterABuiltinReadTheVariable", "a var argument or a builtin"),
            ("_SaveAs_OverAStoredDataItemFilter", "or a filter (not pinned)"),
            ("_SaveAs_OverAStoredDecimal", "a SaveAs of a report variable"),
            ("_StaticSaveAs_OverAStoredValue", "a run without its request page"),
        ];
        match refused.iter().find(|(end, _)| name.ends_with(&format!("Refuses{end}"))) {
            Some((_, why)) => assert!(
                matches!(outcome, Outcome::NotRun(text) if text.contains(why)),
                "{name}: {outcome:?}"
            ),
            None => assert_eq!(outcome, &Outcome::Pass, "{name}"),
        }
    }
}
