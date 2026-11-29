//! The corpus probe of al-runner issue 9602 (corpus pull request 1682, open:
//! tests/al-language/pages/currpage/ListNewLineExtraCodeCodedPageProperties.al:1304-1366, measured on BC 29.1, 5 of 5 green
//! in 3 runs), run here until a bump pins it: on the page of the page-with-code shape (`al-vm` pages/code_inserted_coded.rs
//! `CodedObjects::Extra`, `PropertyKinds::Wide`), the properties a real page has. The probe and the neighbors are read from
//! the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{
    ListNewLineExtraCode, ListNewLineExtraCodeCoded, ListNewLineExtraCodeCodedLiteralProperties,
    ListNewLineExtraCodeCodedPageProperties,
};
use al_test_cli::report::Outcome;

/// The probe, whole, as the neighbor app holds it (its first line says so).
const PROBE: &str = include_str!("../../../../tests/neighbors/9602-page-properties/src/ProbePageProperties.al");

/// The neighbors just past the cells, each with BC's answer (BC 29.1).
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9602-page-properties/src/Neighbors.al");

/// Every cell passes, flagged with the new entry: every kind at once (the repro of 9602), and each kind alone.
#[test]
fn issue_9602_probe_cells() {
    let o = super::outside_fb_8712::outcomes(PROBE, "LT NZ5 Tests");
    assert_eq!(o.len(), 5);
    for (name, r, marks) in &o {
        assert_eq!(*r, Outcome::Pass, "{name}");
        for id in [
            ListNewLineExtraCodeCodedPageProperties,
            ListNewLineExtraCodeCoded,
            ListNewLineExtraCode,
        ] {
            assert!(marks.contains(&id), "{name}: {marks:?}");
        }
    }
}

/// A StyleExpr that is an expression, a page property the cells do not declare and a Style value they do not set keep main's
/// refusal at the landing's refresh. Visible as the literal false on a control the handler reads is a literal of
/// ListNewLineExtraCodeCodedLiteralProperties.al (issue 9655): the page takes the steps and the read raises BC's error.
#[test]
fn issue_9602_neighbors_keep_main() {
    let o = super::outside_fb_8712::outcomes(&format!("{PROBE}\n{NEIGHBORS}"), "LT NZ5 Nb Tests");
    assert_eq!(o.len(), 4);
    for (name, r, marks) in &o {
        if name.contains("VisibleAsTheLiteralFalse") {
            assert_eq!(*r, Outcome::Pass, "{name}");
            assert!(
                marks.contains(&ListNewLineExtraCodeCodedLiteralProperties),
                "{name}: {marks:?}"
            );
            continue;
        }
        match r {
            Outcome::NotRun(why) => assert!(
                why.starts_with("CurrPage.Update on a page that shows no row"),
                "{name}: {why}"
            ),
            _ => panic!("{name}: {r:?}"),
        }
    }
}
