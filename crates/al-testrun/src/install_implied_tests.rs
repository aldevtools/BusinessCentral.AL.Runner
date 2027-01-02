//! The install answers that rest on an implied dependency (`install::implied_install_apps`, assumption
//! `application-floor-implies-dependencies`, al-runner issue 10087).

use super::{InstallView, differing_apps, install_answers};
use al_vm::app_graph::AppGraph;
use std::collections::BTreeSet;

fn app(id: &str, deps: &[&str], implied: &[&str]) -> al_ir::AppInfo {
    al_ir::AppInfo {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        implied_dependencies: implied.iter().map(|d| d.to_string()).collect(),
        ..Default::default()
    }
}

/// The apps of `apps` whose declared install answers differ without the implied edges (`partner`: the partner apps).
fn differing(apps: &[al_ir::AppInfo], partner: &[bool]) -> BTreeSet<u32> {
    let names: Vec<&str> = apps.iter().map(|a| a.name.as_str()).collect();
    let graph = AppGraph::new(apps);
    differing_apps(graph.both(|v| {
        install_answers(
            &InstallView::declared(v, &names, &(0..names.len()).collect::<Vec<_>>()),
            partner,
        )
    }))
}

/// With `Application` in the program, its dependencies install first: an implied edge from a partner app to one of them
/// moves no app and changes no answer the install reads.
#[test]
fn an_implied_edge_to_an_app_application_installs_first_changes_nothing() {
    let apps = [
        app("p", &["base"], &["base"]),
        app("q", &[], &[]),
        app("base", &[], &[]),
        app("Application", &["base"], &[]),
    ];
    assert_eq!(differing(&apps, &[true, true, false, false]), BTreeSet::new());
}

/// Without `Application`, the implied edge moves `base` before `p` and `q`: all three install in another place.
#[test]
fn an_implied_edge_that_moves_an_app_marks_every_app_whose_place_changes() {
    let apps = [
        app("p", &["base"], &["base"]),
        app("q", &[], &[]),
        app("base", &[], &[]),
    ];
    assert_eq!(differing(&apps, &[true, true, false]), BTreeSet::from([0, 1, 2]));
}

/// A program without implied edges never differs.
#[test]
fn a_program_without_implied_edges_never_differs() {
    let apps = [app("p", &["base"], &[]), app("q", &[], &[]), app("base", &[], &[])];
    assert_eq!(differing(&apps, &[true, true, false]), BTreeSet::new());
}
