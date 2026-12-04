//! The corpus probes of al-runner issue 10024 and of the review of al-runner PR 10040, run here until a bump pins them: on a
//! page of the page-with-code shape with a sorted view (`al-vm` pages/code_inserted_coded.rs `coded_extra_shape_as`), field
//! controls that carry Editable = true, Visible = false or Style = None as literals.
//! - corpus pull request 1847, merged at 53be43f8, not pinned yet:
//!   tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewLiteralProperties.al, 13 of 13 green on BC 29.1 in 3 runs;
//! - corpus pull request 1872, merged at cb79aaaf, not pinned yet: ListNewLineExtraCodeCodedSortedViewPagePropertiesLiteralKinds.al,
//!   the sorted pages with one property kind and every slot, 39 of 39 green on BC 29.1 in 3 runs;
//! - corpus pull request 1901, merged at b1b2cfab, not pinned yet:
//!   ListNewLineExtraCodeCodedSortedViewLiteralRelation.al, the literal pair beside a landing or a
//!   later control with a TableRelation on the sorted page with and without the page properties, and the landing page without
//!   them with a Caption, a captioned part page or a ToolTip on the relation, 66 of 66 green on BC 29.1 in 3 runs;
//! - corpus pull request 1909, open: ListNewLineExtraCodeCodedSortedViewLiteralRelationCombined.al, 1901's landing page without
//!   the page properties with those facts together, 24 of 24 green on BC 29.1 in 3 runs;
//! - corpus pull request 1915, open: ListNewLineExtraCodeCodedSortedViewLiteralRelationSets.al, the same page with the other 52
//!   sets of the six facts, 312 of 312 green on BC 29.1 in 3 runs;
//! - corpus pull request 1923, merged at 8a836467, not pinned yet: ListNewLineExtraCodeCodedSortedViewLiteralRelationShapes.al, the shapes beside the
//!   literal pair and a relation on the sorted pages, 119 of 119 green on BC 29.1 in 3 runs and on BC 27.5, 28.5 and 29.0.
//!
//! The probes and the neighbor files (Neighbors.al, FactNeighbors.al) are read from the neighbor app. Delete this file
//! when the pins are in the corpus.

use super::outside_fb_9655_literal::{MAIN_REFUSAL, keeps_main_refusal, passes_flagged, refused};
use al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedLiteralProperties;
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteral.al");

/// The neighbor with a literal on a related control of a sorted page, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/Neighbors.al");

/// The probe of corpus pull request 1872 (merged at cb79aaaf, not pinned yet), whole: the literal shapes on the sorted pages with one property kind, and the
/// literal controls in other slots and two of them on the sorted page with every property kind.
const KINDS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralKinds.al");

/// The probe of corpus pull request 1901 (merged at b1b2cfab, not pinned yet), whole: the literal pair beside a control
/// with a TableRelation on the sorted
/// pages.
const RELATION: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelation.al");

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

/// The cells of corpus pull request 1901 pass, flagged with the literal entry: the Remark pair beside 1761's landing and later
/// relations with the page properties (LT NH7, LT NH8) and beside 1679's without them (LT NT8, LT NT9), on the sorted page;
/// and LT NT8 with one fact more: Captions on its four plain controls (LT NE9), a captioned Info part page (LT NF9), a ToolTip
/// on the landing relation (LT NG9), and a Caption on one plain control alone (LT NM9, LT NP9, LT NQ9, LT NR9), six cells each.
#[test]
fn issue_10040_literal_beside_a_relation_on_a_sorted_page_cells() {
    for prefix in [
        "NH7", "NH8", "NT8", "NT9", "NE9", "NF9", "NG9", "NM9", "NP9", "NQ9", "NR9",
    ] {
        passes_flagged(RELATION, &format!("LT {prefix} Tests"), 6);
    }
}

/// The probe of corpus pull request 1909 (open), whole: 1901's LT NT8 section with its one-fact sections' facts together.
const COMBINED: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationCombined.al");

/// The cells of corpus pull request 1909 pass, flagged with the literal entry: 1901's LT NT8 section with a Caption on the
/// first plain control and a ToolTip on the landing relation (LT NK9), Captions on the first two plain controls (LT NL9) and
/// on the first three (LT NN9), and every Caption, the captioned Info part page and the ToolTip at once (LT NO9).
#[test]
fn issue_10040_facts_together_beside_a_relation_on_a_sorted_page_cells() {
    for prefix in ["NK9", "NL9", "NN9", "NO9"] {
        passes_flagged(COMBINED, &format!("LT {prefix} Tests"), 6);
    }
}

/// The probe of corpus pull request 1915 (open), whole: 1901's LT NT8 section with the other 52 sets of the six facts.
const SETS: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationSets.al");

/// The cells of corpus pull request 1915 pass, flagged with the literal entry: every set of the six facts that neither 1901
/// nor 1909 measures, without the captioned Info part page and the ToolTip (LT QB0, 8 sets), with the ToolTip alone (LT QC0,
/// 14 sets), with the captioned part page alone (LT QD0, 15 sets) and with both (LT QE0, 15 sets), 6 cells per set.
#[test]
fn issue_10040_facts_in_any_set_beside_a_relation_on_a_sorted_page_cells() {
    for (prefix, sets) in [("QB0", 8), ("QC0", 14), ("QD0", 15), ("QE0", 15)] {
        passes_flagged(SETS, &format!("LT {prefix} Tests"), 6 * sets);
    }
}

/// The probe of corpus pull request 1923 (merged at 8a836467, not pinned yet), whole: the shapes beside the literal pair and a relation on the sorted pages.
const SHAPES: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationShapes.al");

/// The cells of corpus pull request 1923 pass, flagged with the literal entry: 1901's landing page without the page
/// properties with one change each (LT RF0), its later-relation page with one change each (LT RG0), the Remark or Value field
/// a Code or with an OnValidate of its own (LT RH0 to LT RK0), the Name field a Code beside the later relation (LT RL0), and
/// 1901's pages with the page properties with one change each (LT RM0 beside the landing relation, LT RN0 beside the later
/// one).
#[test]
fn issue_10040_shapes_beside_a_literal_and_a_relation_on_a_sorted_page_cells() {
    for (prefix, count) in [
        ("RF0", 61),
        ("RG0", 19),
        ("RH0", 1),
        ("RI0", 1),
        ("RJ0", 1),
        ("RK0", 6),
        ("RL0", 6),
        ("RM0", 12),
        ("RN0", 12),
    ] {
        passes_flagged(SHAPES, &format!("LT {prefix} Tests"), count);
    }
}

/// The neighbors that no cell measures (FactNeighbors.al), with BC's answer (BC 29.1, 3 runs of 3); the head keeps main's
/// refusal at the landing's refresh. The test of LT QP0 is the first cell of LT NT9 on its page with the relation of two key
/// links and no const (2/0), a count 1722 measures without the literal pair only; the test of LT QQ0 is the same cell on
/// LT NT9's own page with Style = Strong on the Note control, a literal property 1923 does not measure beside the relation.
#[test]
fn issue_10040_shapes_off_the_measured_pages_keep_main() {
    let source = format!("{RELATION}\n{FACTS}");
    refused(&source, "LT QP0 Tests", 1, MAIN_REFUSAL);
    refused(&source, "LT QQ0 Tests", 1, MAIN_REFUSAL);
}

/// The neighbors of the shapes, with BC's answer (BC 29.1); they use the fixtures of 1901 (LT NT9).
const FACTS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/FactNeighbors.al");
