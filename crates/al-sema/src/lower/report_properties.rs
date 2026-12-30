//! Applies the layout properties of a report's reportextensions to the report (the rule: `al_ir::report_layouts::extended_layout`)
//! and names the assumptions they run through (al-runner issues 10990, 10994 and 12412). Called by `assemble::build_shared` for
//! each report.

use crate::reports::{ExtLayout, Layout, object_property, rendering_layouts};
use crate::workspace::Workspace;
use al_builtins::assumptions::Assumption;
use al_ir::ReportLayout;
use al_ir::report_layouts::{
    ExtendedLayout, ExtensionProperties, OwnLayouts, distinct_files, extended_layout, layout_property_files,
    preview_visible,
};
use al_syntax::ast;

/// The kinds of the layout properties, in the order `ir::Report::layout_properties` has them.
const KINDS: [&str; 3] = ["rdlc", "word", "excel"];

/// Applies the layout properties of the extensions of report `report` (index, object, layout) that `usable` admits, and adds the
/// layouts of the extensions that change a run (`changing`, with their `ext_layouts`). Returns the assumptions the report's run
/// rests on.
pub(super) fn apply(
    ws: &Workspace,
    report: (usize, &ast::Object, &mut Layout),
    changing: &[usize],
    ext_layouts: &mut [Option<ExtLayout>],
    usable: &dyn Fn(usize) -> bool,
) -> Vec<Assumption> {
    let (oi, obj, l) = report;
    let mut files = Vec::new();
    let mut rendering: Vec<String> = Vec::new();
    let mut changes_a_run = false;
    let mut rendering_in_report_app = true;
    let (mut same_app_properties, mut other_app_properties) = (Vec::new(), Vec::new());
    let mut extensions = 0;
    for &e in ws.extensions_of(oi).iter().filter(|&&e| usable(e)) {
        extensions += 1;
        let ext = ws.object_ast(e);
        let other_app = ws.objects[e].app != ws.objects[oi].app;
        let own = layout_property_files(|n| object_property(&ext, n));
        changes_a_run |= !own.is_empty() && changing.contains(&e);
        let of_app = if other_app {
            &mut other_app_properties
        } else {
            &mut same_app_properties
        };
        of_app.extend(own.iter().map(|(kind, _)| *kind));
        files.extend(own);
        // A layout of an extension's rendering section counts like a property, next to an extension with one.
        let added = rendering_layouts(&ext);
        rendering_in_report_app &= added.is_empty() || !other_app;
        rendering.extend(added.into_iter().map(|(_, kind, ..)| kind));
    }
    let own = layout_property_files(|n| object_property(obj, n));
    let served = !files.is_empty() && distinct_files(own.iter().chain(&files).cloned());
    let mut assumes = Vec::new();
    add_extension_layouts(ws, l, changing, ext_layouts, served);
    l.preview_hidden = l.default_layout == ReportLayout::None
        && !l.layout_file_missing
        && !l.output.iter().any(|why| why.contains("(a layout)"))
        && !changes_a_run;
    let ext_properties: Vec<&'static str> = files.iter().map(|(kind, _)| *kind).collect();
    let default_layout = object_property(obj, "DefaultLayout").map(|v| v.to_ascii_lowercase());
    let properties: Vec<&'static str> = KINDS
        .into_iter()
        .filter(|k| l.layout_properties.iter().any(|p| p == k))
        .collect();
    let declared = declared_layouts(obj, l, default_layout.as_deref(), &properties);
    // `DefaultLayout` without a file next to rendering layouts of another app's extension: no cell of Preview.
    if !l.processing_only && (!l.layout_file_missing || rendering_in_report_app) && (files.is_empty() || served) {
        let own_rendering: Vec<&str> = l.rendering.iter().map(|(_, kind, ..)| kind.as_str()).collect();
        let ext_rendering: Vec<&str> = rendering.iter().map(String::as_str).collect();
        l.preview_visible = preview_visible(
            &declared,
            &own_rendering,
            ExtensionProperties {
                extensions,
                same_app: &same_app_properties,
                other_app: &other_app_properties,
            },
            &ext_rendering,
            rendering_in_report_app,
        );
    }
    if served {
        let of_rendering = rendering
            .iter()
            .filter_map(|kind| KINDS.into_iter().find(|k| k == kind));
        let kinds: Vec<&'static str> = ext_properties.into_iter().chain(of_rendering).collect();
        // The extended layout is read before `take_layouts` changes what `declared` borrows from the report.
        let extended = extended_layout(&declared, &kinds);
        if take_layouts(l, extended, &properties, changes_a_run) || changes_a_run {
            assumes.push(Assumption::ReportExtensionLayoutProperties);
        }
    }
    // `EnableExternalImages` (a report property only: the compiler refuses it on a reportextension, AL0124): served as inert.
    if object_property(obj, "EnableExternalImages").is_some() {
        assumes.push(Assumption::ReportEnableExternalImagesInert);
    }
    assumes
}

