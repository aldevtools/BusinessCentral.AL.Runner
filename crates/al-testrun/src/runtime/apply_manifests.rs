//! What a run takes from the manifests, the package readers and the caller's assumptions into the compiled program.

use super::Manifest;
use std::sync::Arc;

/// Sets the manifest facts (publisher, version, resources, layout files, ...) on `program`'s apps, `manifests[i]` on app `i`,
/// the reader of the layout files of each app in `opts.layout_sources` (by app id), and, when `implied_used` (the compile
/// used a dependency only a floor implies, al-sema `Workspace::implied_dependencies_used`), the assumption
/// `application-floor-implies-dependencies` on the program (al-runner issue 10028): every test of it carries the id.
pub(super) fn apply(
    program: &mut Arc<al_ir::Program>,
    manifests: &[Manifest],
    opts: &super::RunOptions,
    implied_used: bool,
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
    }
    for (id, source) in &opts.layout_sources {
        if let Some(app) = program.apps.iter_mut().find(|a| a.id.eq_ignore_ascii_case(id)) {
            app.layout_source = Some(source.clone());
        }
    }
    let implied = al_builtins::assumptions::Assumption::ApplicationFloorImpliesDependencies;
    if implied_used && !program.assumes.contains(&implied) {
        program.assumes.push(implied);
    }
}
