//! The corpus probe of al-runner issue 10169, run here until a bump pins it: an action's Visible that joins two comparisons
//! beside a fact its first cells left out (`al-vm` pages/code_inserted_joined_beside.rs). Corpus pull request 1908, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al, LT NW4
//! Tests :2511 (8 cells, :2522-:2620) and LT NW5 Tests :3397 (16 cells, :3408-:3642) green on BC 29.1 in 3 runs of 3; LT NW6
//! Tests :4921, every fact at once, stays refused.
//!
//! The probe and the neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedJoinedVisible, ListNewLineExtraCodeCodedJoinedVisibleBeside,
};
use al_test_cli::report::Outcome;

/// The probe of corpus pull request 1908, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/10169-joined-beside/src/ProbeJoinedBeside.al");

/// One fact past the pages of 1908 each, not measured on BC.
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10169-joined-beside/src/NeighborsJoinedBeside.al");

/// Main's refusal of a call after the landing other than a control read or the later SetValue (`refuse_off_factbox_row`).
const OFF_STEPS: &str = "a call on a List page with a CardPart FactBox, on the row its new line became";

/// The cells of LT NW4 (beside an array element, a cue-group FactBox, a FactBox enqueuing through a procedure, the three at
/// once) and LT NW5 (the six-condition relation page) pass, flagged with the new entry; LT NW6 keeps main's refusal.
#[test]
fn issue_10169_joined_visible_beside_cells() {
    for (codeunit, n) in [("LT NW4 Tests", 8), ("LT NW5 Tests", 16)] {
        let o = super::outside_fb_8712::outcomes(PROBE, codeunit);
        assert_eq!(o.len(), n, "{codeunit}");
        for (name, r, marks) in &o {
            assert_eq!(*r, Outcome::Pass, "{name}");
            for id in [
                ListNewLineExtraCodeCoded,
                ListNewLineExtraCodeCodedJoinedVisible,
                ListNewLineExtraCodeCodedJoinedVisibleBeside,
            ] {
                assert!(marks.contains(&id), "{name}: {marks:?}");
            }
        }
    }
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NW6 Tests");
    assert_eq!(o.len(), 16);
    for (name, r, _) in &o {
        super::outside_fb_8712::assert_main_refusal(name, r);
    }
}

/// The joined Visible beside a TableRelation off the six-condition page, the cue part of 1908 without the joined Visible,
/// the joined Visible beside a FactBox with an OnPageBackgroundTaskError, and the joined Visible beside a shape of main's
/// entries that 1908 does not measure (the cue part of the cue-group repro, an element of an array of Text with no length, a
/// FactBox enqueuing through a procedure that is not local) keep main's refusal at the landing's refresh; a Visible() read
/// of an action that is not the joined one keeps main's refusal of other calls after the landing.
#[test]
fn issue_10169_joined_visible_beside_neighbors() {
    let src = format!("{PROBE}\n{NEIGHBORS}");
    let mut o = super::outside_fb_8712::outcomes(&src, "LT NW9 Tests");
    o.extend(super::outside_fb_8712::outcomes(&src, "LT NW9 Relation Tests"));
    assert_eq!(o.len(), 7);
    for (name, r, _) in &o {
        if name == "NewLine_JoinedBesideVisibleReadOfAnActionThatIsNotJoined" {
            assert!(
                matches!(r, Outcome::NotRun(why) if why.starts_with(OFF_STEPS)),
                "{name}: {r:?}"
            );
        } else {
            super::outside_fb_8712::assert_main_refusal(name, r);
        }
    }
}
