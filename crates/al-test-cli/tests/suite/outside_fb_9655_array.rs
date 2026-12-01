//! The corpus probe of the item of al-runner issue 9655 on a field control bound to an array element (corpus pull
//! request 1693, merged at 787bf7de, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedArrayElementControl.al:691-871, measured on BC 29.1, 7 of
//! 7 green in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm`
//! pages/code_inserted_coded.rs `coded_array_element_binding`), a read-only field control bound to `Extra[1]`. The
//! probe and the neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedArrayElementControl,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str =
    include_str!("../../../../tests/neighbors/9655-array-element-control/src/ProbeArrayElementControl.al");

/// The neighbor just past the cells, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-array-element-control/src/Neighbors.al");

/// The neighbors the review of PR 9693 asks for, each with BC's answer (BC 29.1).
const REVIEW: &str = include_str!("../../../../tests/neighbors/9655-array-element-control/src/ReviewNeighbors.al");

/// The neighbors the second review of PR 9693 asks for, each with BC's answer (BC 29.1).
const INDEX: &str = include_str!("../../../../tests/neighbors/9655-array-element-control/src/IndexNeighbors.al");

/// The neighbors the third review of PR 9693 asks for, each with BC's answer (BC 29.1).
const SET: &str = include_str!("../../../../tests/neighbors/9655-array-element-control/src/SetNeighbors.al");

/// Every cell passes, flagged with the new entry: the repro, the control without its CaptionClass, the element set in
/// OnAfterGetRecord, which the control shows, and (reviews of PR 9693) a ToolTip on the control, arrays of Text[30], both, and
/// 19 controls on elements 1 to 19 of arrays of 30 Text[30] elements.
#[test]
fn issue_9655_array_element_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ7 Tests");
    assert_eq!(o.len(), 7);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedArrayElementControl,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// The element at a variable index keeps main's refusal at the landing's refresh.
#[test]
fn issue_9655_array_element_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ7 Nb Tests");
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

/// An array-element control without Editable = false or with a Caption, a binding that compares the element, and an array of
/// Decimal keep main's refusal at the landing's refresh (review of PR 9693, 2026-11-30 09:17Z).
#[test]
fn issue_9693_review_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW}"), "LT NZ7 Review Nb Tests");
    assert_eq!(o.len(), 4);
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

/// Extra[2] of two elements, an index outside the array, three elements, Text[250] and Extra[20] of thirty keep main's refusal
/// (review of PR 9693, 2026-11-30 16:19Z).
#[test]
fn issue_9693_index_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{INDEX}"), "LT NZ7 Index Nb Tests");
    assert_eq!(o.len(), 5);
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

/// A ToolTip without a CaptionClass, one control on the seventh element of a thirty-element array, and the 19 controls of a
/// thirty-element array without ToolTips keep main's refusal (review of PR 9693, 2026-12-01 04:39Z).
#[test]
fn issue_9693_set_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{SET}"), "LT NZ7 Set Nb Tests");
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

/// Two controls of one element and the first elements of two arrays keep main's refusal: the page shows one array, as every
/// cell's page does.
#[test]
fn issue_9693_whole_page_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{SET}"), "LT NZ7 Whole Nb Tests");
    assert_eq!(o.len(), 2);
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
