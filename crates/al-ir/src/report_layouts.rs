//! The rule for the layouts of a report with reportextensions: which layout it renders with by default ([`extended_layout`],
//! applied by al-sema `lower/report_properties.rs`), and what the run shares with the rows of Report Layout List (al-vm
//! `platform/reports.rs`).

/// The layout properties of a report or reportextension, read with `property` (name to the value as written), with their
/// kinds, in the order `rdlc`, `word`, `excel`.
pub fn layout_property_files(property: impl Fn(&str) -> Option<String>) -> Vec<(&'static str, String)> {
    [("RDLCLayout", "rdlc"), ("WordLayout", "word"), ("ExcelLayout", "excel")]
        .iter()
        .filter_map(|(name, kind)| Some((*kind, property(name)?)))
        .collect()
}

/// Whether the layout properties `files` ([`layout_property_files`] of a report and of all its reportextensions) name
/// different files. BC does not publish a report where two name the same one (cell "LT RLP Layout List Tests", file head), so
/// neither the run nor the layout list answers for it.
pub fn distinct_files(files: impl Iterator<Item = (&'static str, String)>) -> bool {
    let mut files: Vec<String> = files.map(|(_, f)| f.to_lowercase()).collect();
    let count = files.len();
    files.sort();
    files.dedup();
    files.len() == count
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

/// What [`preview_visible`] answers for one declaration.
#[derive(Debug, Clone, Copy, PartialEq, Eq, serde::Serialize, serde::Deserialize)]
pub struct PreviewVisible {
    pub visible: bool,
    /// `false`: measured only for `Report.Run` and `Report.RunModal`, not for a run on a report variable. That is a
    /// rendering layout, without a layout property, of an extension in another app than the report, except an Excel one on a
    /// report that declares no layout (corpus pull request 3053, codeunit 98354). In the report's app a variable run answers
    /// as the static one (assumption `report-extension-layout-properties`).
    pub by_variable: bool,
}

/// `Visible` of the Preview action on a request page that offers it (assumption
/// `report-extension-layout-properties`; the rule is [`preview_shown`]'s). `rendering` and
/// `ext_rendering` are the kinds in the rendering sections of the report and of its extensions, and `in_report_app` says
/// that every extension with such a section or a layout property is in the report's app. `None`: a declaration without
/// a cell.
pub fn preview_visible(
    own: &OwnLayouts,
    rendering: &[&str],
    extensions: &[&'static str],
    ext_rendering: &[&str],
    in_report_app: bool,
) -> Option<PreviewVisible> {
    // No cell has a layout property of an extension next to a rendering layout of an extension, of the same one or of
    // another, under any way to run.
    if !extensions.is_empty() && !ext_rendering.is_empty() {
        return None;
    }
    let without_property = extensions.is_empty() && !ext_rendering.is_empty();
    let declares_none = own.default_rendering.is_none()
        && own.default_layout.is_none()
        && own.properties.is_empty()
        && rendering.is_empty();
    let by_variable =
        !without_property || in_report_app || (declares_none && ext_rendering.iter().all(|k| *k == "excel"));
    let visible = preview_shown(own, rendering, extensions, ext_rendering, in_report_app)?;
    Some(PreviewVisible { visible, by_variable })
}

/// The value of [`preview_visible`]: Yes exactly when the default kind is RDLC (the `Type` of the
/// `DefaultRenderingLayout`, else `DefaultLayout`, else RDLC) and the report or an extension has an RDLC layout.
fn preview_shown(
    own: &OwnLayouts,
    rendering: &[&str],
    extensions: &[&'static str],
    ext_rendering: &[&str],
    in_report_app: bool,
) -> Option<bool> {
    let all: Vec<&str> = [own.properties, rendering, extensions, ext_rendering].concat();
    if let Some(default) = own.default_rendering {
        // Next to a Word or RDLC default rendering layout, the only cells with a layout of another kind are a layout
        // property of an extension in another app (corpus pull request 3053, codeunit 60703).
        let report_has_default_kind_only = own.properties.is_empty() && rendering.iter().all(|k| *k == default);
        let property_of_another_app = !in_report_app && !extensions.is_empty() && report_has_default_kind_only;
        let measured = default == "excel"
            || (matches!(default, "rdlc" | "word") && (property_of_another_app || all.iter().all(|k| *k == default)));
        return measured.then_some(default == "rdlc");
    }
    if own.rendering || !all.iter().all(|k| matches!(*k, "rdlc" | "word" | "excel")) {
        return None;
    }
    let rdlc_default = match own.default_layout {
        None | Some("rdlc") => true,
        Some("word" | "excel") => false,
        Some(_) => return None,
    };
    let measured = in_report_app
        || if extensions.is_empty() {
            cell_of_another_app_rendering(own, &all, ext_rendering)
        } else {
            cell_of_another_app_property(own, &all)
        };
    measured.then_some(rdlc_default && all.contains(&"rdlc"))
}

/// Whether the declaration is answered where an extension of another app than the report adds a layout property: it has
/// a cell (corpus pull request 3053, codeunit 60703), or every layout property of the report and of the extensions is of
/// one kind, which main answered before that matrix.
fn cell_of_another_app_property(own: &OwnLayouts, all: &[&str]) -> bool {
    let only = |kind| all.iter().all(|k| *k == kind);
    let one_kind = own.default_layout != Some("excel")
        && (only("word") || only("excel") || (only("rdlc") && own.default_layout != Some("word")));
    one_kind
        || matches!(
            (own.default_layout, own.properties),
            (None | Some("rdlc" | "word"), [] | ["rdlc", "word"])
                | (None | Some("rdlc"), ["rdlc"])
                | (None, ["word"] | ["excel"])
                | (Some("word"), ["word"])
                | (Some("excel"), ["excel"])
                | (None | Some("rdlc" | "word" | "excel"), ["rdlc" | "word", "excel"])
        )
}

/// Whether a cell has the declaration where an extension of another app than the report adds the rendering layouts
/// (corpus pull request 3053, codeunit 98354).
fn cell_of_another_app_rendering(own: &OwnLayouts, all: &[&str], ext_rendering: &[&str]) -> bool {
    let only = |kind| all.iter().all(|k| *k == kind);
    let added = |kind| ext_rendering.iter().all(|k| *k == kind);
    if own.default_layout == Some("excel") {
        return own.properties == ["excel"] && added("excel");
    }
    only("word")
        || only("excel")
        || match (own.default_layout, own.properties) {
            (None, ["rdlc"]) => added("rdlc"),
            (Some("rdlc"), ["rdlc"]) => added("rdlc") || added("word") || added("excel"),
            (Some("word"), ["word"]) | (None, []) => added("rdlc"),
            _ => false,
        }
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

    fn visible(own: &OwnLayouts, rendering: &[&str], ext: &[&'static str], ext_rendering: &[&str]) -> Option<bool> {
        preview_visible(own, rendering, ext, ext_rendering, ext_rendering.is_empty()).map(|p| p.visible)
    }

    /// The declarations of one app where the kind or the layout comes from two places (BC 28.5, pull request 12486).
    #[test]
    fn preview_in_one_app_is_the_rdlc_default_with_an_rdlc_layout() {
        let declared = |default_layout, properties| OwnLayouts {
            default_layout,
            properties,
            ..Default::default()
        };
        let in_app = |own: &OwnLayouts, ext: &[&'static str], ext_rendering: &[&str]| {
            preview_visible(own, &[], ext, ext_rendering, true).map(|p| (p.visible, p.by_variable))
        };
        let (yes, no) = (Some((true, true)), Some((false, true)));
        let none = declared(None, &[]);
        let rdlc = declared(Some("rdlc"), &[]);
        let word = declared(Some("word"), &[]);
        for kind in ["word", "excel"] {
            assert_eq!(in_app(&rdlc, &[], &[kind]), no);
            assert_eq!(in_app(&word, &[], &[kind]), no);
        }
        assert_eq!(in_app(&rdlc, &[], &["rdlc"]), yes);
        assert_eq!(in_app(&word, &[], &["rdlc"]), no);
        assert_eq!(in_app(&none, &[], &["rdlc", "word"]), yes);
        assert_eq!(in_app(&declared(None, &["word"]), &[], &["rdlc"]), yes);
        assert_eq!(in_app(&declared(Some("rdlc"), &["word"]), &[], &["rdlc"]), yes);
        assert_eq!(in_app(&rdlc, &[], &[]), no);
        assert_eq!(in_app(&word, &[], &[]), no);
        assert_eq!(in_app(&rdlc, &["rdlc"], &[]), yes);
        for property in ["word", "excel"] {
            assert_eq!(in_app(&rdlc, &[property], &[]), no);
            assert_eq!(in_app(&word, &[property], &[]), no);
        }
        // No cell.
        assert_eq!(in_app(&none, &[], &["custom"]), None);
        assert_eq!(in_app(&none, &["rdlc"], &["rdlc"]), None);
    }

    #[test]
    fn preview_shows_for_an_rdlc_default_layout() {
        let rdlc: &[&'static str] = &["rdlc"];
        let none = OwnLayouts::default();
        let own = OwnLayouts {
            properties: rdlc,
            ..Default::default()
        };
        let excel = OwnLayouts {
            default_rendering: Some("excel"),
            rendering: true,
            ..Default::default()
        };
        assert_eq!(visible(&none, &[], rdlc, &[]), Some(true));
        assert_eq!(visible(&own, &[], &[], &[]), Some(true));
        assert_eq!(visible(&none, &[], &[], &[]), Some(false));
        assert_eq!(visible(&none, &[], &["word"], &[]), Some(false));
        assert_eq!(visible(&none, &[], &[], &["excel"]), Some(false));
        assert_eq!(visible(&excel, &["excel"], rdlc, &[]), Some(false));
        assert_eq!(visible(&own, &[], &["word"], &[]), Some(true));
    }

    /// The part 3 reports of corpus pull request 3053, codeunit 98354: a rendering layout of an extension that gives no
    /// layout property (R0, M1, M2, M3, X1).
    #[test]
    fn preview_with_a_rendering_layout_of_an_extension_without_a_property() {
        let declared = |default_layout, properties| OwnLayouts {
            default_layout,
            properties,
            ..Default::default()
        };
        let none = OwnLayouts::default();
        let rdlc = declared(Some("rdlc"), &["rdlc"]);
        let word = declared(Some("word"), &["word"]);
        let excel = declared(Some("excel"), &["excel"]);
        let of = |own: &OwnLayouts, kinds: &[&str], in_app| preview_visible(own, &[], &[], kinds, in_app);
        // In the report's app a run on a report variable answers as the static one.
        assert_eq!(
            of(&none, &["rdlc"], true).map(|p| (p.visible, p.by_variable)),
            Some((true, true))
        );
        let by_variable = |own: &OwnLayouts, kinds: &[&str]| of(own, kinds, false).map(|p| p.by_variable);
        // Of another app, codeunit 98354 opens only the Excel one on a report without a layout from a report variable.
        assert_eq!(by_variable(&none, &["excel"]), Some(true));
        assert_eq!(by_variable(&none, &["rdlc"]), Some(false));
        assert_eq!(by_variable(&none, &["word"]), Some(false));
        assert_eq!(by_variable(&rdlc, &["word"]), Some(false));
        assert_eq!(by_variable(&excel, &["excel"]), Some(false));
        assert_eq!(by_variable(&rdlc, &[]), Some(true));
        let bare = |own: &OwnLayouts, kinds: &[&str]| visible(own, &[], &[], kinds);
        assert_eq!(bare(&none, &["rdlc"]), Some(true));
        assert_eq!(bare(&rdlc, &["word"]), Some(true));
        assert_eq!(bare(&rdlc, &["excel"]), Some(true));
        assert_eq!(bare(&word, &["rdlc"]), Some(false));
        assert_eq!(bare(&excel, &["excel"]), Some(false));
        assert_eq!(bare(&excel, &[]), Some(false));
        // No cell.
        assert_eq!(bare(&excel, &["rdlc"]), None);
        assert_eq!(bare(&declared(None, &["word"]), &["rdlc"]), None);
        assert_eq!(bare(&rdlc, &["word", "excel"]), None);
        assert_eq!(bare(&none, &["custom"]), None);
        // A layout property of an extension next to a rendering layout of an extension.
        for (property, rendering) in [("rdlc", "rdlc"), ("word", "word"), ("rdlc", "word")] {
            assert_eq!(visible(&none, &[], &[property], &[rendering]), None);
        }
    }

    #[test]
    fn preview_with_a_layout_property_of_another_app_needs_a_cell_or_one_kind() {
        let other_app = |own: &OwnLayouts, rendering: &[&str], ext: &[&'static str]| {
            preview_visible(own, rendering, ext, &[], false).map(|p| p.visible)
        };
        for (default, yes) in [("rdlc", true), ("word", false)] {
            let own = OwnLayouts {
                default_rendering: Some(default),
                rendering: true,
                ..Default::default()
            };
            for ext in ["rdlc", "word", "excel"] {
                assert_eq!(other_app(&own, &[default], &[ext]), Some(yes));
            }
            // A layout of another kind in the report's own rendering section has no cell.
            assert_eq!(other_app(&own, &[default, "excel"], &["word"]), None);
        }
        let declared = |default_layout, properties| OwnLayouts {
            default_layout,
            properties,
            ..Default::default()
        };
        assert_eq!(other_app(&declared(Some("word"), &["rdlc"]), &[], &["excel"]), None);
        assert_eq!(other_app(&declared(Some("rdlc"), &["word"]), &[], &["rdlc"]), None);
        assert_eq!(
            other_app(&declared(Some("word"), &["rdlc", "word"]), &[], &["rdlc"]),
            Some(false)
        );
    }

    #[test]
    fn two_layout_properties_name_one_file_in_any_case() {
        let distinct = |files: &[&'static str]| distinct_files(files.iter().map(|f| ("rdlc", f.to_string())));
        assert!(distinct(&[]));
        assert!(distinct(&["'a.rdlc'", "'b.rdlc'"]));
        assert!(!distinct(&["'a.rdlc'", "'b.rdlc'", "'A.rdlc'"]));
    }
}
