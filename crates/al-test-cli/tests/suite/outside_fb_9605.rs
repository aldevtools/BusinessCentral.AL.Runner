//! The corpus probe of al-runner issue 9605 (corpus pull request 1678, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedOtherRowModify.al:602-663, measured on BC 29.1, 4 of 4 green in
//! 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `CodedObjects::Extra`), an existing row of another table modified between the landing control's CurrPage.SaveRecord() and
//! its CurrPage.Update(false). The probe and the neighbors are read from the neighbor app. Delete this file when the pin is in
//! the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedOtherRow,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it (its first line says so).
const PROBE: &str =
    include_str!("../../../../tests/neighbors/9605-landing-other-row-modify/src/ProbeOtherRowModify.al");

/// The neighbors just past the cells, each with BC's answer (3 runs of 3 on BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9605-landing-other-row-modify/src/Neighbors.al");

/// The row modified with Rec read again (the repro of 9605) and without, a row inserted without a Commit before the open,
/// and a column that reads the row: each passes, flagged with the new entry.
#[test]
fn issue_9605_probe_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ1 Tests");
    assert_eq!(o.len(), 4);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedOtherRow,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// An insert of another table's row, a delete, the row written too, a field of Rec set after the modify, a
/// modify of a row the table field inserted before the save, a Rename, a ModifyAll, a RecordRef's Modify, a Modify and a
/// Commit, and a Modify a bound subscriber sees keep the refusal at the Update(false); a row the control inserted before its
/// save keeps the earlier refusal at the save. Two modifies of the row through two records run, under the entry of
/// ListNewLineExtraCodeCodedLandingOtherWrites.al:1120 (corpus pull request 1712, open). BC runs each (the neighbor app holds
/// its answer).
#[test]
fn issue_9605_neighbors_are_refused() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ1 Nb Tests");
    assert_eq!(o.len(), 12);
    for (name, r, _) in &o {
        let reason = match name.as_str() {
            "NewLine_LandingModifiesAnotherTableRowItInsertedBeforeTheSave" => {
                "CurrPage.SaveRecord or Update(true) on the new line"
            }
            _ => "a field of Rec set, or another table written, between CurrPage.SaveRecord",
        };
        if name == "NewLine_LandingModifiesAnotherTableRowTwice" {
            assert_eq!(*r, Outcome::Pass, "{name}");
            continue;
        }
        match r {
            Outcome::NotRun(why) => assert!(why.starts_with(reason), "{name}: {why}"),
            _ => panic!("{name}: {r:?}"),
        }
    }
}
