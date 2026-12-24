//! A part without a source table after its host moved (al-runner issue 11165, `pages::part_shown_vars`): BC's client
//! still shows the text of the part's last refresh. The neighbor app (tests/neighbors/fix-11165-sourceless-part-stale-text)
//! holds the measured moves and the ones beside them, which keep showing the variable.

use al_builtins::assumptions::Assumption::SourcelessPartOwnUpdate;
use al_builtins::assumptions::Assumption::SourcelessPartTextKeptAtHostMove as A;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../../../../tests/neighbors/fix-11165-sourceless-part-stale-text/src/Pages.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/fix-11165-sourceless-part-stale-text/src/Tests.al");

/// The measured moves show the old text under the assumption; every other call shows the variable, unflagged.
#[test]
fn a_sourceless_part_keeps_its_text_at_a_measured_host_move() {
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}"), "NSS Tests");
    assert_eq!(outcomes.len(), 49, "{outcomes:?}");
    for (name, outcome, marks) in outcomes {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        if name == "Served_Document_ActionRefreshes" {
            assert!(marks.is_empty(), "{name}: {marks:?}");
        } else if name.starts_with("Served_") {
            assert_eq!(marks, vec![A], "{name}");
        } else {
            assert!(marks.iter().all(|m| *m == SourcelessPartOwnUpdate), "{name}: {marks:?}");
        }
    }
}
