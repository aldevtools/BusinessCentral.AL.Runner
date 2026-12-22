//! The corpus probes of al-runner issue 10024 and of the review of al-runner PR 10040, all in the pinned corpus: on a
//! page of the page-with-code shape with a sorted view (`al-vm` pages/code_inserted_coded.rs `coded_extra_shape_as`),
//! field controls that carry Editable = true, Visible = false or Style = None as literals.
//! - corpus pull request 1847, merged at 53be43f8:
//!   tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewLiteralProperties.al;
//! - corpus pull request 1872, merged at cb79aaaf: ListNewLineExtraCodeCodedSortedViewPagePropertiesLiteralKinds.al,
//!   the sorted pages with one property kind and every slot;
//! - corpus pull request 1901, merged at b1b2cfab: ListNewLineExtraCodeCodedSortedViewLiteralRelation.al, the literal
//!   pair beside a landing or a later control with a TableRelation on the sorted page with and without the page
//!   properties, and the landing page without them with a Caption, a captioned part page or a ToolTip on the relation;
//! - corpus pull request 1909, merged at a83f4fd71d: ListNewLineExtraCodeCodedSortedViewLiteralRelationCombined.al,
//!   1901's landing page without the page properties with those facts together;
//! - corpus pull request 1915, merged at 20db7fae4d: ListNewLineExtraCodeCodedSortedViewLiteralRelationSets.al, the
//!   same page with the other 52 sets of the six facts;
//! - corpus pull request 1923, merged at 8a836467: ListNewLineExtraCodeCodedSortedViewLiteralRelationShapes.al, the
//!   shapes beside the literal pair and a relation on the sorted pages;
//! - corpus pull requests 1964 (3c3398caf4), 1965 (f29c390e43), 1966 (575e992973) and 1967 (da194f0c28):
//!   ListNewLineExtraCodeCodedSortedViewLiteralRelation{LaterShapes,WideShapes,WideLaterShapes,LandingShapes}.al,
//!   1923's single changes on each of 1901's four pages, and corpus pull request 1968 (5785dc6a42):
//!   ListNewLineExtraCodeCodedSortedViewLiteralKindSetsSlots.al, the pair and Hint in the other slots of 1923's
//!   kind-set pages.
//!
//! The corpus run counts a flagged pass as a pass; these tests check the flag: the cells run clean of the assumption
//! `list-new-line-extra-code-coded-literal-properties`, and the shapes main serves that no pinned cell measures keep it
//! (`al-vm` pages/code_inserted_literal_slots.rs, al-runner issue 10348). The probes and the neighbor files are read
//! from the neighbor app.

use super::outside_fb_9655_literal::{
    MAIN_REFUSAL, keeps_main_refusal, kind_page, passes_flagged, passes_pinned, refused,
};
use al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedLiteralProperties;
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteral.al");

/// The neighbor with a literal on a related control of a sorted page, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/Neighbors.al");

/// The probe of corpus pull request 1872 (merged at cb79aaaf, pinned), whole: the literal shapes on the sorted pages
/// with one property kind, and the literal controls in other slots and two of them on the sorted page with every
/// property kind.
const KINDS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralKinds.al");

/// The probe of corpus pull request 1901 (merged at b1b2cfab, pinned), whole: the literal pair beside a control
/// with a TableRelation on the sorted
/// pages.
const RELATION: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelation.al");

/// Every cell passes, clean of the literal entry but on the page with every property kind (LT NS8): the cells of corpus pull requests 1692 and 1754 with the sorted view,
/// and each literal shape on the sorted page with the page properties (the repro of 10024 among them).
#[test]
fn issue_10024_sorted_literal_cells() {
    for (codeunit, count) in [("LT NS6 Tests", 4), ("LT NS7 Tests", 4)] {
        passes_pinned(PROBE, codeunit, count);
    }
    passes_flagged(PROBE, "LT NS8 Tests", 5);
}

/// A literal on the related later control of a sorted page keeps main's refusal at the landing's refresh.
#[test]
fn issue_10024_literal_on_a_related_control_of_a_sorted_page_keeps_main() {
    keeps_main_refusal(NEIGHBORS, "LT NR2 Nb Tests");
}

