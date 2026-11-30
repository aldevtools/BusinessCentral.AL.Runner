//! The corpus probe of al-runner issue 9835 (corpus pull request 1761, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewPageProperties.al:1318-1374 and
//! ListNewLineExtraCodeCodedSortedViewPagePropertiesRelation.al:587-1274, measured on BC 29.1, 17 of 17
//! green in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm`
//! pages/code_inserted_coded.rs `coded_extra_shape_as`), a sorted SourceTableView together with the page properties of 9602. The
//! probe and the neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLandingRelation,
    ListNewLineExtraCodeCodedLaterRelationCode, ListNewLineExtraCodeCodedPageProperties,
    ListNewLineExtraCodeCodedSortedView, ListNewLineExtraCodeCodedSortedViewPageProperties,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str =
    include_str!("../../../../tests/neighbors/9835-sorted-view-page-properties/src/ProbeSortedViewPageProperties.al");

/// The probe of the sorted view with the page properties on the pages of the merged relation probes, whole, as the neighbor
/// app holds it.
const RELATION: &str = include_str!(
    "../../../../tests/neighbors/9835-sorted-view-page-properties/src/ProbeSortedViewPagePropertiesRelation.al"
);

/// The neighbors, each with BC's answer (3 runs of 3 on BC 29.1).
const NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9835-sorted-view-page-properties/src/SortedWideNeighbors.al");

/// Every cell passes, flagged with the new entry: the sorted view of :976 on the page with every property kind (the repro of
/// 9835) and on the pages with one kind each.
#[test]
fn issue_9835_probe_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NY3 Tests");
    assert_eq!(o.len(), 5);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedSortedViewPageProperties,
            ListNewLineExtraCodeCodedSortedView,
            ListNewLineExtraCodeCodedPageProperties,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// Every cell of the relation probes passes with both facts, flagged with the new entry and the relation entry of its arm: the
/// landing control with a TableRelation (six value classes) and the later control over a table field with code (six).
#[test]
fn issue_9835_relation_cells() {
    for (codeunit, arm) in [
        ("LT NY5 Tests", ListNewLineExtraCodeCodedLandingRelation),
        ("LT NY7 Tests", ListNewLineExtraCodeCodedLaterRelationCode),
    ] {
        let o = super::outside_fb_8712::outcomes(RELATION, codeunit);
        assert_eq!(o.len(), 6, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{name}");
            for id in [
                ListNewLineExtraCodeCodedSortedViewPageProperties,
                ListNewLineExtraCodeCodedSortedView,
                arm,
            ] {
                assert!(marks.contains(&id), "{name}: {marks:?}");
            }
        }
    }
}

/// A view on two fields with the page properties keeps main's refusal at the landing's refresh.
#[test]
fn issue_9835_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(NEIGHBORS, "LT NY4 Nb Tests");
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
