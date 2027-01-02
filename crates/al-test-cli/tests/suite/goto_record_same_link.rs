//! A host's GoToRecord that keeps a part's link value leaves the part alone (al-runner issue 11649,
//! `pages::goto_record_same_link`). The corpus cells are unpinned (corpus PR 2765), so the neighbor app holds the served
//! shape and the ones beside it, which read the part as before. Next, GoToKey and a filter that leaves the row are the
//! same rule narrowed to one Code entry (al-runner issue 12885, corpus PR 3230).

use al_builtins::assumptions::Assumption::GoToRecordUnchangedLinkPartKeeps as A;
use al_builtins::assumptions::Assumption::HostMoveUnchangedLinkPartKeeps as B;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../../../../tests/neighbors/fix-11649-goto-record-link/src/Pages.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/fix-11649-goto-record-link/src/Tests.al");

#[test]
fn a_part_with_an_unchanged_link_is_left_alone_by_goto_record() {
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}"), "NGL Tests");
    assert_eq!(outcomes.len(), 79, "{outcomes:?}");
    for (name, outcome, marks) in outcomes {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        let moved = ["Served_Next_", "Served_GoToKey_", "Served_Filter_"]
            .iter()
            .any(|p| name.starts_with(p));
        assert_eq!(
            marks.contains(&A),
            name.starts_with("Served_") && !moved,
            "{name}: {marks:?}"
        );
        // Previous_SameCode and the moves back get to their row with a served Next; the FactBox of Next_CaptionedPart is
        // served beside the subform.
        let beside = [
            "Previous_SameCode",
            "GoToKey_Backward",
            "Filter_Backward",
            "GoToKey_FromSecondRow",
            "Next_CaptionedPart",
        ]
        .contains(&name.as_str());
        assert_eq!(marks.contains(&B), moved || beside, "{name}: {marks:?}");
    }
}