/// The cells of corpus pull request 1872 pass: each literal shape on 1761's sorted pages with one property kind (LT NA2),
/// 1847's two literal controls in the other slots (LT NB3), and two literal controls in every slot of the sorted page with
/// every property kind (LT NB4). The cells on a page with a control, action or part property kind are flagged with the
/// literal entry.
#[test]
fn issue_10040_sorted_literal_kinds_and_slots_cells() {
    passes_pinned(KINDS, "LT NB3 Tests", 5);
    passes_flagged(KINDS, "LT NB4 Tests", 6);
    let o = super::outside_fb_8712::outcomes(KINDS, "LT NA2 Tests");
    assert_eq!(o.len(), 28);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert_eq!(
            marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
            kind_page(name),
            "{name}: {marks:?}"
        );
    }
}

/// The cells of corpus pull request 1901 pass clean of the literal entry: the Remark pair beside 1761's landing and
/// later relations with the page properties (LT NH7, LT NH8) and beside 1679's without them (LT NT8, LT NT9), on the
/// sorted page; and LT NT8 with one fact more: Captions on its four plain controls (LT NE9), a captioned Info part page
/// (LT NF9), a ToolTip on the landing relation (LT NG9), and a Caption on one plain control alone (LT NM9, LT NP9, LT
/// NQ9, LT NR9), six cells each.
#[test]
fn issue_10040_literal_beside_a_relation_on_a_sorted_page_cells() {
    for prefix in [
        "NH7", "NH8", "NT8", "NT9", "NE9", "NF9", "NG9", "NM9", "NP9", "NQ9", "NR9",
    ] {
        passes_pinned(RELATION, &format!("LT {prefix} Tests"), 6);
    }
}

/// The probe of corpus pull request 1909 (merged at a83f4fd71d, pinned), whole: 1901's LT NT8 section with its one-fact
/// sections' facts together.
const COMBINED: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationCombined.al");

/// The cells of corpus pull request 1909 pass clean of the literal entry: 1901's LT NT8 section with a Caption on the
/// first plain control and a ToolTip on the landing relation (LT NK9), Captions on the first two plain controls (LT NL9) and
/// on the first three (LT NN9), and every Caption, the captioned Info part page and the ToolTip at once (LT NO9).
#[test]
fn issue_10040_facts_together_beside_a_relation_on_a_sorted_page_cells() {
    for prefix in ["NK9", "NL9", "NN9", "NO9"] {
        passes_pinned(COMBINED, &format!("LT {prefix} Tests"), 6);
    }
}

/// The probe of corpus pull request 1915 (merged at 20db7fae4d, pinned), whole: 1901's LT NT8 section with the other 52
/// sets of the six facts.
const SETS: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationSets.al");

/// The cells of corpus pull request 1915 pass clean of the literal entry: every set of the six facts that neither 1901
/// nor 1909 measures, without the captioned Info part page and the ToolTip (LT QB0, 8 sets), with the ToolTip alone (LT QC0,
/// 14 sets), with the captioned part page alone (LT QD0, 15 sets) and with both (LT QE0, 15 sets), 6 cells per set.
#[test]
fn issue_10040_facts_in_any_set_beside_a_relation_on_a_sorted_page_cells() {
    for (prefix, sets) in [("QB0", 8), ("QC0", 14), ("QD0", 15), ("QE0", 15)] {
        passes_pinned(SETS, &format!("LT {prefix} Tests"), 6 * sets);
    }
}

/// The probe of corpus pull request 1923 (merged at 8a836467, pinned), whole: the shapes beside the literal pair and a
/// relation on the sorted pages.
const SHAPES: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationShapes.al");

/// The cells of corpus pull request 1923 pass clean of the literal entry: 1901's landing page without the page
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
        passes_pinned(SHAPES, &format!("LT {prefix} Tests"), count);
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

/// The probe of corpus pull request 1964 (merged at 3c3398caf4, pinned), whole: 1923's single changes on 1901's later
/// page without the page properties (LT NT9), with 1923's fixtures.
const LATER_SHAPES: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationLaterShapes.al");

/// The probe of corpus pull request 1965 (merged at f29c390e43, pinned), whole: the same changes on 1901's landing page
/// with the page properties (LT NH7).
const WIDE_SHAPES: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationWideShapes.al");

/// The probe of corpus pull request 1966 (merged at 575e992973, pinned), whole: the same changes on 1901's later page
/// with the page properties (LT NH8).
const WIDE_LATER_SHAPES: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationWideLaterShapes.al");

