//! The corpus probe of al-runner issue 9602 (corpus pull request 1682, merged, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedPageProperties.al:1304-1366, measured on BC 29.1, 5 of 5 green
//! in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `CodedObjects::Extra`, `PropertyKinds::Wide`), the properties a real page has. The probe and the neighbors are read from
//! the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLandingRelation,
    ListNewLineExtraCodeCodedLaterRelationCode, ListNewLineExtraCodeCodedLiteralProperties,
    ListNewLineExtraCodeCodedPageProperties,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it (its first line says so).
const PROBE: &str = include_str!("../../../../tests/neighbors/9602-page-properties/src/ProbePageProperties.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9602-page-properties/src/Neighbors.al");

/// The neighbors the review of PR 9617 asks for, each with BC's answer (BC 29.1).
const REVIEW: &str = include_str!("../../../../tests/neighbors/9602-page-properties/src/ReviewNeighbors.al");

/// The probe of the properties on pages with a related landing or later control (corpus pull request 1737, merged at 8b14db4a, not pinned yet, 24 of 24
/// green on BC 29.1 in 3 runs), whole, as the neighbor app holds it.
const RELATION: &str =
    include_str!("../../../../tests/neighbors/9602-page-properties/src/ProbePagePropertiesRelation.al");

/// The neighbors of that probe, each with BC's answer (BC 29.1).
const RELATION_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9602-page-properties/src/RelationNeighbors.al");

/// Every cell passes, flagged with the new entry: every kind at once (the repro of 9602), and each kind alone.
#[test]
fn issue_9602_probe_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ5 Tests");
    assert_eq!(o.len(), 5);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedPageProperties,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// A StyleExpr that is an expression, a page property the cells do not declare and a Style value they do not set keep main's
/// refusal at the landing's refresh. Visible as the literal false on a control the handler reads is a literal of
/// ListNewLineExtraCodeCodedLiteralProperties.al (issue 9655): the page takes the steps and the read raises BC's error.
#[test]
fn issue_9602_neighbors_keep_main_and_the_hidden_literal_runs() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ5 Nb Tests");
    assert_eq!(o.len(), 4);
    for (name, r, marks) in &o {
        if name.contains("VisibleAsTheLiteralFalse") {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
                "{name}: {marks:?}"
            );
            continue;
        }
        match r {
            Outcome::NotRun(why) => assert!(
                why.starts_with("CurrPage.Update on a page that shows no row"),
                "{name}: {why}"
            ),
            _ => panic!("{name}: {r:?}"),
        }
    }
}

/// The reviews' neighbors: once the first SetValue's steps run, a read of a control whose Visible expression is false and a
/// SetValue into one whose Editable expression is false are refused at that call; a Visible expression with arithmetic keeps
/// main's refusal; the probe's page opened and closed with OK only, and with the first SetValue on Value, and the read right
/// after the open and the first SetValue on Value of the pages with false expressions, give BC's answer.
#[test]
fn issue_9617_review_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW}"), "LT NZ5 Review Nb Tests");
    assert_eq!(o.len(), 7);
    for (name, r, _) in &o {
        let passes = name.contains("PropertiesPage")
            || name.contains("RightAfterTheOpen")
            || name.contains("FirstSetValueOnValue");
        if passes {
            assert_eq!(*r, Outcome::Pass, "{name}");
            continue;
        }
        let Outcome::NotRun(why) = r else {
            panic!("{name}: {r:?}");
        };
        let want = if name.contains("Arithmetic") {
            "CurrPage.Update on a page that shows no row"
        } else {
            "a call on a control of a List page of the shape of the page with code whose Visible, Editable or Enabled"
        };
        assert!(why.starts_with(want), "{name}: {why}");
    }
}

/// The review of PR 9617 (2026-11-30): the properties on a page whose landing control, or whose later control over a table
/// field with code, has a TableRelation pass, flagged with the properties' entry and the relation's.
#[test]
fn issue_9617_relation_cells() {
    for (codeunit, relation) in [
        ("LT NX8 Tests", ListNewLineExtraCodeCodedLandingRelation),
        ("LT NX9 Tests", ListNewLineExtraCodeCodedLaterRelationCode),
    ] {
        let o = super::outside_fb_8712::outcomes(RELATION, codeunit);
        assert_eq!(o.len(), 6, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{codeunit} {name}");
            for id in [
                ListNewLineExtraCodeCodedPageProperties,
                relation,
                ListNewLineExtraCodeCoded,
            ] {
                assert!(marks.contains(&id), "{codeunit} {name}: {marks:?}");
            }
        }
    }
}

/// The properties with the later control's TableRelation over a table field without code, and a Caption on a related
/// control, which no cell measures, keep main's refusal at the landing's refresh. A false Editable expression on the related
/// later control is refused at the SetValue into it (review of PR 9617, 11:21Z).
#[test]
fn issue_9617_relation_neighbors_keep_main() {
    for codeunit in [
        "LT NW1 Nb Tests",
        "LT NW2 Nb Tests",
        "LT NW3 Nb Tests",
        "LT NW5 Nb Tests",
    ] {
        let o = super::outside_fb_8712::outcomes(RELATION_NEIGHBORS, codeunit);
        assert_eq!(o.len(), 1, "{codeunit}");
        for (name, r, _) in &o {
            let Outcome::NotRun(why) = r else {
                panic!("{codeunit} {name}: {r:?}");
            };
            let want = if codeunit == "LT NW5 Nb Tests" {
                "a call on a control of a List page of the shape of the page with code whose Visible, Editable or Enabled"
            } else {
                "CurrPage.Update on a page that shows no row"
            };
            assert!(why.starts_with(want), "{name}: {why}");
        }
    }
}
