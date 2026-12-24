//! Which closes of a SaveValues request page run when a reportextension that changes the run has fields on it (al-vm
//! `pages/open/values.rs` `refuse_ext_save_values_close`). OK with a Boolean and a Text is
//! corpus:"LT CH Report Leads"/SaveValues_ExtensionFields_SecondRun; the other closes and a caller's value are corpus pull
//! request 2736 (assumption `report-ext-save-values`). A type it does not measure stays refused.

use super::user_reports::run_with_deps;
use al_test_cli::report::Outcome;

#[test]
fn a_close_runs_only_where_its_store_is_measured_or_unseen() {
    let outcomes = run_with_deps(
        &[],
        &include_str!("../fixtures/savevalues-reportext-close.al").replace("\"SVX Tests\"", "T"),
    );
    assert_eq!(outcomes.len(), 10, "{outcomes:?}");
    for (name, outcome) in &outcomes {
        let why = match name.as_str() {
            n if n.ends_with("Refuses_Ok_TimeSet") => "closed by OK (not pinned)",
            n if n.ends_with("Refuses_ProcedureOfTheExtension_OverAStoredDecimal") => {
                "a procedure of the extension, called before the run, writes (not measured)"
            }
            _ => {
                assert_eq!(outcome, &Outcome::Pass, "{name}");
                continue;
            }
        };
        assert!(
            matches!(outcome, Outcome::NotRun(text) if text.contains(why)),
            "{name}: {outcome:?}"
        );
    }
}
