//! The corpus probes of al-runner issues 9731 and 9732, run here until a bump pins them: on the page of the page-with-code
//! shape (`al-vm` pages/code_inserted_joined_visible.rs `joined_visible`), an action's Visible that joins two comparisons.
//! - corpus pull request 1720, merged at cc583dc5, not pinned yet:
//!   tests/al-language/pages/currpage/ListNewLineExtraCodeCodedActionVisibleJoined.al:553-605, 4 of 4 green on BC 29.1 in 3 runs;
//! - corpus pull request 1809, merged at f99e2b21b, not pinned yet: ListNewLineExtraCodeCodedActionVisibleJoinedChanged.al:564-800, the expression changed while
//!   the page is open, 16 of 16 green on BC 29.1 in 3 runs;
//! - corpus pull request 1853, merged at 8e111d5a0, not pinned yet: ListNewLineExtraCodeCodedPagePropertiesActionVisibleJoined.al, the joined forms on the page
//!   with every property kind :556-:584, on that page with the sorted view :1707-:1735, and 1720 whole with the sorted view
//!   :2864-:2906, 10 of 10 green on BC 29.1 in 3 runs.
//!
//! The probes and the neighbors are read from the neighbor app. Delete this file when the pins are in the corpus.

use al_builtins::assumptions::Assumption::{
    self, ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedJoinedVisible,
    ListNewLineExtraCodeCodedPageProperties, ListNewLineExtraCodeCodedSortedView,
    ListNewLineExtraCodeCodedSortedViewPageProperties,
};
use al_test_cli::report::Outcome;

/// The probe of corpus pull request 1720, whole, as the neighbor app holds it.
const PROBE: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/ProbeActionVisibleJoined.al");

/// The probe of corpus pull request 1809, whole.
const CHANGED: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/ProbeActionVisibleJoinedChanged.al");

/// The probe of corpus pull request 1853, whole.
const EVERY_KIND: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/ProbeJoinedEveryKind.al");

/// The neighbor just past the cells, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/Neighbors.al");

/// The neighbors of the reviews of al-runner PR 9735, with BC's answer (BC 29.1).
const REVIEW_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/ReviewNeighbors.al");

/// The joined Visible beside the shapes no cell combines it with, with BC's answer (BC 29.1).
const COMPOSITION_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/CompositionNeighbors.al");

/// The joined Visible true or turning true on the pages of 1853, and a read of the joined action on 1720's page, with BC's
/// answer (BC 29.1).
const TRUE_NEIGHBORS: &str =
    include_str!("../../../../tests/neighbors/9731-action-visible-joined/src/TrueNeighbors.al");

/// The refusal of a joined Visible true at a call off 1720's page (`refuse_joined_visible_true`).
const JOINED_TRUE: &str = "an action Visible that joins two comparisons true at a call";

/// Main's refusal of a call after the landing other than a control read or the later SetValue (`refuse_off_factbox_row`).
const OFF_STEPS: &str = "a call on a List page with a CardPart FactBox, on the row its new line became";

/// Every test of `codeunit` in `src` passes, flagged with each of `also`; there are `n`. Each is flagged with the
/// joined-visible entry too, except a test named in `unjoined` (a copied cell without a joined Visible), which must not be. A
/// test named in `true_refused` is refused instead, its joined Visible true at a call off 1720's page.
fn cells(src: &str, codeunit: &str, n: usize, also: &[Assumption], unjoined: &[&str], true_refused: &[&str]) {
    let o = super::outside_fb_8712::outcomes(src, codeunit);
    assert_eq!(o.len(), n, "{codeunit}");
    for (name, r, marks) in &o {
        if true_refused.contains(&name.as_str()) {
            assert!(
                matches!(r, Outcome::NotRun(why) if why.starts_with(JOINED_TRUE)),
                "{name}: {r:?}"
            );
            continue;
        }
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [ListNewLineExtraCodeCoded, ListNewLineExtraCode].iter().chain(also) {
            assert!(marks.contains(id), "{name}: {marks:?}");
        }
        assert_eq!(
            marks.contains(&ListNewLineExtraCodeCodedJoinedVisible),
            !unjoined.contains(&name.as_str()),
            "{name}: {marks:?}"
        );
    }
}

/// The cell of the page with every property kind that 1853 copies unchanged as its base (1682 :1304, 1761 :1318).
const BASE_CELL: &str = "NewLine_PageWithCaptionsStylesAndPropertyExpressions_ShowsAndSavesTheRow";

/// Every test of `codeunit` in `src` keeps main's refusal at the landing's refresh; there are `n`.
fn keep_main(src: &str, codeunit: &str, n: usize) {
    refused(src, codeunit, n, "CurrPage.Update on a page that shows no row");
}

