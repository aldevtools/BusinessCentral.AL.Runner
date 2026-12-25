//! The looks at a part control when a page opens (al-vm `pages/part_field_rule.rs`, `look_at_parts`), one test per kind of
//! open. Each part has locked itself in OnOpenPage. Every test has the shape and the answer of the Business Central cell
//! named above it (tests/al-language/pages/parts/PartLockFirstLook.al; `Gate_Plain` and `Gate_OpenView`:
//! PartLockOpenRoutes.al), and passes through the assumption that cites the probe with those cells.

use al_builtins::assumptions::Assumption;
use al_testkit::outcomes_and_marks_alone_in;
use al_testrun::Outcome;

const SRC: &str = include_str!("part_field_gates.al");

#[test]
fn a_part_lock_reads_as_measured_after_every_kind_of_open() {
    let results = outcomes_and_marks_alone_in(SRC, "NB GATE Tests");
    assert_eq!(results.len(), 17);
    let wrong: Vec<_> = results
        .iter()
        .filter(|(_, outcome, marks)| {
            !matches!(outcome, Outcome::Pass) || !marks.contains(&Assumption::PartFieldUnderPartControlProperty)
        })
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}
