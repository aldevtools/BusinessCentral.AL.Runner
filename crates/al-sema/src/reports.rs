//! Report objects: the dataset walk, the properties and triggers the runtime understands, and the
//! IR it is lowered to.
//!
//! The runtime runs only processing: no layout, no request page, no output. Every property,
//! trigger or section it does not understand becomes a reason on the report, so a variable of
//! that report is refused statically (hard rule 4) instead of running with a guessed behaviour.
//!
//! Report objects: dataset walk, columns, and the IR it lowers to. Entry points: `layout`,
//! `request_layout`, `build`, `build_ext`.

use crate::check::posmap::{FxMap as HashMap, FxSet as HashSet};
use crate::workspace::{ObjKind, Resolution, Workspace};
use al_ir as ir;
use al_syntax::{SyntaxKind, ast};

mod column_source;
use column_source::ColumnSource;

/// AL0132 of report or reportextension `obj` (`column_source::unknown_field_members`), for `alcodes.rs`.
pub(crate) fn column_source_members(ws: &Workspace, oi: usize, obj: &ast::Object) -> Vec<column_source::UnknownMember> {
    column_source::unknown_field_members(ws, oi, obj)
}

/// Report properties that change nothing a processing run can observe.
const INERT_OBJECT_PROPERTIES: &[&str] = &[
    "caption",
    "captionml",
    "usagecategory",
    "applicationarea",
    "permissions",
    "tooltip",
    "tooltipml",
    "description",
    // Compile-time obsolescence notes: a run shows nothing of them (Base Application's Calculate Subcontracts,
    // Tests-SCM-Manufacturing, 34 tests).
    "obsoletereason",
    "obsoletestate",
    "obsoletetag",
    // Feeds the client's Tell Me search only (docs/owner-review.md, 2026-10-14).
    "additionalsearchterms",
    "additionalsearchtermsml",
    // Where the platform reads from (a replica); nothing a run or its dataset shows.
    "dataaccessintent",
    // Whether the client shows the report, from a permission on a table. Permissions are not modelled
    // and no AL code reads it (docs/owner-review.md, issue 28).
    "accessbypermission",
    // Whether a report extension may extend this report: known when the app is compiled, and not a column of the
    // Report Metadata table. No corpus test runs a report that declares it; a documentation-only assumption
    // (docs/probes-needed.md, "Report properties Extensible and EnableHyperlinks").
    "extensible",
    // Whether the client shows the print-status window. Run, RunModal, Execute and SaveAs give the same triggers, order,
    // results and handler needs with it true, false and unset (reports/runtime/
    // corpus:"LT TK ShowPrintStatus Test"; al-runner issue 6056); `false` with Report.Run is pinned (corpus:report:"LT P121 Rpt ShowPrint", corpus:"LT P121 Rpt ShowPrint Test"/P121_RunReport).
    "showprintstatus",
    // Whether the client prints to the system printer. Run, RunModal, RunRequestPage, SaveAs, Execute and Print give the same
    // triggers in the same order with it true and false (corpus:"LT Y13 SP Tests", corpus master,
    // BC 27.5, 28.5 and 29.0); Report Metadata shows it (al-vm platform/reports.rs).
    "usesystemprinter",
    // `EnableExternalImages`: served as inert, assumption report-enable-external-images-inert. Measured the same with it true
    // and unset on Run, RunModal, Execute and SaveAs (cell "LT RLP Render Tests"/EnableExternalImages_*_SameAsWithout,
    // corpus pull requests 2510 and 2674). On an RDLC layout with an external image item BC fails without the property; the
    // runner renders no layout (al-runner issue 11517). Report
    // Metadata shows the declared value (al-vm platform/reports.rs).
    "enableexternalimages",
];

/// Data item properties that change nothing a processing run can observe: they steer the request
/// page and the layout, which a run without both never reaches.
const INERT_ITEM_PROPERTIES: &[&str] = &[
    "requestfilterfields",
    "requestfilterheading",
    "requestfilterheadingml",
    "printonlyifdetail",
    "newpagepergroup",
    "newpageperrecord",
];

/// Compile-time obsolescence notes on a data item, a request page, a query column or a query filter: the element still
/// runs as one without them (al-runner issue 6652; corpus language/obsolete-pending/XObsoletePending.al:255-311,
/// :589-612, the tests at :478-566). `Removed` is no value for them (must-not-compile case 0798).
pub(crate) const OBSOLETE_PROPERTIES: &[&str] = &["obsoletestate", "obsoletereason", "obsoletetag"];

/// Sections that only matter to a layout or a request page.
const LAYOUT_SECTIONS: &[&str] = &["rendering", "wordlayout", "rdlclayout", "excellayout"];

/// Column properties that steer how a layout shows a number. The Base Application states
/// `AutoFormatType` on most decimal columns, so a dataset that refused them would refuse nearly every
/// report; the dataset is taken to carry the same `decimalformatter` for them
/// (docs/probes-needed.md, "Report.SaveAs dataset").
const FORMAT_ONLY_COLUMN_PROPERTIES: &[&str] = &[
    "autoformattype",
    "autoformatexpression",
    "decimalplaces",
    "includecaption",
    // An Option column shows the caption of the session language (corpus:"LT X Table Props Tests"/ReportColumn_OptionCaptionML_CaptionPerLanguage).
    "optioncaptionml",
    // A pending-obsolete column is written to the dataset like any other (corpus:"LT P138 Col Obsolete Tests").
    "obsoletestate",
    "obsoletereason",
    "obsoletetag",
];

/// Whether the data item `sec` states `UseTemporary = true`: its record is a temporary one, which
/// holds only what the report's code inserts.
pub fn uses_temporary(sec: &ast::Section) -> bool {
    sec.properties()
        .any(|p| p.name().eq_ignore_ascii_case("UseTemporary") && p.value_text().trim().eq_ignore_ascii_case("true"))
}

/// A data item before its names are resolved.
pub struct RawItem {
    pub name: String,
    pub table: String,
    pub parent: Option<usize>,
    /// For a top-level item of a reportextension: the name of the item it is added under.
    pub target: Option<String>,
    /// For a top-level item of a reportextension: `addfirst`, `addlast`, `addbefore` or `addafter`
    /// (`target` then names the sibling for the last two).
    pub place: Place,
    pub section: ast::Section,
}

/// Where a reportextension puts the data items one `add...` block declares.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub enum Place {
    #[default]
    Last,
    First,
    Before,
    After,
}

pub struct Layout {
    pub items: Vec<RawItem>,
    pub processing_only: bool,
    pub use_request_page: Option<bool>,
    pub has_request_page: bool,
    pub transaction_type: Option<String>,
    pub reasons: Vec<String>,
    /// Why running the report renders output: the layouts it declares, and `ProcessingOnly` not
    /// being true. A run refuses these after its request page, not before.
    pub output: Vec<String>,
    /// The `Caption` property when it is a text literal.
    pub caption: Option<String>,
    /// The `Caption` property states attributes after its literal (a `,` in its value: `Locked`, `Comment`, `MaxLength`).
    pub caption_attributes: bool,
    /// The `FormatRegion` property (a text literal).
    pub format_region: Option<String>,
    /// `ExcelLayoutMultipleDataSheets = true` (al-vm `reports/excel_sheets.rs` says what it changes).
    pub excel_multiple_data_sheets: bool,
    /// `MaximumDatasetSize`; 0 is no limit.
    pub dataset_limit: Option<u32>,
    /// The report declares a global variable.
    pub declares_globals: bool,
    /// The request page's `AboutTitle` and `AboutText` when they are text literals.
    pub about_title: Option<String>,
    pub about_text: Option<String>,
    /// The kind of the default layout.
    pub default_layout: ir::ReportLayout,
    /// The type of the default layout, lower-case; empty when it cannot be told (`ir::Report::default_layout_kind`).
    pub default_layout_kind: String,
    pub layout_file_missing: bool,
    /// Why `Report.SaveAs(.., Xml, ..)` cannot write this report's dataset.
    pub dataset_reasons: Vec<String>,
    /// The `labels` section: (name, text).
    pub labels: Vec<(String, String)>,
    /// The layouts of the `rendering` section: (name, type lower-case, LayoutFile as written, MimeType).
    pub rendering: Vec<(String, String, String, String)>,
    /// `DefaultRenderingLayout`.
    pub default_rendering: Option<String>,
    /// `ir::Report::layout_properties`.
    pub layout_properties: Vec<String>,
    /// `ir::Report::extension_layouts`.
    pub extension_layouts: Vec<String>,
}

/// The entries of a `labels` section: `Name = 'text'` with optional `Comment`, `MaxLength` and `Locked` after a comma,
/// none of which reaches the dataset; an empty text reads as the name (corpus:"PZ Report Labels":
/// Labels_AreWrittenIntoTheDataset). `Err` names an entry whose text is not one plain literal.
fn label_entries(section: &ast::Section) -> Result<Vec<(String, String)>, String> {
    let mut out = Vec::new();
    for p in section.properties() {
        let (name, value) = (p.name(), p.value_text());
        let value = value.trim();
        let Some(rest) = value.strip_prefix('\'') else {
            return Err(format!("label {name} is not a text literal"));
        };
        // The literal ends at the first quote that is not doubled.
        let mut text = String::new();
        let mut chars = rest.char_indices().peekable();
        let mut end = None;
        while let Some((i, c)) = chars.next() {
            if c == '\'' {
                if chars.peek().is_some_and(|(_, n)| *n == '\'') {
                    text.push('\'');
                    chars.next();
                } else {
                    end = Some(i + 1);
                    break;
                }
            } else {
                text.push(c);
            }
        }
        let Some(end) = end else {
            return Err(format!("label {name} is not a text literal"));
        };
        let after = rest[end..].trim();
        if !(after.is_empty() || after.starts_with(',')) {
            return Err(format!("label {name} is not one text literal"));
        }
        out.push((name.clone(), if text.is_empty() { name } else { text }));
    }
    Ok(out)
}

/// The value of a property written as one text literal (`'it''s'`), unquoted.
fn text_literal(value: &str) -> Option<String> {
    let v = value.trim();
    let inner = v.strip_prefix('\'')?.strip_suffix('\'')?;
    let unescaped = inner.replace("''", "\u{0}");
    (!unescaped.contains('\'')).then(|| unescaped.replace('\u{0}', "'"))
}

/// The kind of the layout a report renders with by default. Only the two forms the corpus
/// uses are told apart (`DefaultLayout = RDLC`, and `DefaultRenderingLayout` naming a layout of
/// `Type = RDLC`); any other layout is `Other`.
fn default_layout(obj: &ast::Object) -> ir::ReportLayout {
    let prop = |n: &str| {
        obj.properties()
            .find(|p| p.name().eq_ignore_ascii_case(n))
            .map(|p| p.value_text().trim().to_string())
    };
    if let Some(name) = prop("DefaultRenderingLayout") {
        let name = crate::scan::unquote_double(&name);
        let layout = obj
            .sections()
            .filter(|s| s.name().eq_ignore_ascii_case("rendering"))
            .flat_map(|r| r.sections().collect::<Vec<_>>())
            .find(|l| {
                l.name().eq_ignore_ascii_case("layout")
                    && l.args().first().is_some_and(|a| a.eq_ignore_ascii_case(&name))
            });
        let rdlc = layout.is_some_and(|l| {
            l.properties()
                .any(|p| p.name().eq_ignore_ascii_case("Type") && p.value_text().trim().eq_ignore_ascii_case("RDLC"))
        });
        return if rdlc {
            ir::ReportLayout::Rdlc
        } else {
            ir::ReportLayout::Other
        };
    }
    if let Some(kind) = prop("DefaultLayout") {
        return if kind.eq_ignore_ascii_case("RDLC") {
            ir::ReportLayout::Rdlc
        } else {
            ir::ReportLayout::Other
        };
    }
    let declares_any = ["RDLCLayout", "WordLayout", "ExcelLayout"]
        .iter()
        .any(|n| prop(n).is_some())
        || obj.sections().any(|s| {
            ["rendering", "rdlclayout", "wordlayout", "excellayout"]
                .iter()
                .any(|n| s.name().eq_ignore_ascii_case(n))
        });
    if declares_any {
        ir::ReportLayout::Other
    } else {
        ir::ReportLayout::None
    }
}

/// The type of the layout the report renders with by default, lower-case: the `Type` of the layout `DefaultRenderingLayout`
/// names, else the `DefaultLayout` value, else `rdlc` when the only layout the report declares is an RDLC one. Empty when
/// it cannot be told (several kinds and no default, or a default naming no layout).
fn default_layout_kind(obj: &ast::Object) -> String {
    let prop = |n: &str| {
        obj.properties()
            .find(|p| p.name().eq_ignore_ascii_case(n))
            .map(|p| p.value_text().trim().to_string())
    };
    let rendering = rendering_layouts(obj);
    if let Some(name) = prop("DefaultRenderingLayout") {
        let name = crate::scan::unquote_double(&name);
        return rendering
            .iter()
            .find(|(n, ..)| n.eq_ignore_ascii_case(&name))
            .map(|(_, kind, ..)| kind.clone())
            .unwrap_or_default();
    }
    if let Some(kind) = prop("DefaultLayout") {
        return kind.to_ascii_lowercase();
    }
    let mut kinds: Vec<String> = rendering.into_iter().map(|(_, kind, ..)| kind).collect();
    for (property, kind) in [("RDLCLayout", "rdlc"), ("WordLayout", "word"), ("ExcelLayout", "excel")] {
        if prop(property).is_some() || obj.sections().any(|s| s.name().eq_ignore_ascii_case(property)) {
            kinds.push(kind.into());
        }
    }
    kinds.sort();
    kinds.dedup();
    match kinds.as_slice() {
        [only] if only == "rdlc" => only.clone(),
        _ => String::new(),
    }
}

/// A report with `DefaultLayout = ...` and no layout file at all (corpus:"PR Save As Probe": `DefaultLayout = RDLC`
/// and nothing else).
fn layout_file_missing(obj: &ast::Object) -> bool {
    let has = |n: &str| obj.properties().any(|p| p.name().eq_ignore_ascii_case(n));
    has("DefaultLayout")
        && !has("DefaultRenderingLayout")
        && !["RDLCLayout", "WordLayout", "ExcelLayout"].iter().any(|n| has(n))
        && !obj.sections().any(|s| {
            ["rendering", "rdlclayout", "wordlayout", "excellayout"]
                .iter()
                .any(|n| s.name().eq_ignore_ascii_case(n))
        })
}

