//! The corpus probe of the item of al-runner issue 9655 on literal Editable, Visible and Style (corpus pull request 1692, merged at 7a22983b, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLiteralProperties.al:826-878, measured on BC 29.1, 4 of 4 green
//! in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `coded_literal_control_props`), field controls with Editable = true, Visible = false and Style = None as literals. The probe
//! and the neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLiteralProperties,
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

/// A SetValue into the landing or the later control that carries a literal is refused at the call; the literal on a control bound
/// to a variable keeps main's refusal at the landing's refresh (review of PR 9666, 2026-11-30 09:17Z).
#[test]
fn issue_9666_review_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW}"), "LT NZ6 Review Nb Tests");
    assert_eq!(o.len(), 3);
    for (name, r, _) in &o {
        let Outcome::NotRun(why) = r else {
            panic!("{name}: {r:?}");
        };
        let want = if name.contains("VariableControl") {
            "CurrPage.Update on a page that shows no row"
        } else {
            "a SetValue into a control of a List page of the shape of the page with code that carries"
        };
        assert!(why.starts_with(want), "{name}: {why}");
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
