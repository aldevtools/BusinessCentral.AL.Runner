//! The corpus probe of al-runner issue 10022 (corpus pull request 1845, merged at 1361918c, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al:458-567,
//! measured on BC 29.1, 8 of 8 green in 3 runs), run here until a bump pins it: on the sorted page of the
//! page-with-code shape with the page properties (`al-vm` pages/code_inserted_coded.rs
//! `SORTED_WIDE_RELATION`), a later SetValue into a control whose relation has three field and three const
//! conditions. The probe and the neighbors are read from the neighbor app. Delete this file when the pin is in the
//! corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLaterRelationCode,
    ListNewLineExtraCodeCodedLaterRelationConditions,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/10022-sorted-relation-six/src/ProbeSortedRelationSix.al");

/// The neighbors on that page, on the probe's objects, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10022-sorted-relation-six/src/Neighbors.al");

/// The eight value classes pass, flagged with the conditions entry: no choice row (the repro), the line's row,
/// inactive, another line's, in another case, starting with the typed value, in another slot and blocked.
#[test]
fn issue_10022_sorted_relation_six_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NS3 Tests");
    assert_eq!(o.len(), 8);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedLaterRelationConditions,
            ListNewLineExtraCodeCodedLaterRelationCode,
            ListNewLineExtraCodeCoded,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// Three field and one const conditions on the sorted page with the page properties, and the probe's 3/3 relation beside a
/// fact its page does not carry (Style = Strong on Shown, an action group, a promoted actionref, an array-element control, a
/// part page with a Caption, Editable = false on a field of Rec, a third control with an OnValidate, a ninth field, a Caption
/// on the repeater or an action, a ToolTip, an OnValidate or no Editable = false on the variable's field, that slot on an
/// array element, a field of Rec or a Code variable, an Integer field or one with code of its own, a field without
/// ApplicationArea, an action without code, its third part with another field, a task error trigger or the task enqueued
/// through a procedure, an expression for the variable's Editable, a part field on a variable, without ApplicationArea or of
/// Integer, a part over another table, a part action without code, a part without ApplicationArea, a part's Code variable, a
/// part with UpdatePropagation, a part field with a ToolTip, a bounded Text variable on the page or a part), in another slot, or with its Editable a comparison, keep main's
/// refusal at the landing's refresh.
#[test]
fn issue_10022_sorted_relation_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NS3 Nb Tests");
    assert_eq!(o.len(), 37);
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