/// The `layout(Name) { Type; LayoutFile; MimeType }` blocks of the `rendering` section.
fn rendering_layouts(obj: &ast::Object) -> Vec<(String, String, String, String)> {
    let literal = |v: String| {
        let v = v.trim();
        v.strip_prefix('\'')
            .and_then(|r| r.strip_suffix('\''))
            .unwrap_or(v)
            .replace("''", "'")
    };
    let mut out = Vec::new();
    for rendering in obj.sections().filter(|s| s.name().eq_ignore_ascii_case("rendering")) {
        for l in rendering.sections().filter(|s| s.name().eq_ignore_ascii_case("layout")) {
            let prop = |n: &str| {
                l.properties()
                    .find(|p| p.name().eq_ignore_ascii_case(n))
                    .map(|p| literal(p.value_text()))
                    .unwrap_or_default()
            };
            out.push((
                l.args().first().cloned().unwrap_or_default(),
                prop("Type").to_ascii_lowercase(),
                prop("LayoutFile"),
                prop("MimeType"),
            ));
        }
    }
    out
}

/// The members of the body of `node` (an object or a section): its properties, sections, triggers, procedures and `var`
/// sections, in source order.
fn body_members(node: &al_syntax::SyntaxNode) -> Vec<al_syntax::SyntaxNode> {
    node.children()
        .filter(|n| n.kind() == SyntaxKind::ObjectBody)
        .flat_map(|b| b.children())
        .collect()
}

/// The one member of the body of `node` when it is a section named `name` (any case); `None` for any other body.
fn only_section(node: &al_syntax::SyntaxNode, name: &str) -> Option<ast::Section> {
    match body_members(node).as_slice() {
        [one] => ast::Section::cast(one.clone()).filter(|s| s.name().eq_ignore_ascii_case(name)),
        _ => None,
    }
}

/// Whether report `obj` is, member for member, the report of the reporter's `--no-client` measurement (al-runner issue 8028,
/// report 51440; al-vm `clientless.rs`): the one property `ProcessingOnly = true`, a `dataset` whose one member is a
/// `dataitem` with an empty body, and a `requestpage` whose one member is a `layout` whose one member is an `area(Content)`
/// with an empty body. Any other member anywhere (a property, a trigger, a procedure, a `var` section, a column, a nested data
/// item, `labels`, `actions`, `rendering`) makes it another report.
pub(crate) fn bare_processing_report(obj: &ast::Object) -> bool {
    let members = body_members(obj.syntax());
    let mut seen = (false, false, false);
    for m in &members {
        if let Some(p) = ast::Property::cast(m.clone()) {
            if seen.0 || !p.name().eq_ignore_ascii_case("ProcessingOnly") || bool_prop(&p.value_text()) != Some(true) {
                return false;
            }
            seen.0 = true;
            continue;
        }
        let Some(s) = ast::Section::cast(m.clone()) else {
            return false;
        };
        let bare = if s.name().eq_ignore_ascii_case("dataset") && !seen.1 {
            seen.1 = true;
            only_section(s.syntax(), "dataitem").is_some_and(|item| body_members(item.syntax()).is_empty())
        } else if s.name().eq_ignore_ascii_case("requestpage") && !seen.2 {
            seen.2 = true;
            only_section(s.syntax(), "layout")
                .and_then(|layout| only_section(layout.syntax(), "area"))
                .is_some_and(|area| {
                    matches!(area.args().as_slice(), [a] if a.eq_ignore_ascii_case("Content"))
                        && body_members(area.syntax()).is_empty()
                })
        } else {
            false
        };
        if !bare {
            return false;
        }
    }
    seen == (true, true, true)
}

fn bool_prop(value: &str) -> Option<bool> {
    match value.trim().to_ascii_lowercase().as_str() {
        "true" | "yes" => Some(true),
        "false" | "no" => Some(false),
        _ => None,
    }
}

/// Walks the `dataset` section of report `obj` and checks the object's own properties. `timer_trigger` is the lowercase name of
/// the Elapsed trigger of the report's WithEvents Timer (`lower::with_events::timer_elapsed_trigger`), which never runs.
pub fn layout(obj: &ast::Object, timer_trigger: Option<&str>) -> Layout {
    let mut out = Layout {
        items: Vec::new(),
        processing_only: false,
        use_request_page: None,
        has_request_page: false,
        transaction_type: None,
        reasons: Vec::new(),
        output: Vec::new(),
        caption: None,
        caption_attributes: false,
        format_region: None,
        excel_multiple_data_sheets: false,
        dataset_limit: None,
        declares_globals: obj.var_decls().next().is_some(),
        about_title: None,
        about_text: None,
        default_layout: default_layout(obj),
        default_layout_kind: default_layout_kind(obj),
        layout_file_missing: layout_file_missing(obj),
        dataset_reasons: Vec::new(),
        labels: Vec::new(),
        rendering: rendering_layouts(obj),
        layout_properties: [("RDLCLayout", "rdlc"), ("WordLayout", "word"), ("ExcelLayout", "excel")]
            .iter()
            .filter(|(n, _)| obj.properties().any(|p| p.name().eq_ignore_ascii_case(n)))
            .map(|(_, kind)| kind.to_string())
            .collect(),
        default_rendering: obj
            .properties()
            .find(|p| p.name().eq_ignore_ascii_case("DefaultRenderingLayout"))
            .map(|p| p.value_text().trim().trim_matches('"').to_string()),
        extension_layouts: Vec::new(),
    };
    for p in obj.properties() {
        let (name, value) = (p.name().to_ascii_lowercase(), p.value_text());
        match name.as_str() {
            "caption" => {
                out.caption_attributes = p
                    .syntax()
                    .descendants_with_tokens()
                    .any(|t| t.kind() == SyntaxKind::Comma);
                out.caption = text_literal(&value);
                if out.caption.is_none() {
                    out.dataset_reasons
                        .push(format!("Caption = {} is not a text literal", value.trim()));
                }
            }
            "processingonly" => match bool_prop(&value) {
                Some(b) => out.processing_only = b,
                None => out
                    .reasons
                    .push(format!("ProcessingOnly = {} is not understood", value.trim())),
            },
            "userequestpage" => match bool_prop(&value) {
                Some(b) => out.use_request_page = Some(b),
                None => out
                    .reasons
                    .push(format!("UseRequestPage = {} is not understood", value.trim())),
            },
            "transactiontype" => out.transaction_type = Some(value.trim().to_ascii_lowercase()),
            // The culture of the dataset a SaveAs Xml writes and of `Format` in its triggers
            // (reports/runtime/YReportPropsTests.al:34-148); the run checks which regions are pinned.
            "formatregion" => match text_literal(&value) {
                Some(r) => out.format_region = Some(r),
                None => out
                    .reasons
                    .push(format!("FormatRegion = {} is not a text literal", value.trim())),
            },
            "excellayoutmultipledatasheets" if bool_prop(&value) == Some(true) => out.excel_multiple_data_sheets = true,
            "maximumdatasetsize" => match value.trim().parse::<u32>() {
                Ok(n) => out.dataset_limit = Some(n),
                Err(_) => out.reasons.push(unsupported_property("maximumdatasetsize")),
            },
            n if INERT_OBJECT_PROPERTIES.contains(&n) => {}
            // Rendering-only: how the report prints. `PreviewMode` belongs to the Base Application's
            // G/L Register (corpus:"Test Report Dataset HelpLink" runs its SaveAs).
            "defaultlayout"
            | "defaultrenderinglayout"
            | "rdlclayout"
            | "wordlayout"
            | "excellayout"
            // The hyperlinks of an RDLC layout. Microsoft's "Standard Sales - Invoice" declares it
            // (docs/probes-needed.md, as `WordMergeDataItem`).
            | "enablehyperlinks"
            | "previewmode" => out
                .output
                .push(format!("report property {name} (a layout) is not supported yet")),
            // The Schedule button of the request page: a run through `Report.Run` ignores it, true or false
            // (corpus:"PA Report Contracts"/AllowScheduling_TrueAndFalse_Run).
            "allowscheduling" => {}
            // They only add permissions, as on queries and XmlPorts (issue 8080). The corpus runs a report that
            // declares both under the permissions mock
            // (corpus:"LT U Property Tests"/Report_RequestPagePermissions_AndInherentPermissions, report "LT U Report",
            // UReportObjects.al:11-12).
            "inherentpermissions" | "inherententitlements" => {}
            // The data item a Word layout is merged per record of: rendering only, by the
            // documentation (docs/probes-needed.md). Base Application's "Reference No Label" is named
            // by an action of the page Item Reference List that tests open without invoking it.
            "wordmergedataitem" => out
                .output
                .push(format!("report property {name} (a layout) is not supported yet")),
            other => out.reasons.push(unsupported_property(other)),
        }
    }
    for t in obj.triggers() {
        let n = t.name().to_ascii_lowercase();
        if !["oninitreport", "onprereport", "onpostreport", "onprerendering"].contains(&n.as_str())
            && timer_trigger != Some(n.as_str())
        {
            out.reasons.push(format!("report trigger {n} is not supported yet"));
        }
    }
    for top in obj.sections() {
        match top.name().to_ascii_lowercase().as_str() {
            "dataset" => visit(&top, None, None, &Place::Last, &mut out.items, &mut out.reasons),
            "requestpage" => {
                out.has_request_page = true;
                for p in top.properties() {
                    let pn = p.name().to_ascii_lowercase();
                    let value = p.value_text();
                    let slot = match pn.as_str() {
                        "abouttitle" => &mut out.about_title,
                        "abouttext" => &mut out.about_text,
                        _ => continue,
                    };
                    *slot = text_literal(&value);
                    if slot.is_none() {
                        out.dataset_reasons
                            .push(format!("{pn} = {} is not a text literal", value.trim()));
                    }
                }
            }
            // Labels feed the layouts and the dataset a SaveAs writes (corpus:"PZ Report Labels"); a run renders
            // nothing from them.
            "labels" => match label_entries(&top) {
                Ok(l) => out.labels.extend(l),
                Err(why) => out.dataset_reasons.push(why),
            },
            n if LAYOUT_SECTIONS.contains(&n) => out
                .output
                .push(format!("report section {n} (a layout) is not supported yet")),
            other => out.reasons.push(format!("report section {other} is not supported yet")),
        }
    }
    if !out.processing_only {
        out.output
            .push("the report is not ProcessingOnly, so running it renders output".into());
    }
    out
}

/// The reason for a report property the runtime does not take.
fn unsupported_property(other: &str) -> String {
    format!("report property {other} is not supported yet")
}

/// Why a variable of report `r` is refused: why the report cannot run (`ir::Report::unsupported`).
pub fn variable_refusal(r: &ir::Report) -> Option<String> {
    r.unsupported.first().cloned()
}

/// Request page properties that change nothing a test client can observe.
const INERT_REQUEST_PAGE_PROPERTIES: &[&str] = &[
    "captionml",
    "abouttitle",
    "abouttitleml",
    "abouttext",
    "abouttextml",
    "contextsensitivehelppage",
];

/// Request page properties of a page with a source table that the runtime handles (corpus:"LT Y Request Page Tests":
/// 72-390; the parts the corpus does not pin are refused at run time, see `al-vm/src/pages/request.rs`). AutoSplitKey and
/// MultipleNewLines stay refused: the keys and rows they give are not settled by the corpus.
const SOURCE_TABLE_REQUEST_PAGE_PROPERTIES: &[&str] = &[
    "sourcetableview",
    "sourcetabletemporary",
    "deleteallowed",
    "modifyallowed",
    "insertallowed",
    "datacaptionfields",
    "datacaptionexpression",
    "cardpageid",
    "linksallowed",
    "populateallfields",
    "helplink",
];

/// Request page triggers the test client runs: it opens the page (`OnInit`, `OnOpenPage`) and
/// closes it (`OnQueryClosePage`, `OnClosePage`).
const REQUEST_PAGE_TRIGGERS: &[&str] = &[
    "oninit",
    "onopenpage",
    "onqueryclosepage",
    "onclosepage",
    "onaftergetcurrrecord",
    "onaftergetrecord",
    "onnewrecord",
    "onmodifyrecord",
];

/// What a reportextension can add to a request page that the client runs: the void page triggers
/// after the report's own, and the triggers of a `modify` block that a page extension has
/// (docs/probes-needed.md, "Reportextension request pages").
fn request_extension_reasons(exts: &[(usize, ast::Object)]) -> Vec<String> {
    let mut out = Vec::new();
    for (_, e) in exts {
        let ename = e.name();
        for sec in e.sections().filter(|s| s.name().eq_ignore_ascii_case("requestpage")) {
            // A procedure of the request page runs when its code calls it (al-runner issue 6651, `Lowerer::request_proc_refusal`).
            for t in sec.triggers().filter(|t| t.syntax().kind() != SyntaxKind::Procedure) {
                let n = t.name().to_ascii_lowercase();
                if ![
                    "onopenpage",
                    "onclosepage",
                    "onaftergetrecord",
                    "onaftergetcurrrecord",
                    "onnewrecord",
                    "onmodifyrecord",
                    "onqueryclosepage",
                ]
                .contains(&n.as_str())
                {
                    out.push(format!(
                        "reportextension `{ename}`: request page trigger {} is not supported yet",
                        t.name()
                    ));
                }
            }
            for p in sec.properties() {
                out.push(format!(
                    "reportextension `{ename}`: request page property {} is not supported yet",
                    p.name().to_ascii_lowercase()
                ));
            }
            for m in ast::sections_in(sec.syntax()) {
                if !m.name().eq_ignore_ascii_case("modify") {
                    continue;
                }
                for t in m.triggers() {
                    if !crate::lower::MODIFY_TRIGGERS.contains(&t.name().to_ascii_lowercase().as_str()) {
                        out.push(format!(
                            "reportextension `{ename}`: trigger {} in modify({}) is not supported yet",
                            t.name(),
                            m.args().first().cloned().unwrap_or_default()
                        ));
                    }
                }
            }
        }
    }
    out
}