/// The probe of corpus pull request 1967 (merged at da194f0c28, pinned), whole: the same changes on cells 2 to 6 of
/// 1901's landing page without the page properties (LT NT8).
const LANDING_SHAPES: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralRelationLandingShapes.al");

/// The probe of corpus pull request 1968 (merged at 5785dc6a42, pinned), whole: the literal pair and Hint in the slots
/// 1923 and 1872 leave on 1923's kind-set pages.
const KIND_SETS_SLOTS: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ProbeSortedLiteralKindSetsSlots.al");

/// Each `(codeunit, served, refused)` of `units` in `probe`, compiled once: `served` tests pass, with the literal
/// entry only on a `kind_page`, and `refused` tests, each a cell of the Value control on the Mark field, keep main's refusal at the landing's
/// refresh.
fn cells(probe: &str, units: &[(&str, usize, usize)]) {
    let names: Vec<&str> = units.iter().map(|u| u.0).collect();
    let all = super::outside_fb_8712::outcomes_each(probe, &names);
    for ((codeunit, served, refused), o) in units.iter().zip(all) {
        assert_eq!(o.len(), served + refused, "{codeunit}");
        let mut not_run = 0;
        for (name, r, marks) in &o {
            if let Outcome::NotRun(why) = r {
                assert!(
                    why.starts_with(MAIN_REFUSAL) && name.contains("ValueControlOnMarkField"),
                    "{name}: {why}"
                );
                not_run += 1;
                continue;
            }
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert_eq!(
                marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
                kind_page(name),
                "{name}: {marks:?}"
            );
        }
        assert_eq!(not_run, *refused, "{codeunit}");
    }
}

/// The cells of corpus pull request 1964 pass clean of the literal entry; the Value control on the Mark field keeps
/// main's refusal (six cells of LT TF0 Tests B).
#[test]
fn issue_10040_single_changes_on_the_later_page_cells() {
    cells(
        LATER_SHAPES,
        &[
            ("LT TF0 Tests", 156, 0),
            ("LT TH0 Tests", 6, 0),
            ("LT TI0 Tests", 6, 0),
            ("LT TJ0 Tests", 6, 0),
            ("LT TF0 Tests B", 149, 6),
        ],
    );
}

/// The cells of corpus pull request 1965 pass clean of the literal entry.
#[test]
fn issue_10040_single_changes_on_the_wide_landing_page_cells() {
    cells(
        WIDE_SHAPES,
        &[
            ("LT UF0 Tests", 153, 0),
            ("LT UH0 Tests", 6, 0),
            ("LT UI0 Tests", 6, 0),
            ("LT UJ0 Tests", 6, 0),
            ("LT UK0 Tests", 6, 0),
            ("LT UL0 Tests", 6, 0),
            ("LT UF0 Tests B", 153, 0),
        ],
    );
}

/// The cells of corpus pull request 1966 pass clean of the literal entry; the Value control on the Mark field keeps
/// main's refusal (six cells of LT VF0 Tests B).
#[test]
fn issue_10040_single_changes_on_the_wide_later_page_cells() {
    cells(
        WIDE_LATER_SHAPES,
        &[
            ("LT VF0 Tests", 156, 0),
            ("LT VH0 Tests", 6, 0),
            ("LT VI0 Tests", 6, 0),
            ("LT VJ0 Tests", 6, 0),
            ("LT VL0 Tests", 6, 0),
            ("LT VF0 Tests B", 150, 6),
        ],
    );
}

/// The cells of corpus pull request 1967 pass clean of the literal entry.
#[test]
fn issue_10040_single_changes_on_the_landing_page_cells() {
    cells(
        LANDING_SHAPES,
        &[
            ("LT WF0 Tests", 125, 0),
            ("LT WH0 Tests", 5, 0),
            ("LT WI0 Tests", 5, 0),
            ("LT WJ0 Tests", 5, 0),
            ("LT WL0 Tests", 6, 0),
            ("LT WF0 Tests B", 117, 0),
        ],
    );
}

/// The cells of corpus pull request 1968 pass, with the literal entry only on a `kind_page`.
#[test]
fn issue_10040_literal_slots_on_the_kind_set_pages_cells() {
    let units: Vec<(String, usize)> = KIND_SET_UNITS
        .iter()
        .map(|(k, n)| (format!("LT SB0 {k} Tests"), *n))
        .collect();
    let units: Vec<(&str, usize, usize)> = units.iter().map(|(c, n)| (c.as_str(), *n, 0)).collect();
    cells(KIND_SETS_SLOTS, &units);
}

