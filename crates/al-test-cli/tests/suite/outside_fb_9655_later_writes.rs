//! The corpus probe of the item of al-runner issue 9655 on five writes between the later SetValue's save and update (corpus
//! pull request 1714, merged at 21f6bd6f, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterOtherWrites.al:1267-1356, measured on BC 29.1, 6 of 6
//! green in 3 runs), run here until a bump pins it: on the page of the page-with-code shape
//! (`al-vm` pages/code_inserted_extra.rs `typed_other_rows_modified`). The probe and the neighbors are read from the
//! neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLaterOtherWrites,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/9655-later-other-writes/src/ProbeLaterOtherWrites.al");

/// The neighbor just past the cells, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9655-later-other-writes/src/Neighbors.al");

/// The neighbors the review of PR 9724 asks for, each with BC's answer (BC 29.1). The Modify in another company needs a
/// second company (`flags.txt`), so the neighbor check runs it and this file does not.
const SEQUENCES: &str = include_str!("../../../../tests/neighbors/9655-later-other-writes/src/SequenceNeighbors.al");

/// Every cell passes: the five writes (the repro), the two Modify calls of one row, one Modify of each of two tables and one
/// Modify alone
/// flagged with the new entry; the ModifyAll calls alone modify no other table and take the earlier path.
#[test]
fn issue_9655_later_other_writes_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NX3 Tests");
    assert_eq!(o.len(), 6);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(marks.contains(&ListNewLineExtraCodeCoded), "{name}: {marks:?}");
        assert!(marks.contains(&ListNewLineExtraCode), "{name}: {marks:?}");
        assert_eq!(
            marks.contains(&ListNewLineExtraCodeCodedLaterOtherWrites),
            !name.contains("ModifyAlls"),
            "{name}: {marks:?}"
        );
    }
}

/// A Modify of another table's row with RunTrigger true keeps main's refusal at the Update.
#[test]
fn issue_9655_later_other_writes_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NX3 Nb Tests");
    assert_eq!(o.len(), 1);
    for (name, r, _) in &o {
        match r {
            Outcome::NotRun(why) => assert!(
                why.starts_with("a field of Rec set, a row of another table"),
                "{name}: {why}"
            ),
            _ => panic!("{name}: {r:?}"),
        }
    }
}

/// Three tables, one record that modifies twice, two rows of one table, another order and a ModifyAll after a Modify of
/// the row keep main's refusal at the Update (review of PR 9724, 2026-12-01 04:45Z).
#[test]
fn issue_9724_sequence_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{SEQUENCES}"), "LT NX3 Sequence Nb Tests");
    assert_eq!(o.len(), 5);
    for (name, r, _) in &o {
        match r {
            Outcome::NotRun(why) => assert!(
                why.starts_with("a field of Rec set, a row of another table"),
                "{name}: {why}"
            ),
            _ => panic!("{name}: {r:?}"),
        }
    }
}
