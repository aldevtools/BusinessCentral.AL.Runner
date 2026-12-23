//! The corpus probe of the item of al-runner issue 9655 on literal Editable, Visible and Style (corpus pull request
//! 1692, merged at 7a22983b: tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLiteralProperties.al:826-878)
//! and its follow-ups 1754, 1852, 1857 and 1871, all in the pinned corpus: on the page of the page-with-code shape
//! (`al-vm` pages/code_inserted_coded.rs `coded_literal_control_props`), field controls with Editable = true, Visible =
//! false and Style = None as literals. The corpus run counts a flagged pass as a pass; these tests check the flag: a
//! page whose literal controls stand as a pinned cell has them runs clean, and a slot no cell measures keeps the
//! assumption `list-new-line-extra-code-coded-literal-properties` (`al-vm` pages/code_inserted_literal_slots.rs). The
//! probes and the neighbors are read from the neighbor app.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLiteralProperties,
    ListNewLineExtraCodeCodedPageProperties,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralProperties.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/Neighbors.al");

/// The cells with an OnValidate on the controls that carry the literals (corpus pull request 1754, merged at 00ce4f82,
/// pinned), whole, as the neighbor app holds it.
const VALIDATE: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralPropertiesValidate.al");

/// The neighbors the review of PR 9666 asks for, each with BC's answer (BC 29.1).
const REVIEW: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/ReviewNeighbors.al");

/// The neighbor of a literal on a related control (review of PR 9666, 2026-12-01 04:39Z), with BC's answer (BC 29.1).
const RELATION: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/LiteralRelationNeighbors.al");

/// Every cell passes clean of the literal entry: both controls of the repro, and each literal alone (pinned).
#[test]
fn issue_9655_literal_property_cells() {
    passes_pinned(PROBE, "LT NZ6 Tests", 4);
}

/// Each of the `n` tests of codeunit `codeunit` in `source` passes, flagged with the literal entry and the entries of the
/// page with code.
pub(super) fn passes_flagged(source: &str, codeunit: &str, n: usize) {
    passes_with_literal_mark(source, codeunit, n, true);
}

/// Each of the `n` tests of codeunit `codeunit` in `source` passes, flagged with the entries of the page with code and
/// not with the literal entry: its literal controls stand as a pinned cell has them.
pub(super) fn passes_pinned(source: &str, codeunit: &str, n: usize) {
    passes_with_literal_mark(source, codeunit, n, false);
}

/// Whether the cell `name` is on a page with a property kind of the field controls, the actions or the parts, which keeps
/// the literal entry (review of al-runner PR 11071).
pub(super) fn kind_page(name: &str) -> bool {
    let kinds = [
        "EveryPropertyKind",
        "ControlProperties",
        "ActionProperties",
        "PartProperties",
    ];
    // A kind page without a literal control, a copied base cell, has nothing to mark.
    name.contains("Literal") && kinds.iter().any(|k| name.contains(k))
}

/// Each of the `n` tests of codeunit `codeunit` in `source` passes, flagged with the entries of the page with code, and
/// with the literal entry when `literal`.
fn passes_with_literal_mark(source: &str, codeunit: &str, n: usize, literal: bool) {
    let o = super::outside_fb_8712::outcomes(source, codeunit);
    assert_eq!(o.len(), n, "{codeunit}");
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [ListNewLineExtraCodeCoded, ListNewLineExtraCode] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
        assert_eq!(
            marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
            literal,
            "{name}: {marks:?}"
        );
    }
}

