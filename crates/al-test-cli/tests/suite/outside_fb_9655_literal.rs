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
    refused(&format!("{PROBE}\n{REVIEW}"), "LT NZ6 Review Nb Tests", 3, MAIN_REFUSAL);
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

/// Main's refusal at the landing's refresh.
const MAIN_REFUSAL: &str = "CurrPage.Update on a page that shows no row";

/// The one test of codeunit `codeunit` in `source` keeps main's refusal at the landing's refresh.
fn keeps_main_refusal(source: &str, codeunit: &str) {
    refused(source, codeunit, 1, MAIN_REFUSAL);
}

/// Each of the `n` tests of codeunit `codeunit` in `source` is refused with a reason that starts with `why`.
fn refused(source: &str, codeunit: &str, n: usize, why: &str) {
    let o = super::outside_fb_8712::outcomes(source, codeunit);
    assert_eq!(o.len(), n, "{codeunit}");
    for (name, r, _) in &o {
        assert!(matches!(r, Outcome::NotRun(w) if w.starts_with(why)), "{name}: {r:?}");
    }
}

/// The probe of corpus pull request 1852 (merged at 7d1cc8e3, not pinned yet), whole: 1692's literal controls on the page with every property kind.
const EVERY_KIND: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralEveryKind.al");

/// The probe of corpus pull request 1857 (merged at 124f9d16, not pinned yet), whole: a literal control beside a control with a TableRelation.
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
        refused(SET_NEIGHBORS, codeunit, n, MAIN_REFUSAL);
    }
}

/// The probe of corpus pull request 1871 (merged at 38dee04e, not pinned yet), whole: the literal shapes on the pages with one property kind, and the
/// literal controls before the landing control and before the Value control.
const KINDS: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralKinds.al");

/// A SetValue into a control that carries a literal (review of PR 9666, 2026-12-03), with BC's answer (BC 29.1).
const WRITE_NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/WriteNeighbors.al");

/// A literal control beside a control with a TableRelation in shapes no cell measures (review of PR 9666, 2026-12-03), with
/// BC's answer (BC 29.1).
const RELATION_SHAPES: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/RelationShapeNeighbors.al");

/// The cells of corpus pull request 1871 pass: each literal shape on 1682's pages with one property kind (LT NA1), 1692's two
/// literal controls in the other slots (LT NB1), the two literal controls in the other slots of the page with every property
/// kind (LT NB2), and the Remark pair in the other slots beside 1737's landing and later relations (LT NB5, LT NB6). A cell
/// with a literal control is flagged with the literal entry; the copied base cells of 1682 and 1737 are not.
#[test]
fn issue_9666_literal_kinds_and_slots_cells() {
    for (codeunit, n) in [
        ("LT NA1 Tests", 28),
        ("LT NB1 Tests", 5),
        ("LT NB2 Tests", 5),
        ("LT NB5 Tests", 4),
        ("LT NB6 Tests", 4),
    ] {
        let o = super::outside_fb_8712::outcomes(KINDS, codeunit);
        assert_eq!(o.len(), n, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert_eq!(
                marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
                name.contains("Literal"),
                "{name}: {marks:?}"
            );
        }
    }
}

/// A SetValue into the landing control with the literal Editable = true, and into the later control with the literal Style =
/// None, which BC takes, is refused at the SetValue: no cell writes a literal control.
#[test]
fn issue_9666_literal_write_neighbors_refused() {
    for codeunit in ["LT NH1 Nb Tests", "LT NH2 Nb Tests"] {
        refused(
            &format!("{PROBE}\n{WRITE_NEIGHBORS}"),
            codeunit,
            1,
            "a SetValue into a control of a List page of the shape of the page with code that carries",
        );
    }
}

/// Beside a control with a TableRelation, a literal control with an OnValidate of its own, a landing control whose table field
/// has its own relation, and the literal Editable = true alone keep main's refusal at the landing's refresh: 1857 measures
/// only the Remark pair without a trigger beside the relations of 1737.
#[test]
fn issue_9666_literal_beside_unmeasured_relations_keep_main() {
    for codeunit in ["LT NH3 Nb Tests", "LT NH4 Nb Tests", "LT NH5 Nb Tests"] {
        keeps_main_refusal(&format!("{BESIDE_RELATION}\n{RELATION_SHAPES}"), codeunit);
    }
}

/// A literal control beside a FactBox the part gate takes on the plain page (review of PR 9666, 2026-12-03 12:36Z), with BC's
/// answer (BC 29.1): beside the FactBox that enqueues its task through a procedure (corpus pull request 1695) and beside the
/// FactBox with an OnPageBackgroundTaskError, which no literal cell measures.
const PART_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/LiteralPartNeighbors.al");

/// Those literal pages keep main's refusal at the landing's refresh.
#[test]
fn issue_9666_literal_beside_unmeasured_factboxes_keep_main() {
    for codeunit in ["LT NK5 Nb Tests", "LT NK6 Nb Tests"] {
        refused(PART_NEIGHBORS, codeunit, 1, MAIN_REFUSAL);
    }
}

/// A literal control beside an action whose Visible joins two comparisons (review of PR 9666, 2026-12-03 17:39Z), with BC's
/// answer (BC 29.1): corpus pull request 1692's Editable page (cell :840) with the joined action of corpus pull request 1853.
/// No cell combines the two, so the page keeps main's refusal at the landing's refresh.
#[test]
fn issue_9666_literal_beside_a_joined_visible_action_keeps_main() {
    keeps_main_refusal(
        include_str!("../../../../tests/neighbors/9655-literal-properties/src/LiteralJoinedVisibleNeighbors.al"),
        "LT NK7 Nb Tests",
    );
}
