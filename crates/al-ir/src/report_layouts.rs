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

#[cfg(test)]
mod tests {
    use super::*;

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
