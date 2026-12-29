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
    // Every extension of the report, also one without a layout property or one that changes nothing else.
    let facts: Vec<(usize, al_ir::report_layouts::LayoutExtension)> = extensions
        .iter()
        .map(|&e| {
            let ext = ws.object_ast(e);
            let facts = al_ir::report_layouts::LayoutExtension {
                same_app: ws.objects[e].app == ws.objects[oi].app,
                rendering: ext.sections().any(|s| s.name().eq_ignore_ascii_case("rendering")),
                files: al_ir::report_layouts::layout_property_files(|n| crate::reports::object_property(&ext, n)),
            };
            (e, facts)
        })
        .collect();
    // Every run cell has a trigger in each extension. One without (main ignores its properties) keeps main's answer: a
    // test that passes on main with it is not flagged.
    let all_change_a_run = facts.iter().all(|(e, _)| changing.contains(e));
    let facts: Vec<_> = facts.into_iter().map(|(_, f)| f).collect();
    let kinds: Vec<Vec<&'static str>> = facts
        .iter()
        .map(|f| f.files.iter().map(|(k, _)| *k).collect())
        .collect();
    let served = all_change_a_run
        && al_ir::report_layouts::extension_layouts_measured(|n| crate::reports::object_property(obj, n), &facts)
        && crate::reports::ext_layouts_served(l, &kinds);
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
    // `EnableExternalImages` (a report property only: the compiler refuses it on a reportextension, AL0124): served as inert.
    if crate::reports::object_property(obj, "EnableExternalImages").is_some() {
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
