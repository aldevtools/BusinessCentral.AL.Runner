//! The corpus probe of al-runner issue 10169, run here until a bump pins it: an action's Visible that joins two comparisons
//! beside a fact its first cells left out (`al-vm` pages/code_inserted_joined_beside.rs). Corpus pull request 1908, merged at
//! 497b2294a, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al, LT NW4
//! Tests :2511 (8 cells, :2522-:2620) and LT NW5 Tests :3397 (16 cells, :3408-:3642) green on BC 29.1 in 3 runs of 3; LT NW6
//! Tests :4921, every fact at once, stays refused.
//!
//! The probe and the neighbors are read from the neighbor app. Delete this file only when the pins of corpus pull requests
//! 1908, 1935 and 1936 are all in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedJoinedVisible, ListNewLineExtraCodeCodedJoinedVisibleBeside,
};
use al_test_cli::report::Outcome;

/// The probe of corpus pull request 1908, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/10169-joined-beside/src/ProbeJoinedBeside.al");

/// The corpus follow-up of pull request 1908 (corpus pull request 1935, merged at e577c0578, not pinned yet), whole, as the neighbor app holds it:
/// ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al, one fact changed from an And page
/// and from an Or page of 1908 each, LT NW9 Tests :2712 (12 cells, :2721-:2875) and LT NW9 Relation Tests :3119 (2 cells,
/// :3128 and :3142) green on BC 29.1 OnPrem in 3 runs of 3.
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

/// The fourteen cells of the follow-up pass, flagged with the entry, each fact alone beside either joined form: the cue part
/// of 1908 without the joined Visible, a Visible() read of the action with no Visible property (on the Array And, Array Or
/// and Cue And pages), a FactBox with an OnPageBackgroundTaskError, the cue part in the cuegroup part's layout, an array of
/// Text with no length, a FactBox enqueuing through a procedure that is not local, and a Caption on the other action of the
/// relation page.
#[test]
fn issue_10169_joined_visible_beside_shapes() {
    let src = format!("{PROBE}\n{SHAPES}");
    let mut o = super::outside_fb_8712::outcomes(&src, "LT NW9 Tests");
    o.extend(super::outside_fb_8712::outcomes(&src, "LT NW9 Relation Tests"));
    assert_eq!(o.len(), 14);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedJoinedVisibleBeside] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// The true-form follow-up of pull request 1908 (corpus pull request 1936, merged at 38bbc90dd, not pinned yet), whole,
/// as the neighbor app holds it:
/// ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedTrue.al, every And and Or page of 1908 with
/// MarkLine's Visible true on the new line (1720 :581, :595), LT NV4 Tests (8 cells), LT NV5 Tests (16) and LT NV6 Tests
/// (16) green on BC 29.1 OnPrem in 3 runs of 3, each reading the action's Visible() Yes.
const TRUE_FORMS: &str = include_str!("../../../../tests/neighbors/10169-joined-beside/src/ProbeJoinedTrue.al");

