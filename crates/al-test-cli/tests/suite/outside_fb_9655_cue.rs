//! The corpus probe of the item of al-runner issue 9655 on a FactBox with a cuegroup (corpus pull request 1694, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedCueGroupPart.al:992-1044, measured on BC 29.1, 4 of 4 green in 3
//! runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `coded_cue_group_part`), a cuegroup and fields with DrillDown = true and Style = Unfavorable in the third FactBox. The probe
//! and the neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedCueGroupPart,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/9655-cue-group-part/src/ProbeCueGroupPart.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-cue-group-part/src/Neighbors.al");

/// The neighbors the review of PR 9708 asks for, each with BC's answer (BC 29.1).
const REVIEW: &str = include_str!("../../../../tests/neighbors/9655-cue-group-part/src/ReviewNeighbors.al");

/// Every cell passes, flagged with the new entry: the repro, a plain cue field, the drill-down field outside a cuegroup, and a
/// cuegroup with a Caption.
#[test]
fn issue_9655_cue_group_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ8 Tests");
    assert_eq!(o.len(), 4);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedCueGroupPart,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// A cue field with Style = Attention keeps main's refusal at the landing's refresh; a drill-down the test invokes is refused.
#[test]
fn issue_9655_cue_group_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ8 Nb Tests");
    assert_eq!(o.len(), 2);
    for (name, r, _) in &o {
        let Outcome::NotRun(why) = r else {
            panic!("{name}: {r:?}");
        };
        let want = if name.contains("DrilledDown") {
            "a call on a List page with a CardPart FactBox, on the row its new line became"
        } else {
            "CurrPage.Update on a page that shows no row"
        };
        assert!(why.starts_with(want), "{name}: {why}");
    }
}

/// A cuegroup in the first FactBox and a cue over a FlowField keep main's refusal at the landing's refresh (review of PR 9708,
/// 2026-11-30 09:17Z).
#[test]
fn issue_9708_review_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW}"), "LT NZ8 Review Nb Tests");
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
