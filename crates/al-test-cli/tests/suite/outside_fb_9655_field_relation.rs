//! The corpus probe of the item of al-runner issue 9655 on the landing table field with the control's TableRelation (corpus
//! pull request 1711, open: tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLandingFieldRelation.al:419-492,
//! measured on BC 29.1, 5 of 5 green in 3 runs), run here until a bump pins it: on the page of the page-with-code shape
//! (`al-vm` pages/code_inserted_coded.rs `coded_landing_field_relation`). The probe and the neighbors are read from the
//! neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLandingFieldRelation,
    ListNewLineExtraCodeCodedLandingRelation,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str =
    include_str!("../../../../tests/neighbors/9655-landing-field-relation/src/ProbeLandingFieldRelation.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-landing-field-relation/src/Neighbors.al");

/// Every cell passes, flagged with the new entry and 9604's: the related row as typed (the repro), no related row, the row
/// filtered out, the row in another case, and a row that only starts with the typed value.
#[test]
fn issue_9655_landing_field_relation_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NX1 Tests");
    assert_eq!(o.len(), 5);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedLandingFieldRelation,
            ListNewLineExtraCodeCodedLandingRelation,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// A table field relation other than the control's, and a table field that leaves ValidateTableRelation true, keep main's
/// refusal at the landing's refresh.
#[test]
fn issue_9655_landing_field_relation_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NX1 Nb Tests");
    assert_eq!(o.len(), 2);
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
