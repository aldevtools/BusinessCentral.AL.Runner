//! The corpus probe of al-runner issue 9604 (corpus pull request 1680, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLandingRelation.al:559-644, measured on BC 29.1, 6 of 6 green in 3
//! runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `CodedObjects::Extra`), a TableRelation on the landing control. The probe and the neighbors are read from the neighbor
//! app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLandingRelation,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it (its first line says so).
const PROBE: &str = include_str!("../../../../tests/neighbors/9604-landing-relation/src/ProbeLandingRelation.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9604-landing-relation/src/Neighbors.al");

/// The neighbors the review of PR 9611 asks for, each with BC's answer (BC 29.1).
const REVIEW: &str = include_str!("../../../../tests/neighbors/9604-landing-relation/src/ReviewNeighbors.al");

/// Every cell passes, flagged with the new entry: the related row as typed (the repro of 9604), no related row, the row
/// filtered out, the row in another case, a relation without a where part, and a row that only starts with the typed value.
#[test]
fn issue_9604_probe_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ3 Tests");
    assert_eq!(o.len(), 6);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedLandingRelation,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// A relation with a filter() condition, and one with two conditions, keep main's refusal at the landing's refresh.
#[test]
fn issue_9604_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ3 Nb Tests");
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

/// The review's neighbors: the probe's page opened and closed with OK only, and with Value set before Name, give BC's answer
/// (the open of the page-with-code steps, then main's way); a relation to a key field of the related table and a Code
/// landing field keep main's refusal at the landing's refresh.
#[test]
fn issue_9611_review_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW}"), "LT NZ3 Review Nb Tests");
    assert_eq!(o.len(), 4);
    for (name, r, marks) in &o {
        if name.contains("ToAKeyField") || name.contains("FieldIsCode") {
            match r {
                Outcome::NotRun(why) => assert!(
                    why.starts_with("CurrPage.Update on a page that shows no row"),
                    "{name}: {why}"
                ),
                _ => panic!("{name}: {r:?}"),
            }
        } else {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedLandingRelation),
                "{name}: {marks:?}"
            );
        }
    }
}