/// The request page of report `obj`: the controls its `requestpage` section declares, then one
/// `DataItem` control per data item of `items` (the filters a handler sets on the page), and the
/// `requestpage` section itself when the report declares one. A report without one still has a
/// request page showing its data items' filters.
pub fn request_layout(
    obj: &ast::Object,
    items: &[RawItem],
    exts: &[(usize, ast::Object)],
) -> (crate::pages::Layout, Option<ast::Section>) {
    let section = obj.sections().find(|s| s.name().eq_ignore_ascii_case("requestpage"));
    // The `layout` and `actions` sections of each extension's `requestpage`.
    let ext_sections: Vec<(usize, Vec<ast::Section>)> = exts
        .iter()
        .map(|(e, o)| {
            let sections = o
                .sections()
                .filter(|s| s.name().eq_ignore_ascii_case("requestpage"))
                .flat_map(|s| s.sections().collect::<Vec<_>>())
                .collect();
            (*e, sections)
        })
        .collect();
    let mut layout = match &section {
        Some(s) => crate::pages::layout_from(s.sections(), &ext_sections),
        None => crate::pages::layout_from(std::iter::empty(), &ext_sections),
    };
    layout.reasons.extend(request_extension_reasons(exts));
    if let Some(s) = &section {
        for p in s.properties() {
            let name = p.name().to_ascii_lowercase();
            // `ShowFilter` hides the data item filters of the request page. Whether a TestRequestPage then still
            // has them is not pinned, so a literal value passes here and the test client refuses to touch a
            // data item of a page that says `false` (docs/probes-needed.md).
            let show_filter = name == "showfilter" && bool_prop(&p.value_text()).is_some();
            // `Editable = false` makes the page and its fields read Editable No (corpus:"PS Rp Editable Probe").
            let editable = name == "editable" && bool_prop(&p.value_text()).is_some();
            if !["caption", "savevalues", "sourcetable"].contains(&name.as_str())
                && !SOURCE_TABLE_REQUEST_PAGE_PROPERTIES.contains(&name.as_str())
                && !INERT_REQUEST_PAGE_PROPERTIES.contains(&name.as_str())
                && !OBSOLETE_PROPERTIES.contains(&name.as_str())
                && !show_filter
                && !editable
            {
                layout
                    .reasons
                    .push(format!("request page property {name} is not supported yet"));
            }
        }
        for t in s.triggers().filter(|t| t.syntax().kind() != SyntaxKind::Procedure) {
            let name = t.name().to_ascii_lowercase();
            if !REQUEST_PAGE_TRIGGERS.contains(&name.as_str()) {
                layout
                    .reasons
                    .push(format!("request page trigger {name} is not supported yet"));
            }
        }
        for sub in s.sections() {
            let name = sub.name().to_ascii_lowercase();
            if name != "layout" && name != "actions" {
                layout
                    .reasons
                    .push(format!("request page section {name} is not supported yet"));
            }
        }
    }
    let mut kinds = Vec::new();
    for c in &layout.controls {
        match c.kind {
            ir::ControlKind::Part | ir::ControlKind::Repeater => kinds.push(format!(
                "request page control {} is a {} (not supported yet)",
                c.name,
                if c.kind == ir::ControlKind::Part {
                    "part"
                } else {
                    "repeater"
                }
            )),
            _ => {}
        }
    }
    layout.reasons.extend(kinds);
    for i in items {
        layout.controls.push(crate::pages::RawControl {
            name: i.name.clone(),
            kind: ir::ControlKind::DataItem,
            parent: None,
            section: i.section.clone(),
            owner: None,
            modifies: Vec::new(),
            factbox: false,
        });
    }
    (layout, section)
}

/// The data items under `section` (a `dataset`, a `dataitem` or an extension's `addlast`), nested
/// ones with `parent` set. `target` names the item a reportextension adds the top-level ones under.
fn visit(
    section: &ast::Section,
    parent: Option<usize>,
    target: Option<&str>,
    place: &Place,
    items: &mut Vec<RawItem>,
    reasons: &mut Vec<String>,
) {
    for s in section.sections() {
        let section_name = s.name().to_ascii_lowercase();
        match section_name.as_str() {
            "dataitem" => {}
            // Columns only feed the layout and the dataset a SaveAs writes.
            "column" if parent.is_some() || target.is_some() => continue,
            other => {
                reasons.push(format!("dataset element {other} is not supported yet"));
                continue;
            }
        }
        let args = s.args();
        let name = args.first().cloned().unwrap_or_default();
        let table = crate::types::section_object_name(&s, 1).unwrap_or_default();
        for p in s.properties() {
            let pn = p.name().to_ascii_lowercase();
            let temporary_ok =
                pn == "usetemporary" && matches!(p.value_text().trim().to_ascii_lowercase().as_str(), "true" | "false");
            if pn == "calcfields" {
                // Read by `item_ir` (corpus:"LT PnH Link Tests"/CalcFields_Property_CalculatesTheFlowField).
            } else if pn == "dataitemlinkreference" {
                // Read by `item_ir` (corpus:"Probe DataItemLinkReference").
            } else if pn == "maxiteration" {
                // Read by `item_ir`; a positive number is pinned for an Integer item (misc/lt-probes-needed-8/
                // corpus:"LT PnH Link Tests":MaxIteration_*) and a record item (corpus:report:"LT SG MaxIter Table Two", corpus:report:"LT SG MaxIter Table Skip", corpus:report:"LT SG MaxIter Table Few Desc", corpus:report:"LT SG MaxIter Table Child" with
                // corpus:"LT MaxIter Zero", al-runner #6412).
                let positive = p.value_text().trim().parse::<u32>().is_ok_and(|n| n > 0);
                if !positive {
                    reasons.push(format!(
                        "property maxiteration of dataitem {name} is not supported yet (pinned for a positive number)"
                    ));
                }
            } else if !["dataitemtableview", "dataitemlink"].contains(&pn.as_str())
                && !INERT_ITEM_PROPERTIES.contains(&pn.as_str())
                && !OBSOLETE_PROPERTIES.contains(&pn.as_str())
                && !temporary_ok
            {
                reasons.push(format!("property {pn} of dataitem {name} is not supported yet"));
            }
        }
        for t in s.triggers() {
            let tn = t.name().to_ascii_lowercase();
            if crate::pages::is_synthetic(&tn) {
                continue;
            }
            if !["onpredataitem", "onaftergetrecord", "onpostdataitem"].contains(&tn.as_str()) {
                reasons.push(format!("trigger {tn} of dataitem {name} is not supported yet"));
            }
        }
        if items.iter().any(|i| i.name.eq_ignore_ascii_case(&name)) {
            reasons.push(format!("dataitem {name} is declared twice"));
        }
        let idx = items.len();
        items.push(RawItem {
            name,
            table,
            parent,
            target: if parent.is_none() {
                target.map(String::from)
            } else {
                None
            },
            place: if parent.is_none() { place.clone() } else { Place::Last },
            section: s.clone(),
        });
        visit(&s, Some(idx), None, &Place::Last, items, reasons);
    }
}

/// The dataset changes and report triggers of a reportextension.
pub struct ExtLayout {
    /// `modify(Item)` blocks: the item's name and the block.
    pub modifies: Vec<(String, ast::Section)>,
    /// The data items added with `addlast`, with `target` naming the item above them.
    pub items: Vec<RawItem>,
    /// `add(Item)` blocks (columns for a base item): the item's name and the block.
    pub adds: Vec<(String, ast::Section)>,
    pub reasons: Vec<String>,
    /// The `labels` section of the extension.
    pub labels: Vec<(String, String)>,
    /// Why a run that renders output cannot run: the layouts of a `rendering` section. They change no dataset, so a
    /// Report.SaveAs as Xml runs (corpus:"LT SC ReportExt SaveAs"/BaseWithOwnLayout_Xml_Pdf, corpus:"LT SC ReportExt SaveAs"/BaseWithoutRendering_ExtensionOnlyLayout).
    pub output: Vec<String>,
    /// The `Type` of each layout of its `rendering` section, lower-case, and the name of each layout section of another
    /// kind (`ir::Report::extension_layouts`).
    pub layouts: Vec<String>,
    /// The kinds (`rdlc`, `word`, `excel`) of its `RDLCLayout`, `WordLayout` and `ExcelLayout` properties
    /// (`al_ir::report_layouts::layout_property_files`); `ext_layouts_served` says whether the report takes them.
    pub layout_properties: Vec<&'static str>,
}

/// Whether report `base` takes the layout properties `exts` of its reportextensions (one entry per extension that has any)
/// as its own, once `al_ir::report_layouts::extension_layouts_measured` holds: the shapes measured on BC 27.5, 28.5 and 29.0 (cell
/// "LT RLP Render Tests", corpus master, not in the pinned corpus yet):
/// - a base report with no layout and one or two extensions with only `RDLCLayout`: the report has an RDLC layout, runs and
///   saves, the extensions' triggers in order (ReportExtension_RdlcLayoutOnly_RunsAndSavesAndTriggerOrder,
///   ReportExtension_TwoRdlcExtensions_BothTriggersRun);
/// - a base report with no layout and one extension with only `WordLayout`, or only `ExcelLayout`: the report still has no layout
///   (ReportExtension_WordLayoutOnly_NoLayoutExceptXml, ReportExtension_ExcelLayoutOnly_NoLayoutExceptXml);
/// - a base report with only `RDLCLayout` and one extension with only `RDLCLayout` (ReportExtension_RdlcLayoutOverBaseRdlc_RunsAndSaves).
///
/// Every cell has a trigger in each extension with a layout property (the caller, al-sema `lower/assemble.rs`, serves the
/// shapes only then). Any other shape keeps main's answer: the extension's properties are not supported where it has a
/// trigger, and ignored where it has nothing else.
pub fn ext_layouts_served(base: &Layout, exts: &[Vec<&'static str>]) -> bool {
    let none = base.default_layout == ir::ReportLayout::None;
    let rdlc_only = base.layout_properties == ["rdlc"]
        && base.rendering.is_empty()
        && base.default_rendering.is_none()
        && base.default_layout_kind == "rdlc"
        && !base.layout_file_missing;
    match exts {
        [one] if one == &["rdlc"] => none || rdlc_only,
        [one] if one == &["word"] || one == &["excel"] => none,
        [a, b] if a == &["rdlc"] && b == &["rdlc"] => none,
        _ => false,
    }
}

/// The value as written of property `name` of `obj`.
pub(crate) fn object_property(obj: &ast::Object, name: &str) -> Option<String> {
    obj.properties()
        .find(|p| p.name().eq_ignore_ascii_case(name))
        .map(|p| p.value_text().trim().to_string())
}

/// Whether a reportextension changes the run: a routine or trigger of its own, or a section other than `requestpage`. The
/// routines `pages::expand` adds for expression-valued control properties and sources are not the author's.
pub fn changes_a_run(ext: &ast::Object) -> bool {
    ext.routines().any(|r| !crate::pages::is_synthetic(&r.name()))
        || ext.triggers().next().is_some()
        || ext.sections().any(|s| !s.name().eq_ignore_ascii_case("requestpage"))
}

/// Whether `OnPreRendering` triggers are all that reportextension `ext` changes a run with (procedures run only when called).
pub(crate) fn changes_only_pre_rendering(ext: &ast::Object) -> bool {
    ext.sections().next().is_none()
        && ext.triggers().next().is_some()
        && ext.triggers().all(|t| t.name().eq_ignore_ascii_case("OnPreRendering"))
}

/// Walks reportextension `obj`. Only what the corpus pins is understood
/// (corpus:"RXT Report Extension Tests"): `OnPreReport` and `OnPostReport`, `OnPreRendering`,
/// `modify(Item)` with its two triggers, `add(Item)` of columns, and `addfirst`, `addlast`, `addbefore` and
/// `addafter` of data items.
pub fn ext_layout(obj: &ast::Object) -> ExtLayout {
    let mut out = ExtLayout {
        modifies: Vec::new(),
        items: Vec::new(),
        adds: Vec::new(),
        reasons: Vec::new(),
        labels: Vec::new(),
        output: Vec::new(),
        layouts: Vec::new(),
        layout_properties: al_ir::report_layouts::layout_property_files(|n| object_property(obj, n))
            .into_iter()
            .map(|(kind, _)| kind)
            .collect(),
    };
    for p in obj.properties() {
        let name = p.name().to_ascii_lowercase();
        // The layout properties are the report's to take or refuse (`ext_layouts_served`).
        if !INERT_OBJECT_PROPERTIES.contains(&name.as_str())
            && !["rdlclayout", "wordlayout", "excellayout"].contains(&name.as_str())
        {
            out.reasons
                .push(format!("reportextension property {name} is not supported yet"));
        }
    }
    for t in obj.triggers() {
        let n = t.name().to_ascii_lowercase();
        if !["onprereport", "onpostreport", "onprerendering"].contains(&n.as_str()) {
            out.reasons
                .push(format!("reportextension trigger {n} is not supported yet"));
        }
    }
    for top in obj.sections() {
        match top.name().to_ascii_lowercase().as_str() {
            "dataset" => {
                for s in top.sections() {
                    let kind = s.name().to_ascii_lowercase();
                    let target = s.args().first().cloned().unwrap_or_default();
                    match kind.as_str() {
                        "modify" => {
                            for p in s.properties() {
                                // Pinned: corpus:"LT Y Report Ext Tests"/ReportExtension_ModifyRequestFilterFields_AddsTheFieldToTheDataItem (the field joins the data item's
                                // request filter fields, which the Report Data Items table shows).
                                if p.name().eq_ignore_ascii_case("RequestFilterFields") {
                                    continue;
                                }
                                out.reasons.push(format!(
                                    "property {} of modify({target}) is not supported yet",
                                    p.name().to_ascii_lowercase()
                                ));
                            }
                            for t in s.triggers() {
                                let tn = t.name().to_ascii_lowercase();
                                if ![
                                    "onbeforepredataitem",
                                    "onafterpredataitem",
                                    "onbeforepostdataitem",
                                    "onafterpostdataitem",
                                    "onbeforeaftergetrecord",
                                    "onafteraftergetrecord",
                                ]
                                .contains(&tn.as_str())
                                {
                                    out.reasons
                                        .push(format!("trigger {tn} of modify({target}) is not supported yet"));
                                }
                            }
                            out.modifies.push((target, s.clone()));
                        }
                        // Columns only feed the layout and the dataset a SaveAs writes.
                        "add" if s.sections().all(|c| c.name().eq_ignore_ascii_case("column")) => {
                            out.adds.push((target, s.clone()));
                        }
                        // The compiler allows addbefore and addafter on a nested data item only; addfirst and
                        // addlast name the parent (corpus:"Probe Report Ext Placement").
                        "addlast" | "addfirst" | "addbefore" | "addafter" => {
                            if s.properties().next().is_some() || s.triggers().next().is_some() {
                                out.reasons.push(format!(
                                    "{kind}({target}) with properties or triggers is not supported yet"
                                ));
                            }
                            let place = match kind.as_str() {
                                "addlast" => Place::Last,
                                "addfirst" => Place::First,
                                "addbefore" => Place::Before,
                                _ => Place::After,
                            };
                            // Columns added next to a column, or first or last among the columns of an item,
                            // land at a place in the dataset no test pins; only `addlast(Item)` has been
                            // silently ignoring them so far.
                            if kind != "addlast" && s.sections().any(|c| c.name().eq_ignore_ascii_case("column")) {
                                out.reasons.push(format!(
                                    "{kind}({target}) adds columns, whose place in the dataset is not pinned"
                                ));
                            }
                            visit(&s, None, Some(&target), &place, &mut out.items, &mut out.reasons);
                        }
                        other => out.reasons.push(format!(
                            "reportextension dataset element {other}({target}) is not supported yet"
                        )),
                    }
                }
            }
            "requestpage" => {}
            // Written after the base report's labels (corpus:"PZ Report Labels": Labels_AreWrittenIntoTheDataset).
            "labels" => match label_entries(&top) {
                Ok(l) => out.labels.extend(l),
                Err(why) => out.reasons.push(format!("reportextension {why}")),
            },
            n if LAYOUT_SECTIONS.contains(&n) => {
                out.output
                    .push(format!("reportextension section {n} (a layout) is not supported yet"));
                if n == "rendering" {
                    out.layouts
                        .extend(rendering_layouts(obj).into_iter().map(|(_, kind, ..)| kind));
                } else {
                    out.layouts.push(n.to_string());
                }
            }
            other => out
                .reasons
                .push(format!("reportextension section {other} is not supported yet")),
        }
    }
    out
}

/// Everything `build` needs to know about the report being lowered.
pub struct Context<'a> {
    pub ws: &'a Workspace,
    pub members: &'a crate::members::MemberTable<'a>,
    pub file: usize,
    pub oi: usize,
    pub layout: &'a Layout,
    /// The global slot of each data item's record, by lower-case name.
    pub slots: &'a HashMap<String, usize>,
    pub request_flag_slot: usize,
    /// (object, source offset) to routine index.
    pub routine_at: &'a crate::lower::RoutineAt,
    /// Why the order of the reportextensions that change what a run does is not pinned (`lower/ext_order.rs`). It becomes
    /// `ir::Report::extension_order`, which refuses a run of the report but not a variable of it.
    pub extension_reasons: Vec<String>,
    /// [`Context::extensions`] are of independent apps, ordered by app id (`ir::Report::independent_extension_apps`).
    pub extensions_independent: bool,
    /// The unprobed assumptions the order of [`Context::extensions`] rests on.
    pub extension_assumes: Vec<al_builtins::assumptions::Assumption>,
    /// The reportextensions (object indices) that change what a run does, in object id order.
    pub extensions: Vec<usize>,
    /// `lower/ext_request_page.rs` admits the request page with triggers on its extensions' request pages.
    pub request_page_ok_only: bool,
    /// `Some` when a run-changing extension declares triggers on its request page (`ir::Report::request_page_ext_triggers`): the
    /// unprobed assumptions those triggers rest on (`ir::Report::request_page_assumes`).
    pub(crate) request_page_ext: Option<Vec<al_builtins::assumptions::Assumption>>,
    /// `ir::Report::request_page_ext_silent`.
    pub(crate) request_page_ext_silent: bool,
    /// `ir::Report::request_page_trace_tables` (`lower/ext_request_trace.rs`).
    pub(crate) request_page_trace_tables: Vec<u32>,
}

