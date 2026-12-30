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

/// The kinds of the layout properties of a report's extensions, by the app of the extension.
#[derive(Debug, Clone, Copy, Default)]
pub struct ExtensionProperties<'a> {
    /// The reportextensions of the report, of every app, with a layout property or without.
    pub extensions: usize,
    /// Of extensions in the report's app.
    pub same_app: &'a [&'static str],
    /// Of extensions in another app.
    pub other_app: &'a [&'static str],
}

/// `Visible` of the Preview action on a request page that offers it (assumption
/// `report-extension-layout-properties`; the rule is [`preview_shown`]'s). `rendering` and
/// `ext_rendering` are the kinds in the rendering sections of the report and of its extensions, and
/// `rendering_in_report_app` says that every extension with such a section is in the report's app. `None`: a declaration
/// without a cell.
pub fn preview_visible(
    own: &OwnLayouts,
    rendering: &[&str],
    extensions: ExtensionProperties,
    ext_rendering: &[&str],
    rendering_in_report_app: bool,
) -> Option<PreviewVisible> {
    let has_property = !extensions.same_app.is_empty() || !extensions.other_app.is_empty();
    // No cell has a layout property of an extension next to a rendering layout of an extension, of the same one or of
    // another, under any way to run.
    if has_property && !ext_rendering.is_empty() {
        return None;
    }
    let without_property = !has_property && !ext_rendering.is_empty();
    let declares_none = own.default_rendering.is_none()
        && own.default_layout.is_none()
        && own.properties.is_empty()
        && rendering.is_empty();
    let by_variable =
        !without_property || rendering_in_report_app || (declares_none && ext_rendering.iter().all(|k| *k == "excel"));
    let visible = preview_shown(own, rendering, extensions, ext_rendering, rendering_in_report_app)?;
    Some(PreviewVisible { visible, by_variable })
}

