//! A temporary ListPart below its first row, a host action, and the host's control set again (al-runner issue 12572). The
//! measured shapes are those of corpus PR 3317; the shapes that keep main's answer against Business Central are al-runner issue
//! 13038, and the fixtures name them.

use crate::user_reports::{all_pass, run_with_deps};
use al_test_cli::report::Outcome;

/// The control set again below the first row, with and without an action before it, for each kind of Update.
#[test]
fn the_part_reads_from_its_row_when_the_control_is_set_again() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/12572-part-row/Narrowings.al"),
    ));
}

/// Each body of the action and each set by itself: Business Central's reads, or the answer kept for issue 13038. Of the host
/// Updates in an action three are still refused: after a filter on the part, in an action that fails, and with the client's row
/// gone and `Rec` left below the first row.
#[test]
fn the_part_reads_from_its_row_after_each_action() {
    let results = run_with_deps(&[], include_str!("../fixtures/12572-part-row/ActionNarrowings.al"));
    let (refused, served): (Vec<_>, Vec<_>) = results.into_iter().partition(|(name, _)| name.ends_with("_Refused"));
    all_pass(served);
    assert_eq!(refused.len(), 3);
    for (name, outcome) in refused {
        assert!(
            matches!(&outcome, Outcome::NotRun(r) if r.contains("CurrPage.Update in a host action while a part stands")),
            "{name}: {outcome:?}"
        );
    }
}
