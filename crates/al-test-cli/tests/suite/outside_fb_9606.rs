//! The corpus probe of al-runner issue 9606 (corpus pull request 1681, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationCode.al:421-476, measured on BC 29.1, 4 of 4 green in
//! 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `CodedObjects::Extra`), a later SetValue into a control with a filtered TableRelation over a table field with an
//! OnValidate of its own. The probe and the neighbors are read from the neighbor app. Delete this file when the pin is in
//! the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLaterRelationCode,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it (its first line says so).
const PROBE: &str = include_str!("../../../../tests/neighbors/9606-later-relation-code/src/ProbeLaterRelationCode.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9606-later-relation-code/src/Neighbors.al");

/// Every cell passes, flagged with the new entry: no related row (the repro of 9606), the line's row, an inactive row and
/// another line's row.
#[test]
fn issue_9606_probe_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ4 Tests");
    assert_eq!(o.len(), 4);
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

/// A relation with a filter() condition, and one without a where part over the field with code, keep main's refusal at the
/// landing's refresh.
#[test]
fn issue_9606_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ4 Nb Tests");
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
