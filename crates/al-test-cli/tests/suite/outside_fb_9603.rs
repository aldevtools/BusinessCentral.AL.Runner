//! The corpus probe of al-runner issue 9603 (corpus pull request 1679, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedView.al:976-1044, measured on BC 29.1, 5 of 5 green in 3
//! runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `CodedObjects::Extra`), a SourceTableView that only sorts. The probe and the neighbors are read from the neighbor app.
//! Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLandingRelation,
    ListNewLineExtraCodeCodedLaterRelationCode, ListNewLineExtraCodeCodedSortedView,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it (its first line says so).
const PROBE: &str = include_str!("../../../../tests/neighbors/9603-sorted-view/src/ProbeSortedView.al");

/// The neighbors just past the cells, each with BC's answer (3 runs of 3 on BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9603-sorted-view/src/Neighbors.al");

/// The neighbors the review of PR 9610 asks for, each with BC's answer (3 runs of 3 on BC 29.1).
const REVIEW: &str = include_str!("../../../../tests/neighbors/9603-sorted-view/src/ReviewNeighbors.al");

/// The probe of the sorted view on pages with a related landing or later control (added to corpus pull request 1679, 24 of
/// 24 green on BC 29.1 in 3 runs), whole, as the neighbor app holds it.
const RELATION: &str = include_str!("../../../../tests/neighbors/9603-sorted-view/src/ProbeSortedViewRelation.al");

/// The neighbor of that probe, with BC's answer (3 runs of 3 on BC 29.1).
const RELATION_NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9603-sorted-view/src/RelationNeighbors.al");

/// The ascending views pass, flagged with the new entry: one field no key begins with (the repro of 9603), the whole secondary
/// key and the primary key written out. The descending ones are measured too and keep main's refusal.
#[test]
fn issue_9603_probe_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ2 Tests");
    assert_eq!(o.len(), 5);
    for (name, r, marks) in &o {
        if name.contains("Descending") {
            assert!(matches!(r, Outcome::NotRun(_)), "{name}: {r:?}");
            continue;
        }
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedSortedView,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// A view with a WHERE part, sorted on the keys' first field or on two fields no key has, and a record handed in the view's
/// own order keep main's refusal at the landing's refresh.
#[test]
fn issue_9603_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ2 Nb Tests");
    assert_eq!(o.len(), 4);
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

/// A view sorted on a field in no key, and the probe's page opened on a record handed descending, keep main's refusal at the
/// landing's refresh: the gate takes only what the cells measure (review of PR 9610, 11:38Z).
#[test]
fn issue_9610_review_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW}"), "LT NZ2 Review Nb Tests");
    assert_eq!(o.len(), 2);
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

/// The review of PR 9610 (2026-11-30): the sorted view on a page whose landing control, or whose later control over a table
/// field with code, has a TableRelation passes, flagged with the sorted view's entry and the relation's.
#[test]
fn issue_9610_relation_cells() {
    for (codeunit, relation) in [
        ("LT NX6 Tests", ListNewLineExtraCodeCodedLandingRelation),
        ("LT NX7 Tests", ListNewLineExtraCodeCodedLaterRelationCode),
    ] {
        let o = super::outside_fb_8712::outcomes(RELATION, codeunit);
        assert_eq!(o.len(), 6, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{codeunit} {name}");
            for id in [ListNewLineExtraCodeCodedSortedView, relation, ListNewLineExtraCodeCoded] {
                assert!(marks.contains(&id), "{codeunit} {name}: {marks:?}");
            }
        }
    }
}

/// The sorted view with the later control's TableRelation over a table field without code, which no cell measures, keeps
/// main's refusal at the landing's refresh.
#[test]
fn issue_9610_relation_neighbor_keeps_main() {
    let o = super::outside_fb_8712::outcomes(RELATION_NEIGHBORS, "LT NW4 Nb Tests");
    assert_eq!(o.len(), 1);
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
