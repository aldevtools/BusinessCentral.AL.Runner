//! What the readers of a report's layout properties share: the run (al-sema `lower/report_properties.rs`) and the rows of
//! Report Layout List (al-vm `platform/reports.rs`) require the same facts of a report and of its reportextensions.

/// The layout properties of a report or reportextension, read with `property` (name to the value as written), with their
/// kinds, in the order `rdlc`, `word`, `excel`.
pub fn layout_property_files(property: impl Fn(&str) -> Option<String>) -> Vec<(&'static str, String)> {
    [("RDLCLayout", "rdlc"), ("WordLayout", "word"), ("ExcelLayout", "excel")]
        .iter()
        .filter_map(|(name, kind)| Some((*kind, property(name)?)))
        .collect()
}

/// One reportextension of a report, as the readers of its layout properties see it.
pub struct LayoutExtension {
    /// It is declared by the app of its report.
    pub same_app: bool,
    /// It has a `rendering` section of its own.
    pub rendering: bool,
    /// [`layout_property_files`] of the extension.
    pub files: Vec<(&'static str, String)>,
}

/// The facts every measured shape of a report with extension layout properties has: what the run (`ext_layouts_served`) and
/// the rows of Report Layout List (al-vm `layout_list_rows`) both require, `report` reading the report's own properties and
/// `extensions` holding every reportextension of it. The report has `UseRequestPage = false`, no `ProcessingOnly`, no
/// `DefaultLayout` and at most one layout property; every extension is of the report's app, has a layout property and has no
/// `rendering` section; no two properties name the same file (BC does not publish that: cell "LT RLP Layout List Tests", file
/// head).
pub fn extension_layouts_measured(report: impl Fn(&str) -> Option<String>, extensions: &[LayoutExtension]) -> bool {
    let own = layout_property_files(&report);
    let mut files: Vec<String> = own.iter().map(|(_, f)| f.to_lowercase()).collect();
    files.extend(extensions.iter().flat_map(|e| &e.files).map(|(_, f)| f.to_lowercase()));
    let count = files.len();
    files.sort();
    files.dedup();
    report("UseRequestPage").is_some_and(|v| v.eq_ignore_ascii_case("false"))
        && report("ProcessingOnly").is_none()
        && report("DefaultLayout").is_none()
        && own.len() <= 1
        && !extensions.is_empty()
        && extensions
            .iter()
            .all(|e| e.same_app && !e.rendering && !e.files.is_empty())
        && files.len() == count
}

/// The layouts a report declares itself, as [`extended_layout`] reads them.
#[derive(Default)]
pub struct OwnLayouts<'a> {
    /// The `Type`, lower-case, of the rendering layout that `DefaultRenderingLayout` names; empty when it names none.
    pub default_rendering: Option<&'a str>,
    /// The `DefaultLayout` property, lower-case.
    pub default_layout: Option<&'a str>,
    /// It has a `rendering` section.
    pub rendering: bool,
    /// The kinds of its layout properties ([`layout_property_files`]).
    pub properties: &'a [&'static str],
}

/// The layout a report with reportextensions renders with by default.
#[derive(Debug, PartialEq, Eq)]
pub struct ExtendedLayout {
    /// `rdlc`, `word` or `excel`.
    pub kind: &'static str,
    /// The report or a layout property of an extension has a layout of that kind. Without one the report has no valid
    /// layout, whatever layouts of other kinds there are.
    pub present: bool,
}