fn table_object(ws: &Workspace, file: usize, name: &str) -> Option<usize> {
    match ws.resolve_ref(file, ObjKind::Table, &crate::types::qualified_parts(name)) {
        Resolution::Found(t) => Some(t),
        _ => None,
    }
}

/// What lowering needs to know about the object that declares the data items.
struct Owner<'a> {
    ws: &'a Workspace,
    members: &'a crate::members::MemberTable<'a>,
    file: usize,
    oi: usize,
    routine_at: &'a crate::lower::RoutineAt,
    /// Source offsets of the object's `column` sections, in source order: the index of an offset
    /// is the ordinal `pages::column_name` names the column's routine by.
    column_starts: Vec<usize>,
    /// (ordinal, routine index) of the synthetic routine of each column that has one.
    column_routines: HashMap<usize, usize>,
    /// The routine of a column's format expression that calls a procedure, by column ordinal (`pages::column_format_name`).
    format_routines: HashMap<usize, usize>,
    /// The syntax of each column's source expression, by column ordinal.
    column_syntax: HashMap<usize, ir::SourceSyntax>,
    /// The ordinals of the columns whose source is a call of a procedure (`source_calls_procedure`).
    column_calls: HashSet<usize>,
    /// The table of each global `Record` variable the object declares, by lower-case name.
    record_globals: HashMap<String, usize>,
    /// The object is a report, not a reportextension: only a report's own columns take a dotted item qualifier.
    report_itself: bool,
    /// Set by [`build`] from [`dotted_columns_on`]: the report's columns qualified with their own item's dotted name take their
    /// field, and the run is flagged.
    dotted_on: bool,
}

impl<'a> Owner<'a> {
    fn new(
        ws: &'a Workspace,
        members: &'a crate::members::MemberTable<'a>,
        file: usize,
        oi: usize,
        routine_at: &'a crate::lower::RoutineAt,
        obj: &ast::Object,
    ) -> Owner<'a> {
        let column_starts: Vec<usize> = crate::pages::column_sections(obj)
            .iter()
            .map(|s| usize::from(s.syntax().text_range().start()))
            .collect();
        let names: HashMap<String, usize> = column_starts
            .iter()
            .enumerate()
            .map(|(i, _)| (crate::pages::column_name(i), i))
            .collect();
        let mut column_routines = HashMap::default();
        let mut column_routine_nodes = HashMap::default();
        let format_names: HashMap<String, usize> = (0..column_starts.len())
            .map(|i| (crate::pages::column_format_name(i), i))
            .collect();
        let mut format_routines = HashMap::default();
        let mut column_syntax = HashMap::default();
        for r in ast::routines_in(obj.syntax()) {
            if let Some(&ordinal) = format_names.get(&r.name()) {
                if let Some(idx) = routine_at.get(&(oi, usize::from(r.syntax().text_range().start()))) {
                    format_routines.insert(ordinal, idx);
                }
            }
            if let Some(&ordinal) = names.get(&r.name()) {
                if let Some(idx) = routine_at.get(&(oi, usize::from(r.syntax().text_range().start()))) {
                    column_routines.insert(ordinal, idx);
                }
                column_syntax.insert(ordinal, source_syntax(&r));
                column_routine_nodes.insert(ordinal, r);
            }
        }
        // The global Record and Codeunit variables, by lower-case name: the object whose procedures a call of the variable names.
        let mut procedure_globals = HashMap::default();
        let mut record_globals = HashMap::default();
        for d in obj.var_decls() {
            let Some(t) = d.type_ref() else {
                continue;
            };
            let kind = match t.type_name().to_ascii_lowercase().as_str() {
                "record" => ObjKind::Table,
                "codeunit" => ObjKind::Codeunit,
                _ => continue,
            };
            if let Resolution::Found(target) = ws.resolve_ref(file, kind, &t.object_name_parts()) {
                for name in d.names() {
                    procedure_globals.insert(name.to_lowercase(), target);
                    if kind == ObjKind::Table {
                        record_globals.insert(name.to_lowercase(), target);
                    }
                }
            }
        }
        let has_procedure = |object: usize, name: &str| {
            members[object]
                .procedures
                .iter()
                .any(|p| p.name.eq_ignore_ascii_case(name))
        };
        let column_calls = column_routine_nodes
            .iter()
            .filter(|(_, r)| {
                source_calls_procedure(r, &|name| has_procedure(oi, name), &|var, name| {
                    procedure_globals
                        .get(&var.to_lowercase())
                        .is_some_and(|&t| has_procedure(t, name))
                })
            })
            .map(|(&ordinal, _)| ordinal)
            .collect();
        Owner {
            ws,
            members,
            file,
            oi,
            routine_at,
            column_starts,
            column_routines,
            format_routines,
            column_syntax,
            column_calls,
            record_globals,
            report_itself: obj.kind().eq_ignore_ascii_case("report"),
            dotted_on: false,
        }
    }

    /// `(table, field position)` of a source `Global.Field`, where `Global` is a global Record variable of the object.
    fn global_record_field(&self, source: &ColumnSource) -> Option<(usize, usize)> {
        let (var, member) = source.qualified()?;
        let table = *self.record_globals.get(&var.to_lowercase())?;
        let pos = self.members[table]
            .fields
            .iter()
            .position(|f| f.name.eq_ignore_ascii_case(member))?;
        Some((table, pos))
    }

    /// The columns declared directly in `sec` (a `dataitem` or an extension's `add`).
    fn columns(&self, sec: &ast::Section, table: Option<usize>) -> Vec<ir::ReportColumn> {
        sec.sections()
            .filter(|c| c.name().eq_ignore_ascii_case("column"))
            .map(|c| {
                let args = c.args();
                let name = args.first().cloned().unwrap_or_default();
                let start = usize::from(c.syntax().text_range().start());
                let ordinal = self.column_starts.iter().position(|&s| s == start);
                let routine = ordinal.and_then(|o| self.column_routines.get(&o).copied());
                let mut unsupported = None;
                let mut include_caption = false;
                let mut decimal_places = None;
                let mut option_caption_ml = None;
                let (mut auto_format_type, mut auto_format_expression) = (None, None);
                for p in c.properties() {
                    let value = p.value_text();
                    match p.name().to_ascii_lowercase().as_str() {
                        // corpus:"Probe Col SaveAs"/Seed, corpus:"Probe Col SaveAs"/DatasetText, corpus:"Probe Col SaveAs"/Between: `true` adds the label.
                        "includecaption" => match value.trim().to_ascii_lowercase().as_str() {
                            "true" => include_caption = true,
                            "false" => {}
                            other => {
                                unsupported.get_or_insert(format!("column {name}: IncludeCaption = {other}"));
                            }
                        },
                        "decimalplaces" => decimal_places = Some(value.trim().to_string()),
                        "optioncaptionml" => option_caption_ml = Some(value.trim().to_string()),
                        "autoformattype" => auto_format_type = Some(value.trim().to_string()),
                        "autoformatexpression" => auto_format_expression = Some(value.trim().to_string()),
                        _ => {}
                    }
                }
                if unsupported.is_some() {
                } else if args.len() != 2 {
                    unsupported = Some(format!("column {name} does not state exactly a name and a source"));
                } else if routine.is_none() {
                    unsupported = Some(format!("column {name} has no routine"));
                } else if let Some(p) = c
                    .properties()
                    .find(|p| !FORMAT_ONLY_COLUMN_PROPERTIES.contains(&p.name().to_ascii_lowercase().as_str()))
                {
                    // Every other column property (IncludeCaption, BlankZero, ...) changes what the
                    // dataset carries for the column; no test pins any of them.
                    unsupported = Some(format!(
                        "column {name} states the property {} (its effect on the dataset is not pinned)",
                        p.name()
                    ));
                }
                // A source that is one field of the item's table: its properties decide how a
                // Decimal is formatted.
                let field = table.and_then(|t| {
                    let source = crate::scan::unquote_double(args.get(1)?);
                    self.members[t]
                        .fields
                        .iter()
                        .position(|f| f.name.eq_ignore_ascii_case(&source))
                });
                // `Item.Field` on the item's own table (corpus:table:"BC Blob Row", corpus:report:"BC Xml Blob Columns", corpus:report:"BC Xml Blob CalcFields", corpus:report:"BC Xml Company Picture": `Row.Data`). The split
                // skips a dot inside a quoted name; a qualifier that holds one names its own item's field only when `build`
                // admits the report's dotted columns (`dotted_columns_on`), else it names no field. Another item's dotted
                // name takes main's rule, as an undotted one does (`caption_sources`).
                let source = ColumnSource::of(&c);
                // (position, the names as declared) of `Item.Field`.
                let item_field = table.and_then(|t| {
                    let item = crate::scan::unquote_double(sec.args().first()?);
                    let (qualifier, member) = source.qualified()?;
                    let fields = &self.members[t].fields;
                    if qualifier.contains('.') {
                        let pos = fields.iter().position(|f| f.name == member);
                        return pos
                            .filter(|_| self.dotted_on && qualifier == item)
                            .map(|pos| (pos, true));
                    }
                    if !qualifier.eq_ignore_ascii_case(&item) {
                        return None;
                    }
                    let pos = fields.iter().position(|f| f.name.eq_ignore_ascii_case(member))?;
                    Some((pos, qualifier == item && fields[pos].name == member))
                });
                // A bare field or `Item.Field` written with the names as declared, of the report itself: the rule of a
                // measured shape (`column_source::measured_field`).
                let written = match (field, item_field) {
                    (Some(pos), _) if table.is_some_and(|t| self.members[t].fields[pos].name == source.parts[0]) => {
                        Some((pos, column_source::Written::Bare))
                    }
                    (None, Some((pos, true))) => Some((pos, column_source::Written::Qualified)),
                    _ => None,
                };
                let measured_field = match (table, written) {
                    (Some(t), Some((pos, how))) if self.report_itself => {
                        column_source::measured_field(&self.members[t].fields[pos], t, &c, how)
                    }
                    _ => ir::MeasuredField::None,
                };
                let item_field = item_field.map(|(pos, _)| pos);
                // The field whose DecimalPlaces decide the `decimalformatter`: the bare field, `Item.Field` of the own item, or
                // `Global.Field` of a global Record variable of the object (corpus:"RPT DecCol Tests"/Dataset_Decimal_StoredField_RoundOf1
                // `Row.D05`, corpus:"RPT DecCol Tests"/Dataset_Decimal_NeverStored_GlobalRecordFields `RecLiteral.D05`). A field of another data item keeps the default.
                let places = match (field, item_field) {
                    (Some(f), _) | (None, Some(f)) => table.map(|t| (t, f)),
                    _ => self.global_record_field(&source),
                };
                ir::ReportColumn {
                    name,
                    routine,
                    format_routine: ordinal.and_then(|o| self.format_routines.get(&o).copied()),
                    unsupported,
                    field,
                    item_field,
                    include_caption,
                    stated_properties: c.properties().map(|p| p.name().to_ascii_lowercase()).collect(),
                    // A bare field or one written with the own data item's name (also one named like its table,
                    // corpus:"LT P138 Col Caption Tests"/QS_Labels_DataItemNamedLikeTable); other items are resolved by `caption_sources`.
                    caption_table: field.or(item_field).and(table),
                    caption_field: field.or(item_field),
                    value_unsupported: None,
                    decimal_places,
                    option_caption_ml,
                    auto_format_type,
                    auto_format_expression,
                    source_syntax: ordinal
                        .and_then(|o| self.column_syntax.get(&o).copied())
                        .unwrap_or_default(),
                    source_calls_procedure: ordinal.is_some_and(|o| self.column_calls.contains(&o)),
                    places_table: places.map(|p| p.0),
                    places_field: places.map(|p| p.1),
                    measured_field,
                }
            })
            .collect()
    }
}

