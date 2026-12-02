//! The corpus probe of the item of al-runner issue 9655 on literal Editable, Visible and Style (corpus pull request 1692, merged at 7a22983b, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLiteralProperties.al:826-878, measured on BC 29.1, 4 of 4 green
//! in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `coded_literal_control_props`), field controls with Editable = true, Visible = false and Style = None as literals. The probe
//! and the neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLiteralProperties,
    ListNewLineExtraCodeCodedPageProperties,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralProperties.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/Neighbors.al");

/// The cells with an OnValidate on the controls that carry the literals (corpus pull request 1754, merged at 00ce4f82, not pinned yet, 4 of 4 green on BC
/// 29.1 in 3 runs), whole, as the neighbor app holds it.
const VALIDATE: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralPropertiesValidate.al");

/// The neighbors the review of PR 9666 asks for, each with BC's answer (BC 29.1).
const REVIEW: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/ReviewNeighbors.al");

/// The neighbor of a literal on a related control (review of PR 9666, 2026-12-01 04:39Z), with BC's answer (BC 29.1).
const RELATION: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/LiteralRelationNeighbors.al");

/// The neighbor of a literal on a page with a sorted view (review of PR 9666, 2026-12-02 00:21Z), with BC's answer (BC 29.1).
const SORTED: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/LiteralSortedNeighbors.al");

/// Every cell passes, flagged with the new entry: both controls of the repro, and each literal alone.
#[test]
fn issue_9655_literal_property_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ6 Tests");
    assert_eq!(o.len(), 4);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedLiteralProperties,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// A read of the control whose Visible is the literal false raises BC's error, as the neighbor expects; Style = Attention, a
/// literal the cells do not set, keeps main's refusal at the landing's refresh.
#[test]
fn issue_9655_literal_property_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ6 Nb Tests");
    assert_eq!(o.len(), 2);
    for (name, r, marks) in &o {
        if name.contains("VisibleFalseRead") {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
                "{name}: {marks:?}"
            );
        } else {
            match r {
                Outcome::NotRun(why) => assert!(
                    why.starts_with("CurrPage.Update on a page that shows no row"),
                    "{name}: {why}"
                ),
                _ => panic!("{name}: {r:?}"),
            }
        }
    }
}

/// The cells of corpus pull request 1754 pass, flagged with the entry: the literals on controls with an OnValidate of their own.
#[test]
fn issue_9666_validate_cells() {
    let o = super::outside_fb_8712::outcomes(VALIDATE, "LT NY2 Tests");
    assert_eq!(o.len(), 4);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(
            marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
            "{name}: {marks:?}"
        );
    }
}

/// A literal on the landing or the later control beside 1692's pair (three literal controls), and the literal on a control
/// bound to a variable, keep main's refusal at the landing's refresh (reviews of PR 9666, 2026-11-30 09:17Z and 2026-12-02:
/// three literal controls are no cell's).
#[test]
fn issue_9666_review_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW}"), "LT NZ6 Review Nb Tests");
    assert_eq!(o.len(), 3);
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

/// The literal Editable = true on the related later control of corpus pull request 1737, in place of its Editable expression,
/// with the test writing only the landing control, keeps main's refusal at the landing's refresh: no cell gives a control with
/// a TableRelation a literal (review of PR 9666, 2026-12-01 04:39Z).
#[test]
fn issue_9666_literal_on_a_related_control_keeps_main() {
    keeps_main_refusal(RELATION, "LT NT3 Nb Tests");
}

/// The page of corpus pull request 1692 :840 (the literal Editable = true) with the sorted view of
/// ListNewLineExtraCodeCodedSortedViewPageProperties.al keeps main's refusal at the landing's refresh: no cell gives a literal
/// on a sorted page (review of PR 9666, 2026-12-02 00:21Z).
#[test]
fn issue_9666_literal_on_a_sorted_page_keeps_main() {
    keeps_main_refusal(SORTED, "LT NT5 Nb Tests");
}

/// The one test of codeunit `codeunit` in `source` keeps main's refusal at the landing's refresh.
fn keeps_main_refusal(source: &str, codeunit: &str) {
    let o = super::outside_fb_8712::outcomes(source, codeunit);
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

/// The probe of corpus pull request 1852 (open), whole: 1692's literal controls on the page with every property kind.
const EVERY_KIND: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralEveryKind.al");

/// The probe of corpus pull request 1857 (open), whole: a literal control beside a control with a TableRelation.
const BESIDE_RELATION: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralBesideRelation.al");

/// Literal sets no cell measures, a literal Style beside a StyleExpr, and literals beside an array-element control or a
/// cue-group part (review of PR 9666, 2026-12-02), each with BC's answer (BC 29.1).
const SET_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/LiteralSetNeighbors.al");

/// The cells of corpus pull request 1852 pass, flagged with the literal and page-properties entries: each shape of the literal
/// controls on the page with every property kind (the copied base cell of 1682 carries no literal).
#[test]
fn issue_9666_literal_every_kind_cells() {
    let o = super::outside_fb_8712::outcomes(EVERY_KIND, "LT NQ6 Tests");
    assert_eq!(o.len(), 7);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(
            marks.contains(&ListNewLineExtraCodeCodedPageProperties),
            "{name}: {marks:?}"
        );
        let base = name == "NewLine_PageWithCaptionsStylesAndPropertyExpressions_ShowsAndSavesTheRow";
        assert_eq!(
            marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
            !base,
            "{name}: {marks:?}"
        );
    }
}

/// The literal control beside a landing or a later control with a TableRelation passes, flagged (corpus pull request 1857,
/// LT NJ1 and LT NJ2; its sorted half LT NJ3 needs the sorted literals and the Editable-only relation of later pull requests).
#[test]
fn issue_9666_literal_beside_relation_cells() {
    for codeunit in ["LT NJ1 Tests", "LT NJ2 Tests"] {
        let o = super::outside_fb_8712::outcomes(BESIDE_RELATION, codeunit);
        assert_eq!(o.len(), 6, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
                "{name}: {marks:?}"
            );
        }
    }
}

/// Visible = false with Style = None, all three literals on one control, Style = None beside a StyleExpr, two literal
/// controls in another pairing than 1692 :826 gives (Editable alone with Style alone), Visible = false with Editable = true
/// alone on the page (1692 gives it only beside the Remark pair), and a literal
/// control beside an array-element control or a cue-group part keep main's refusal at the landing's refresh.
#[test]
fn issue_9666_literal_set_neighbors_keep_main() {
    for (codeunit, n) in [
        ("LT NK1 Nb Tests", 4),
        ("LT NK2 Nb Tests", 1),
        ("LT NK3 Nb Tests", 1),
        ("LT NK4 Nb Tests", 1),
    ] {
        let o = super::outside_fb_8712::outcomes(SET_NEIGHBORS, codeunit);
        assert_eq!(o.len(), n, "{codeunit}");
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
}
