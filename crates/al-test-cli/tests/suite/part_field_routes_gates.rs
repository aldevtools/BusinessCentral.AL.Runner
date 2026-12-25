//! The entry conditions of the two looks at a part control when a page opens (al-vm `pages/part_field_rule.rs`,
//! `look_at_parts`). Each part has locked itself in OnOpenPage; `EdShown` is true when the parts open and false on the host's
//! first row, `EdLate` the other way round, and the action Reopen turns `EdShown` back on. `Gate_Plain` is a measured route
//! (cells `PartRoute_*`, tests/al-language/pages/parts/PartLockOpenRoutes.al): the first row ends the lock, so `EdShown`
//! reads Yes after Reopen. Every other test changes one fact of it that no cell has: the first row is not looked at, and the
//! answer is the one before that look (No).

use al_builtins::assumptions::Assumption;
use al_testkit::outcomes_and_marks_alone_in;
use al_testrun::Outcome;

const SRC: &str = include_str!("part_field_gates.al");

#[test]
fn an_unmeasured_open_keeps_the_lock_over_the_first_row() {
    let results = outcomes_and_marks_alone_in(SRC, "NB GATE Tests");
    assert_eq!(results.len(), 10);
    let wrong: Vec<_> = results
        .iter()
        .filter(|(name, outcome, marks)| match name.as_str() {
            // A new record reads an expression that is false, which no entry of the rule serves.
            "Gate_OpenNew" => !matches!(outcome, Outcome::NotRun(_)),
            _ => {
                !matches!(outcome, Outcome::Pass)
                    || !marks.contains(&Assumption::PartFieldUnderPartControlProperty)
            }
        })
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}