/// The test codeunits of corpus pull request 1968 and their test counts.
const KIND_SET_UNITS: [(&str, usize); 12] = [
    ("PC", 4),
    ("PA", 3),
    ("PF", 3),
    ("CA", 4),
    ("CF", 4),
    ("AF", 3),
    ("PCA", 4),
    ("PCF", 4),
    ("PAF", 3),
    ("CAF", 4),
    ("One Kind", 13),
    ("No Or Every", 7),
];

/// Two measured single changes on one page, and the refused boundaries of the single changes (ShapeNeighbors.al,
/// TypeNeighbors.al), with BC's answer (BC 29.1, 3 runs of 3: each shows and saves the row as the first cell of LT NT9 or
/// LT NH8, the Kind variable a Code in capitals, Remark a Decimal as 0.00); the head keeps main's refusal at the landing's
/// refresh: a Caption on Mark with a StyleExpr on Name (LT QR0), an action group with a Caption (LT QS0), Lookup = false on
/// the later control (LT QT0), a StyleExpr on the Note control (LT QU0), the later control's Editable as an `=` comparison
/// (LT QV0), the Mark control without ApplicationArea (LT QW0), the Note control without it alone (LT QX0), the Sort No.
/// control without a Caption alone (LT QY0), a ToolTip on Mark (LT QZ0) and on the later page's Name (LT XA0), StyleExpr
/// = Rec.Note (LT XB0), the Kind variable a Code (LT XD0), Rec.Mark compared with another constant (LT XF0), Remark a
/// Code[20] (LT XG0) or a Decimal (LT XJ0), and the two shapes main serves alone, each beside a Caption on Mark
/// (PairNeighbors.al): the Info part without ApplicationArea (LT XO0) and Remark a Text[50] (LT XP0); and the changes
/// main checks nowhere, beside a Caption on Mark: Remark a Text[30] with an InitValue on the table field Note (LT XT0),
/// and an Info part page that shows Status as well (LT XU0); and on LT NT8, where main measures a Caption on Mark, the
/// Info part without ApplicationArea beside it (LT XV0), which leaves main no landing page to take the fact on.
#[test]
fn issue_10040_shape_neighbors_keep_main() {
    let source = format!("{RELATION}\n{SHAPE_NEIGHBORS}\n{TYPE_NEIGHBORS}\n{PAIR_NEIGHBORS}");
    let codeunits = [
        "LT QR0 Tests",
        "LT QS0 Tests",
        "LT QT0 Tests",
        "LT QU0 Tests",
        "LT QV0 Tests",
        "LT QW0 Tests",
        "LT QX0 Tests",
        "LT QY0 Tests",
        "LT QZ0 Tests",
        "LT XA0 Tests",
        "LT XB0 Tests",
        "LT XD0 Tests",
        "LT XF0 Tests",
        "LT XG0 Tests",
        "LT XJ0 Tests",
        "LT XO0 Tests",
        "LT XP0 Tests",
        "LT XT0 Tests",
        "LT XU0 Tests",
        "LT XV0 Tests",
    ];
    for (codeunit, o) in codeunits
        .iter()
        .zip(super::outside_fb_8712::outcomes_each(&source, &codeunits))
    {
        assert_eq!(o.len(), 1, "{codeunit}");
        assert!(
            matches!(&o[0].1, Outcome::NotRun(w) if w.starts_with(MAIN_REFUSAL)),
            "{codeunit}: {:?}",
            o[0].1
        );
    }
}

/// The Value control's Editable a Boolean variable with another write than the one `:= true` at the top level of
/// OnOpenPage, or an exit before it, on LT NH8: set false there (LT XE0), set true there and then false again inside an if
/// (LT XK0), set true after an exit (LT XL0), cleared by a ClearAll in OnAfterGetRecord (LT XM0), passed by var to a
/// procedure that sets it false (LT XN0), with BC's answer (BC 29.1, 3 runs of 3: the first cell of LT NH8, the SetValue
/// accepted; LT XM0 with Kind blank). Main takes any page variable as the Editable of Value on its later wide page,
/// runs the page and refuses the call on the Value control whose Editable is false; the head keeps main's way (review
/// of al-runner PR 10341, 2026-12-05 07:48Z).
#[test]
fn issue_10040_editable_variable_false_at_the_call_is_refused_at_the_call() {
    let source = format!("{RELATION}\n{SHAPE_NEIGHBORS}");
    for codeunit in [
        "LT XE0 Tests",
        "LT XK0 Tests",
        "LT XL0 Tests",
        "LT XM0 Tests",
        "LT XN0 Tests",
    ] {
        refused(&source, codeunit, 1, FALSE_AT_THE_CALL);
    }
}

