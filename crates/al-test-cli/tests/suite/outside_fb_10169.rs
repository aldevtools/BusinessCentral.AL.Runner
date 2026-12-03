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

/// The corpus follow-up of pull request 1908 (not yet opened), whole, as the neighbor app holds it:
/// ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al, one fact changed from a page of 1908
/// each, LT NW9 Tests :1599 (6 cells, :1610-:1680) and LT NW9 Relation Tests :1832 (1 cell, :1843) green on BC 29.1 OnPrem in
/// 3 runs of 3.
const SHAPES: &str = include_str!("../../../../tests/neighbors/10169-joined-beside/src/ProbeJoinedBesideShapes.al");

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

/// The seven shapes of the follow-up pass, flagged with the entry: the cue part of 1908 without the joined Visible, a
/// Visible() read of the action with no Visible property, a FactBox with an OnPageBackgroundTaskError, the cue part in the
/// cuegroup part's layout, an array of Text with no length, a FactBox enqueuing through a procedure that is not local, and a
/// Caption on the other action of the relation page.
#[test]
fn issue_10169_joined_visible_beside_shapes() {
    let src = format!("{PROBE}\n{SHAPES}");
    let mut o = super::outside_fb_8712::outcomes(&src, "LT NW9 Tests");
    o.extend(super::outside_fb_8712::outcomes(&src, "LT NW9 Relation Tests"));
    assert_eq!(o.len(), 7);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedJoinedVisibleBeside] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// One step beyond the follow-up's shapes, not run on BC yet (pending the maintainer's run): the task-error FactBox and the
/// arrays of Text with no length on the Array Or page, ClearNote's Visible() read on the Cue And page, and the captioned
/// ClearNote on the relation Or page. Each keeps main's refusal until BC measures it.
#[test]
fn issue_10169_joined_visible_beside_beyond_refused() {
    const BEYOND: &str =
        include_str!("../../../../tests/neighbors/10169-joined-beside/src/NeighborsJoinedBesideBeyond.al");
    let src = format!("{PROBE}\n{SHAPES}\n{BEYOND}");
    let mut o = super::outside_fb_8712::outcomes(&src, "LT NW9 Beyond Tests");
    o.extend(super::outside_fb_8712::outcomes(&src, "LT NW9 Beyond Relation Tests"));
    assert_eq!(o.len(), 4);
    for (name, r, _) in &o {
        if name.ends_with("ReadingOtherActionVisible") {
            assert!(
                matches!(r, Outcome::NotRun(why) if why.starts_with("a call on a List page with a CardPart FactBox")),
                "{name}: {r:?}"
            );
        } else {
            super::outside_fb_8712::assert_main_refusal(name, r);
        }
    }
}
