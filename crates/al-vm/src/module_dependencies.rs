//! What `ModuleInfo.Dependencies` lists for an app (al-runner issue 10062): the dependencies its manifest declares, plus
//! Application when the manifest sets `application`, in ascending app id. Never a dependency a floor implies, never a
//! dependency's own dependencies.
//!
//! Pinned for the app under test with a `platform` and an `application` floor and declared dependencies
//! (session-system/TestProbeSessionMiscContracts.al:507-517 ModuleInfo_CurrentModule: the eight declared apps and
//! Application). The other cells with a `platform` floor run under assumption `module-dependencies-declared-and-application`
//! (corpus PR 1947, tests/al-language-implied-app/ImpliedAppTests.al:101 both floors and nothing declared, :373 `platform`
//! only and nothing declared). An app without a `platform` floor, and an app whose manifest was not read, keep the list
//! main gave ([`crate::app_graph::View::module_dependencies`]).
//! Entry point: [`module_dependencies`].

use al_builtins::assumptions::Assumption;

/// The ids `ModuleInfo.Dependencies` lists for app `index` of `apps`, and the assumption a read of them rests on.
pub(crate) fn module_dependencies(
    apps: &[al_ir::AppInfo],
    graph: &crate::app_graph::AppGraph,
    index: usize,
) -> (Vec<[u8; 16]>, Option<Assumption>) {
    let app = &apps[index];
    let Some(listed) = app.listed_dependencies.as_ref().filter(|l| l.platform) else {
        let list = |g: crate::app_graph::View<'_>| g.module_dependencies(index, !app.dependency);
        return (list(graph.view_all()), graph.differs(list));
    };
    let mut ids: Vec<[u8; 16]> = listed
        .declared
        .iter()
        .filter_map(|d| crate::ops::parse_guid(d))
        .collect();
    if listed.application {
        ids.extend(crate::ops::parse_guid(al_builtins::moduleinfo::APPLICATION_APP_ID));
    }
    ids.sort();
    ids.dedup();
    // The pin reads GetCurrentModuleInfo of the app under test; a dependency package is not measured there.
    let pinned = listed.application && !listed.declared.is_empty() && !app.dependency;
    (
        ids,
        (!pinned).then_some(Assumption::ModuleDependenciesDeclaredAndApplication),
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    fn app(declared: &[&str], platform: bool, application: bool) -> al_ir::AppInfo {
        al_ir::AppInfo {
            id: "11111111-1111-1111-1111-111111111111".into(),
            dependencies: vec!["22222222-2222-2222-2222-222222222222".into()],
            listed_dependencies: Some(al_ir::ListedDependencies {
                declared: declared.iter().map(|d| d.to_string()).collect(),
                platform,
                application,
            }),
            ..Default::default()
        }
    }

    fn run(a: al_ir::AppInfo) -> (Vec<[u8; 16]>, Option<Assumption>) {
        let apps = [a];
        module_dependencies(&apps, &crate::app_graph::AppGraph::new(&apps), 0)
    }

    const SYS_APP: &str = "63ca2fa4-4f03-4f2b-a480-172fef340d3f";

    #[test]
    fn both_floors_and_a_declared_dependency_list_it_and_application_without_a_mark() {
        let g = |s| crate::ops::parse_guid(s).unwrap();
        let (ids, mark) = run(app(&[SYS_APP], true, true));
        assert_eq!(ids, [g(SYS_APP), g(al_builtins::moduleinfo::APPLICATION_APP_ID)]);
        assert_eq!(mark, None);
    }

    #[test]
    fn a_dependency_package_with_both_floors_and_a_declared_dependency_carries_the_assumption() {
        let (ids, mark) = run(al_ir::AppInfo {
            dependency: true,
            ..app(&[SYS_APP], true, true)
        });
        assert_eq!(ids.len(), 2, "the declared app and Application");
        assert_eq!(mark, Some(Assumption::ModuleDependenciesDeclaredAndApplication));
    }

    #[test]
    fn a_platform_floor_alone_lists_only_the_declared_ones_under_the_assumption() {
        let (ids, mark) = run(app(&[], true, false));
        assert!(ids.is_empty());
        assert_eq!(mark, Some(Assumption::ModuleDependenciesDeclaredAndApplication));
    }

    #[test]
    fn an_application_floor_with_nothing_declared_lists_application_under_the_assumption() {
        let (ids, mark) = run(app(&[], true, true));
        assert_eq!(
            ids,
            [crate::ops::parse_guid(al_builtins::moduleinfo::APPLICATION_APP_ID).unwrap()]
        );
        assert_eq!(mark, Some(Assumption::ModuleDependenciesDeclaredAndApplication));
    }

    #[test]
    fn no_platform_floor_keeps_the_graph_list() {
        let (ids, mark) = run(app(&[], false, true));
        assert_eq!(
            ids.len(),
            2,
            "the graph id and Application for the app under test, as main"
        );
        assert_eq!(mark, None);
    }
}