/// The runtime's refusal of a call on a control whose Editable is false at the call, as on main.
const FALSE_AT_THE_CALL: &str = "a call on a control of a List page of the shape of the page with code whose Visible, \
                                 Editable or Enabled expression is false at the call";

/// The Value control's Editable a page variable other than 1901's on LT NH8 (EditableNeighbors.al), with BC's answer (BC
/// 29.1, 3 runs of 3: the row shown and saved, LT XR0 with Kind blank). Without a call on Value: the variable set false in
/// OnOpenPage (LT XQ0) and cleared by a ClearAll in OnAfterGetRecord (LT XR0). Main runs the page and refuses the steps,
/// which are not measured without the Value SetValue; the head keeps main's way. The variable set true in
/// OnAfterGetRecord only, with the full cell (LT XS0), passes as on main; beside a Caption on Note (LT YD0), which 1966
/// measures beside 1901's variable only, main refuses the landing's refresh and the head keeps main's way (BC 29.1, 3 runs
/// of 3: as LT XS0).
#[test]
fn issue_10040_other_editable_variable_on_the_wide_later_page_keeps_main() {
    let source = format!("{RELATION}\n{SHAPE_NEIGHBORS}\n{EDITABLE_NEIGHBORS}");
    refused(&source, "LT XQ0 Tests", 1, CARD_PART_STEPS);
    refused(&source, "LT XR0 Tests", 1, CARD_PART_STEPS);
    passes_flagged(&source, "LT XS0 Tests", 1);
    refused(&source, "LT YD0 Tests", 1, MAIN_REFUSAL);
}

/// Main's refusal of the steps on a List page with a CardPart FactBox other than the measured ones.
const CARD_PART_STEPS: &str = "a call on a List page with a CardPart FactBox, on the row its new line became";

/// The five forms of LT XE0 to LT XN0 on LT NT9 (EditableNeighbors.al), where the Value control's Editable variable is a
/// change of its own and the cells measure it set true once at the top level of OnOpenPage, with BC's answer (BC 29.1,
/// 3 runs of 3: the first cell of LT NT9; LT YB0 with Kind blank): the variable set false (LT XY0), set true and then
/// false again (LT XZ0), set true after an exit (LT YA0), cleared by a ClearAll (LT YB0) or set false through a var
/// parameter (LT YC0). Main takes no Editable on that Value control and refuses each at the landing's refresh; the head
/// keeps main's way (`variable_set_true_on_open`).
#[test]
fn issue_10040_editable_variable_off_the_measured_form_keeps_main_on_the_later_page() {
    let source = format!("{RELATION}\n{SHAPE_NEIGHBORS}\n{EDITABLE_NEIGHBORS}");
    for codeunit in [
        "LT XY0 Tests",
        "LT XZ0 Tests",
        "LT YA0 Tests",
        "LT YB0 Tests",
        "LT YC0 Tests",
    ] {
        refused(&source, codeunit, 1, MAIN_REFUSAL);
    }
}

/// The Value control's Editable variable on LT NH8, with and without the Value call, and on LT NT9 off the measured
/// form; they use 1901's and LT XE0's fixtures.
const EDITABLE_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/EditableNeighbors.al");

/// The neighbors of the single changes, with BC's answer (BC 29.1); they use the fixtures of 1901 (LT NT9, LT NH8).
const SHAPE_NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ShapeNeighbors.al");

/// Remark of another type, each with its own copy of 1901's LT NT9 fixtures.
const TYPE_NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/TypeNeighbors.al");

/// LT XC0 and LT XH0 (above), each with a Caption on Mark as well, and the changes main checks nowhere, alone and beside
/// a Caption on Mark; they use the fixtures of 1901, of LT XH0 and of LT XT0.
const PAIR_NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/PairNeighbors.al");

