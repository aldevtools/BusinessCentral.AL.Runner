//! `implied_use.rs`: a compile records a use of the dependencies a floor implies only when a visibility test rests on an
//! app seen only through them (al-runner issue 10028, assumption `application-floor-implies-dependencies`).

use super::{app, load};
use crate::workspace::{ObjKind, Workspace};

/// App `floor` with `base` as its one implied dependency, and app `plain` next to it with no dependency.
fn floor_and_plain(floor_src: &str) -> Workspace {
    let mut ws = load(vec![
        app("base", &[], &[("Base.al", "table 18 \"Base Customer\" { fields { field(1; \"No.\"; Code[20]) { } } }")]),
        app("floor", &["base"], &[("Floor.al", floor_src)]),
        app("plain", &[], &[("Plain.al", "codeunit 50200 \"Plain Cu\" { }")]),
    ]);
    ws.set_implied_dependencies(vec![("floor".into(), vec!["base".into()])]);
    ws
}

fn file_of(ws: &Workspace, path: &str) -> usize {
    ws.files.iter().position(|f| f.path == path).unwrap()
}

#[test]
fn a_lookup_that_lands_only_in_its_own_app_records_no_use() {
    let ws = floor_and_plain("table 50100 \"Own Row\" { fields { field(1; Id; Integer) { } } }");
    let f = file_of(&ws, "Floor.al");
    assert!(!matches!(
        ws.resolve_ref(f, ObjKind::Table, &["Own Row".into()]),
        crate::workspace::Resolution::Missing
    ));
    // The other app's lookups never record: its visible apps are its declared ones.
    let p = file_of(&ws, "Plain.al");
    let _ = ws.resolve_ref(p, ObjKind::Table, &["Base Customer".into()]);
    let _ = ws.names_object(f, ObjKind::Table, &["Own Row".into()]);
    assert!(!ws.implied_dependencies_used());
}

#[test]
fn a_lookup_with_a_candidate_in_an_implied_app_records_a_use() {
    for name in ["Base Customer", "18"] {
        let ws = floor_and_plain("table 50100 \"Own Row\" { fields { field(1; Id; Integer) { } } }");
        let f = file_of(&ws, "Floor.al");
        let _ = ws.resolve_ref(f, ObjKind::Table, &[name.into()]);
        assert!(ws.implied_dependencies_used(), "{name}");
    }
}

#[test]
fn without_implied_dependencies_nothing_records() {
    let mut ws = floor_and_plain("table 50100 \"Own Row\" { fields { field(1; Id; Integer) { } } }");
    ws.set_implied_dependencies(Vec::new());
    let f = file_of(&ws, "Floor.al");
    let _ = ws.resolve_ref(f, ObjKind::Table, &["Base Customer".into()]);
    assert!(!ws.implied_dependencies_used());
}
