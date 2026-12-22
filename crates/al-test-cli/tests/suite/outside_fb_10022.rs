//! The corpus probes of al-runner issue 10022, run here until a bump pins them: on the sorted page of the
//! page-with-code shape with the page properties (`al-vm` pages/code_inserted_coded.rs, `sorted_wide` in the
//! later-relation arm), a later SetValue into a control whose relation has any measured count of conditions. Corpus
//! pull request 1845 (merged at 1361918c, not pinned yet):
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al:458-567, 3/3 with
//! eight value classes. Corpus pull request 1897 (open):
//! ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSixShapes.al, the other counts with their value classes on
//! 1845's page, and every count in 36 other page shapes with the line's row. Both measured on BC 29.1, 3 runs of 3. The
//! probes are read from the neighbor app. Delete this file when the pins are in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLaterRelationCode,
    ListNewLineExtraCodeCodedLaterRelationConditions,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/10022-sorted-relation-six/src/ProbeSortedRelationSix.al");

/// The probe of corpus pull request 1897 (open), whole: the other counts with every value class on the sorted page with
/// the page properties, and every count in 36 other page shapes with the line's row.
const SHAPES: &str =
    include_str!("../../../../tests/neighbors/10022-sorted-relation-six/src/ProbeSortedRelationSixShapes.al");

/// The eight value classes pass, flagged with the conditions entry: no choice row (the repro), the line's row,
/// inactive, another line's, in another case, starting with the typed value, in another slot and blocked.
#[test]
fn issue_10022_sorted_relation_six_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NS3 Tests");
    assert_eq!(o.len(), 8);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedLaterRelationConditions,
            ListNewLineExtraCodeCodedLaterRelationCode,
            ListNewLineExtraCodeCoded,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// The cells of corpus pull request 1897 pass, flagged with the conditions entry: every measured count with its value
/// classes on the sorted page with the page properties, and every count in 36 other page shapes with the line's row. A
/// part over another table keeps main's refusal at the landing's refresh (`coded_part`), at every count.
#[test]
fn issue_10022_sorted_relation_shapes_cells() {
    let o = super::outside_fb_8712::outcomes(SHAPES, "LT NU7 Tests");
    assert_eq!(o.len(), 335);
    for (name, r, marks) in &o {
        if name.contains("BesideAPartOverAnotherTable") {
            super::outside_fb_8712::assert_main_refusal(name, r);
            continue;
        }
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(
            marks.contains(&ListNewLineExtraCodeCodedLaterRelationConditions),
            "{name}: {marks:?}"
        );
    }
}

/// The cell of corpus pull request 1897 on the page with every property kind passes: its later control carries Editable
/// and the ToolTip without Lookup = false, which the later control takes property by property (al-runner issue 10023).
#[test]
fn issue_10022_every_kind_page_cell() {
    let o = super::outside_fb_8712::outcomes(SHAPES, "LT NU6 Tests");
    assert_eq!(o.len(), 1);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        assert!(
            marks.contains(&ListNewLineExtraCodeCodedLaterRelationConditions),
            "{name}: {marks:?}"
        );
    }
}