/// The cells of LT NV4 and LT NV5 pass, flagged with the entry, with the action's Visible() Yes; LT NV6, every fact at
/// once as LT NW6, keeps main's refusal.
#[test]
fn issue_10169_joined_visible_true_beside_cells() {
    let src = format!("{PROBE}\n{TRUE_FORMS}");
    for (codeunit, n) in [("LT NV4 Tests", 8), ("LT NV5 Tests", 16)] {
        let o = super::outside_fb_8712::outcomes(&src, codeunit);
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
    let o = super::outside_fb_8712::outcomes(&src, "LT NV6 Tests");
    assert_eq!(o.len(), 16);
    for (name, r, _) in &o {
        super::outside_fb_8712::assert_main_refusal(name, r);
    }
}

/// Beyond the follow-up, run on BC 29.1 (3 runs of 3, each shows and saves the row) but not measured in the corpus this
/// round: two facts at once and an array of three elements keep main's refusal; a background task that fails is refused
/// when it fails.
#[test]
fn issue_10169_joined_visible_beside_unmeasured_refused() {
    const REFUSED: &str =
        include_str!("../../../../tests/neighbors/10169-joined-beside/src/NeighborsJoinedBesideRefused.al");
    let src = format!("{PROBE}\n{SHAPES}\n{REFUSED}");
    let o = super::outside_fb_8712::outcomes(&src, "LT NW9 Refusal Neighbor Tests");
    assert_eq!(o.len(), 3);
    for (name, r, _) in &o {
        match name.as_str() {
            "NewLine_FailingBackgroundTaskBesideActionVisibleJoinedWithAnd" => assert!(
                matches!(r, Outcome::NotRun(why) if why.starts_with("a page background task that failed on a List page")),
                "{name}: {r:?}"
            ),
            _ => super::outside_fb_8712::assert_main_refusal(name, r),
        }
    }
}

/// The other shapes the change names as refused, run on BC 29.1 (3 runs of 3, each shows and saves the row) but not
/// measured in the corpus: main's plain cue part, the follow-up's cue part on the page of all three, main's thirty-element
/// array and the joined Visible on the second action of the relation page keep main's refusal; ClearNote's Visible() read
/// on the Cue Or page, which BC reads Yes, keeps the refusal of a read off the measured steps; the line's choice row on the
/// relation page with the captioned ClearNote, whose follow-up measures only the no-row cells, is refused at the SetValue,
/// and so is a choice row of another line only: the refusal reaches any row of the related table.
#[test]
fn issue_10169_joined_visible_beside_claims_refused() {
    const CLAIMS: &str =
        include_str!("../../../../tests/neighbors/10169-joined-beside/src/NeighborsJoinedBesideClaims.al");
    let src = format!("{PROBE}\n{SHAPES}\n{CLAIMS}");
    let o = super::outside_fb_8712::outcomes(&src, "LT NW9 Claim Neighbor Tests");
    assert_eq!(o.len(), 7);
    for (name, r, _) in &o {
        match name.as_str() {
            "NewLine_OtherActionVisibleReadOnCuePageBesideActionVisibleJoinedWithOr" => assert!(
                matches!(r, Outcome::NotRun(m) if m.starts_with("a call on a List page with a CardPart FactBox, on the row")),
                "{name}: {r:?}"
            ),
            "NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowOfTheLineAndCaptionedOtherAction"
            | "NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowOfOtherLineAndCaptionedOtherAction" => {
                assert!(
                    matches!(r, Outcome::NotRun(m) if m.starts_with("a SetValue into the related control of the relation page with a Caption on its other action")),
                    "{name}: {r:?}"
                )
            }
            _ => super::outside_fb_8712::assert_main_refusal(name, r),
        }
    }
}

/// Beyond the true-form follow-up, run on BC 29.1 (3 runs of 3, each shows and saves the row): a joined Visible that turns
/// false at the landing, which BC reads No after each SetValue, and an `or` true only by its second comparison, which BC
/// reads Yes, are each refused with its own reason; a Visible() read of the other action while the joined Visible is true,
/// which BC reads Yes, keeps the refusal of a read off the measured steps.
#[test]
fn issue_10169_joined_visible_true_unmeasured_refused() {
    const REFUSED: &str =
        include_str!("../../../../tests/neighbors/10169-joined-beside/src/NeighborsJoinedTrueRefused.al");
    let src = format!("{PROBE}\n{TRUE_FORMS}\n{REFUSED}");
    let o = super::outside_fb_8712::outcomes(&src, "LT NV9 True Neighbor Tests");
    assert_eq!(o.len(), 3);
    for (name, r, _) in &o {
        let why = match name.as_str() {
            "NewLine_OtherActionVisibleReadBesideActionVisibleJoinedTrueWithAnd" => {
                assert!(
                    matches!(r, Outcome::NotRun(m) if m.starts_with("a call on a List page with a CardPart FactBox, on the row")),
                    "{name}: {r:?}"
                );
                continue;
            }
            "NewLine_ActionVisibleJoinedTurnsFalseAtTheLandingBesideArrayElementControl" => "changing while a page",
            _ => "with or true only by its second comparison",
        };
        assert!(
            matches!(r, Outcome::NotRun(m) if m.starts_with("an action Visible that joins two comparisons") && m.contains(why)),
            "{name}: {r:?}"
        );
    }
}
