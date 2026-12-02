//! The corpus probe of al-runner issue 10024 (corpus pull request 1847, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewLiteralProperties.al, measured on BC 29.1, 13 of 13 green
//! in 3 runs), run here until a bump pins it: on a page of the page-with-code shape with a sorted view (`al-vm`
//! pages/code_inserted_coded.rs `coded_extra_shape_as`), field controls that carry Editable = true, Visible = false or
//! Style = None as literals. The probe and the neighbor are read from the neighbor app. Delete this file when the pin is in
//! the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLiteralProperties,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteral.al");

/// The neighbor with a literal on a related control of a sorted page, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/Neighbors.al");

/// Every cell passes, flagged with the literal entry: the cells of corpus pull requests 1692 and 1754 with the sorted view,
/// and each literal shape on the sorted page with the page properties (the repro of 10024 among them).
#[test]
fn issue_10024_sorted_literal_cells() {
    for (codeunit, count) in [("LT NS6 Tests", 4), ("LT NS7 Tests", 4), ("LT NS8 Tests", 5)] {
        let o = super::outside_fb_8712::outcomes(PROBE, codeunit);
        assert_eq!(o.len(), count, "{codeunit}");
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
}

/// A literal on the related later control of a sorted page keeps main's refusal at the landing's refresh.
#[test]
fn issue_10024_literal_on_a_related_control_of_a_sorted_page_keeps_main() {
    let o = super::outside_fb_8712::outcomes(NEIGHBORS, "LT NR2 Nb Tests");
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
