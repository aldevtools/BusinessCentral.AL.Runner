//! The corpus probe of the item of al-runner issue 9655 on five writes between the landing save and update (corpus pull
//! request 1712, open: tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLandingOtherWrites.al:1105-1179, measured
//! on BC 29.1, 5 of 5 green in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm`
//! pages/code_inserted_extra.rs `extra_coded_other_row_modified`). The probe and the neighbors are read from the neighbor
//! app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedOtherRow,
    ListNewLineExtraCodeCodedOtherWrites,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str =
    include_str!("../../../../tests/neighbors/9655-landing-other-writes/src/ProbeLandingOtherWrites.al");

/// The neighbor just past the cells, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-landing-other-writes/src/Neighbors.al");

/// The write sequences the review of PR 9721 asks for, each with BC's answer (BC 29.1).
const SEQUENCES: &str = include_str!("../../../../tests/neighbors/9655-landing-other-writes/src/SequenceNeighbors.al");

/// Every cell passes: the five writes (the repro), the two Modify calls of one row and one Modify of each of two tables
/// flagged with the new entry; the ModifyAll calls alone write nothing and take the path of no write.
#[test]
fn issue_9655_landing_other_writes_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NX2 Tests");
    assert_eq!(o.len(), 5);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(marks.contains(&ListNewLineExtraCodeCoded), "{name}: {marks:?}");
        assert!(marks.contains(&ListNewLineExtraCode), "{name}: {marks:?}");
        let writes = !name.contains("ModifyAlls");
        assert_eq!(
            marks.contains(&ListNewLineExtraCodeCodedOtherWrites),
            writes,
            "{name}: {marks:?}"
        );
        assert_eq!(
            marks.contains(&ListNewLineExtraCodeCodedOtherRow),
            writes,
            "{name}: {marks:?}"
        );
    }
}

/// A ModifyAll that matches the new line keeps main's refusal at the Update.
#[test]
fn issue_9655_landing_other_writes_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NX2 Nb Tests");
    assert_eq!(o.len(), 1);
    for (name, r, _) in &o {
        match r {
            Outcome::NotRun(why) => assert!(
                why.starts_with("the page's record, its view or the table changed"),
                "{name}: {why}"
            ),
            _ => panic!("{name}: {r:?}"),
        }
    }
}

/// The write sequences no cell measures keep main's refusal at the Update: Modify calls of three tables, a Modify next to an
/// empty ModifyAll, and one record that modifies a row twice (review of PR 9721, 2026-11-30 09:31Z).
#[test]
fn issue_9721_sequence_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{SEQUENCES}"), "LT NX2 Sequence Nb Tests");
    assert_eq!(o.len(), 3);
    for (name, r, _) in &o {
        let Outcome::NotRun(why) = r else {
            panic!("{name}: {r:?}");
        };
        assert!(
            why.starts_with("a field of Rec set, or another table written, between"),
            "{name}: {why}"
        );
    }
}
