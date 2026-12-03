//! `implied_use.rs`: a compile records a use of the dependencies a floor implies only when a visibility test rests on an
//! app seen only through them (al-runner issue 10028, assumption `application-floor-implies-dependencies`).

use super::app;
use crate::AppKind;
use crate::workspace::{ObjKind, Workspace};

/// App `floor` with `base` as its one implied dependency, and app `plain` next to it with no dependency, loaded with
/// the implied dependencies named (`Workspace::load_apps_implied`).
fn floor_and_plain(floor_src: &str) -> Workspace {
    let apps = vec![
        app(
            "base",
            &[],
            &[(
                "Base.al",
                "table 18 \"Base Customer\" { fields { field(1; \"No.\"; Code[20]) { } } }",
            )],
        ),
        app("floor", &["base"], &[("Floor.al", floor_src)]),
        app("plain", &[], &[("Plain.al", "codeunit 50200 \"Plain Cu\" { }")]),
    ];
    let symbols = al_version::corpus_symbols(
        &al_version::BcVersion::new(27, 0),
        &al_version::ReleasedMinors::NotRecorded,
    );
    let kinds = vec![AppKind::Workspace; apps.len()];
    Workspace::load_apps_implied(
        apps,
        kinds,
        &symbols,
        &[],
        Vec::new(),
        vec![("floor".into(), vec!["base".into()])],
    )
}

const OWN_ROW: &str = "table 50100 \"Own Row\" { fields { field(1; Id; Integer) { } } }";

#[test]
fn a_load_whose_extension_targets_an_implied_app_records_a_use() {
    // The extension target is resolved by the load itself (`index_extensions_and_subscribers`): no later lookup.
    let ws = floor_and_plain("tableextension 50101 \"Base Customer Ext\" extends \"Base Customer\" { }");
    assert_eq!(ws.apps_using_implied_dependencies(), [1]);
}

#[test]
fn a_load_of_own_objects_only_records_no_use() {
    assert!(floor_and_plain(OWN_ROW).apps_using_implied_dependencies().is_empty());
}

fn file_of(ws: &Workspace, path: &str) -> usize {
    ws.files.iter().position(|f| f.path == path).unwrap()
}

#[test]
fn a_lookup_that_lands_only_in_its_own_app_records_no_use() {
    let ws = floor_and_plain(OWN_ROW);
    let f = file_of(&ws, "Floor.al");
    assert!(!matches!(
        ws.resolve_ref(f, ObjKind::Table, &["Own Row".into()]),
        crate::workspace::Resolution::Missing
    ));
    // The other app's lookups never record: its visible apps are its declared ones.
    let p = file_of(&ws, "Plain.al");
    let _ = ws.resolve_ref(p, ObjKind::Table, &["Base Customer".into()]);
    let _ = ws.names_object(f, ObjKind::Table, &["Own Row".into()]);
    assert!(ws.apps_using_implied_dependencies().is_empty());
}

#[test]
fn a_lookup_with_a_candidate_in_an_implied_app_records_a_use() {
    for name in ["Base Customer", "18"] {
        let ws = floor_and_plain(OWN_ROW);
        let f = file_of(&ws, "Floor.al");
        let _ = ws.resolve_ref(f, ObjKind::Table, &[name.into()]);
        assert_eq!(ws.apps_using_implied_dependencies(), [1], "{name}");
    }
}

#[test]
fn without_implied_dependencies_nothing_records() {
    let mut ws = floor_and_plain(OWN_ROW);
    ws.set_implied_dependencies(Vec::new());
    let f = file_of(&ws, "Floor.al");
    let _ = ws.resolve_ref(f, ObjKind::Table, &["Base Customer".into()]);
    assert!(ws.apps_using_implied_dependencies().is_empty());
}

#[test]
fn naming_the_list_again_keeps_a_recorded_use() {
    // ADR-063: a kept compile grown by a later pass gets the list again and does not resolve its kept apps again.
    let mut ws = floor_and_plain("tableextension 50101 \"Base Customer Ext\" extends \"Base Customer\" { }");
    ws.set_implied_dependencies(vec![("floor".into(), vec!["base".into()])]);
    assert_eq!(ws.apps_using_implied_dependencies(), [1]);
}