/// The syntax of the source expression of a column routine (`exit(<source>)`, `pages.rs`): one name, two names joined by a dot,
/// or anything else (parentheses, an operator, an index, a call with an argument list, a literal).
fn source_syntax(r: &ast::Routine) -> ir::SourceSyntax {
    let source = r
        .body()
        .and_then(|b| b.children().find(|n| n.kind() == SyntaxKind::ExitStmt))
        .and_then(|e| e.children().next());
    let Some(source) = source else {
        return ir::SourceSyntax::Other;
    };
    let is_name = |n: &al_syntax::SyntaxNode| n.kind() == SyntaxKind::NameRef;
    match source.kind() {
        SyntaxKind::NameRef => ir::SourceSyntax::Name,
        SyntaxKind::MemberExpr => {
            let parts: Vec<_> = source.children().collect();
            if parts.len() == 2 && parts.iter().all(is_name) {
                ir::SourceSyntax::Member
            } else {
                ir::SourceSyntax::Other
            }
        }
        _ => ir::SourceSyntax::Other,
    }
}

/// Whether the source expression of a column routine is a call of a procedure of the report (`own_procedure`) or of a global Record or
/// Codeunit variable's object (`global_procedure`: variable name, procedure name), with an argument list or without
/// (`Fail(Row.Id)`, `Fail()`, `Fail`, `Meth.Fail`): the error of such a source is wrapped by the platform.
fn source_calls_procedure(
    r: &ast::Routine,
    own_procedure: &dyn Fn(&str) -> bool,
    global_procedure: &dyn Fn(&str, &str) -> bool,
) -> bool {
    let source = r
        .body()
        .and_then(|b| b.children().find(|n| n.kind() == SyntaxKind::ExitStmt))
        .and_then(|e| e.children().next());
    source.is_some_and(|s| {
        let callee = if s.kind() == SyntaxKind::CallExpr {
            s.first_child()
        } else {
            Some(s)
        };
        callee.is_some_and(|n| names_procedure(&n, own_procedure, global_procedure))
    })
}

/// Whether `n` is the name of a procedure: a bare name, or `Receiver.Name`.
fn names_procedure(
    n: &al_syntax::SyntaxNode,
    own_procedure: &dyn Fn(&str) -> bool,
    member_procedure: &dyn Fn(&str, &str) -> bool,
) -> bool {
    let is_name = |n: &al_syntax::SyntaxNode| n.kind() == SyntaxKind::NameRef;
    let text = |n: &al_syntax::SyntaxNode| n.text().to_string().trim().trim_matches('"').to_string();
    match n.kind() {
        SyntaxKind::NameRef => own_procedure(&text(n)),
        SyntaxKind::MemberExpr => match n.children().collect::<Vec<_>>().as_slice() {
            [var, name] if is_name(var) && is_name(name) => member_procedure(&text(var), &text(name)),
            _ => false,
        },
        _ => false,
    }
}

/// An enclosing data item a `DataItemLinkReference` names: its index and its table.
type EnclosingItem = (Option<usize>, Option<usize>);

/// The IR of one data item. `parent_table` is the table of the item it is nested under.
fn item_ir(
    o: &Owner,
    raw: &RawItem,
    slot: Option<usize>,
    parent: Option<usize>,
    parent_table: Option<usize>,
    // The enclosing data item a `DataItemLinkReference` names: its index and its table.
    enclosing: &dyn Fn(&str) -> Option<EnclosingItem>,
    reasons: &mut Vec<String>,
) -> ir::ReportItem {
    let sec = &raw.section;
    let trigger = |name: &str| {
        sec.triggers()
            .find(|t| t.name().eq_ignore_ascii_case(name))
            .and_then(|t| o.routine_at.get(&(o.oi, usize::from(t.syntax().text_range().start()))))
    };
    let table = table_object(o.ws, o.file, &raw.table);
    if slot.is_none() || table.is_none() {
        reasons.push(format!(
            "dataitem {}: {}",
            raw.name,
            o.ws.outside_workspace(ObjKind::Table, &raw.table)
        ));
    }
    let prop = |n: &str| {
        sec.properties()
            .find(|p| p.name().eq_ignore_ascii_case(n))
            .map(|p| p.value_text())
    };
    let mut link = Vec::new();
    // `DataItemLinkReference = Name` links the fields to the named enclosing data item's row, not the
    // parent's (corpus:"Probe DataItemLinkReference").
    let mut link_item = None;
    let mut reference_resolved = false;
    let mut parent_table = parent_table;
    if let Some(name) = prop("DataItemLinkReference") {
        let name = crate::scan::unquote_double(name.trim());
        match enclosing(&name) {
            Some((idx, table)) => {
                link_item = idx;
                reference_resolved = true;
                parent_table = table;
            }
            None => reasons.push(format!(
                "dataitem {}: DataItemLinkReference `{name}` names no data item this one is nested under (an item a reportextension adds cannot name one yet)",
                raw.name
            )),
        }
    }
    let referenced_unknown = prop("DataItemLinkReference").is_some() && !reference_resolved;
    if let Some(text) = prop("DataItemLink").filter(|_| !referenced_unknown) {
        match parent_table.zip(table) {
            None => reasons.push(format!(
                "dataitem {}: DataItemLink needs an enclosing data item",
                raw.name
            )),
            Some((parent_table, own_table)) => {
                for pair in crate::scan::split_double(&text, ',') {
                    let parts = crate::scan::split_double(&pair, '=');
                    let own = parts.first().map(|p| crate::scan::unquote_double(p));
                    let other = parts.get(1).map(|p| p.trim()).and_then(|p| {
                        let low = p.to_ascii_lowercase();
                        (low.starts_with("field(") && p.ends_with(')'))
                            .then(|| crate::scan::unquote_double(&p[6..p.len() - 1]))
                    });
                    let own_pos = own.as_ref().and_then(|n| {
                        o.members[own_table]
                            .fields
                            .iter()
                            .position(|x| x.name.eq_ignore_ascii_case(n))
                    });
                    let other_pos = other.as_ref().and_then(|n| {
                        o.members[parent_table]
                            .fields
                            .iter()
                            .position(|x| x.name.eq_ignore_ascii_case(n))
                    });
                    match (own_pos, other_pos) {
                        (Some(a), Some(b)) => link.push((a, b)),
                        _ => reasons.push(format!(
                            "dataitem {}: DataItemLink entry `{}` is not understood",
                            raw.name,
                            pair.trim()
                        )),
                    }
                }
            }
        }
    }
    // `CalcFields = A, "B C"`: the FlowFields to calculate for each row (corpus:"LT PnH Link Tests":
    // CalcFields_Property_CalculatesTheFlowField pins one field of a top-level item).
    let mut calc_fields = Vec::new();
    if let Some(text) = prop("CalcFields") {
        for name in crate::scan::split_double(&text, ',') {
            let name = crate::scan::unquote_double(name.trim());
            let pos = table.and_then(|t| {
                o.members[t]
                    .fields
                    .iter()
                    .position(|x| x.name.eq_ignore_ascii_case(&name))
            });
            match pos {
                Some(p) => calc_fields.push(p),
                None => reasons.push(format!(
                    "dataitem {}: CalcFields names `{name}`, which is not a field of the item's table",
                    raw.name
                )),
            }
        }
    }
    ir::ReportItem {
        calc_fields,
        name: raw.name.clone(),
        parent,
        slot,
        table,
        view: prop("DataItemTableView"),
        request_filter_fields: prop("RequestFilterFields"),
        link,
        link_item,
        on_pre: trigger("OnPreDataItem"),
        on_after_get: trigger("OnAfterGetRecord"),
        on_post: trigger("OnPostDataItem"),
        columns: o.columns(sec, table),
        print_only_if_detail: prop("PrintOnlyIfDetail").is_some_and(|v| v.trim().eq_ignore_ascii_case("true")),
        max_iteration: prop("MaxIteration")
            .and_then(|v| v.trim().parse::<u32>().ok())
            .filter(|n| *n > 0),
        stated_properties: sec.properties().map(|p| p.name().to_ascii_lowercase()).collect(),
    }
}

/// The field whose Caption an `IncludeCaption` column shows when its source is `Item.Field` of another data item: the parent, a
/// child, or an earlier top-level item when both are top-level (corpus:report:"LT QS Cap Same Name",
/// QS_Labels_DataItemNamedLikeTable, QS_Labels_WhenNoRows; P138_Labels_OfQualifiedSources for the parent). Any other item (a
/// grandparent, a later sibling, a nested sibling) is not pinned and keeps the column refused.
fn caption_sources(members: &crate::members::MemberTable, raw: &[RawItem], items: &mut [ir::ReportItem]) {
    for i in 0..items.len() {
        let sections: Vec<ast::Section> = raw[i]
            .section
            .sections()
            .filter(|c| c.name().eq_ignore_ascii_case("column"))
            .collect();
        for (k, sec) in sections.iter().enumerate() {
            if k >= items[i].columns.len() {
                break;
            }
            let source = ColumnSource::of(sec);
            let Some((qualifier, member)) = source.qualified() else {
                continue;
            };
            let Some(j) = raw.iter().position(|r| r.name.eq_ignore_ascii_case(qualifier)) else {
                continue;
            };
            // A field of a data item nested below the column's own: BC writes the value that item's first row holds
            // (QS_Columns_DataItemNamedLikeTable: `FromChild` of R1 is `child of R1`), and what it writes for a row with several
            // children or after a later row is not pinned. The value is refused, the label is not.
            let mut up = raw[j].parent;
            while let Some(a) = up {
                if a == i {
                    items[i].columns[k].value_unsupported = Some(format!(
                        "column {} reads a field of the data item {} nested below its own (when BC reads it is not implemented)",
                        items[i].columns[k].name, raw[j].name
                    ));
                    break;
                }
                up = raw[a].parent;
            }
            let c = &items[i].columns[k];
            if !c.include_caption || c.caption_field.is_some() {
                continue;
            }
            let related = raw[i].parent == Some(j)
                || raw[j].parent == Some(i)
                || (raw[i].parent.is_none() && raw[j].parent.is_none() && j < i);
            let Some(t) = items[j].table.filter(|_| related) else {
                continue;
            };
            let pos = members[t]
                .fields
                .iter()
                .position(|f| f.name.eq_ignore_ascii_case(member));
            if let Some(pos) = pos {
                let c = &mut items[i].columns[k];
                c.caption_table = Some(t);
                c.caption_field = Some(pos);
            }
        }
    }
}

fn object_trigger(o: &Owner, obj: &ast::Object, name: &str) -> Option<usize> {
    obj.triggers()
        .find(|t| t.name().eq_ignore_ascii_case(name))
        .and_then(|t| o.routine_at.get(&(o.oi, usize::from(t.syntax().text_range().start()))))
}

/// The procedures of a report whose request page states `SourceTable` that name `Rec` or `xRec` (by token: a local of that
/// name counts too, which only refuses more).
fn request_rec_routines(o: &Owner, obj: &ast::Object) -> Vec<usize> {
    let has_rec = obj.sections().any(|s| {
        s.name().eq_ignore_ascii_case("requestpage")
            && s.properties().any(|p| p.name().eq_ignore_ascii_case("SourceTable"))
    });
    if !has_rec {
        return Vec::new();
    }
    obj.routines()
        .filter(|r| {
            r.syntax().descendants_with_tokens().any(|e| {
                e.as_token().is_some_and(|t| {
                    t.kind() == SyntaxKind::Ident
                        && (t.text().eq_ignore_ascii_case("rec") || t.text().eq_ignore_ascii_case("xrec"))
                })
            })
        })
        .filter_map(|r| o.routine_at.get(&(o.oi, usize::from(r.syntax().text_range().start()))))
        .collect()
}

