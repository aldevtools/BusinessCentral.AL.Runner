//! `CurrPage.Update` of a hidden part without a source table (al-vm `pages/hidden_part_update.rs`): served under its
//! assumption; each shape no cell measures keeps a refusal.

use al_builtins::assumptions::Assumption::HiddenPartUpdate as A;
use al_testrun::Outcome;

const SOURCE: &str = include_str!("../fixtures/10372-hidden-part/Hidden.al");

const REFUSED: &[&str] = &[
    "VisibleAtAsk",
    "VisibleByProcedure",
    "HostUpdateAfter",
    "HostUpdateBefore",
    "HostSaveAfter",
    "OpenNewHost",
    "ModalHost",
];

#[test]
fn only_the_measured_shapes_are_served() {
    let outcomes = al_testkit::outcomes_and_marks_in(SOURCE, "HPU Tests");
    assert_eq!(outcomes.len(), 20);
    for (name, outcome, marks) in &outcomes {
        if REFUSED.contains(&name.as_str()) {
            assert!(matches!(outcome, Outcome::NotRun(_)), "{name}: {outcome:?}");
        } else {
            assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
            // A literal `Visible = false` part passes on main too.
            assert!(name == "LiteralFalse" || marks.contains(&A), "{name}: {marks:?}");
        }
    }
}
