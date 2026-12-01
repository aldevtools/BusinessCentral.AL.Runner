//! The corpus probe of the item of al-runner issue 9655 on a FactBox with a cuegroup (corpus pull request 1694, merged at 64124a5b, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedCueGroupPart.al:996-1062, measured on BC 29.1, 5 of 5 green in 3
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

/// The neighbors the second review of PR 9708 asks for, each with BC's answer (BC 29.1).
const CUE: &str = include_str!("../../../../tests/neighbors/9655-cue-group-part/src/CueNeighbors.al");

/// The neighbors the review of PR 9708 in merge train 9851 asks for, each with BC's answer (BC 29.1).
const CUE_REVIEW: &str = include_str!("../../../../tests/neighbors/9655-cue-group-part/src/CueReviewNeighbors.al");

/// Every cell passes, flagged with the new entry: the repro, a plain cue field, the drill-down field outside a cuegroup, a
/// cuegroup with a Caption, and the reporter's two captioned cuegroups over a temporary record.
#[test]
fn issue_9655_cue_group_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ8 Tests");
    assert_eq!(o.len(), 5);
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
    keeps_main(&format!("{PROBE}\n{REVIEW}"), "LT NZ8 Review Nb Tests", 2);
}

/// Style or DrillDown alone, a field of Rec, two fields and an action in the cuegroup keep main's refusal at the landing's
/// refresh (review of PR 9708, 2026-11-30 16:28Z).
#[test]
fn issue_9708_cue_neighbors_keep_main() {
    keeps_main(&format!("{PROBE}\n{CUE}"), "LT NZ8 Cue Nb Tests", 5);
}

/// A StyleExpr on a field of Rec or on a Text variable, a Decimal cue, two marked fields outside a cuegroup, one next to
/// either cuegroup layout and a StyleExpr on the part's other field keep main's refusal at the landing's refresh (review of PR 9708 in merge train 9851, 2026-12-01
/// 06:21Z).
#[test]
fn issue_9708_train_neighbors_keep_main() {
    keeps_main(&format!("{PROBE}\n{CUE_REVIEW}"), "LT NZ8 Cue Review Nb Tests", 7);
}

/// Every test of codeunit `codeunit` in `source`, `count` of them, keeps main's refusal at the landing's refresh.
fn keeps_main(source: &str, codeunit: &str, count: usize) {
    let o = super::outside_fb_8712::outcomes(source, codeunit);
    assert_eq!(o.len(), count, "{codeunit}");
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