/// The IR of report `cx.oi`. `reasons` are what the lowering of the item variables found.
pub fn build(cx: &Context, obj: &ast::Object, mut reasons: Vec<String>) -> ir::Report {
    let layout = cx.layout;
    let mut o = Owner::new(cx.ws, cx.members, cx.file, cx.oi, cx.routine_at, obj);
    o.dotted_on = column_source::dotted_columns_on(cx);
    let mut items: Vec<ir::ReportItem> = Vec::new();
    for raw in &layout.items {
        let slot = cx.slots.get(&raw.name.to_lowercase()).copied();
        let parent_table = raw.parent.and_then(|p| items.get(p).and_then(|i| i.table));
        let enclosing = |name: &str| {
            let mut at = raw.parent;
            while let Some(i) = at {
                if layout.items[i].name.eq_ignore_ascii_case(name) {
                    return Some((Some(i), items.get(i).and_then(|x| x.table)));
                }
                at = layout.items[i].parent;
            }
            None
        };
        let item = item_ir(&o, raw, slot, raw.parent, parent_table, &enclosing, &mut reasons);
        items.push(item);
    }
    caption_sources(cx.members, &layout.items, &mut items);
    column_source::parent_fields(cx.members, &layout.items, o.dotted_on, &mut items);
    reasons.extend(layout.reasons.iter().cloned());
    ir::Report {
        processing_only: layout.processing_only,
        use_request_page: layout.use_request_page,
        has_request_page: layout.has_request_page,
        transaction_type: layout.transaction_type.clone(),
        items,
        on_init: object_trigger(&o, obj, "OnInitReport"),
        on_pre: object_trigger(&o, obj, "OnPreReport"),
        on_post: object_trigger(&o, obj, "OnPostReport"),
        on_pre_rendering: object_trigger(&o, obj, "OnPreRendering"),
        extensions: cx.extensions.clone(),
        assumes: cx.extension_assumes.clone(),
        independent_extension_apps: cx.extensions_independent,
        dependency_items: false,
        request_flag_slot: cx.request_flag_slot,
        request_rec_routines: request_rec_routines(&o, obj),
        request_page_ok_only: cx.request_page_ok_only,
        request_page_ext_triggers: cx.request_page_ext.is_some(),
        request_page_ext_silent: cx.request_page_ext_silent,
        request_page_trace_tables: cx.request_page_trace_tables.clone(),
        request_page_assumes: cx.request_page_ext.clone().unwrap_or_default(),
        bare_processing_only: bare_processing_report(obj),
        output: layout.output.clone(),
        unsupported: reasons,
        extension_order: cx.extension_reasons.first().cloned(),
        caption: layout.caption.clone(),
        caption_attributes: layout.caption_attributes,
        format_region: layout.format_region.clone(),
        excel_multiple_data_sheets: layout.excel_multiple_data_sheets,
        dataset_limit: layout.dataset_limit,
        declares_globals: layout.declares_globals,
        about_title: layout.about_title.clone(),
        about_text: layout.about_text.clone(),
        layout: layout.default_layout,
        labels: layout.labels.clone(),
        dataset_unsupported: layout.dataset_reasons.clone(),
        layout_file_missing: layout.layout_file_missing,
        rendering_layouts: layout
            .rendering
            .iter()
            .map(|(name, kind, file, mime)| ir::RenderingLayout {
                name: name.clone(),
                kind: kind.clone(),
                file: file.clone(),
                path: resolve_layout_path(file),
                mime_type: mime.clone(),
            })
            .collect(),
        default_rendering_layout: layout.default_rendering.clone(),
        default_layout_kind: layout.default_layout_kind.clone(),
        layout_properties: layout.layout_properties.clone(),
        extension_layouts: layout.extension_layouts.clone(),
    }
}

/// `file` (a `LayoutFile` as written) relative to the app folder, `/` separators, `.` and `..` resolved (a layout file
/// is named from the app's root, as Pageworks writes `./src/X.pageworks` in `src/X.Report.al`).
fn resolve_layout_path(file: &str) -> String {
    let file = file.replace('\\', "/");
    let mut parts: Vec<&str> = Vec::new();
    for c in file.split('/') {
        match c {
            "" | "." => {}
            ".." => {
                parts.pop();
            }
            c => parts.push(c),
        }
    }
    parts.join("/")
}

/// A manifest edge, excluding the transitive visibility used for ordinary name lookup.
pub(crate) fn direct_report_dependency(ws: &Workspace, consumer: usize, owner: usize) -> bool {
    let (consumer, owner) = (ws.objects[consumer].app, ws.objects[owner].app);
    consumer != owner && ws.declares_dependency(consumer, &ws.apps[owner].id)
}

/// The data items of other report extensions a consumer extension may name (ADR-075): the pinned addlast shape of one owner
/// (`addlast_dependency_items`), else every measured item of every owner (`sibling_dependency_items`).
pub(crate) fn dependency_dataset_items(ws: &Workspace, extension: usize, base: usize) -> Vec<(usize, usize, RawItem)> {
    let addlast = addlast_dependency_items(ws, extension, base);
    if addlast.is_empty() {
        sibling_dependency_items(ws, extension, base)
    } else {
        addlast
    }
}

/// The items extensions of the consumer's own app and of the apps it depends on, directly or through others, add at any place,
/// each judged alone, whatever the number of extensions (assumption `report-dependency-sibling-items`). An item with a name
/// another item or a variable of the consumer has is not measured: the consumer's reference to one refuses.
fn sibling_dependency_items(ws: &Workspace, extension: usize, base: usize) -> Vec<(usize, usize, RawItem)> {
    let obj = ws.object_ast(extension);
    let own = ext_layout(&obj).items;
    let base_items = layout(&ws.object_ast(base), None).items;
    let owners: Vec<(usize, Vec<RawItem>)> = ws
        .extensions_of(base)
        .iter()
        .copied()
        .filter(|&e| e != extension && ws.usable(e))
        .map(|e| (e, ext_layout(&ws.object_ast(e)).items))
        .collect();
    let taken: Vec<String> = obj
        .var_decls()
        .chain(obj.request_page_var_decls())
        .flat_map(|v| v.names())
        .map(|name| name.to_lowercase())
        .chain(
            base_items
                .iter()
                .chain(&own)
                .chain(owners.iter().flat_map(|(_, items)| items))
                .map(|item| item.name.to_lowercase()),
        )
        .collect();
    let unique = |item: &RawItem| taken.iter().filter(|name| **name == item.name.to_lowercase()).count() == 1;
    let mut found = Vec::new();
    for (owner, items) in owners {
        if ws.app_sees(ws.objects[extension].app, ws.objects[owner].app) {
            found.extend(
                items
                    .into_iter()
                    .enumerate()
                    .filter(|(_, item)| unique(item))
                    .map(|(index, item)| (owner, index, item)),
            );
        }
    }
    found
}

/// The owner extension's data items a consumer extension may name (ADR-075), all or none. Pinned shape
/// (corpus:"RPT Dependency Tests"/Report_SaveAs_DependencyExtension_UsesOwnedDataItem, corpus:"RPT Dependency Tests"/Report_SaveAs_RisingDependencyExtension_UsesOwnedDataItem, corpus:"RPT Dependency Tests"/AssertDependencyDataset): exactly two extensions change the run and the
/// consumer's app depends directly on the owner's; the owner adds its items with addlast of a top-level base item
/// (corpus:reportextension:"RPT Dependency Adds Rows"); no owner item is temporary or shares its name with another
/// item or a variable the consumer sees; the consumer modifies an owner top item as `measured_dependency_modify` says.
/// Any other shape gives none here.
pub(crate) fn addlast_dependency_items(ws: &Workspace, extension: usize, base: usize) -> Vec<(usize, usize, RawItem)> {
    let mut changing = ws
        .extensions_of(base)
        .iter()
        .copied()
        .filter(|&e| ws.usable(e) && changes_a_run(&ws.object_ast(e)));
    let (Some(first), Some(second), None) = (changing.next(), changing.next(), changing.next()) else {
        return Vec::new();
    };
    let owner = if first == extension {
        second
    } else if second == extension {
        first
    } else {
        return Vec::new();
    };
    if !direct_report_dependency(ws, extension, owner) {
        return Vec::new();
    }
    let obj = ws.object_ast(extension);
    let consumer = ext_layout(&obj);
    let base_layout = layout(&ws.object_ast(base), None);
    let locals: Vec<_> = obj
        .var_decls()
        .chain(obj.request_page_var_decls())
        .flat_map(|v| v.names())
        .collect();
    let owner_items = ext_layout(&ws.object_ast(owner)).items;
    let distinct = |item: &RawItem| {
        owner_items
            .iter()
            .filter(|other| other.name.eq_ignore_ascii_case(&item.name))
            .count()
            == 1
            && !locals.iter().any(|name| name.eq_ignore_ascii_case(&item.name))
            && !base_layout
                .items
                .iter()
                .chain(&consumer.items)
                .any(|own| own.name.eq_ignore_ascii_case(&item.name))
    };
    let addlast_of_top_base_item = |item: &RawItem| {
        item.place == Place::Last
            && item.target.as_ref().is_some_and(|target| {
                base_layout
                    .items
                    .iter()
                    .any(|base| base.name.eq_ignore_ascii_case(target) && base.parent.is_none())
            })
    };
    let measured_owner = owner_items.iter().all(|item| {
        distinct(item) && !uses_temporary(&item.section) && (item.parent.is_some() || addlast_of_top_base_item(item))
    });
    let modifies_top = owner_items.iter().any(|item| {
        item.parent.is_none()
            && consumer
                .modifies
                .iter()
                .any(|(name, sec)| name.eq_ignore_ascii_case(&item.name) && measured_dependency_modify(sec))
    });
    if !(measured_owner && modifies_top) {
        return Vec::new();
    }
    owner_items
        .into_iter()
        .enumerate()
        .map(|(index, item)| (owner, index, item))
        .collect()
}

/// A consumer's `modify` of an owner's item as pinned (corpus:reportextension:"RPT Dependency Uses Added Rows"): no
/// property and exactly one trigger, OnAfterAfterGetRecord.
pub(crate) fn measured_dependency_modify(sec: &ast::Section) -> bool {
    let mut triggers = sec.triggers();
    sec.properties().next().is_none()
        && triggers
            .next()
            .is_some_and(|t| t.name().eq_ignore_ascii_case("OnAfterAfterGetRecord"))
        && triggers.next().is_none()
}

/// A consumer's `modify` of an item of `sibling_dependency_items`: one or more of the six triggers (corpus pull request 2717,
/// reportextension 68753 "RMI Modify Zeta" has all six on ServiceOrderLine and AssemblyLine), and no property other than
/// RequestFilterFields, which sets no filter on the item (corpus-pr3054:"RXI Tests" S02 to S05 and S11).
fn measured_sibling_modify(sec: &ast::Section) -> bool {
    sec.properties()
        .all(|p| p.name().eq_ignore_ascii_case("RequestFilterFields"))
        && sec.triggers().next().is_some()
}

/// Everything `build_ext` needs to know about the reportextension being lowered.
pub struct ExtContext<'a> {
    pub ws: &'a Workspace,
    pub members: &'a crate::members::MemberTable<'a>,
    pub file: usize,
    pub oi: usize,
    pub base: usize,
    pub base_layout: &'a Layout,
    /// The extended report's IR (its items' tables).
    pub base_items: &'a [ir::ReportItem],
    pub layout: &'a ExtLayout,
    pub dependencies: &'a [(usize, usize, RawItem)],
    pub prior_exts: &'a [Option<ir::ReportExt>],
    pub routine_at: &'a crate::lower::RoutineAt,
}

/// The slot of base item `i` in the extension's globals: the extension names the base items'
/// records first, then its own items (`ExtContext::base_items.len() + j`).
pub fn alias_slot(i: usize) -> usize {
    i
}

/// Whether an added item may carry `DataItemLinkReference`. Pinned (corpus:reportextension:"RPT Parent Link Extension", corpus:"RPT Parent Link Tests"/SaveXml_ExplicitParentLinks_SelectRelatedRows): an item
/// added with addbefore of a base sibling names its base parent, and an item nested in an added item names that item.
/// Pinned (corpus:"RPT Dependency Tests"/AssertDependencyDataset `after=2`; corpus:reportextension:"RPT Dependency Uses Added Rows"): an
/// item added with addafter of a nested item of a dependency's extension names that item's parent. Every other anchor
/// refuses.
fn pinned_link_anchor(
    raw: &RawItem,
    place: &ir::AddedPlace,
    base_parent: Option<usize>,
    parent: Option<usize>,
    foreign_parent: Option<ir::ForeignReportItem>,
) -> bool {
    (base_parent.is_some() && matches!(place, ir::AddedPlace::Before(ir::ItemAnchor::Base(_))))
        || (raw.target.is_none() && parent.is_some())
        || (base_parent.is_none()
            && foreign_parent.is_some()
            && matches!(place, ir::AddedPlace::After(ir::ItemAnchor::Foreign(_))))
}

fn has_explicit_reference(raw: &RawItem) -> bool {
    raw.section
        .properties()
        .any(|p| p.name().eq_ignore_ascii_case("DataItemLinkReference"))
}

// addbefore and addafter of the owner's item nested in its top item: pinned at
// corpus:"RPT Dependency Tests"/AssertDependencyDataset (`before|footer|after=2`). The pinned addafter item carries
// DataItemLinkReference (corpus:reportextension:"RPT Dependency Uses Added Rows"); one without it rests on the assumption
// `report-dependency-sibling-items`. An addbefore item with one refuses in `pinned_link_anchor` (the pinned one has none,
// corpus:reportextension:"RPT Dependency Uses Added Rows").
fn pinned_sibling(cx: &ExtContext, raw: &RawItem, anchor: ir::ItemAnchor) -> bool {
    let ir::ItemAnchor::Foreign(item) = anchor else {
        return true;
    };
    let Some(owner) = cx.prior_exts[item.extension].as_ref() else {
        return false;
    };
    (raw.place == Place::Before || (raw.place == Place::After && has_explicit_reference(raw)))
        && owner.added[item.item].item.parent.is_some_and(|p| {
            let parent = &owner.added[p];
            parent.base_parent.is_some() && parent.item.parent.is_none()
        })
}

/// Refuses item `j` of the extension if it has a DataItemLink without DataItemLinkReference and stands, directly or through
/// the extension's own items, at another extension's item: its parent is then not measured. `pinned_sibling` keeps what ran
/// before the assumption `report-dependency-sibling-items`.
fn refuse_implicit_link(
    cx: &ExtContext,
    j: usize,
    pinned_owner: bool,
    placement: impl Fn(&str) -> Option<ir::ItemAnchor>,
    reasons: &mut Vec<String>,
) {
    let mut root = &cx.layout.items[j];
    let has = |name: &str| root.section.properties().any(|p| p.name().eq_ignore_ascii_case(name));
    if !has("DataItemLink") || has("DataItemLinkReference") {
        return;
    }
    for own in cx.layout.items[..j].iter().rev() {
        if root.target.as_ref().is_some_and(|t| t.eq_ignore_ascii_case(&own.name)) {
            root = own;
        }
    }
    let anchor = root.target.as_deref().and_then(placement);
    if anchor.is_some_and(|a| matches!(a, ir::ItemAnchor::Foreign(_)) && !(pinned_owner && pinned_sibling(cx, root, a)))
    {
        reasons.push(format!(
            "dataitem {}: DataItemLink without DataItemLinkReference on an item at another extension's item is not pinned",
            cx.layout.items[j].name
        ));
    }
}

