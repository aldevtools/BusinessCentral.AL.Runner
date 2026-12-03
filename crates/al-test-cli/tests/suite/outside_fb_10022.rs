//! The corpus probe of al-runner issue 10022 (corpus pull request 1845, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al:458-535,
//! measured on BC 29.1, 6 of 6 green in 3 runs), run here until a bump pins it: on the sorted page of the
//! page-with-code shape with the page properties (`al-vm` pages/code_inserted_coded.rs
//! `SORTED_WIDE_RELATION_COUNTS`), a later SetValue into a control whose relation has three field and three const
//! conditions. The probe and the neighbor are read from the neighbor app. Delete this file when the pin is in the
//! corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLaterRelationCode,
    ListNewLineExtraCodeCodedLaterRelationConditions,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/10022-sorted-relation-six/src/ProbeSortedRelationSix.al");

/// The neighbor with three field and one const conditions on that page, on the probe's objects, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10022-sorted-relation-six/src/Neighbors.al");

/// The six value classes pass, flagged with the conditions entry: no choice row (the repro), the line's row,
/// inactive, another line's, in another case and starting with the typed value.
#[test]
fn issue_10022_sorted_relation_six_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NS3 Tests");
    assert_eq!(o.len(), 6);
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
/// part page with a Caption), keep main's refusal at the landing's refresh.
#[test]
fn issue_10022_sorted_relation_three_one_keeps_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NS3 Nb Tests");
    assert_eq!(o.len(), 6);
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
