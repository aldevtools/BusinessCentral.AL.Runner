//! The corpus probe of the item of al-runner issue 9655 on literal Editable, Visible and Style (corpus pull request 1692, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLiteralProperties.al:826-878, measured on BC 29.1, 4 of 4 green
//! in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `coded_literal_control_props`), field controls with Editable = true, Visible = false and Style = None as literals. The probe
//! and the neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLiteralProperties,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/ProbeLiteralProperties.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-literal-properties/src/Neighbors.al");

/// Every cell passes, flagged with the new entry: both controls of the repro, and each literal alone.
#[test]
fn issue_9655_literal_property_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ6 Tests");
    assert_eq!(o.len(), 4);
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

/// A read of the control whose Visible is the literal false raises BC's error, as the neighbor expects; Style = Attention, a
/// literal the cells do not set, keeps main's refusal at the landing's refresh.
#[test]
fn issue_9655_literal_property_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ6 Nb Tests");
    assert_eq!(o.len(), 2);
    for (name, r, marks) in &o {
        if name.contains("VisibleFalseRead") {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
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