/// The IR of the `modify` section `sec` of data item `item`.
fn modify_ir(cx: &ExtContext, item: ir::ItemAnchor, sec: &ast::Section) -> ir::ReportExtModify {
    let trigger = |t: &str| {
        sec.triggers().find(|x| x.name().eq_ignore_ascii_case(t)).and_then(|x| {
            cx.routine_at
                .get(&(cx.oi, usize::from(x.syntax().text_range().start())))
        })
    };
    ir::ReportExtModify {
        item,
        request_filter_fields: sec
            .properties()
            .find(|p| p.name().eq_ignore_ascii_case("RequestFilterFields"))
            .map(|p| p.value_text().trim().to_string()),
        before: trigger("OnBeforeAfterGetRecord"),
        after: trigger("OnAfterAfterGetRecord"),
        before_pre: trigger("OnBeforePreDataItem"),
        after_pre: trigger("OnAfterPreDataItem"),
        before_post: trigger("OnBeforePostDataItem"),
        after_post: trigger("OnAfterPostDataItem"),
    }
}

/// The table of the data item an extension's `add(Item)` names.
fn target_table(base_items: &[ir::ReportItem], item: ir::ItemAnchor) -> Option<usize> {
    match item {
        ir::ItemAnchor::Base(i) => base_items[i].table,
        ir::ItemAnchor::Foreign(item) => item.table,
        ir::ItemAnchor::Added(_) => unreachable!("the target names a base or dependency item"),
    }
}

/// The item of the report the DataItemLinkReference of `raw` names among the items `raw` stands in: the parent, or any item
/// above it, at every place beside or in an item of the report, also through the extension's own items (assumption
/// `report-dependency-sibling-items`). `parent`: the own item `raw` stands in.
fn linked_ancestor(
    cx: &ExtContext,
    raw: &RawItem,
    added: &[ir::AddedItem],
    base_parent: Option<usize>,
    parent: Option<usize>,
) -> Option<usize> {
    let property = (raw.section.properties()).find(|p| p.name().eq_ignore_ascii_case("DataItemLinkReference"))?;
    let name = crate::scan::unquote_double(property.value_text().trim());
    let own = std::iter::successors(parent, |&k| added[k].item.parent).last();
    let above = base_parent.or_else(|| own.and_then(|k| added[k].base_parent));
    std::iter::successors(above, |&p| cx.base_items[p].parent)
        .find(|&p| cx.base_items[p].name.eq_ignore_ascii_case(&name))
}

/// The IR of the reportextension `cx.oi`, why it cannot run if it cannot, and whether it rests on the assumption
/// `report-dependency-sibling-items`.
pub fn build_ext(cx: &ExtContext, obj: &ast::Object) -> (ir::ReportExt, Vec<String>, bool) {
    let o = Owner::new(cx.ws, cx.members, cx.file, cx.oi, cx.routine_at, obj);
    let mut reasons = cx.layout.reasons.clone();
    let base_index = |name: &str| {
        cx.base_layout
            .items
            .iter()
            .position(|i| i.name.eq_ignore_ascii_case(name))
    };
    let n = cx.base_items.len();
    let foreign: Vec<_> = cx
        .dependencies
        .iter()
        .filter_map(|(extension, item, raw)| {
            let added = &cx.prior_exts[*extension].as_ref()?.added[*item];
            let reference = ir::ForeignReportItem {
                extension: *extension,
                item: *item,
                table: added.item.table,
            };
            (base_index(&raw.name).is_none()
                && !cx
                    .layout
                    .items
                    .iter()
                    .any(|own| own.name.eq_ignore_ascii_case(&raw.name)))
            .then_some((raw, reference))
        })
        .collect();
    let placement_index = |name: &str| {
        base_index(name).map(ir::ItemAnchor::Base).or_else(|| {
            foreign
                .iter()
                .find(|(raw, _)| raw.name.eq_ignore_ascii_case(name))
                .map(|(_, item)| ir::ItemAnchor::Foreign(*item))
        })
    };
    let foreign_item = |item: ir::ForeignReportItem| {
        &cx.prior_exts[item.extension]
            .as_ref()
            .expect("a foreign item was resolved")
            .added[item.item]
    };
    // The pinned uses of another extension's item (`addlast_dependency_items`): a `modify` of its top item with the one trigger,
    // added columns there, and `pinned_sibling`. Every other use sets `assumed`.
    let pinned_owner = !foreign.is_empty() && !addlast_dependency_items(cx.ws, cx.oi, cx.base).is_empty();
    let pinned_target = |anchor: ir::ItemAnchor| match anchor {
        ir::ItemAnchor::Foreign(p) => {
            let item = foreign_item(p);
            pinned_owner && item.base_parent.is_some() && item.item.parent.is_none() && item.foreign_parent.is_none()
        }
        _ => true,
    };
    let is_foreign = |anchor: ir::ItemAnchor| matches!(anchor, ir::ItemAnchor::Foreign(_));
    let mut assumed = false;
    let mut modifies = Vec::new();
    for (name, sec) in &cx.layout.modifies {
        match placement_index(name).filter(|item| !is_foreign(*item) || measured_sibling_modify(sec)) {
            Some(item) => {
                assumed |= is_foreign(item) && !(pinned_target(item) && measured_dependency_modify(sec));
                modifies.push(modify_ir(cx, item, sec));
            }
            None => reasons.push(format!("modify({name}): the report has no such data item")),
        }
    }
    if modifies
        .iter()
        .enumerate()
        .any(|(i, m)| modifies[..i].iter().any(|x| x.item == m.item))
    {
        reasons.push("two modify blocks for one data item (their order is not pinned)".into());
    }
    let mut added: Vec<ir::AddedItem> = Vec::new();
    for (j, raw) in cx.layout.items.iter().enumerate() {
        let mut base_parent = None;
        let mut foreign_parent = None;
        let mut parent = raw.parent;
        let mut place = ir::AddedPlace::Last;
        let parent_table = if let Some(target) = &raw.target {
            let anchor = if let Some(i) = base_index(target) {
                Some(ir::ItemAnchor::Base(i))
            } else {
                cx.layout.items[..j]
                    .iter()
                    .position(|x| x.name.eq_ignore_ascii_case(target))
                    .map(ir::ItemAnchor::Added)
                    .or_else(|| placement_index(target))
            };
            assumed |= anchor.is_some_and(|a| is_foreign(a) && !(pinned_owner && pinned_sibling(cx, raw, a)));
            match (&raw.place, anchor) {
                (Place::First | Place::Last, Some(ir::ItemAnchor::Foreign(item))) => {
                    foreign_parent = Some(item);
                    if raw.place == Place::First {
                        place = ir::AddedPlace::First;
                    }
                    item.table
                }
                // `addfirst(Parent)` and `addlast(Parent)` name the parent.
                (Place::First | Place::Last, Some(ir::ItemAnchor::Base(i))) => {
                    base_parent = Some(i);
                    if raw.place == Place::First {
                        place = ir::AddedPlace::First;
                    }
                    cx.base_items[i].table
                }
                (Place::First | Place::Last, Some(ir::ItemAnchor::Added(k))) => {
                    parent = Some(k);
                    if raw.place == Place::First {
                        place = ir::AddedPlace::First;
                    }
                    added[k].item.table
                }
                (Place::Before | Place::After, Some(a)) => {
                    place = if raw.place == Place::Before {
                        ir::AddedPlace::Before(a)
                    } else {
                        ir::AddedPlace::After(a)
                    };
                    match a {
                        ir::ItemAnchor::Base(i) => match cx.base_items[i].parent {
                            Some(p) => {
                                base_parent = Some(p);
                                cx.base_items[p].table
                            }
                            None => {
                                reasons.push(format!(
                                    "{target} is a top-level data item: addbefore and addafter cannot name it"
                                ));
                                None
                            }
                        },
                        ir::ItemAnchor::Added(k) => {
                            base_parent = added[k].base_parent;
                            foreign_parent = added[k].foreign_parent;
                            parent = added[k].item.parent;
                            match (base_parent, parent, foreign_parent) {
                                (Some(p), _, _) => cx.base_items[p].table,
                                (_, Some(q), _) => added[q].item.table,
                                (_, _, Some(p)) => p.table,
                                _ => None,
                            }
                        }
                        ir::ItemAnchor::Foreign(item) => {
                            let anchor = foreign_item(item);
                            base_parent = anchor.base_parent;
                            let owner = cx.prior_exts[item.extension]
                                .as_ref()
                                .expect("a foreign item was resolved");
                            foreign_parent = anchor.foreign_parent.or_else(|| {
                                anchor.item.parent.map(|parent| ir::ForeignReportItem {
                                    extension: item.extension,
                                    item: parent,
                                    table: owner.added[parent].item.table,
                                })
                            });
                            base_parent
                                .and_then(|p| cx.base_items[p].table)
                                .or_else(|| foreign_parent.and_then(|p| p.table))
                        }
                    }
                }
                _ => {
                    reasons.push(format!("add...({target}): the report has no such visible data item"));
                    None
                }
            }
        } else {
            raw.parent.and_then(|p| added.get(p).and_then(|a| a.item.table))
        };
        let has_link = raw
            .section
            .properties()
            .any(|p| p.name().eq_ignore_ascii_case("DataItemLink"));
        let ancestor = has_link
            .then(|| linked_ancestor(cx, raw, &added, base_parent, parent))
            .flatten();
        // The last item in another extension's item, linked to that item.
        let in_foreign = has_link && raw.place == Place::Last && base_parent.is_none() && foreign_parent.is_some();
        let enclosing = |name: &str| {
            // Issue #7904 and corpus PR #1358: corpus:reportextension:"RPT Parent Link Extension".
            let anchor = base_parent
                .map(|p| (Some(p), cx.base_items[p].name.as_str()))
                .or_else(|| parent.map(|p| (None, cx.layout.items[p].name.as_str())))
                .or_else(|| foreign_parent.map(|p| (None, foreign_item(p).item.name.as_str())));
            anchor
                .filter(|(_, parent)| has_link && parent.eq_ignore_ascii_case(name))
                .map(|(index, _)| (index, parent_table))
                .or_else(|| ancestor.map(|p| (Some(p), cx.base_items[p].table)))
        };
        let item = item_ir(&o, raw, Some(n + j), parent, parent_table, &enclosing, &mut reasons);
        let pinned = pinned_link_anchor(raw, &place, base_parent, parent, foreign_parent);
        assumed |= ancestor.is_some_and(|p| !pinned || Some(p) != base_parent);
        assumed |= in_foreign && has_explicit_reference(raw);
        if has_explicit_reference(raw) && ancestor.is_none() && !in_foreign && !pinned {
            reasons.push(format!(
                "dataitem {}: DataItemLinkReference on an item added by addfirst, addlast or addafter is not pinned",
                raw.name
            ));
        }
        refuse_implicit_link(cx, j, pinned_owner, placement_index, &mut reasons);
        added.push(ir::AddedItem {
            item,
            base_parent,
            foreign_parent,
            place,
        });
    }
    // An extension that only places its own items in or beside another extension's item reads that item's record too
    // (corpus-pr3054:"RXI Tests"/I08_ConsumerNestsUnderItem).
    let names = |item: ir::ForeignReportItem| {
        let anchor = ir::ItemAnchor::Foreign(item);
        modifies.iter().any(|m| m.item == anchor)
            || (cx.layout.adds.iter()).any(|(name, _)| placement_index(name) == Some(anchor))
            || added.iter().any(|a| {
                a.foreign_parent == Some(item)
                    || matches!(a.place, ir::AddedPlace::Before(x) | ir::AddedPlace::After(x) if x == anchor)
            })
    };
    let aliases = (0..n)
        .filter(|&i| cx.base_items[i].slot.is_some())
        .map(|i| (ir::ItemAnchor::Base(i), alias_slot(i)))
        .chain(
            foreign
                .iter()
                .filter(|(_, item)| names(*item))
                .enumerate()
                .map(|(i, (_, item))| (ir::ItemAnchor::Foreign(*item), n + cx.layout.items.len() + i)),
        )
        .collect();
    let mut adds = Vec::new();
    for (name, sec) in &cx.layout.adds {
        match placement_index(name) {
            Some(item) => {
                assumed |= !pinned_target(item);
                adds.push(ir::ReportExtAdd {
                    item,
                    columns: o.columns(sec, target_table(cx.base_items, item)),
                });
            }
            None => reasons.push(format!("add({name}): the report has no such data item")),
        }
    }
    (
        ir::ReportExt {
            base: cx.base,
            on_pre: object_trigger(&o, obj, "OnPreReport"),
            on_post: object_trigger(&o, obj, "OnPostReport"),
            on_pre_rendering: object_trigger(&o, obj, "OnPreRendering"),
            aliases,
            modifies,
            added,
            adds,
            labels: cx.layout.labels.clone(),
        },
        reasons,
        assumed,
    )
}