/// What main serves beside the literal pair and the later relation, and the head serves as main does, with BC's answer
/// (BC 29.1, 3 runs of 3: the first cell of LT NT9): the Info part without ApplicationArea (LT XC0), Remark a Text[50]
/// (LT XH0), an InitValue on the table field Note (LT XW0) and an Info part page that shows Status as well (LT XX0).
#[test]
fn issue_10040_shapes_main_serves_stay_served() {
    let source = format!("{RELATION}\n{SHAPE_NEIGHBORS}\n{TYPE_NEIGHBORS}\n{PAIR_NEIGHBORS}");
    passes_flagged(&source, "LT XC0 Tests", 1);
    passes_flagged(&source, "LT XH0 Tests", 1);
    passes_flagged(&source, "LT XW0 Tests", 1);
    passes_flagged(&source, "LT XX0 Tests", 1);
}

/// The actions main takes and no cell measures, with BC's answer (BC 29.1, 3 runs of 3: the base cell's readings): LT
/// XS0's Editable variable beside a third action (LT YE0), a third action beside ClearNote without ApplicationArea (LT
/// YF0), a fourth action (LT YG0) and MarkLine without its OnAction (LT YH0) pass as on main; a third action beside a
/// Caption on Mark (LT YI0) leaves main no landing page for the fact, and main and the head refuse the landing's refresh;
/// ClearNote renamed (LT YJ0) or MarkLine with ApplicationArea = Basic (LT YK0) keeps the landing page, and the Caption on
/// Mark beside it passes as on main.
const ACTION_NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/ActionNeighbors.al");

#[test]
fn issue_10040_action_shapes_answer_as_main() {
    let source = format!("{RELATION}\n{SHAPE_NEIGHBORS}\n{EDITABLE_NEIGHBORS}\n{ACTION_NEIGHBORS}");
    for codeunit in [
        "LT YE0 Tests",
        "LT YF0 Tests",
        "LT YG0 Tests",
        "LT YH0 Tests",
        "LT YJ0 Tests",
        "LT YK0 Tests",
    ] {
        passes_flagged(&source, codeunit, 1);
    }
    refused(&source, "LT YI0 Tests", 1, MAIN_REFUSAL);
}

/// One fact main's gate does not compare on each of 1901's four pages, and on LT NT8 beside a Caption on Mark and LT NT9
/// beside a Caption on Remark (MainParityNeighbors.al:1-14973, review of al-runner PR 10341, 2026-12-05 15:30Z), with BC's
/// answer (BC 29.1, 3 runs of 3, read in each neighbor's Check lines): ApplicationArea = Basic on Note, the related control
/// or Remark, Basic, Suite on Kind, LT NH7's Name StyleExpr on Rec.Note or Rec.Mark, a table field the page does not show, a
/// Code[20] field, Remark declared before Sort No., and the Name control's field named Title. Each answers as main at
/// 2a234052c4: BC's row, flagged, but LT NT9 beside a Caption on Remark with ApplicationArea = Basic on Note (LT YK1) or the
/// extra field (LT ZG1), which main refuses at the landing's refresh. Typing into Shown with its own OnValidate, after Name,
/// on the SC and the CA layout of each page (LT ZT1 to LT ZW1, :14974-15539), and into a control without code, Note (LT ZX1,
/// :15541) and the literal control Remark (LT ZY1, :15673), on the SC layout of the later and the landing page, is refused at
/// that SetValue, as main refuses the test (BC shows the row with Shown, Note or Remark typed and Value blank, 3 runs of 3;
/// no cell types into them).
const MAIN_PARITY_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/MainParityNeighbors.al");

