//! The corpus probes of al-runner issue 10023, run here until a bump pins them: on the sorted page of the
//! page-with-code shape with the page properties (`al-vm` pages/code_inserted_coded.rs, `sorted_wide` in the
//! later-relation arm), a later control with a TableRelation that takes its properties one by one, as any field takes
//! them. Corpus pull request 1846 (merged at b622b2ca, not pinned yet):
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationEditable.al, the Editable
//! variable alone, 12 tests. Corpus pull request 1898 (open):
//! ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSets.al, every other part of the set and every other
//! control property kind, 44 tests, and on a copy of corpus pull request 1897's tables each part, kind and value form
//! at the other counts, 345 tests. Both measured on BC 29.1, 3 runs of 3. The probes and the neighbor are read from the
//! neighbor app. Delete this file when the pins are in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLaterRelationCode,
    ListNewLineExtraCodeCodedLaterRelationConditions, ListNewLineExtraCodeCodedSortedViewPageProperties,
};
use al_test_cli::report::Outcome;

/// The probe of corpus pull request 1846, whole, as the neighbor app holds it.
const PROBE: &str =
    include_str!("../../../../tests/neighbors/10023-sorted-relation-editable/src/ProbeSortedRelationEditable.al");

/// The probe of corpus pull request 1898 (open), whole.
const SETS: &str =
    include_str!("../../../../tests/neighbors/10023-sorted-relation-editable/src/ProbeSortedRelationSets.al");

/// The neighbor with a property no field of the shape takes, with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/10023-sorted-relation-editable/src/Neighbors.al");

/// Each cell passes, flagged with the sorted-view entry, and on the three field and three const half with the
/// conditions entry too.
fn assert_cells(source: &str, codeunit: &str, count: usize, conditions: bool) {
    let o = super::outside_fb_8712::outcomes(source, codeunit);
    assert_eq!(o.len(), count, "{codeunit}");
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedSortedViewPageProperties,
            ListNewLineExtraCodeCodedLaterRelationCode,
            ListNewLineExtraCodeCoded,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
        if conditions {
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedLaterRelationConditions),
                "{name}: {marks:?}"
            );
        }
    }
}

/// The six value classes of corpus pull request 1846 with the Editable variable alone, on both relations.
#[test]
fn issue_10023_sorted_relation_editable_cells() {
    assert_cells(PROBE, "LT NS4 Tests", 6, false);
    assert_cells(PROBE, "LT NS5 Tests", 6, true);
}

/// The cells of corpus pull request 1898: every other part of the set (and the row in another slot or blocked with the
/// Editable variable alone), and every other control property kind alone and all of them with the set, on both
/// relations.
#[test]
fn issue_10023_sorted_relation_sets_cells() {
    assert_cells(SETS, "LT NU8 Tests", 7, false);
    assert_cells(SETS, "LT NU9 Tests", 9, true);
    assert_cells(SETS, "LT NU8 Kind Tests", 14, false);
    assert_cells(SETS, "LT NU9 Kind Tests", 14, true);
}

/// The cells of corpus pull request 1898 on the copy of corpus pull request 1897's tables: each part and kind alone at
/// the other counts and the other value forms at every count pass, flagged; Editable or Visible on a field of a record
/// variable, temporary or not, is refused where the page evaluates it (BC fails the Editable ones before the first
/// reading, and shows and saves the row with the Visible ones from BC 29 on, failing them on 27 and 28), and a
/// comparison with a negated constant keeps main's refusal.
#[test]
fn issue_10023_sorted_relation_counts_cells() {
    for (codeunit, count) in [
        ("LT NV7 c00 Tests", 43),
        ("LT NV7 c11 Tests", 43),
        ("LT NV7 c20 Tests", 43),
        ("LT NV7 c22 Tests", 43),
        ("LT NV7 c23 Tests", 43),
        ("LT NV7 c31 Tests", 43),
        ("LT NV7 c43 Tests", 43),
        ("LT NV7 c21 Tests", 21),
        ("LT NV7 c33 Tests", 23),
    ] {
        let o = super::outside_fb_8712::outcomes(SETS, codeunit);
        assert_eq!(o.len(), count, "{codeunit}");
        for (name, r, marks) in &o {
            let record_field = name.contains("RecordVariableField") || name.contains("TemporaryRecordField");
            if record_field && !name.contains("CaptionClass") {
                let Outcome::NotRun(why) = r else {
                    panic!("{name}: {r:?}");
                };
                assert!(
                    why.contains("a member access in the dynamic control expression"),
                    "{name}: {why}"
                );
                continue;
            }
            // `Rec."Sort No." <> -1` compares with a negated constant, a form `measured_comparison` does not take.
            if name.contains("ComparingAnIntegerRecField") {
                super::outside_fb_8712::assert_main_refusal(name, r);
                continue;
            }
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedSortedViewPageProperties),
                "{name}: {marks:?}"
            );
            if codeunit != "LT NV7 c21 Tests" {
                assert!(
                    marks.contains(&ListNewLineExtraCodeCodedLaterRelationConditions),
                    "{name}: {marks:?}"
                );
            }
        }
    }
}

/// Importance = Promoted beside Lookup keeps main's refusal at the landing's refresh: no field of the shape takes
/// Importance, though BC 29.1 shows and saves the row (3 runs of 3).
#[test]
fn issue_10023_importance_keeps_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{SETS}\n{NEIGHBORS}"), "LT NR8 Nb Tests");
    assert_eq!(o.len(), 1);
    for (name, r, _) in &o {
        super::outside_fb_8712::assert_main_refusal(name, r);
    }
}

/// A Caption and Visible = Opened on the later control, two kinds without the set, keep main's refusal at the landing's
/// refresh (`later_props_measured`), though BC 29.1 shows and saves the row (3 runs of 3).
#[test]
fn issue_10023_two_kinds_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{SETS}\n{NEIGHBORS}"), "LT NR9 Nb Tests");
    assert_eq!(o.len(), 1);
    for (name, r, _) in &o {
        super::outside_fb_8712::assert_main_refusal(name, r);
    }
}