/// Every test of `codeunit` in `src` is refused with a reason that starts with `why`; there are `n`.
fn refused(src: &str, codeunit: &str, n: usize, why: &str) {
    let o = super::outside_fb_8712::outcomes(src, codeunit);
    assert_eq!(o.len(), n, "{codeunit}");
    for (name, r, _) in &o {
        assert!(matches!(r, Outcome::NotRun(w) if w.starts_with(why)), "{name}: {r:?}");
    }
}

/// The four cells pass, flagged with the new entry: the and form (the repro of 9732) and the or form (9731), each false and
/// true on the new line.
#[test]
fn issue_9731_joined_visible_cells() {
    cells(PROBE, "LT NX4 Tests", 4, &[], &[], &[]);
}

/// The sixteen cells of corpus pull request 1809 pass, flagged with the new entry: the expression turns true or false while the
/// page is open, at the landing or at the later SetValue, through Rec or through another record.
#[test]
fn issue_9735_joined_visible_changed_cells() {
    cells(CHANGED, "LT NS2 Tests", 16, &[], &[], &[]);
}

/// The cells of corpus pull request 1853 pass, flagged with the new entry and the entries of their pages: the page with every
/// property kind, that page with the sorted view, and 1720's page with the sorted view. The two cells of the last with the
/// joined Visible true on the new line (:2892, :2906) are refused: off 1720's page without a view only a joined Visible false
/// at every call runs (review of al-runner PR 9735, 2026-12-03, b1).
#[test]
fn issue_9735_joined_visible_every_kind_and_sorted_cells() {
    cells(
        EVERY_KIND,
        "LT NQ3 Tests",
        3,
        &[ListNewLineExtraCodeCodedPageProperties],
        &[BASE_CELL],
        &[],
    );
    cells(
        EVERY_KIND,
        "LT NQ4 Tests",
        3,
        &[
            ListNewLineExtraCodeCodedPageProperties,
            ListNewLineExtraCodeCodedSortedViewPageProperties,
        ],
        &[BASE_CELL],
        &[],
    );
    cells(
        EVERY_KIND,
        "LT NQ5 Tests",
        4,
        &[ListNewLineExtraCodeCodedSortedView],
        &[],
        &[
            "NewLine_ActionVisibleAndTrueOnTheNewLine_ShowsAndSavesTheRow",
            "NewLine_ActionVisibleOrTrueOnTheNewLine_ShowsAndSavesTheRow",
        ],
    );
}

/// Three comparisons joined keep main's refusal at the landing's refresh.
#[test]
fn issue_9731_joined_visible_neighbors() {
    keep_main(&format!("{PROBE}\n{NEIGHBORS}"), "LT NX4 Nb Tests", 1);
}

/// The joins of the reviews of al-runner PR 9735 (an or of an enum and an Integer comparison, an and of two enum comparisons, a
/// page variable as an operand, and an Integer field compared with enum values in the or and in the and form) keep main's
/// refusal at the landing's refresh.
#[test]
fn issue_9731_joined_visible_review_neighbors() {
    keep_main(&format!("{PROBE}\n{REVIEW_NEIGHBORS}"), "LT NX4 Review Nb Tests", 5);
}

/// The joined Visible beside an array-element control, a cue-group part, a landing control with a TableRelation or a FactBox
/// that enqueues its task through a procedure keeps
/// main's refusal (review of al-runner PR 9735, 2026-12-02): no cell combines them.
#[test]
fn issue_9735_joined_visible_composition_neighbors() {
    for codeunit in [
        "LT NV1 Nb Tests",
        "LT NV2 Nb Tests",
        "LT NV4 Nb Tests",
        "LT NV6 Nb Tests",
    ] {
        keep_main(COMPOSITION_NEIGHBORS, codeunit, 1);
    }
}

/// The joined Visible true on the new line on the page with every property kind and on that page with the sorted view, and
/// turning true at the landing or at the later SetValue there, are refused although BC shows and saves the row (review of al-runner PR 9735,
/// 2026-12-03, b1: no cell measures them). A read of the joined action true after the landing on 1720's page, which BC reads
/// as Yes, keeps main's refusal (b2: no cell touches the action).
#[test]
fn issue_9735_joined_visible_true_neighbors() {
    let src = format!("{PROBE}\n{EVERY_KIND}\n{TRUE_NEIGHBORS}");
    for codeunit in [
        "LT NJ4 Nb Tests",
        "LT NJ5 Nb Tests",
        "LT NJ6 Nb Tests",
        "LT NJ8 Nb Tests",
    ] {
        refused(&src, codeunit, 1, JOINED_TRUE);
    }
    refused(&src, "LT NJ7 Nb Tests", 1, OFF_STEPS);
}
