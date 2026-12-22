//! The corpus probe of the item of al-runner issue 9655 on a FactBox that enqueues its task through a procedure (corpus pull
//! request 1695, open: tests/al-language/pages/currpage/ListNewLineExtraCodeCodedIndirectEnqueue.al:588-612, measured on BC
//! 29.1, 2 of 2 green in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm`
//! pages/code_inserted_coded.rs `coded_enqueue_through_procedure`). The probe and the neighbors are read from the neighbor app.
//! Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedIndirectEnqueue,
    ListNewLineExtraCodeCodedPageProperties,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/9655-indirect-enqueue/src/ProbeIndirectEnqueue.al");

/// The neighbor just past the cells, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-indirect-enqueue/src/Neighbors.al");

/// The probe of the page properties with the third FactBox enqueuing through a procedure (corpus pull request 1753, open, 5 of 5
/// green on BC 29.1 in 3 runs), whole, as the neighbor app holds it.
const COMBO: &str =
    include_str!("../../../../tests/neighbors/9655-indirect-enqueue/src/ProbePagePropertiesIndirectEnqueue.al");

/// The neighbors the review of PR 9713 asks for, each with BC's answer (BC 29.1).
const REVIEW: &str = include_str!("../../../../tests/neighbors/9655-indirect-enqueue/src/ReviewNeighbors.al");

/// Both cells pass, flagged with the new entry: a local procedure (the repro) and one that is not local.
#[test]
fn issue_9655_indirect_enqueue_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ9 Tests");
    assert_eq!(o.len(), 2);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedIndirectEnqueue,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// The task enqueued two procedure calls deep keeps main's refusal at the landing's refresh.
#[test]
fn issue_9655_indirect_enqueue_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ9 Nb Tests");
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

/// The cells of corpus pull request 1753 pass, flagged with the enqueue's entry and the page properties' entry (review of PR
/// 9713, 2026-11-30 09:31Z).
#[test]
fn issue_9713_page_properties_cells() {
    let o = super::outside_fb_8712::outcomes(COMBO, "LT NY1 Tests");
    assert_eq!(o.len(), 5);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedIndirectEnqueue,
            ListNewLineExtraCodeCodedPageProperties,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// The procedure called twice and a TryFunction keep main's refusal at the landing's refresh.
#[test]
fn issue_9713_review_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW}"), "LT NZ9 Review Nb Tests");
    assert_eq!(o.len(), 2);
    for (name, r, _) in &o {
        let Outcome::NotRun(why) = r else {
            panic!("{name}: {r:?}");
        };
        assert!(
            why.starts_with("CurrPage.Update on a page that shows no row"),
            "{name}: {why}"
        );
    }
}
