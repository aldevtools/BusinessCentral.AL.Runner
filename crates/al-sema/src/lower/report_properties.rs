//! The layout properties of a report and of its reportextensions that the report takes (`reports::ext_layouts_served`) and the
//! assumptions they run through (al-runner issues 10990 and 10994). Called by `assemble::build_shared` for each report.

use crate::workspace::Workspace;
use al_builtins::assumptions::Assumption;
use al_syntax::ast;

/// Applies the layout properties of the extensions of report `oi` (object `obj`, layout `l`) that `usable` admits. `changing` are
/// its reportextensions that change a run. Returns whether the report takes the properties, and the assumptions the report's
/// run rests on.
pub(super) fn apply(
    ws: &Workspace,
    oi: usize,
    obj: &ast::Object,
    l: &mut crate::reports::Layout,
    changing: &[usize],
    usable: &dyn Fn(usize) -> bool,
) -> (bool, Vec<Assumption>) {
    let extensions: Vec<usize> = ws.extensions_of(oi).iter().copied().filter(|&e| usable(e)).collect();
    // The layout properties of the extensions, one entry per extension that has any (also one that changes nothing else).
    let with_properties: Vec<(usize, Vec<&'static str>)> = extensions
        .iter()
        .map(|&e| (e, crate::reports::extension_layout_properties(&ws.object_ast(e))))
        .filter(|(_, k)| !k.is_empty())
        .collect();
    // Every cell has a trigger in each extension with a layout property. One without (main ignores its properties) keeps
    // main's answer: a test that passes on main with it is not flagged.
    let all_change_a_run = with_properties.iter().all(|(e, _)| changing.contains(e));
    let kinds: Vec<Vec<&'static str>> = with_properties.into_iter().map(|(_, k)| k).collect();
    let served = all_change_a_run && crate::reports::ext_layouts_served(l, &kinds);
    let mut assumes = Vec::new();
    if served {
        assumes.push(Assumption::ReportExtensionLayoutProperties);
        if kinds.iter().any(|k| k == &["rdlc"]) && l.layout_properties.is_empty() {
            // The extension gives a report that had none the layout of a report with only an RDLCLayout property.
            l.layout_properties = vec!["rdlc".to_string()];
            l.default_layout = al_ir::ReportLayout::Other;
            l.default_layout_kind = "rdlc".to_string();
        }
    }
    // `EnableExternalImages` on the report or on one of its extensions: served as inert, no corpus pin for every shape.
    let has_images_property = |o: &ast::Object| {
        o.properties()
            .any(|p| p.name().eq_ignore_ascii_case("EnableExternalImages"))
    };
    if has_images_property(obj) || extensions.iter().any(|&e| has_images_property(&ws.object_ast(e))) {
        assumes.push(Assumption::ReportEnableExternalImagesInert);
    }
    (served, assumes)
}
