//! The corpus probe of al-runner issue 10023 (corpus pull request 1846, merged at b622b2ca, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationEditable.al, measured
//! on BC 29.1, 12 of 12 green in 3 runs), run here until a bump pins it: on the sorted page of the page-with-code
//! shape with the page properties (`al-vm` pages/code_inserted_coded.rs `later_editable_variable_alone`), a later
//! control with a TableRelation that carries only an Editable variable. The probe and the neighbors are read from
//! the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLaterRelationCode,
    ListNewLineExtraCodeCodedLaterRelationConditions, ListNewLineExtraCodeCodedSortedViewPageProperties,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str =
    include_str!("../../../../tests/neighbors/10023-sorted-relation-editable/src/ProbeSortedRelationEditable.al");

/// The neighbors with another part of the later control's set, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10023-sorted-relation-editable/src/Neighbors.al");

/// Every cell passes, flagged with the sorted-view entry: the six value classes with the relation of corpus pull request
/// 1761 and with three field and three const conditions, the later control carrying only its Editable expression.
#[test]
fn issue_10023_sorted_relation_editable_cells() {
    for codeunit in ["LT NS4 Tests", "LT NS5 Tests"] {
        let o = super::outside_fb_8712::outcomes(PROBE, codeunit);
        assert_eq!(o.len(), 6, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{name}");
            for id in [
                ListNewLineExtraCodeCodedSortedViewPageProperties,
                ListNewLineExtraCodeCodedLaterRelationCode,
                ListNewLineExtraCodeCoded,
            ] {
                assert!(marks.contains(&id), "{name}: {marks:?}");
            }
            if codeunit == "LT NS5 Tests" {
                assert!(
                    marks.contains(&ListNewLineExtraCodeCodedLaterRelationConditions),
                    "{name}: {marks:?}"
                );
            }
        }
    }
}

/// Every other part of the set keeps main's refusal at the landing's refresh: Lookup and the ToolTip, the Editable expression
/// with Lookup or with the ToolTip, none of the set, and an Editable expression in another form than the cells' variable.
#[test]
fn issue_10023_other_subsets_keep_main() {
    for codeunit in [
        "LT NR3 Nb Tests",
        "LT NR4 Nb Tests",
        "LT NR5 Nb Tests",
        "LT NR6 Nb Tests",
        "LT NR7 Nb Tests",
    ] {
        let o = super::outside_fb_8712::outcomes(NEIGHBORS, codeunit);
        assert_eq!(o.len(), 1, "{codeunit}");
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
}
