//! The first call on a part without a source table after a typed host edit (al-runner issue 11180,
//! `pages::unlinked_part_saves_host_edit`): the runner panicked reading the part's Rec, and the panic stopped every later
//! test in its codeunit. The neighbor app (tests/neighbors/fix-11180-sourceless-part-first-call) holds the cells of corpus
//! PR 2519 under other names, and the calls beside them.

use al_builtins::assumptions::Assumption::SourcelessPartFirstCallNoSave as A;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../../../../tests/neighbors/fix-11180-sourceless-part-first-call/src/Pages.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/fix-11180-sourceless-part-first-call/src/Tests.al");

/// The measured cells pass under the assumption, saving nothing at the call; a call on a new row is untouched, every other call is
/// refused, and the tests after a refused one still run.
#[test]
fn a_sourceless_part_first_call_saves_nothing_or_is_refused() {
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}"), "NSF Tests");
    assert_eq!(outcomes.len(), 14, "{outcomes:?}");
    for (name, outcome, marks) in outcomes {
        let measured = name.ends_with("_Value") || name.ends_with("_Visible");
        if name.contains("OpenNew") {
            // The new row is not a stored, edited row: the call never reaches the save, as before this fix.
            assert!(
                matches!(outcome, Outcome::Pass) && marks.is_empty(),
                "{name}: {outcome:?} {marks:?}"
            );
        } else if measured && !name.starts_with("Worksheet") {
            assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
            assert_eq!(marks, vec![A], "{name}");
        } else {
            assert!(
                matches!(&outcome, Outcome::NotRun(why) if why.contains("part without a source table")),
                "{name}: {outcome:?}"
            );
        }
    }
}