/// A read of the control whose Visible is the literal false raises BC's error, as the neighbor expects, on the repro's
/// page, whose literal controls stand as the pinned cell has them; Style = Attention, a literal the cells do not set,
/// keeps main's refusal at the landing's refresh.
#[test]
fn issue_9655_literal_property_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ6 Nb Tests");
    assert_eq!(o.len(), 2);
    for (name, r, marks) in &o {
        if name.contains("VisibleFalseRead") {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                !marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
                "{name}: {marks:?}"
            );
        } else {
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

/// The cells of corpus pull request 1754 (merged at 00ce4f82, pinned) pass clean of the literal entry: the literals on
/// controls with an OnValidate of their own.
#[test]
fn issue_9666_validate_cells() {
    passes_pinned(VALIDATE, "LT NY2 Tests", 4);
}

/// A literal on the landing or the later control beside 1692's pair (three literal controls), and the literal on a control
/// bound to a variable, keep main's refusal at the landing's refresh (reviews of PR 9666, 2026-11-30 09:17Z and 2026-12-02:
/// three literal controls are no cell's).
#[test]
fn issue_9666_review_neighbors() {
    refused(&format!("{PROBE}\n{REVIEW}"), "LT NZ6 Review Nb Tests", 3, MAIN_REFUSAL);
}

/// The literal Editable = true on the related later control of corpus pull request 1737, in place of its Editable expression,
/// with the test writing only the landing control, keeps main's refusal at the landing's refresh: no cell gives a control with
/// a TableRelation a literal (review of PR 9666, 2026-12-01 04:39Z).
#[test]
fn issue_9666_literal_on_a_related_control_keeps_main() {
    keeps_main_refusal(RELATION, "LT NT3 Nb Tests");
}

/// Main's refusal at the landing's refresh.
pub(super) const MAIN_REFUSAL: &str = "CurrPage.Update on a page that shows no row";

/// The one test of codeunit `codeunit` in `source` keeps main's refusal at the landing's refresh.
pub(super) fn keeps_main_refusal(source: &str, codeunit: &str) {
    refused(source, codeunit, 1, MAIN_REFUSAL);
}

/// Each of the `n` tests of codeunit `codeunit` in `source` is refused with a reason that starts with `why`.
pub(super) fn refused(source: &str, codeunit: &str, n: usize, why: &str) {
    let o = super::outside_fb_8712::outcomes(source, codeunit);
    assert_eq!(o.len(), n, "{codeunit}");
    for (name, r, _) in &o {
        assert!(matches!(r, Outcome::NotRun(w) if w.starts_with(why)), "{name}: {r:?}");
    }
}

/// The probe of corpus pull request 1852 (merged at 7d1cc8e3, pinned), whole: 1692's literal controls on the page with
/// every property kind.
const EVERY_KIND: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralEveryKind.al");

/// The probe of corpus pull request 1857 (merged at 124f9d16, pinned), whole: a literal control beside a control with a
/// TableRelation.
const BESIDE_RELATION: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralBesideRelation.al");

/// Literal sets no cell measures, a literal Style beside a StyleExpr, and literals beside an array-element control or a
/// cue-group part (review of PR 9666, 2026-12-02), each with BC's answer (BC 29.1).
const SET_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/LiteralSetNeighbors.al");

/// The cells of corpus pull request 1852 pass, flagged with the page-properties entry, and with the literal entry on the
/// page with every property kind: each shape of the literal controls on the page with every property kind, and the copied base cell of 1682.
#[test]
fn issue_9666_literal_every_kind_cells() {
    let o = super::outside_fb_8712::outcomes(EVERY_KIND, "LT NQ6 Tests");
    assert_eq!(o.len(), 7);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(
            marks.contains(&ListNewLineExtraCodeCodedPageProperties),
            "{name}: {marks:?}"
        );
        assert_eq!(
            marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
            kind_page(name),
            "{name}: {marks:?}"
        );
    }
}

/// The literal control beside a landing or a later control with a TableRelation passes clean of the literal entry
/// (corpus pull request 1857, LT NJ1 and LT NJ2; its sorted half LT NJ3 needs the sorted literals and the Editable-only
/// relation of later pull requests).
#[test]
fn issue_9666_literal_beside_relation_cells() {
    for codeunit in ["LT NJ1 Tests", "LT NJ2 Tests"] {
        passes_pinned(BESIDE_RELATION, codeunit, 6);
    }
}

/// Visible = false with Style = None, all three literals on one control, Style = None beside a StyleExpr, two literal
/// controls in another pairing than 1692 :826 gives (Editable alone with Style alone), Visible = false with Editable = true
/// alone on the page (1692 gives it only beside the Remark pair), and a literal
/// control beside an array-element control or a cue-group part keep main's refusal at the landing's refresh.
#[test]
fn issue_9666_literal_set_neighbors_keep_main() {
    for (codeunit, n) in [
        ("LT NK1 Nb Tests", 4),
        ("LT NK2 Nb Tests", 1),
        ("LT NK3 Nb Tests", 1),
        ("LT NK4 Nb Tests", 1),
    ] {
        refused(SET_NEIGHBORS, codeunit, n, MAIN_REFUSAL);
    }
}

/// The probe of corpus pull request 1871 (merged at 38dee04e, pinned), whole: the literal shapes on the pages with one
/// property kind, and the literal controls before the landing control and before the Value control.
const KINDS: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralKinds.al");

/// A SetValue into a control that carries a literal (review of PR 9666, 2026-12-03), with BC's answer (BC 29.1).
const WRITE_NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/WriteNeighbors.al");

/// A literal control beside a control with a TableRelation in shapes no cell measures (review of PR 9666, 2026-12-03), with
/// BC's answer (BC 29.1).
const RELATION_SHAPES: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/RelationShapeNeighbors.al");

/// The cells of corpus pull request 1871 pass: each literal shape on 1682's pages with one property kind (LT NA1), 1692's two
/// literal controls in the other slots (LT NB1), the two literal controls in the other slots of the page with every property
/// kind (LT NB2), and the Remark pair in the other slots beside 1737's landing and later relations (LT NB5, LT NB6). Only
/// the cells on a page with a control, action or part property kind are flagged with the literal entry.
#[test]
fn issue_9666_literal_kinds_and_slots_cells() {
    for (codeunit, n) in [
        ("LT NA1 Tests", 28),
        ("LT NB1 Tests", 5),
        ("LT NB2 Tests", 5),
        ("LT NB5 Tests", 4),
        ("LT NB6 Tests", 4),
    ] {
        let o = super::outside_fb_8712::outcomes(KINDS, codeunit);
        assert_eq!(o.len(), n, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert_eq!(
                marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
                kind_page(name),
                "{name}: {marks:?}"
            );
        }
    }
}

