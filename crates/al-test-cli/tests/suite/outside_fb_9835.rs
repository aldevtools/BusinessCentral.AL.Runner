//! The corpus probe of al-runner issue 9835 (corpus pull request 1761, merged at 7242f67a, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewPageProperties.al:1318-1374 and
//! ListNewLineExtraCodeCodedSortedViewPagePropertiesRelation.al:587-1274; corpus pull request 1782, merged at 1d66db52, not pinned yet:
//! ListNewLineExtraCodeCodedSortedViewPagePropertiesFieldRelation.al:444-503; measured on BC 29.1, 22 of 22
//! green in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm`
//! pages/code_inserted_coded.rs `coded_extra_shape_as`), a sorted SourceTableView together with the page properties of 9602. The
//! probe and the neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLandingFieldRelation,
    ListNewLineExtraCodeCodedLandingRelation, ListNewLineExtraCodeCodedLaterRelationCode,
    ListNewLineExtraCodeCodedPageProperties, ListNewLineExtraCodeCodedSortedView,
    ListNewLineExtraCodeCodedSortedViewPageProperties,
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

/// The probe of the sorted view with the page properties on the page of ListNewLineExtraCodeCodedLandingFieldRelation.al,
/// whose landing table field declares the control's TableRelation, whole, as the neighbor app holds it.
const FIELD_RELATION: &str = include_str!(
    "../../../../tests/neighbors/9835-sorted-view-page-properties/src/ProbeSortedViewPagePropertiesFieldRelation.al"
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
/// landing control with a TableRelation (six value classes), the later control over a table field with code (six), and the
/// landing control whose table field declares the same TableRelation (five).
#[test]
fn issue_9835_relation_cells() {
    for (probe, codeunit, cells, arm) in [
        (RELATION, "LT NY5 Tests", 6, ListNewLineExtraCodeCodedLandingRelation),
        (RELATION, "LT NY7 Tests", 6, ListNewLineExtraCodeCodedLaterRelationCode),
        (
            FIELD_RELATION,
            "LT NY8 Tests",
            5,
            ListNewLineExtraCodeCodedLandingFieldRelation,
        ),
    ] {
        let o = super::outside_fb_8712::outcomes(probe, codeunit);
        assert_eq!(o.len(), cells, "{codeunit}");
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

/// The landing control without a TableRelation with only a ToolTip under the sorted view and the control properties passes,
/// flagged: the properties of a control without a TableRelation are taken one by one, as on the page without the view. The
/// related later control with only an Editable expression (LT NT2) passes, flagged, since corpus pull request 1846 measures
/// that set (ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationEditable.al:451; al-runner issue 10023).
#[test]
fn issue_9835_unrelated_subset_runs() {
    for codeunit in ["LT NT4 Nb Tests", "LT NT2 Nb Tests"] {
        let o = super::outside_fb_8712::outcomes(NEIGHBORS, codeunit);
        assert_eq!(o.len(), 1, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{name}");
            for id in [
                ListNewLineExtraCodeCodedSortedViewPageProperties,
                ListNewLineExtraCodeCodedPageProperties,
            ] {
                assert!(marks.contains(&id), "{name}: {marks:?}");
            }
        }
    }
}

/// Each neighbor keeps main's refusal at the landing's refresh: a view on two fields with the page properties, and the
/// sorted view with a subset of the properties the cells set together (review of al-runner PR 9836, 2026-12-01 09:42Z): the
/// related landing control with only a ToolTip, the page with only a Caption.
#[test]
fn issue_9835_neighbors_keep_main() {
    for codeunit in ["LT NY4 Nb Tests", "LT NY9 Nb Tests", "LT NT1 Nb Tests"] {
        let o = super::outside_fb_8712::outcomes(NEIGHBORS, codeunit);
        assert_eq!(o.len(), 1, "{codeunit}");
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
