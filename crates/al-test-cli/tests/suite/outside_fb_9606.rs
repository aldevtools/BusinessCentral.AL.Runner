//! The corpus probe of al-runner issue 9606 (corpus pull request 1681, merged, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationCode.al:430-519, measured on BC 29.1, 6 of 6 green in
//! 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `CodedObjects::Extra`), a later SetValue into a control with a filtered TableRelation over a table field with an
//! OnValidate of its own. The probe and the neighbors are read from the neighbor app. Delete this file when the pin is in
//! the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLaterRelationCode,
    ListNewLineExtraCodeCodedLaterRelationConditions,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it (its first line says so).
const PROBE: &str = include_str!("../../../../tests/neighbors/9606-later-relation-code/src/ProbeLaterRelationCode.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9606-later-relation-code/src/Neighbors.al");

/// The neighbors the review of PR 9612 asks for, each with BC's answer (BC 29.1).
const REVIEW: &str = include_str!("../../../../tests/neighbors/9606-later-relation-code/src/ReviewNeighbors.al");

/// Every cell passes, flagged with the new entry: no related row (the repro of 9606), the line's row, an inactive row,
/// another line's row, the line's row in another case, and a row that starts with the typed value.
#[test]
fn issue_9606_probe_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ4 Tests");
    assert_eq!(o.len(), 6);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedLaterRelationCode,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// A relation with a filter() condition keeps main's refusal at the landing's refresh. One without a where part over
/// the field with code runs, flagged, as ListNewLineExtraCodeCodedLaterRelationSixConditions.al:1523 (corpus pull
/// request 1722, merged at 18d3c489, not pinned yet) measures it, and gives BC's answer.
#[test]
fn issue_9606_filter_keeps_main_and_no_conditions_runs() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ4 Nb Tests");
    assert_eq!(o.len(), 2);
    for (name, r, marks) in &o {
        if name == "NewLine_LaterRelationWithoutConditionsFieldWithCode" {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedLaterRelationConditions),
                "{name}: {marks:?}"
            );
            continue;
        }
        match r {
            Outcome::NotRun(why) => assert!(
                why.starts_with("CurrPage.Update on a page that shows no row"),
                "{name}: {why}"
            ),
            _ => panic!("{name}: {r:?}"),
        }
    }
}

/// The review's neighbors: the probe's page opened and closed with OK only, and with the first SetValue on Value, give BC's
/// answer (the open of the page-with-code steps, then main's way); a copy whose Value field is Code keeps main's refusal at
/// the landing's refresh.
#[test]
fn issue_9612_review_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{REVIEW}"), "LT NZ4 Review Nb Tests");
    assert_eq!(o.len(), 3);
    for (name, r, marks) in &o {
        if name.contains("FieldIsCode") {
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
                marks.contains(&ListNewLineExtraCodeCodedLaterRelationCode),
                "{name}: {marks:?}"
            );
        }
    }
}