/// A SetValue into the landing control with the literal Editable = true, and into the later control with the literal Style =
/// None, which BC takes, is refused at the SetValue: no cell writes a literal control.
#[test]
fn issue_9666_literal_write_neighbors_refused() {
    for codeunit in ["LT NH1 Nb Tests", "LT NH2 Nb Tests"] {
        refused(
            &format!("{PROBE}\n{WRITE_NEIGHBORS}"),
            codeunit,
            1,
            "a SetValue into a control of a List page of the shape of the page with code that carries",
        );
    }
}

/// Beside a control with a TableRelation, a literal control with an OnValidate of its own, a landing control whose table field
/// has its own relation, and the literal Editable = true alone keep main's refusal at the landing's refresh: 1857 measures
/// only the Remark pair without a trigger beside the relations of 1737.
#[test]
fn issue_9666_literal_beside_unmeasured_relations_keep_main() {
    for codeunit in ["LT NH3 Nb Tests", "LT NH4 Nb Tests", "LT NH5 Nb Tests"] {
        keeps_main_refusal(&format!("{BESIDE_RELATION}\n{RELATION_SHAPES}"), codeunit);
    }
}

/// A literal control beside a FactBox the part gate takes on the plain page (review of PR 9666, 2026-12-03 12:36Z), with BC's
/// answer (BC 29.1): beside the FactBox that enqueues its task through a procedure (corpus pull request 1695) and beside the
/// FactBox with an OnPageBackgroundTaskError, which no literal cell measures.
const PART_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9655-literal-properties/src/LiteralPartNeighbors.al");

/// Those literal pages keep main's refusal at the landing's refresh.
#[test]
fn issue_9666_literal_beside_unmeasured_factboxes_keep_main() {
    for codeunit in ["LT NK5 Nb Tests", "LT NK6 Nb Tests"] {
        refused(PART_NEIGHBORS, codeunit, 1, MAIN_REFUSAL);
    }
}

/// A literal control beside an action whose Visible joins two comparisons (review of PR 9666, 2026-12-03 17:39Z), with BC's
/// answer (BC 29.1): corpus pull request 1692's Editable page (cell :840) with the joined action of corpus pull request 1853.
/// No cell combines the two, so the page keeps main's refusal at the landing's refresh.
#[test]
fn issue_9666_literal_beside_a_joined_visible_action_keeps_main() {
    keeps_main_refusal(
        include_str!("../../../../tests/neighbors/9655-literal-properties/src/LiteralJoinedVisibleNeighbors.al"),
        "LT NK7 Nb Tests",
    );
}

/// The repro page of 1692 as 1871 copies it (LT NB1) with the literal controls in a slot no pinned cell measures
/// (SlotNeighbors.al): the pair between Name and Note, between Note and Mark, between Shown and Status and between
/// Status and Kind, the pair split after Name and after the last control, and Editable = true alone right before Value;
/// and one property of a kind where the cells carry the whole kind or none of it, beside a measured slot: the Usage part
/// control without ApplicationArea, a Caption on MarkLine, a Caption on Note beside an EntryNo control, a Notes
/// systempart beside the plain parts. Each passes as on main and keeps the literal entry (al-runner issue 10348).
#[test]
fn issue_10348_unmeasured_slots_keep_the_assumption() {
    let slots = include_str!("../../../../tests/neighbors/9655-literal-properties/src/SlotNeighbors.al");
    passes_flagged(&format!("{KINDS}\n{slots}"), "LT NA6 Nb Tests", 10);
}

/// One fact each beside a pinned cell's literal layout (SlotFactNeighbors.al on 1871's LT NB1 page, ValueNeighbors.al on
/// its LT NB2 page): a trigger on a non-literal control, a property value or the source table differs from every pinned
/// cell. Each passes and keeps the literal entry (review of al-runner PR 11071).
#[test]
fn issue_10348_one_fact_beside_a_pinned_layout_keeps_the_assumption() {
    let facts = include_str!("../../../../tests/neighbors/9655-literal-properties/src/SlotFactNeighbors.al");
    let values = include_str!("../../../../tests/neighbors/9655-literal-properties/src/ValueNeighbors.al");
    let source = format!("{KINDS}\n{facts}\n{values}");
    // M04 (no OnValidate on Value) and M17 (Remark outside the repeater) are refused at a later step, so they are the
    // neighbor app's alone.
    for n in [0, 1, 2, 3, 5, 6, 7, 8, 9] {
        passes_flagged(&source, &format!("LT NB1 M{n:02} Tests"), 1);
    }
    for n in (10..17).chain([18]) {
        passes_flagged(&source, &format!("LT NB1T{n:02} Tests"), 1);
    }
    for n in 0..6 {
        passes_flagged(&source, &format!("LT NB2 V{n:02} Tests"), 1);
    }
}