/// The default layout of a report whose extensions have the layout properties `extensions` (the kinds of all of them; neither
/// their number nor the extension they belong to matters). The kind comes from the report alone: its `DefaultRenderingLayout`,
/// else its `DefaultLayout`, else RDLC. `None` for a declaration that no cell has: a rendering section without a default,
/// `DefaultLayout` other than RDLC and Word, a custom layout as default.
pub fn extended_layout(own: &OwnLayouts, extensions: &[&'static str]) -> Option<ExtendedLayout> {
    if let Some(kind) = own.default_rendering {
        let kind = ["rdlc", "word", "excel"].into_iter().find(|k| *k == kind)?;
        return Some(ExtendedLayout { kind, present: true });
    }
    if own.rendering {
        return None;
    }
    let kind = match own.default_layout {
        None | Some("rdlc") => "rdlc",
        Some("word") => "word",
        Some(_) => return None,
    };
    let present = own.properties.contains(&kind) || extensions.contains(&kind);
    Some(ExtendedLayout { kind, present })
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The shapes of the BC 28.5 matrix of issue 12412, by the names of its reports: `<base>x<extension kinds>`.
    #[test]
    fn the_report_names_the_kind_and_any_layout_property_gives_the_layout() {
        let layout = |own: OwnLayouts, ext: &[&'static str]| extended_layout(&own, ext).map(|l| (l.kind, l.present));
        let properties = |properties| OwnLayouts {
            properties,
            ..Default::default()
        };
        let rendering = |kind| OwnLayouts {
            default_rendering: Some(kind),
            rendering: true,
            ..Default::default()
        };
        let default = |kind, properties| OwnLayouts {
            default_layout: Some(kind),
            properties,
            ..Default::default()
        };
        // NxRW, NxWE, RxW, WxR, WxW, ExRW.
        assert_eq!(layout(properties(&[]), &["rdlc", "word"]), Some(("rdlc", true)));
        assert_eq!(layout(properties(&[]), &["word", "excel"]), Some(("rdlc", false)));
        assert_eq!(layout(properties(&["rdlc"]), &["word"]), Some(("rdlc", true)));
        assert_eq!(layout(properties(&["word"]), &["rdlc"]), Some(("rdlc", true)));
        assert_eq!(layout(properties(&["word"]), &["word"]), Some(("rdlc", false)));
        assert_eq!(layout(properties(&["excel"]), &["rdlc", "word"]), Some(("rdlc", true)));
        // SRxRW, SWxRW, SExRW.
        assert_eq!(layout(rendering("rdlc"), &["rdlc", "word"]), Some(("rdlc", true)));
        assert_eq!(layout(rendering("word"), &["rdlc", "word"]), Some(("word", true)));
        assert_eq!(layout(rendering("excel"), &["rdlc", "word"]), Some(("excel", true)));
        // DWxR, DRxRW, DNxR.
        assert_eq!(
            layout(default("word", &["rdlc", "word"]), &["rdlc"]),
            Some(("word", true))
        );
        assert_eq!(
            layout(default("rdlc", &["rdlc"]), &["rdlc", "word"]),
            Some(("rdlc", true))
        );
        assert_eq!(layout(default("rdlc", &[]), &["rdlc"]), Some(("rdlc", true)));
        // No cell.
        assert_eq!(layout(rendering("custom"), &["rdlc"]), None);
        assert_eq!(layout(rendering(""), &["rdlc"]), None);
        assert_eq!(layout(default("excel", &["excel"]), &["rdlc"]), None);
        let no_default = OwnLayouts {
            rendering: true,
            ..Default::default()
        };
        assert_eq!(layout(no_default, &["rdlc"]), None);
    }

    #[test]
    fn extension_layouts_are_measured_only_with_every_fact_of_the_cells() {
        let base = [("UseRequestPage", "false"), ("RDLCLayout", "'a.rdlc'")];
        let read = |props: &'static [(&str, &str)]| {
            move |n: &str| props.iter().find(|(name, _)| *name == n).map(|(_, v)| v.to_string())
        };
        let ext = |file: &str| LayoutExtension {
            same_app: true,
            rendering: false,
            files: vec![("rdlc", file.to_string())],
        };
        let measured = |exts: &[LayoutExtension]| {
            extension_layouts_measured(
                |n| base.iter().find(|(name, _)| *name == n).map(|(_, v)| v.to_string()),
                exts,
            )
        };
        assert!(measured(&[ext("'b.rdlc'")]));
        assert!(measured(&[ext("'b.rdlc'"), ext("'c.rdlc'")]));
        assert!(!measured(&[]));
        assert!(!measured(&[LayoutExtension {
            same_app: false,
            ..ext("'b.rdlc'")
        }]));
        assert!(!measured(&[LayoutExtension {
            rendering: true,
            ..ext("'b.rdlc'")
        }]));
        // An extension without a layout property, next to one with.
        assert!(!measured(&[
            ext("'b.rdlc'"),
            LayoutExtension {
                files: Vec::new(),
                ..ext("")
            }
        ]));
        // Two properties that name one file.
        assert!(!measured(&[ext("'A.rdlc'")]));
        assert!(!measured(&[ext("'b.rdlc'"), ext("'b.rdlc'")]));
        let other_bases: [&'static [(&str, &str)]; 4] = [
            &[],
            &[("UseRequestPage", "false"), ("ProcessingOnly", "true")],
            &[("UseRequestPage", "false"), ("DefaultLayout", "RDLC")],
            &[
                ("UseRequestPage", "false"),
                ("RDLCLayout", "'a'"),
                ("WordLayout", "'w'"),
            ],
        ];
        for other in other_bases {
            assert!(
                !extension_layouts_measured(read(other), &[ext("'b.rdlc'")]),
                "{other:?}"
            );
        }
    }
}