#[test]
fn issue_10040_facts_main_does_not_compare_answer_as_main() {
    let source = format!(
        "{RELATION}\n{COMBINED}\n{LATER_SHAPES}\n{WIDE_SHAPES}\n{WIDE_LATER_SHAPES}\n{LANDING_SHAPES}\n{MAIN_PARITY_NEIGHBORS}"
    );
    let refused_at_the_refresh = ["LT YK1 Tests", "LT ZG1 Tests"];
    let typing = [
        "LT ZT1 Tests",
        "LT ZU1 Tests",
        "LT ZV1 Tests",
        "LT ZW1 Tests",
        "LT ZX1 Tests",
        "LT ZY1 Tests",
    ];
    let names: Vec<&str> = MAIN_PARITY_NEIGHBORS
        .lines()
        .filter(|l| l.starts_with("codeunit ") && l.ends_with(" Tests\""))
        .filter_map(|l| l.split('"').nth(1))
        .collect();
    assert_eq!(names.len(), 46);
    let all = super::outside_fb_8712::outcomes_each(&source, &names);
    for (codeunit, o) in names.iter().zip(all) {
        let count = if typing.contains(codeunit) { 2 } else { 1 };
        assert_eq!(o.len(), count, "{codeunit}");
        for (name, r, marks) in &o {
            match r {
                Outcome::NotRun(why) if refused_at_the_refresh.contains(codeunit) => {
                    assert!(why.starts_with(MAIN_REFUSAL), "{name}: {why}")
                }
                Outcome::NotRun(why) if typing.contains(codeunit) => {
                    assert!(why.starts_with(TYPING_REFUSAL), "{name}: {why}")
                }
                _ => {
                    assert_eq!(*r, Outcome::Pass, "{name}");
                    assert!(
                        marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
                        "{name}: {marks:?}"
                    );
                }
            }
        }
    }
}

/// The runtime's refusal of a step after the landing that is no measured later SetValue: on the measured sorted literal
/// pages only the Value control takes it (`literal_relation_write_into`).
const TYPING_REFUSAL: &str = "a call on a List page with a CardPart FactBox, on the row its new line became";

const AREA_ORDER_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/10024-sorted-literal/src/AreaOrderNeighbors.al");

#[test]
fn issue_10040_factboxes_before_the_content_keep_mains_way() {
    let source = format!("{RELATION}\n{AREA_ORDER_NEIGHBORS}");
    for codeunit in ["LT YL0 Tests", "LT YM0 Tests"] {
        refused(&source, codeunit, 1, MAIN_REFUSAL);
    }
}

/// The sorted page without a property kind of 1968 (LT SB0 N) with the Remark and Hint controls split over two middle
/// slots or before Value and after the last control, which corpus pull request 1981 (merged at c8f0f8f666, not pinned
/// yet) measures, and Editable = true alone before Status, which no cell measures (SlotNeighbors.al). Each passes as on
/// main and keeps the literal entry (al-runner issue 10348).
#[test]
fn issue_10348_unmeasured_sorted_slots_keep_the_assumption() {
    let slots = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/SlotNeighbors.al");
    passes_flagged(&format!("{KIND_SETS_SLOTS}\n{slots}"), "LT SE9 Nb Tests", 3);
}

/// As `issue_10348_one_fact_beside_a_pinned_layout_keeps_the_assumption` on the sorted page (LT SB0 fixtures,
/// SlotFactNeighbors.al), with a view on another field (review of al-runner PR 11071).
#[test]
fn issue_10348_one_fact_beside_a_pinned_sorted_layout_keeps_the_assumption() {
    let facts = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/SlotFactNeighbors.al");
    let source = format!("{KIND_SETS_SLOTS}\n{facts}");
    // M04 (no OnValidate on Value) is refused at a later step, so it is the neighbor app's alone.
    for n in [0, 1, 2, 3, 5, 6, 7, 8, 9] {
        passes_flagged(&source, &format!("LT SB0 M{n:02} Tests"), 1);
    }
    for n in 10..19 {
        passes_flagged(&source, &format!("LT SB0T{n} Tests"), 1);
    }
    // M19 (Remark outside the repeater) is refused at a later step, so it is the neighbor app's alone.
}

/// As `issue_10348_one_fact_beside_a_pinned_layout_keeps_the_assumption` on the sorted page with a TableRelation (LT NT8
/// fixtures, RelationFactNeighbors.al): where a literal control stands, a systempart, a property value of the page, a
/// FactBox part control and a control of a part page, the TableRelation; R06 is a page only
/// the walk serves, whose table has an OnLookup trigger (review of al-runner PR 11071).
#[test]
fn issue_10348_one_fact_beside_a_pinned_relation_page_keeps_the_assumption() {
    let facts = include_str!("../../../../tests/neighbors/10024-sorted-literal/src/RelationFactNeighbors.al");
    let source = format!("{RELATION}\n{facts}");
    for n in 0..7 {
        passes_flagged(&source, &format!("LT NT8 R{n:02} Tests"), 1);
    }
}
