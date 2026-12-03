//! The corpus probes of al-runner issue 10024 and of the review of al-runner PR 10040, run here until a bump pins them: on a
//! page of the page-with-code shape with a sorted view (`al-vm` pages/code_inserted_coded.rs `coded_extra_shape_as`), field
//! controls that carry Editable = true, Visible = false or Style = None as literals.
//! - corpus pull request 1847, open: tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewLiteralProperties.al,
//!   13 of 13 green on BC 29.1 in 3 runs;
//! - corpus pull request 1872, open: ListNewLineExtraCodeCodedSortedViewPagePropertiesLiteralKinds.al, the sorted pages with one
//!   property kind and every slot, 39 of 39 green on BC 29.1 in 3 runs.
//!
//! The probes and the two neighbor files (Neighbors.al, SortedRelationNeighbors.al) are read from the neighbor app. Delete this
//! file when the pins are in the corpus.

use super::outside_fb_9655_literal::{keeps_main_refusal, passes_flagged};
use al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedLiteralProperties;
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteral.al");

/// The neighbor with a literal on a related control of a sorted page, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/Neighbors.al");

/// The probe of corpus pull request 1872 (open), whole: the literal shapes on the sorted pages with one property kind, and the
/// literal controls in other slots and two of them on the sorted page with every property kind.
const KINDS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralKinds.al");

/// The literal pair beside a landing control with a TableRelation on a sorted page (review of PR 10040, 2026-12-03), with
/// BC's answer (BC 29.1).
const RELATION: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/SortedRelationNeighbors.al");

/// Every cell passes, flagged with the literal entry: the cells of corpus pull requests 1692 and 1754 with the sorted view,
/// and each literal shape on the sorted page with the page properties (the repro of 10024 among them).
#[test]
fn issue_10024_sorted_literal_cells() {
    for (codeunit, count) in [("LT NS6 Tests", 4), ("LT NS7 Tests", 4), ("LT NS8 Tests", 5)] {
        passes_flagged(PROBE, codeunit, count);
    }
}

/// A literal on the related later control of a sorted page keeps main's refusal at the landing's refresh.
#[test]
fn issue_10024_literal_on_a_related_control_of_a_sorted_page_keeps_main() {
    keeps_main_refusal(NEIGHBORS, "LT NR2 Nb Tests");
}

/// The cells of corpus pull request 1872 pass: each literal shape on 1761's sorted pages with one property kind (LT NA2),
/// 1847's two literal controls in the other slots (LT NB3), and two literal controls in every slot of the sorted page with
/// every property kind (LT NB4). Every cell with a literal control is flagged with the literal entry; the copied base cells of
/// 1761 are not.
#[test]
fn issue_10040_sorted_literal_kinds_and_slots_cells() {
    passes_flagged(KINDS, "LT NB3 Tests", 5);
    passes_flagged(KINDS, "LT NB4 Tests", 6);
    let o = super::outside_fb_8712::outcomes(KINDS, "LT NA2 Tests");
    assert_eq!(o.len(), 28);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert_eq!(
            marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
            !NA2_BASE_CELLS.contains(&name.as_str()),
            "{name}: {marks:?}"
        );
    }
}

/// The cells of 1761 that 1872 copies unchanged as the bases of LT NA2 (:1101, :1199, :1297, :1395): no literal control.
const NA2_BASE_CELLS: [&str; 4] = [
    "NewLine_PageWithItsOwnPageProperties_ShowsAndSavesTheRow",
    "NewLine_PageWithControlProperties_ShowsAndSavesTheRow",
    "NewLine_PageWithActionProperties_ShowsAndSavesTheRow",
    "NewLine_PageWithPartProperties_ShowsAndSavesTheRow",
];

/// The literal pair beside a landing control with a TableRelation on the sorted page with the page properties keeps main's
/// refusal: 1857's relation cells have no view.
#[test]
fn issue_10040_literal_beside_a_relation_on_a_sorted_page_keeps_main() {
    keeps_main_refusal(RELATION, "LT NI1 Nb Tests");
}