/// App `floor` with `deps` (each named, `implied` of them implied), next to Base Application and a plain app `other`.
fn floor_with(deps: &[&str], implied: &[&str], floor_src: &str) -> Workspace {
    use crate::workspace::BASE_APPLICATION_APP_ID as BASE;
    let mut base = app(
        BASE,
        &[],
        &[(
            "Base.al",
            "table 18 \"Base Customer\" { fields { field(1; \"No.\"; Code[20]) { } } }",
        )],
    );
    base.name = "Base Application".into();
    let apps = vec![
        base,
        app("floor", deps, &[("Floor.al", floor_src)]),
        app(
            "other",
            &[],
            &[(
                "Other.al",
                "table 50300 \"Other Row\" { fields { field(1; Id; Integer) { } } }",
            )],
        ),
    ];
    let symbols = al_version::corpus_symbols(
        &al_version::BcVersion::new(27, 0),
        &al_version::ReleasedMinors::NotRecorded,
    );
    let mut kinds = vec![AppKind::Workspace; apps.len()];
    kinds[0] = AppKind::Dependency;
    let implied = implied.iter().map(|d| d.to_string()).collect();
    Workspace::load_apps_implied(apps, kinds, &symbols, &[], Vec::new(), vec![("floor".into(), implied)])
}

#[test]
fn an_implied_unloaded_aggregate_is_no_unloaded_dependency_without_it_either() {
    // M1: the declared answer reads the declared lists. Without the implied ids the floor's list is empty: false both ways.
    use crate::workspace::{APPLICATION_AGGREGATE_APP_ID as AGG, BASE_APPLICATION_APP_ID as BASE};
    let ws = floor_with(&[AGG, BASE], &[AGG, BASE], OWN_ROW);
    assert!(!ws.has_unloaded_dependency(1));
    assert!(ws.apps_using_implied_dependencies().is_empty());
}

#[test]
fn a_declared_unloaded_dependency_answers_true_and_records_no_use() {
    use crate::workspace::{APPLICATION_AGGREGATE_APP_ID as AGG, BASE_APPLICATION_APP_ID as BASE};
    let ws = floor_with(&["missing", AGG, BASE], &[AGG, BASE], OWN_ROW);
    assert!(ws.has_unloaded_dependency(1));
    assert!(ws.apps_using_implied_dependencies().is_empty());
}

#[test]
fn declares_dependency_records_a_use_only_for_an_implied_id() {
    use crate::workspace::BASE_APPLICATION_APP_ID as BASE;
    let ws = floor_with(&["declared", BASE], &[BASE], OWN_ROW);
    assert!(ws.declares_dependency(1, "declared"));
    assert!(!ws.declares_dependency(1, "absent"));
    assert!(ws.apps_using_implied_dependencies().is_empty());
    assert!(ws.declares_dependency(1, &BASE.to_uppercase()));
    assert_eq!(ws.apps_using_implied_dependencies(), [1]);
}

#[test]
fn a_moved_stub_whose_target_is_implied_records_a_use() {
    // M2, moved_tables.rs: the MovedTo target is found in the floor's list only through the implied id.
    use crate::workspace::BASE_APPLICATION_APP_ID as BASE;
    let stub = format!(
        "table 18 \"Base Customer\" {{ ObsoleteState = Moved; MovedTo = '{BASE}'; fields {{ field(1; \"No.\"; Code[20]) {{ }} }} }}"
    );
    let ws = floor_with(&[BASE], &[BASE], &stub);
    let stub_object = (0..ws.objects.len()).find(|&i| ws.objects[i].app == 1).unwrap();
    assert!(ws.moved_table_of_dependency(stub_object).is_some());
    assert_eq!(ws.apps_using_implied_dependencies(), [1]);
}

#[test]
fn the_same_id_diagnostic_against_an_implied_app_records_a_use() {
    // M2, alcodes.rs: a floor table with the id of a table of an app it names only through the implied id.
    use crate::workspace::BASE_APPLICATION_APP_ID as BASE;
    let ws = floor_with(
        &[BASE],
        &[BASE],
        "table 18 \"Floor Customer\" { fields { field(1; Id; Integer) { } } }",
    );
    crate::alcodes::duplicate_ids(&ws, &mut Vec::new());
    assert_eq!(ws.apps_using_implied_dependencies(), [1]);
}

#[test]
fn a_direct_report_dependency_through_an_implied_id_records_a_use() {
    // M2, reports.rs `direct_report_dependency` (ADR-075 gate).
    use crate::workspace::BASE_APPLICATION_APP_ID as BASE;
    let ws = floor_with(&[BASE], &[BASE], OWN_ROW);
    let base_object = (0..ws.objects.len()).find(|&i| ws.objects[i].app == 0).unwrap();
    let floor_object = (0..ws.objects.len()).find(|&i| ws.objects[i].app == 1).unwrap();
    assert!(crate::reports::direct_report_dependency(&ws, floor_object, base_object));
    assert_eq!(ws.apps_using_implied_dependencies(), [1]);
}
