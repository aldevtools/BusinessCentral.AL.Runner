//! What a run takes from the manifests, the package readers and the caller's assumptions into the compiled program.

use super::Manifest;
use std::sync::Arc;

/// Sets the manifest facts (publisher, version, resources, layout files, ...) on `program`'s apps, `manifests[i]` on app `i`,
/// the reader of the layout files of each app in `opts.layout_sources` (by app id), and `opts.assumes`, the assumptions
/// the caller's assembly of the apps rests on, on the program (al-runner issue 10028).
pub(super) fn apply(program: &mut Arc<al_ir::Program>, manifests: &[Manifest], opts: &super::RunOptions) {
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
    }
    for (id, source) in &opts.layout_sources {
        if let Some(app) = program.apps.iter_mut().find(|a| a.id.eq_ignore_ascii_case(id)) {
            app.layout_source = Some(source.clone());
        }
    }
    for &a in &opts.assumes {
        if !program.assumes.contains(&a) {
            program.assumes.push(a);
        }
    }
}
