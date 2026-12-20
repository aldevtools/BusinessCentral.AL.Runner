//! The layout properties of a report and of its reportextensions that the report takes (`reports::ext_layouts_served`) and the
//! assumptions they run through (al-runner issues 10990 and 10994). Called by `assemble::build_shared` for each report.

use crate::workspace::Workspace;
use al_builtins::assumptions::Assumption;
use al_syntax::ast;

/// Applies the layout properties of the extensions of report `report` (index, object, layout) that `usable` admits, and adds the
/// layouts of the extensions that change a run (`changing`, with their `ext_layouts`). Returns the assumptions the report's run
/// rests on.
pub(super) fn apply(
    ws: &Workspace,
    report: (usize, &ast::Object, &mut crate::reports::Layout),
    changing: &[usize],
    ext_layouts: &mut [Option<crate::reports::ExtLayout>],
    usable: &dyn Fn(usize) -> bool,
) -> Vec<Assumption> {
    let (oi, obj, l) = report;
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
    add_extension_layouts(ws, l, changing, ext_layouts, served);
    assumes
}

/// The layouts a reportextension adds refuse a run that renders output, as the report's own do; its layout properties
/// refuse it too unless the report takes them (`served`).
fn add_extension_layouts(
    ws: &Workspace,
    l: &mut crate::reports::Layout,
    changing: &[usize],
    ext_layouts: &mut [Option<crate::reports::ExtLayout>],
    served: bool,
) {
    for &e in changing {
        if let Some(el) = ext_layouts[e].as_mut() {
            if !served {
                for kind in &el.layout_properties {
                    el.reasons
                        .push(format!("reportextension property {kind}layout is not supported yet"));
                }
            }
            l.extension_layouts.extend(el.layouts.iter().cloned());
            l.output.extend(
                el.output
                    .iter()
                    .map(|w| format!("reportextension \"{}\": {w}", ws.objects[e].name)),
            );
        }
    }
}
