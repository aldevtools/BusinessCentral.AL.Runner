//! Which closes of a SaveValues request page run when a reportextension that changes the run has fields on it (al-vm
//! `pages/open/values.rs` `refuse_ext_save_values_close`). OK with a Boolean and a Text is
//! corpus:"LT CH Report Leads"/SaveValues_ExtensionFields_SecondRun. Everything else runs only where nothing can see whether
//! the close stored the value.

use super::user_reports::run_with_deps;
use al_test_cli::report::Outcome;

#[test]
fn a_close_runs_only_where_its_store_is_measured_or_unseen() {
    let outcomes = run_with_deps(
        &[],
        &include_str!("../fixtures/savevalues-reportext-close.al").replace("\"SVX Tests\"", "T"),
    );
    assert_eq!(outcomes.len(), 8, "{outcomes:?}");
    for (name, outcome) in &outcomes {
        let why = match name.as_str() {
            n if n.ends_with("Refuses_Ok_DecimalSet") => "closed by OK (not pinned)",
            n if n.ends_with("Refuses_HandlerError_FlagSet") => "closed by a handler error (not pinned)",
            n if n.ends_with("Refuses_LeftOpen_FlagSet") => "closed by a handler that left it open (not pinned)",
            n if n.ends_with("Refuses_ProcedureOfTheExtension_OverAStoredValue") => {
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
