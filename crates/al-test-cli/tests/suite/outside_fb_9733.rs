//! The corpus probe of al-runner issue 9733 (corpus pull request 1722, merged at 18d3c489, not pinned yet:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedLaterRelationSixConditions.al:1428-1601, measured on BC
//! 29.1, 11 of 11 green in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm`
//! pages/code_inserted_coded.rs `later_relation_counts`), a later SetValue into a control whose relation has another
//! count of conditions than the cells of corpus pull request 1681. The probe and the neighbors are read from the
//! neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLaterRelationCode,
    ListNewLineExtraCodeCodedLaterRelationConditions,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it.
const PROBE: &str = include_str!("../../../../tests/neighbors/9733-later-relation-six/src/ProbeLaterRelationSix.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9733-later-relation-six/src/Neighbors.al");

/// The neighbors the review of PR 9739 (2026-12-01 04:45Z) asks for, each with BC's answer (BC 29.1).
const EXACT: &str = include_str!("../../../../tests/neighbors/9733-later-relation-six/src/ExactNeighbors.al");

/// The neighbors whose relation conditions play other roles than the cells give them (review of PR 9739, 2026-12-02).
const ROLES: &str = include_str!("../../../../tests/neighbors/9733-later-relation-six/src/RoleNeighbors.al");

/// Every cell passes, flagged with the new entry and 9606's: six conditions with no row (the repro), the line's row,
/// that row filtered out by the extra field or by an extra const condition, and seven other counts of conditions.
#[test]
fn issue_9733_later_relation_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NX5 Tests");
    assert_eq!(o.len(), 11);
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

/// A filter condition keeps main's refusal at the landing's refresh.
#[test]
fn issue_9733_later_relation_neighbors() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NX5 Nb Tests");
    assert_eq!(o.len(), 1);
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

/// 2/1 with a field condition outside the keys, the 3/3 relation with the page properties, and the 3/3 relation with a sorted
/// SourceTableView keep main's refusal (reviews of PR 9739, 2026-12-01 04:45Z and 19:22Z).
#[test]
fn issue_9739_exact_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{EXACT}"), "LT NX5 Exact Nb Tests");
    assert_eq!(o.len(), 3);
    for (name, r, _) in &o {
        let Outcome::NotRun(why) = r else {
            panic!("{name}: {r:?}");
        };
        assert!(
            why.starts_with("CurrPage.Update on a page that shows no row"),
            "{name}: {why}"
        );
    }
}

/// The relations whose conditions play roles no cell measures keep main's refusal (review of PR 9739, 2026-12-02), each with
/// BC's answer (RoleNeighbors.al, BC 29.1, 3 runs of 3): two `field` conditions between fields outside the keys, the second key
/// link first, one `field` condition outside the keys, a `field` condition on the target, a `const` on the second key field,
/// a third link between fields of other names, the same `const` twice, a 2/2 relation with a `const` on an Integer field,
/// and the 3/3 relation with a `const` before a key link. A `const` before a key link and a `const` on an
/// Integer field are main's 2/1 relation of #9612 and run as on main, flagged with its entry only.
#[test]
fn issue_9739_role_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{ROLES}"), "LT NX5 Role Nb Tests");
    assert_eq!(o.len(), 11);
    for (name, r, marks) in &o {
        if matches!(
            name.as_str(),
            "NewLine_LaterSetValueRelationConstBeforeAKeyLink" | "NewLine_LaterSetValueRelationConstOnAnIntegerField"
        ) {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedLaterRelationCode),
                "{name}: {marks:?}"
            );
            assert!(
                !marks.contains(&ListNewLineExtraCodeCodedLaterRelationConditions),
                "{name}: {marks:?}"
            );
            continue;
        }
        let Outcome::NotRun(why) = r else {
            panic!("{name}: {r:?}");
        };
        assert!(
            why.starts_with("CurrPage.Update on a page that shows no row"),
            "{name}: {why}"
        );
    }
}