/// The layouts report `obj` declares itself. The kind of the default rendering layout is copied out of `l`.
fn declared_layouts<'a>(
    obj: &ast::Object,
    l: &Layout,
    default_layout: Option<&'a str>,
    properties: &'a [&'static str],
) -> OwnLayouts<'a> {
    OwnLayouts {
        default_rendering: l.default_rendering.is_some().then(|| {
            KINDS
                .into_iter()
                .find(|k| *k == l.default_layout_kind)
                .unwrap_or_default()
        }),
        default_layout,
        rendering: obj.sections().any(|s| {
            ["rendering", "rdlclayout", "wordlayout", "excellayout"]
                .iter()
                .any(|n| s.name().eq_ignore_ascii_case(n))
        }),
        properties,
    }
}

/// Gives the report the default layout `extended` it has with the layouts of its reportextensions. Returns whether that
/// changed what it declares alone. A processing-only report renders nothing: it stays as it is.
fn take_layouts(
    l: &mut Layout,
    extended: Option<ExtendedLayout>,
    properties: &[&'static str],
    changes_a_run: bool,
) -> bool {
    if l.processing_only {
        return false;
    }
    let before = (l.default_layout, l.default_layout_kind.clone(), l.layout_file_missing);
    match extended {
        // No cell has such a declaration. A run that renders is refused (an empty kind), one that does not goes on. Without an
        // extension that changes a run the report keeps the answer it has alone.
        None if changes_a_run => l.default_layout_kind.clear(),
        None => {}
        Some(_) if l.default_rendering.is_some() => {}
        Some(ExtendedLayout { kind, present: true }) => {
            l.default_layout_kind = kind.to_string();
            if !properties.contains(&kind) {
                l.default_layout = ReportLayout::Other;
                l.layout_file_missing = false;
                l.layout_properties = KINDS
                    .into_iter()
                    .filter(|k| *k == kind || properties.contains(k))
                    .map(str::to_string)
                    .collect();
            }
        }
        // Layouts of other kinds only: the report has none (al-vm `reports.rs`, `no_valid_layout`).
        Some(ExtendedLayout { present: false, .. }) => {
            l.default_layout = ReportLayout::None;
            l.default_layout_kind.clear();
            l.layout_file_missing = false;
            l.layout_properties.clear();
            l.output.retain(|why| !why.contains("(a layout)"));
        }
    }
    before != (l.default_layout, l.default_layout_kind.clone(), l.layout_file_missing)
}

/// The layouts a reportextension adds refuse a run that renders output, as the report's own do; its layout properties
/// refuse it too unless the report takes them (`served`).
fn add_extension_layouts(
    ws: &Workspace,
    l: &mut Layout,
    changing: &[usize],
    ext_layouts: &mut [Option<ExtLayout>],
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