/// The layouts the `rendering` section of a report declares.
pub fn layouts_of(obj: &ast::Object) -> Vec<ir::LayoutDecl> {
    obj.sections()
        .filter(|s| s.name().eq_ignore_ascii_case("rendering"))
        .flat_map(|r| r.sections().collect::<Vec<_>>())
        .filter(|l| l.name().eq_ignore_ascii_case("layout"))
        .map(|l| ir::LayoutDecl {
            name: l.args().first().cloned().unwrap_or_default(),
            properties: l.properties().map(|p| (p.name(), p.value_text())).collect(),
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn layout_of(src: &str) -> Layout {
        let parse = al_syntax::parse(src, &Default::default());
        let root = ast::SourceFile::cast(parse.syntax()).unwrap();
        layout(&root.objects().next().unwrap(), None)
    }

    #[test]
    fn the_rendering_section_lists_its_layouts_with_type_file_and_mime_type() {
        let l = layout_of(
            "report 1 R { DefaultRenderingLayout = Two; dataset { } rendering { layout(One) { Type = RDLC; LayoutFile = 'a.rdlc'; } layout(Two) { Type = Custom; LayoutFile = './src/b.x'; MimeType = 'application/x-b'; } } }",
        );
        assert_eq!(
            l.rendering,
            vec![
                (
                    "One".to_string(),
                    "rdlc".to_string(),
                    "a.rdlc".to_string(),
                    String::new()
                ),
                (
                    "Two".to_string(),
                    "custom".to_string(),
                    "./src/b.x".to_string(),
                    "application/x-b".to_string()
                ),
            ]
        );
        assert_eq!(l.default_rendering.as_deref(), Some("Two"));
        assert_eq!(resolve_layout_path("./src/../src/b.x"), "src/b.x");
    }

    #[test]
    fn an_extension_layout_property_is_served_in_the_measured_shapes_only() {
        let base = |props: &str| {
            layout_of(&format!(
                "report 1 R {{ UseRequestPage = false; {props} dataset {{ }} }}"
            ))
        };
        let none = base("");
        let rdlc = base("RDLCLayout = './a.rdlc';");
        let rdlc_one = vec![vec!["rdlc"]];
        // The shapes of the cells.
        assert!(ext_layouts_served(&none, &rdlc_one));
        assert!(ext_layouts_served(&none, &[vec!["rdlc"], vec!["rdlc"]]));
        assert!(ext_layouts_served(&none, &[vec!["word"]]));
        assert!(ext_layouts_served(&none, &[vec!["excel"]]));
        assert!(ext_layouts_served(&rdlc, &rdlc_one));
        // The neighbors keep main's answer: another kind over a base layout, two properties in one extension, two extensions of
        // different kinds, a request page that is not false, ProcessingOnly, a rendering section.
        assert!(!ext_layouts_served(&rdlc, &[vec!["word"]]));
        assert!(!ext_layouts_served(&base("WordLayout = './a.docx';"), &rdlc_one));
        assert!(!ext_layouts_served(&none, &[vec!["rdlc", "word"]]));
        assert!(!ext_layouts_served(&none, &[vec!["rdlc"], vec!["word"]]));
        assert!(!ext_layouts_served(&none, &[vec!["rdlc"], vec!["rdlc"], vec!["rdlc"]]));
        assert!(!ext_layouts_served(&none, &[]));
        let rendering = base("rendering { layout(One) { Type = RDLC; LayoutFile = 'a.rdlc'; } }");
        assert!(!ext_layouts_served(&rendering, &rdlc_one));
    }

    #[test]
    fn the_layout_properties_of_an_extension_are_listed_in_the_order_rdlc_word_excel() {
        let parse = al_syntax::parse(
            "reportextension 2 X extends R { ExcelLayout = 'a.xlsx'; RDLCLayout = 'a.rdlc'; }",
            &Default::default(),
        );
        let root = ast::SourceFile::cast(parse.syntax()).unwrap();
        let ext = root.objects().next().unwrap();
        let files = al_ir::report_layouts::layout_property_files(|n| object_property(&ext, n));
        assert_eq!(
            files,
            vec![("rdlc", "'a.rdlc'".to_string()), ("excel", "'a.xlsx'".to_string())]
        );
        assert!(ext_layout(&ext).reasons.is_empty());
    }

    #[test]
    fn the_dataset_is_walked_in_source_order_with_parents() {
        let l = layout_of(
            "report 1 R { ProcessingOnly = true; UseRequestPage = false; dataset { dataitem(A; Cust) { column(X; No) { } dataitem(B; Ledger) { DataItemLink = No = field(No); } } dataitem(C; Cust) { } } }",
        );
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
        let names: Vec<_> = l.items.iter().map(|i| (i.name.as_str(), i.parent)).collect();
        assert_eq!(names, vec![("A", None), ("B", Some(0)), ("C", None)]);
        assert!(l.processing_only);
        assert_eq!(l.use_request_page, Some(false));
    }

    #[test]
    fn what_the_corpus_does_not_pin_becomes_a_reason() {
        let l = layout_of(
            "report 1 R { ProcessingOnly = true; DefaultLayout = Word; dataset { dataitem(A; Cust) { Foo = Amount; trigger OnFoo() begin end; } } rendering { } }",
        );
        let all = l.reasons.join("; ");
        assert!(all.contains("property foo"), "{all}");
        assert!(all.contains("trigger onfoo"), "{all}");
        // A layout means the run renders: it is refused when it gets that far, not at declaration.
        let output = l.output.join("; ");
        assert!(output.contains("defaultlayout"), "{output}");
        assert!(output.contains("section rendering"), "{output}");
    }

    #[test]
    fn word_merge_data_item_refuses_the_rendering_run_not_the_declaration() {
        // Base Application "Reference No Label" (`WordMergeDataItem = "Item Reference"`) is named by
        // an action of the page Item Reference List that tests open without invoking it.
        let l = layout_of(
            "report 1 R { WordMergeDataItem = A; DefaultRenderingLayout = W; dataset { dataitem(A; Cust) { } } rendering { } }",
        );
        assert!(!l.reasons.join("; ").contains("wordmergedataitem"), "{:?}", l.reasons);
        assert!(l.output.join("; ").contains("wordmergedataitem"), "{:?}", l.output);
    }

    #[test]
    fn search_terms_are_inert_on_a_report() {
        // AdditionalSearchTerms only feeds the client's Tell Me search; no AL code or test client
        // reads it, like Caption and UsageCategory next to it (docs/owner-review.md).
        let l = layout_of(
            "report 1 R { ProcessingOnly = true; AdditionalSearchTerms = 'x'; AdditionalSearchTermsML = 'x'; dataset { dataitem(A; Cust) { } } }",
        );
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
        let l = ext_layout_of("reportextension 1 E extends R { AdditionalSearchTerms = 'x'; }");
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
    }

    #[test]
    fn access_by_permission_is_inert_on_a_report() {
        // AccessByPermission decides whether the client shows the report to a user, from a permission on a
        // table. Permissions are not modelled (ReadPermission is always true) and no AL code reads it
        // (docs/owner-review.md, issue 28).
        let l = layout_of(
            "report 1 R { ProcessingOnly = true; AccessByPermission = TableData Customer = R; dataset { dataitem(A; Cust) { } } }",
        );
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
        let l = ext_layout_of("reportextension 1 E extends R { AccessByPermission = TableData Customer = R; }");
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
    }

    #[test]
    fn procedures_next_to_added_data_items_and_variables_are_accepted() {
        // Pinned by corpus:"W3 ExtProc Probe": a procedure called through a report variable runs on the
        // extension's instance of that variable.
        let l = ext_layout_of(
            "reportextension 1 E extends R { dataset { addlast(A) { dataitem(B; Ledger) { } } } var G: Integer; procedure P() begin end; }",
        );
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
    }

    #[test]
    fn columns_added_next_to_a_column_stay_refused_but_data_items_are_placed() {
        // Where `addafter` puts a column is pinned by no corpus test.
        let l = ext_layout_of("reportextension 1 E extends R { dataset { addafter(A) { column(X; No) { } } } }");
        assert!(l.reasons.join(";").contains("addafter(A)"), "{:?}", l.reasons);
        // A data item is placed (corpus:"Probe Report Ext Placement").
        for kind in ["addfirst", "addlast", "addbefore", "addafter"] {
            let l = ext_layout_of(&format!(
                "reportextension 1 E extends R {{ dataset {{ {kind}(A) {{ dataitem(B; Ledger) {{ }} }} }} }}"
            ));
            assert!(l.reasons.is_empty(), "{kind}: {:?}", l.reasons);
            assert_eq!(l.items.len(), 1);
        }
        let l = ext_layout_of("reportextension 1 E extends R { dataset { addbefore(A) { dataitem(B; Ledger) { } } } }");
        assert_eq!(l.items[0].place, Place::Before);
        assert_eq!(l.items[0].target.as_deref(), Some("A"));
    }

    #[test]
    fn a_report_that_is_not_processing_only_renders_output() {
        let l = layout_of("report 1 R { dataset { dataitem(A; Cust) { } } }");
        assert!(l.output.join(";").contains("ProcessingOnly"), "{:?}", l.output);
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
    }

    #[test]
    fn the_request_page_is_noted_not_walked() {
        let l = layout_of("report 1 R { ProcessingOnly = true; requestpage { layout { } } }");
        assert!(l.has_request_page);
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
    }

    fn ext_layout_of(src: &str) -> ExtLayout {
        let parse = al_syntax::parse(src, &Default::default());
        let root = ast::SourceFile::cast(parse.syntax()).unwrap();
        ext_layout(&root.objects().next().unwrap())
    }

    #[test]
    fn an_extension_walk_finds_modify_blocks_and_added_items_with_their_targets() {
        let l = ext_layout_of(
            "reportextension 1 E extends R { dataset { modify(A) { trigger OnBeforeAfterGetRecord() begin end; } add(A) { column(X; No) { } } addlast(A) { dataitem(B; Ledger) { dataitem(C; Ledger) { } } } } trigger OnPreReport() begin end; }",
        );
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
        assert_eq!(l.modifies.len(), 1);
        let items: Vec<_> = l
            .items
            .iter()
            .map(|i| (i.name.as_str(), i.parent, i.target.as_deref()))
            .collect();
        assert_eq!(items, vec![("B", None, Some("A")), ("C", Some(0), None)]);
    }

    #[test]
    fn what_an_extension_may_not_do_becomes_a_reason() {
        let l = ext_layout_of(
            "reportextension 1 E extends R { dataset { addfirst(A) { column(X; No) { } } modify(A) { Caption = 'x'; trigger OnFoo() begin end; } } procedure P() begin end; var G: Integer; trigger OnInitReport() begin end; }",
        );
        let all = l.reasons.join("; ");
        assert!(all.contains("addfirst(A)"), "{all}");
        assert!(all.contains("property caption of modify(A)"), "{all}");
        assert!(all.contains("trigger onfoo"), "{all}");
        assert!(all.contains("trigger oninitreport"), "{all}");
    }

    fn syntax_of(source: &str) -> ir::SourceSyntax {
        let src = format!("codeunit 50100 C {{ procedure __column_0(): Variant begin exit({source}); end; }}");
        let parse = al_syntax::parse(&src, &Default::default());
        let root = ast::SourceFile::cast(parse.syntax()).unwrap();
        let obj = root.objects().next().unwrap();
        let r = ast::routines_in(obj.syntax()).into_iter().next().unwrap();
        source_syntax(&r)
    }

    /// Whether a column source is a call of a procedure of the report (`GetV`) or of a global variable's object (`Helper.GetV`), with an
    /// argument list or without; an operator around the call, parentheses, a field and another name are not (al-runner issue 6924).
    #[test]
    fn a_column_source_that_calls_a_procedure_is_told_from_a_field() {
        for (source, want) in [
            ("GetV(1, 2)", true),
            ("GetV()", true),
            ("GetV", true),
            ("Helper.GetV(1)", true),
            ("Helper.GetV()", true),
            ("Helper.GetV", true),
            ("Other()", false),
            ("Helper.Other()", false),
            ("Foo.GetV()", false),
            ("Helper.D05", false),
            ("D05", false),
            ("Row.D05", false),
            ("GetV() + 1", false),
            ("(GetV())", false),
            ("1.5", false),
        ] {
            let src = format!("codeunit 50100 C {{ procedure __column_0(): Variant begin exit({source}); end; }}");
            let parse = al_syntax::parse(&src, &Default::default());
            let root = ast::SourceFile::cast(parse.syntax()).unwrap();
            let obj = root.objects().next().unwrap();
            let r = ast::routines_in(obj.syntax()).into_iter().next().unwrap();
            let got = source_calls_procedure(&r, &|n| n.eq_ignore_ascii_case("GetV"), &|v, n| {
                v == "Helper" && n == "GetV"
            });
            assert_eq!(got, want, "{source}");
        }
    }

    /// The syntax of a column source (corpus:report:"RPT DecCol Stored" `D05`, corpus:report:"RPT DecCol Stored" `Row.D05`, corpus:report:"RPT DecCol Memory"
    /// `RecLiteral.D05`, corpus:report:"RPT DecCol Memory" `VarLiteral`; corpus:report:"RPT DecCol Stored" `D05 * 1` is an expression). The dataset no longer reads it (every shape is pinned,
    /// corpus:"RPT DecRound Source Tests").
    #[test]
    fn a_column_source_is_a_name_two_names_or_other() {
        use ir::SourceSyntax::{Member, Name, Other};
        for (source, want) in [
            ("D05", Name),
            ("\"Quantity Invoiced\"", Name),
            ("GetV", Name),
            ("Row.D05", Member),
            ("\"My Rec\".\"Unit Price\"", Member),
            ("Helper.GetV", Member),
            ("D05 * 1", Other),
            ("(V)", Other),
            ("-V", Other),
            ("Arr[1]", Other),
            ("GetV()", Other),
            ("Helper.GetV()", Other),
            ("A.B.C", Other),
            ("1.5", Other),
            ("'text'", Other),
        ] {
            assert_eq!(syntax_of(source), want, "{source}");
        }
    }

    /// A column source split at each dot outside quotes, each part unquoted; `qualified` only for exactly two names.
    #[test]
    fn a_column_source_splits_at_dots_outside_quotes() {
        let l = layout_of(
            "report 50100 R { dataset { dataitem(I; T) {
                column(A; Rec.D05) { } column(B; \"A.B\".\"C.D\") { } column(C; D05) { } column(D; A.B.C) { }
                column(E; \"Unit Amt.\") { } column(F; Rec.D05 * 2) { } column(G; \"A \"\"x\"\"\".F) { } } } }",
        );
        type Parsed = (Vec<String>, Option<(String, String)>);
        let sources: Vec<Parsed> = l.items[0]
            .section
            .sections()
            .map(|c| {
                let s = ColumnSource::of(&c);
                let q = s.qualified().map(|(a, b)| (a.to_string(), b.to_string()));
                (s.parts, q)
            })
            .collect();
        let pair = |a: &str, b: &str| Some((a.to_string(), b.to_string()));
        let parts = |p: &[&str]| p.iter().map(|s| s.to_string()).collect::<Vec<_>>();
        assert_eq!(sources[0], (parts(&["Rec", "D05"]), pair("Rec", "D05")));
        assert_eq!(sources[1], (parts(&["A.B", "C.D"]), pair("A.B", "C.D")));
        assert_eq!(sources[2], (parts(&["D05"]), None));
        assert_eq!(sources[3], (parts(&["A", "B", "C"]), None));
        assert_eq!(sources[4], (parts(&["Unit Amt."]), None));
        assert_eq!(sources[5], (parts(&["Rec", "D05 * 2"]), None));
        assert_eq!(sources[6], (parts(&["A \"x\"", "F"]), pair("A \"x\"", "F")));
    }
}