/// The value of [`preview_visible`]: Yes exactly when the default kind is RDLC (the `Type` of the
/// `DefaultRenderingLayout`, else `DefaultLayout`, else RDLC) and the report or an extension has an RDLC layout.
fn preview_shown(
    own: &OwnLayouts,
    rendering: &[&str],
    ExtensionProperties {
        extensions,
        same_app,
        other_app,
    }: ExtensionProperties,
    ext_rendering: &[&str],
    rendering_in_report_app: bool,
) -> Option<bool> {
    let all: Vec<&str> = [own.properties, rendering, same_app, other_app, ext_rendering].concat();
    let in_report_app = rendering_in_report_app && other_app.is_empty();
    // What the cells of another app's property have: the report has one reportextension, of another app, with one layout
    // property. More extensions or apps are not measured.
    let cell_property = match other_app {
        [kind] if extensions == 1 => Some(*kind),
        _ => None,
    };
    if let Some(default) = own.default_rendering {
        // Next to a Word or RDLC default rendering layout, the only cells with a layout of another kind are a layout
        // property of an extension in another app (corpus pull request 3053, codeunit 60703).
        let report_has_default_kind_only = own.properties.is_empty() && rendering.iter().all(|k| *k == default);
        let property_of_another_app = cell_property.is_some() && report_has_default_kind_only;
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
        || if same_app.is_empty() && other_app.is_empty() {
            cell_of_another_app_rendering(own, &all, ext_rendering)
        } else if one_kind_as_main_answered(own, &all) {
            true
        } else {
            return cell_property.and_then(|kind| cell_of_another_app_property(own, kind));
        };
    measured.then_some(rdlc_default && all.contains(&"rdlc"))
}

/// Every layout property of the report and of the extensions is of one kind: main answered this before the cells of
/// [`OTHER_APP_PROPERTY_CELLS`], whatever the number of extensions and apps.
fn one_kind_as_main_answered(own: &OwnLayouts, all: &[&str]) -> bool {
    let only = |kind| all.iter().all(|k| *k == kind);
    own.default_layout != Some("excel")
        && (only("word") || only("excel") || (only("rdlc") && own.default_layout != Some("word")))
}

/// The cells of corpus pull request 3053, codeunit 60703, for a report without a rendering default: its `DefaultLayout`,
/// its own layout properties, and `Visible` where the one reportextension of another app adds an RDLC, a Word or an
/// Excel layout property, in this order.
const OTHER_APP_PROPERTY_CELLS: &[(Option<&str>, &[&str], &str)] = &[
    (None, &[], "YNN"),
    (Some("rdlc"), &[], "YNN"),
    (Some("word"), &[], "NNN"),
    (None, &["rdlc"], "YYY"),
    (Some("rdlc"), &["rdlc"], "YYY"),
    (Some("word"), &["word"], "NNN"),
    (Some("excel"), &["excel"], "NNN"),
    (None, &["word"], "YNN"),
    (None, &["excel"], "YNN"),
    (None, &["rdlc", "word"], "YYY"),
    (Some("rdlc"), &["rdlc", "word"], "YYY"),
    (Some("word"), &["rdlc", "word"], "NNN"),
    (None, &["rdlc", "excel"], "YYY"),
    (Some("rdlc"), &["rdlc", "excel"], "YYY"),
    (Some("word"), &["rdlc", "excel"], "NNN"),
    (Some("excel"), &["rdlc", "excel"], "NNN"),
    (None, &["word", "excel"], "YNN"),
    (Some("rdlc"), &["word", "excel"], "YNN"),
    (Some("word"), &["word", "excel"], "NNN"),
    (Some("excel"), &["word", "excel"], "NNN"),
];

/// `Visible` of the cell of [`OTHER_APP_PROPERTY_CELLS`] where the other app adds `added`. `None`: no cell.
fn cell_of_another_app_property(own: &OwnLayouts, added: &str) -> Option<bool> {
    let column = ["rdlc", "word", "excel"].iter().position(|k| *k == added)?;
    let (.., visible) = OTHER_APP_PROPERTY_CELLS
        .iter()
        .find(|(default_layout, properties, _)| {
            *default_layout == own.default_layout && *properties == own.properties
        })?;
    Some(visible.as_bytes()[column] == b'Y')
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

    fn same_app<'a>(same_app: &'a [&'static str]) -> ExtensionProperties<'a> {
        ExtensionProperties {
            extensions: same_app.len(),
            same_app,
            other_app: &[],
        }
    }

    /// Extension properties of the report's app; an extension rendering layout is of another app.
    fn visible(own: &OwnLayouts, rendering: &[&str], ext: &[&'static str], ext_rendering: &[&str]) -> Option<bool> {
        preview_visible(own, rendering, same_app(ext), ext_rendering, ext_rendering.is_empty()).map(|p| p.visible)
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
            preview_visible(own, &[], same_app(ext), ext_rendering, true).map(|p| (p.visible, p.by_variable))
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
        let of = |own: &OwnLayouts, kinds: &[&str], in_app| preview_visible(own, &[], same_app(&[]), kinds, in_app);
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
            let ext = ExtensionProperties {
                extensions: ext.len(),
                same_app: &[],
                other_app: ext,
            };
            preview_visible(own, rendering, ext, &[], true).map(|p| p.visible)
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

    /// Codeunit 60703 "XLPX Preview Tests" of corpus pull request 3053: the default kind, the report's own layout
    /// properties, and `Visible` where the extension of another app adds an RDLC, Word or Excel layout property.
    const OTHER_APP_CELLS: &[(&str, &str, &str)] = &[
        ("", "", "YNN"),
        ("rdlc", "", "YNN"),
        ("word", "", "NNN"),
        ("", "r", "YYY"),
        ("rdlc", "r", "YYY"),
        ("word", "w", "NNN"),
        ("excel", "x", "NNN"),
        ("rendering rdlc", "", "YYY"),
        ("rendering word", "", "NNN"),
        ("rendering excel", "", "NNN"),
        ("", "w", "YNN"),
        ("", "x", "YNN"),
        ("", "rw", "YYY"),
        ("rdlc", "rw", "YYY"),
        ("word", "rw", "NNN"),
        ("", "rx", "YYY"),
        ("rdlc", "rx", "YYY"),
        ("word", "rx", "NNN"),
        ("excel", "rx", "NNN"),
        ("", "wx", "YNN"),
        ("rdlc", "wx", "YNN"),
        ("word", "wx", "NNN"),
        ("excel", "wx", "NNN"),
    ];

    /// Every default, every set of the report's own properties, of properties its app adds and of properties another app
    /// adds, with up to two reportextensions more than properties. Answered: a cell of codeunit 60703 (one
    /// reportextension, of another app, with one property), one app, or a shape main answers (an Excel rendering default,
    /// one kind everywhere). Everything else is refused.
    #[test]
    fn preview_answers_only_measured_mixes_of_layout_properties() {
        const KINDS: [&str; 3] = ["rdlc", "word", "excel"];
        let set =
            |bits: usize| -> Vec<&'static str> { (0..3).filter(|i| bits & (1 << i) != 0).map(|i| KINDS[i]).collect() };
        let letters = |kinds: &[&str]| -> String {
            kinds
                .iter()
                .map(|k| {
                    if *k == "rdlc" {
                        "r"
                    } else if *k == "word" {
                        "w"
                    } else {
                        "x"
                    }
                })
                .collect()
        };
        let defaults = [
            "",
            "rdlc",
            "word",
            "excel",
            "rendering rdlc",
            "rendering word",
            "rendering excel",
        ];
        for default in defaults {
            for (own_bits, same_bits, other_bits, more) in (0..1536).map(|n| (n & 7, n >> 3 & 7, n >> 6 & 7, n >> 9)) {
                let (own_props, same, other) = (set(own_bits), set(same_bits), set(other_bits));
                let rendering_default = default.strip_prefix("rendering ");
                let own = OwnLayouts {
                    default_rendering: rendering_default,
                    default_layout: (rendering_default.is_none() && !default.is_empty()).then_some(default),
                    rendering: rendering_default.is_some(),
                    properties: &own_props,
                };
                let rendering: Vec<&str> = rendering_default.into_iter().collect();
                let all = [&own_props[..], &rendering, &same, &other].concat();
                let only = |kind| all.iter().all(|k| *k == kind);
                let kind = rendering_default.unwrap_or(if default.is_empty() { "rdlc" } else { default });
                let rule = kind == "rdlc" && all.contains(&"rdlc");
                let cell = OTHER_APP_CELLS
                    .iter()
                    .find(|(d, o, _)| *d == default && *o == letters(&own_props))
                    .filter(|_| same.is_empty() && other.len() == 1 && more == 0)
                    .map(|(.., values)| values.as_bytes()[KINDS.iter().position(|k| *k == other[0]).unwrap()] == b'Y');
                let one_kind =
                    default != "excel" && (only("word") || only("excel") || (only("rdlc") && default != "word"));
                let expected = match rendering_default {
                    Some("excel") => Some(false),
                    Some(d) if only(d) => Some(rule),
                    Some(_) => cell,
                    None if other.is_empty() || one_kind => Some(rule),
                    None => cell,
                };
                let ext = ExtensionProperties {
                    extensions: same.len() + other.len() + more,
                    same_app: &same,
                    other_app: &other,
                };
                let got = preview_visible(&own, &rendering, ext, &[], true).map(|p| p.visible);
                assert_eq!(
                    got, expected,
                    "default {default:?}, own {own_props:?}, same app {same:?}, other app {other:?}, {more} more"
                );
            }
        }
    }

    #[test]
    fn two_layout_properties_name_one_file_in_any_case() {
        let distinct = |files: &[&'static str]| distinct_files(files.iter().map(|f| ("rdlc", f.to_string())));
        assert!(distinct(&[]));
        assert!(distinct(&["'a.rdlc'", "'b.rdlc'"]));
        assert!(!distinct(&["'a.rdlc'", "'b.rdlc'", "'A.rdlc'"]));
    }
}
