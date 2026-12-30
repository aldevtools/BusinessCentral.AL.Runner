//! `CurrPage.Update` of a hidden, never shown part without a source table (al-vm `pages/hidden_part_update.rs`): served
//! under its assumption; each shape corpus PR 3086 does not measure keeps a refusal.

use al_builtins::assumptions::Assumption::HiddenNeverShownPartUpdate as A;
use al_testrun::Outcome;

const SOURCE: &str = include_str!("../fixtures/10372-hidden-part/Hidden.al");

#[test]
fn only_the_measured_shape_is_served() {
    let outcomes = al_testkit::outcomes_and_marks_in(SOURCE, "HPU Tests");
    assert_eq!(outcomes.len(), 8);
    for (name, outcome, marks) in &outcomes {
        if name == "Served" {
            assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
            assert!(marks.contains(&A), "{marks:?}");
        } else {
            assert!(matches!(outcome, Outcome::NotRun(_)), "{name}: {outcome:?}");
        }
    }
}
