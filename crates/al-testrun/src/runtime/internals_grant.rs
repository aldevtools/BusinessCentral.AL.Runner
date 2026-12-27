//! The `InternalsVisibleTo` grants of a compile's apps (issues 7853, 9893), the symbols each app is compiled with, and the workspace loads (fresh, and from a stored compile of
//! the workspace layer) that apply both.

use super::Manifest;
use al_sema::workspace::AppSource;
use std::collections::BTreeSet;

/// The grants of the apps in `apps` (aligned with `manifests`), as (granting app id, granted app id): a grant names an
/// app by id and publisher, both in any case. alc 18.0.39.10160 compares these two and not the app name (probe apps in
/// al-sema's alcodes/tests/internals_grant.rs).
pub(crate) fn internals_grants(apps: &[AppSource], manifests: &[Manifest]) -> Vec<(String, String)> {
    let mut grants = Vec::new();
    for (from, m) in apps.iter().zip(manifests) {
        for g in &m.internals_visible_to {
            for (to, other) in apps.iter().zip(manifests) {
                if g.id.eq_ignore_ascii_case(&to.id) && g.publisher.eq_ignore_ascii_case(&other.publisher) {
                    grants.push((from.id.to_ascii_lowercase(), to.id.to_ascii_lowercase()));
                }
            }
        }
    }
    grants
}

/// Per app of the program, the symbols it is compiled with: a dependency app's are those of its own app.json, the
/// project's apps take the project's (`None`; hard rule 6: a project that defines CLEAN25 does not change Base
/// Application).
pub(crate) fn dependency_symbols(kinds: &[al_sema::AppKind], manifests: &[Manifest]) -> Vec<Option<BTreeSet<String>>> {
    kinds
        .iter()
        .enumerate()
        .map(|(i, k)| {
            (*k == al_sema::AppKind::Dependency).then(|| {
                manifests
                    .get(i)
                    .map(|m| m.symbols.iter().cloned().collect())
                    .unwrap_or_default()
            })
        })
        .collect()
}

/// Per app with a non-empty `Manifest::implied_dependencies`, its id and those ids (al-sema
/// `Workspace::set_implied_dependencies`).
pub(crate) fn implied_dependencies(apps: &[AppSource], manifests: &[Manifest]) -> Vec<(String, Vec<String>)> {
    apps.iter()
        .zip(manifests)
        .filter(|(_, m)| !m.implied_dependencies.is_empty())
        .map(|(a, m)| (a.id.clone(), m.implied_dependencies.clone()))
        .collect()
}

/// Per app whose manifest says it, its id and `propagateDependencies` (al-sema `Workspace::set_propagate_dependencies`).
pub(crate) fn propagate_dependencies(apps: &[AppSource], manifests: &[Manifest]) -> Vec<(String, bool)> {
    apps.iter()
        .zip(manifests)
        .filter_map(|(a, m)| Some((a.id.clone(), m.propagate_dependencies?)))
        .collect()
}

/// [`al_sema::Workspace::load_apps_symbols`] with the apps' grants set (see [`internals_grants`]).
pub(crate) fn load_workspace(
    apps: Vec<AppSource>,
    kinds: Vec<al_sema::AppKind>,
    symbols: &BTreeSet<String>,
    dep_symbols: &[Option<BTreeSet<String>>],
    lazy: Vec<Option<al_sema::LazyDep>>,
    manifests: &[Manifest],
) -> al_sema::Workspace {
    let granted = internals_grants(&apps, manifests);
    let implied = implied_dependencies(&apps, manifests);
    let propagate = propagate_dependencies(&apps, manifests);
    let mut ws = al_sema::Workspace::load_apps_implied(apps, kinds, symbols, dep_symbols, lazy, implied);
    ws.set_internals_granted(granted);
    ws.set_propagate_dependencies(propagate);
    ws.set_unsourced(unsourced(manifests));
    ws
}

/// The run's packages without AL source, as [`crate::deps::Dependencies::extend_run`] put them on its apps.
pub(crate) fn unsourced(manifests: &[Manifest]) -> std::sync::Arc<al_ir::UnsourcedObjects> {
    manifests.first().map(|m| m.unsourced.clone()).unwrap_or_default()
}

/// [`al_sema::Workspace::load_stored`] with the symbols and the grants [`load_workspace`] gives a fresh load: a read
/// compile's workspace is the fresh one's (ADR-022 amendment 2026-11-15, "Equality requirement").
pub(crate) fn load_stored(
    apps: Vec<AppSource>,
    kinds: Vec<al_sema::AppKind>,
    symbols: &BTreeSet<String>,
    lazy: Vec<Option<al_sema::LazyDep>>,
    stored: al_sema::StoredWorkspace,
    manifests: &[Manifest],
) -> Result<al_sema::Workspace, (Vec<AppSource>, String)> {
    let dep_symbols = dependency_symbols(&kinds, manifests);
    let granted = internals_grants(&apps, manifests);
    let implied = implied_dependencies(&apps, manifests);
    let propagate = propagate_dependencies(&apps, manifests);
    let mut ws = al_sema::Workspace::load_stored(apps, kinds, symbols, &dep_symbols, lazy, stored)?;
    ws.set_internals_granted(granted);
    ws.set_propagate_dependencies(propagate);
    ws.set_implied_dependencies(implied);
    ws.set_unsourced(unsourced(manifests));
    Ok(ws)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn app(id: &str) -> AppSource {
        AppSource {
            id: id.into(),
            name: "Probe".into(),
            dependencies: vec![],
            files: vec![],
        }
    }

    fn manifest(publisher: &str, grants: &[(&str, &str)]) -> Manifest {
        Manifest {
            publisher: publisher.into(),
            internals_visible_to: grants
                .iter()
                .map(|(id, publisher)| al_deps::package::InternalsGrant {
                    id: id.to_string(),
                    publisher: publisher.to_string(),
                })
                .collect(),
            ..Default::default()
        }
    }

    const GUIDED: &str = "c64d75f0-e9f1-4d0f-9949-cd453b9b1466";
    const SYSTEM: &str = al_deps::select::SYSTEM_APP_ID;

    #[test]
    fn an_app_is_granted_by_id_and_publisher_in_any_case() {
        let system = manifest("Microsoft", &[(GUIDED, "Microsoft")]);
        let apps = [app(&GUIDED.to_ascii_uppercase()), app(SYSTEM)];
        let grants =
            |apps: &[AppSource], publisher: &str| internals_grants(apps, &[manifest(publisher, &[]), system.clone()]);
        assert_eq!(
            grants(&apps, "microsoft"),
            [(SYSTEM.to_ascii_lowercase(), GUIDED.to_string())]
        );
        // Another publisher, or another id, is not granted (alc gives AL0161 there).
        assert!(grants(&apps, "Probe").is_empty());
        let other = [app("1b1b1b1b-0000-0000-0000-000000007853"), app(SYSTEM)];
        assert!(grants(&other, "Microsoft").is_empty());
    }
}
