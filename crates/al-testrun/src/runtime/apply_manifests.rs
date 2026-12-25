//! What a run takes from the manifests, the package readers and the caller's assumptions into the compiled program.

use super::Manifest;
use std::sync::Arc;

/// Sets the manifest facts (publisher, version, resources, layout files, ...) on `program`'s apps, `manifests[i]` on app `i`,
/// the reader of the layout files of each app in `opts.layout_sources` (by app id), and the apps of `ws` whose
/// compile used a dependency only a floor implies (al-sema `Workspace::apps_using_implied_dependencies`, al-runner issue
/// 10087), into `Program::implied_compile_apps`: a test that reaches their objects carries
/// `application-floor-implies-dependencies` (al-vm `app_graph.rs`). The apps a stored compile carries stay.
/// `list_position`, per app of the program, is its place in the run's list when the program's order is not that list
/// (`al_ir::AppInfo::list_position`); `None`: the program's order is the list.
pub(super) fn apply(
    program: &mut Arc<al_ir::Program>,
    manifests: &[Manifest],
    list_position: Option<&[usize]>,
    opts: &super::RunOptions,
    ws: &al_sema::Workspace,
) {
    let program = Arc::make_mut(program);
    for (app, m) in program.apps.iter_mut().zip(manifests) {
        app.publisher = m.publisher.clone();
        app.version = m.version.clone();
        app.resources = m.resources.clone();
        app.include_source = m.include_source;
        app.target = (!m.target.is_empty()).then(|| m.target.clone());
        app.logo = m.logo.clone();
        app.description = m.description.clone();
        app.layout_files = m.layout_files.clone();
        (app.translations, app.package_data, app.package_data_files) = m.shipped_files();
        app.translation_files = m.translation_files.clone();
        app.translation_source = m.translation_source.clone();
        app.web_services = m.web_services.clone();
        app.implied_dependencies = m.implied_dependencies.clone();
        app.listed_dependencies = m.listed_dependencies.clone();
        app.links = m.links.clone();
    }
    for (i, app) in program.apps.iter_mut().enumerate() {
        app.list_position = list_position.and_then(|l| l.get(i)).copied().unwrap_or(0);
    }
    for (id, source) in &opts.layout_sources {
        if let Some(app) = program.apps.iter_mut().find(|a| a.id.eq_ignore_ascii_case(id)) {
            app.layout_source = Some(source.clone());
        }
    }
    program
        .implied_compile_apps
        .extend(ws.apps_using_implied_dependencies());
    program.implied_compile_apps.sort_unstable();
    program.implied_compile_apps.dedup();
}
