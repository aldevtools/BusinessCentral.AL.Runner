//! The corpus probe of al-runner issues 9731 and 9732 (corpus pull request 1720, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedActionVisibleJoined.al:550-571, measured on BC 29.1, 2 of 2
//! green in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm`
//! pages/code_inserted_coded.rs `joined_visible`), an action's Visible that joins two comparisons. The probe and the
//! neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedJoinedVisible,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/ProbeActionVisibleJoined.al");

/// The neighbor just past the cells, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/Neighbors.al");

/// Both cells pass, flagged with the new entry: two comparisons joined with and (the repro of 9732) and with or (9731).
#[test]
fn issue_9731_joined_visible_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NX4 Tests");
    assert_eq!(o.len(), 2);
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
