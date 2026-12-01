//! The corpus probe of al-runner issues 9731 and 9732 (corpus pull request 1720, merged at cc583dc5, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedActionVisibleJoined.al:553-605, measured on BC 29.1, 4 of 4
//! green in 3 runs), and its follow-up with the expression changed while the page is open (corpus pull request 1809, open:
//! ListNewLineExtraCodeCodedActionVisibleJoinedChanged.al:564-800, 16 of 16 green on BC 29.1 in 3 runs), run here until a bump
//! pins them: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs `joined_visible`), an action's
//! Visible that joins two comparisons. The probes and the neighbors are read from the neighbor app. Delete this file when the
//! pins are in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedJoinedVisible,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/ProbeActionVisibleJoined.al");

/// The probe of corpus pull request 1809, whole, as the neighbor app holds it.
const CHANGED: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/ProbeActionVisibleJoinedChanged.al");

/// The neighbor just past the cells, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/Neighbors.al");

/// The neighbors of the reviews of al-runner PR 9735, with BC's answer (BC 29.1).
const REVIEW_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/ReviewNeighbors.al");

/// The four cells pass, flagged with the new entry: the and form (the repro of 9732) and the or form (9731), each false and
/// true on the new line.
#[test]
fn issue_9731_joined_visible_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NX4 Tests");
    assert_eq!(o.len(), 4);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedJoinedVisible,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// The sixteen cells of corpus pull request 1809 pass, flagged with the new entry: the expression turns true or false while the
/// page is open, at the landing or at the later SetValue, through Rec or through another record.
#[test]
fn issue_9735_joined_visible_changed_cells() {
    let o = super::outside_fb_8712::outcomes(CHANGED, "LT NS2 Tests");
    assert_eq!(o.len(), 16);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedJoinedVisible,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// Three comparisons joined keep main's refusal at the landing's refresh.
#[test]
fn issue_9731_joined_visible_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NX4 Nb Tests");
    assert_eq!(o.len(), 1);
    for (name, r, _) in &o {
        match r {
            Outcome::NotRun(why) => assert!(
                why.starts_with("CurrPage.Update on a page that shows no row"),
                "{name}: {why}"
            ),
            _ => panic!("{name}: {r:?}"),
        }
    }
}

/// The joins of the reviews of al-runner PR 9735 (an or of an enum and an Integer comparison, an and of two enum comparisons, a
/// page variable as an operand, and an Integer field compared with enum values in the or and in the and form) keep main's
/// refusal at the landing's refresh.
#[test]
fn issue_9731_joined_visible_review_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW_NEIGHBORS}"), "LT NX4 Review Nb Tests");
    assert_eq!(o.len(), 5);
    for (name, r, _) in &o {
        match r {
            Outcome::NotRun(why) => assert!(
                why.starts_with("CurrPage.Update on a page that shows no row"),
                "{name}: {why}"
            ),
            _ => panic!("{name}: {r:?}"),
        }
    }
}
