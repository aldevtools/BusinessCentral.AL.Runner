//! The facts of the report a save renders: the default layout, how it is declared, the data items, the triggers and the
//! report extensions.

use super::Schema;
use super::facts::{DataItems, Decl, Declares, Extensions, Kind, Layout, LayoutFile, Triggers};

/// What the report declares, as the cells tell it apart.
pub(crate) struct ReportFacts {
    pub kind: Kind,
    pub layout: Layout,
    pub decl: Decl,
    pub declares: Declares,
    pub file: LayoutFile,
    pub processing_only: bool,
    pub data_items: DataItems,
    pub extensions: Extensions,
    pub triggers: Triggers,
    pub own_layout: bool,
    pub sole_layout: bool,
    pub init_triggers: bool,
    /// `stated_tree`, with no request page code but `OnOpenPage`.
    pub stated_tree: bool,
    /// Exactly one reportextension, which adds layouts and nothing else (`adds_nothing_to_the_run`).
    pub layouts_only_extension: bool,
    /// The data items of a run that writes no dataset row, when the tree has an item below a top-level one and every top-level
    /// item yields no row in a way corpus pull requests 1717, 1991 and 2013 measure (`tops_empty_at_once`), for a report with an item below a top-level one or with more than three items (two or three top-level
    /// items alone are the top-level cells); `None` otherwise. Applied after the run only
    /// (`Facts::with_rows`): a run that wrote rows keeps `data_items`.
    pub empty_tree: Option<DataItems>,
}

pub(crate) fn report_facts(program: &al_ir::Program, schema: &Schema) -> ReportFacts {
    let report = schema.report();
    let kind = match report.default_layout_kind.as_str() {
        "rdlc" => Kind::Rdlc,
        "word" => Kind::Word,
        "excel" => Kind::Excel,
        _ => Kind::Other,
    };
    let data_items = match report.items.as_slice() {
        [_] => DataItems::One,
        [top, inner] if top.parent.is_none() && inner.parent == Some(0) => DataItems::ParentAndChild,
        [a, b] if a.parent.is_none() && b.parent.is_none() => DataItems::TwoTopLevel,
        [a, b, c] if a.parent.is_none() && b.parent.is_none() && c.parent.is_none() => DataItems::ThreeTopLevel,
        _ if one_top_tree(program, report) => DataItems::OneTopTree,
        _ => DataItems::Other,
    };
    // A tree whose top-level items all yield no row (`tops_empty_at_once`); two or three top-level items without an item below
    // them are answered by the run's `Rows::Zero` and the top-level cells (corpus pull request 1508).
    let empty_tree = tops_empty_at_once(program, schema)
        .filter(|_| report.items.iter().any(|i| i.parent.is_some()) || report.items.len() > 3);
    // `ReportLayout::None`: no DefaultRenderingLayout, no DefaultLayout, no layout property and no layout section (al-sema
    // `reports::default_layout`), so a lone WordLayout property or a rendering section without DefaultRenderingLayout is a
    // layout of its own.
    let own_layout = report.layout != al_ir::ReportLayout::None;
    let extensions = match report.extensions.as_slice() {
        [] => Extensions::None,
        [e] if adds_columns_only(program, *e) => Extensions::OneAddingColumns,
        // Corpus pull request 1747, SaveAsTriggerErrorsReportExt.al at f19b3ef7: "SRX Rdlc Ext" :164-181, "SRX Word Ext"
        // :221-238, "SRX No Layout Ext" :639-656.
        [e] if adds_columns_and_on_pre_report(program, *e) => Extensions::OneAddingColumnsAndOnPreReport,
        // To a report with no layout of its own and a data item with a column (SaveAsTriggerErrors.al "SAE No Layout Rpt",
        // `column(N; Number)`; without a column `no_valid_layout` gives no ReportNoLayout either).
        [e] if adds_nothing_to_the_run(program, *e)
            && report.extension_layouts == ["word"]
            && !own_layout
            && report.items.iter().any(|i| !i.columns.is_empty()) =>
        {
            Extensions::OneAddingWordLayout
        }
        _ => Extensions::Other,
    };
    let triggers = if report.on_post.is_some() {
        Triggers::OnPost
    } else if report.on_init.is_some() || report.on_pre.is_some() || report.on_pre_rendering.is_some() {
        Triggers::WithoutOnPost
    } else {
        Triggers::None
    };
    // corpus pull request 1579 (reports/layouts-saveas/SaveAsTriggerErrors.al): its reports have no OnInitReport and no request
    // page; the Word, RDLC and Excel ones declare one layout, "SAE Processing Rpt" and "SAE No Layout Rpt" declare none. The
    // processing-only report of corpus:report:"LT PnH SaveAsPO" declares no layout, no OnInitReport and no request page; the Html hash
    // cells (`html_cell`) one layout.
    let sole_layout = report.layout_properties.is_empty()
        && report.rendering_layouts.len() == 1
        && report.extension_layouts.is_empty();
    let page = program.objects[schema.object].page.as_ref();
    let request_triggers_measured = page.is_none_or(measured_request_triggers);
    let init_triggers = report.on_init.is_some() || request_page_code(program, schema.object);
    ReportFacts {
        kind,
        layout: if report.layout == al_ir::ReportLayout::Rdlc {
            Layout::Rdlc
        } else {
            Layout::NotRdlc
        },
        decl: if report.default_rendering_layout.is_some() {
            Decl::Rendering
        } else {
            Decl::Legacy
        },
        // corpus:report:"RXD Decl Word", report 80040.
        declares: if report.rendering_layouts.is_empty() && report.layout_properties == ["rdlc", "word"] {
            Declares::WordAndRdlcProperties
        } else {
            Declares::Other
        },
        file: if report.layout_file_missing {
            LayoutFile::Missing
        } else {
            LayoutFile::Present
        },
        processing_only: report.processing_only,
        data_items,
        extensions,
        triggers,
        own_layout,
        sole_layout,
        init_triggers,
        stated_tree: request_triggers_measured && stated_tree(program, report),
        layouts_only_extension: matches!(report.extensions.as_slice(), [e] if adds_nothing_to_the_run(program, *e)),
        empty_tree,
    }
}

/// Whether the report's request page has code. A trigger a reportextension adds counts (`ir::Page::ext_triggers`), and
/// so does any extension of the request page, since none is measured (the runtime refuses an extension's OnInit where
/// the page's runs, `reports/request_unshown.rs`).
pub(super) fn request_page_code(program: &al_ir::Program, object: usize) -> bool {
    let page = program.objects[object].page.as_ref();
    page.is_some_and(|p| !p.triggers.is_empty() || !p.ext_triggers.is_empty() || !p.extensions.is_empty())
}

/// The request page triggers the trees of `stated_tree` are measured with: the page trigger `OnOpenPage` (corpus pull request
/// 2616, "RX Rvw Stated Tests"), and on its controls and actions `OnValidate`, `OnLookup`, `OnAssistEdit`, `OnDrillDown` and
/// `OnAction` (corpus pull request 2616, "RX Rvw Request Tests", reports 97263-97267). A save shows no request page, and BC
/// replaces the body of each. A trigger a report extension adds, and an extension of the request page, are not measured.
fn measured_request_triggers(page: &al_ir::Page) -> bool {
    const CONTROL: &[&str] = &["onvalidate", "onlookup", "onassistedit", "ondrilldown", "onaction"];
    page.ext_triggers.is_empty()
        && page.extensions.is_empty()
        && page.triggers.iter().all(|(name, _)| name == "onopenpage")
        && page
            .controls
            .iter()
            .all(|c| c.ext_triggers.is_empty() && c.triggers.iter().all(|(name, _)| CONTROL.contains(&name.as_str())))
}

/// `DataItemTableView` of the items on Integer below the top-level item of the reports of corpus pull request 1952
/// (reports/html-email-body/RxTreeFixtures.al, reports 80046-80057).
const TREE_VIEW_ONE: &str = "sorting(Number) where(Number = const(1))";

/// The data items of the trees of corpus pull request 1952 (RxTreeFixtures.al, reports 80048-80057: a fan of 2 and of 7, a chain of 3, a
/// middle item with 2 and with 7 items below it) and the trees of the local BC observation of review round 1 of issue 10585
/// (tests/neighbors/report-saveas-record-rgba-10585-review-r1: BC 27.5, 28.5 and 29.0, every one rendered the same static
/// text), whatever the depth and branching below the one top-level item:
/// - the report declares no label and no request page (`UseRequestPage = false`);
/// - the top-level item reads a table of the app that states no TableType, with no property but its columns;
/// - every item below it (two or more) is either an item on Integer that states `DataItemTableView` and no other property, through
///   exactly `TREE_VIEW_ONE`, or an item on a table of the app that states `DataItemLink` (and `DataItemLinkReference`) and no other
///   property, whatever the link's fields (the observation: the key of the item's table, another field, a link that matches no row, a
///   link to the top-level item through `DataItemLinkReference`) and the mix of both kinds;
/// - any item may declare item triggers (`OnPreDataItem`, `OnAfterGetRecord`, `OnPostDataItem`) and a column on a variable,
///   whatever the bodies: the run executes them and keeps what they write (corpus pull request 2616: RX Rvw Trigger Tests,
///   RX Rvw Trigger Action Tests), and the dataset is read after the run (`Rows`, `dataset_rgba`);
/// - no column has IncludeCaption or a property.
fn one_top_tree(program: &al_ir::Program, report: &al_ir::Report) -> bool {
    let plain_column = |i: &al_ir::ReportItem| {
        i.columns.iter().all(|c| {
            !c.include_caption
                && c.stated_properties.is_empty()
                && c.unsupported.is_none()
                && c.value_unsupported.is_none()
        })
    };
    fn stated(i: &al_ir::ReportItem) -> Vec<&str> {
        i.stated_properties.iter().map(String::as_str).collect()
    }
    let below = |i: &al_ir::ReportItem| {
        let integer = item_source(program, i, Some(TREE_VIEW_ONE)) && stated(i) == ["dataitemtableview"];
        let linked = app_table_without_type(program, i)
            && matches!(
                stated(i).as_slice(),
                ["dataitemlink"] | ["dataitemlink", "dataitemlinkreference"]
            );
        i.parent.is_some() && (integer || linked)
    };
    let [top, rest @ ..] = report.items.as_slice() else {
        return false;
    };
    rest.len() >= 2
        && top.parent.is_none()
        && app_table_without_type(program, top)
        && top.view.is_none()
        && stated(top).is_empty()
        && report.items.iter().all(plain_column)
        && rest.iter().all(below)
        && report.labels.is_empty()
        && report.use_request_page == Some(false)
        && !report.has_request_page
}

/// One top-level item with one or more items below it whose items, columns and report state properties corpus pull requests 2653
/// (reports/html-email-body/RxRvwShapeFixtures.al, reports 84843-84872), 2663 (RxRvwFormatFixtures.al, reports 80382-80392) and
/// 2616 (RxRvwFilledFixtures.al, reports 97250-97256) measure. Each property is one step; the depth, the number of items and which
/// properties stand together are no facts (reports 84870-84872 and 80392 state them together):
/// - the top-level item reads a table of the app that states no TableType and may state `DataItemTableView` (84843, 84844),
///   `RequestFilterFields` and `RequestFilterHeading` (84860), `PrintOnlyIfDetail` or `CalcFields` (corpus pull request 2616);
/// - an item below it on such a table may state `DataItemLink`, with or without `DataItemLinkReference` (84845-84847, 97256 states
///   no property at all), `DataItemTableView` (80390) and `UseTemporary` (80388, 80389, 80391, 97253-97255);
/// - an item below it on a table of the app with `TableType = Temporary` may state `DataItemLink`, `DataItemTableView` and
///   `UseTemporary`, or no property (corpus pull request 2722, reports 80336-80343; no report there states
///   `DataItemLinkReference` on such a table, and a top-level item on one is not measured);
/// - an item below it on Integer states `DataItemTableView`, and may state `DataItemLinkReference` (84848-84855, 84871);
/// - a column may state `IncludeCaption` (84863), `DecimalPlaces` (80387), `AutoFormatType` (80382; 1 and 2, and in 97250 0, 10
///   and 11) and `AutoFormatExpression`, blank (80383-80386) or filled by a constant, a field or a function (97250-97252);
/// - the report may declare OnInitReport (84866) and, as corpus pull request 2616 measures, OnPreReport; no other report
///   trigger. An OnInitReport or an OnPreReport that inserts a row is measured there too;
/// - the request page declares no other trigger than `measured_request_triggers` names; `SourceTable` is not read (reports 97268, 97269).
///
/// Not read, because the reports differ in it and BC replaces the body of each: the text of a view (the run applies it, and the dataset
/// is read after the run), labels (84861, 84862), `UseRequestPage` and a request page (84856-84859), `Caption`, `PreviewMode`,
/// `EnableHyperlinks` (84865), the values of the column properties and `WordMergeDataItem` (84864: the answer-used form holds the layout once per merge row, the statement
/// once; that is text of the render, which no AL code reads here). The bodies of item triggers are not read either (`one_top_tree`).
fn stated_tree(program: &al_ir::Program, report: &al_ir::Report) -> bool {
    const TOP: &[&str] = &[
        "dataitemtableview",
        "requestfilterfields",
        "requestfilterheading",
        "printonlyifdetail",
        "calcfields",
    ];
    const TABLE: &[&str] = &[
        "dataitemlink",
        "dataitemlinkreference",
        "dataitemtableview",
        "usetemporary",
    ];
    const TEMPORARY_TABLE: &[&str] = &["dataitemlink", "dataitemtableview", "usetemporary"];
    const INTEGER: &[&str] = &["dataitemlinkreference", "dataitemtableview"];
    const COLUMN: &[&str] = &[
        "includecaption",
        "autoformattype",
        "autoformatexpression",
        "decimalplaces",
    ];
    let only = |stated: &[String], measured: &[&str]| stated.iter().all(|p| measured.contains(&p.as_str()));
    let states = |i: &al_ir::ReportItem, name: &str| i.stated_properties.iter().any(|p| p == name);
    let below = |i: &al_ir::ReportItem| {
        let integer = item_source(program, i, i.view.as_deref())
            && states(i, "dataitemtableview")
            && only(&i.stated_properties, INTEGER);
        // A `DataItemLinkReference` without a `DataItemLink` is measured on Integer only.
        let table = match app_table_type(program, i) {
            Some(None) => {
                (states(i, "dataitemlink") || !states(i, "dataitemlinkreference")) && only(&i.stated_properties, TABLE)
            }
            Some(Some(al_ir::TableType::Temporary)) => only(&i.stated_properties, TEMPORARY_TABLE),
            _ => false,
        };
        i.parent.is_some() && (integer || table)
    };
    let [top, rest @ ..] = report.items.as_slice() else {
        return false;
    };
    let mut columns = report.items.iter().flat_map(|i| &i.columns);
    !rest.is_empty()
        && top.parent.is_none()
        && app_table_without_type(program, top)
        && only(&top.stated_properties, TOP)
        && rest.iter().all(below)
        && columns
            .all(|c| only(&c.stated_properties, COLUMN) && c.unsupported.is_none() && c.value_unsupported.is_none())
        && report.on_post.is_none()
        && report.on_pre_rendering.is_none()
}

/// How the top-level item yields no row (`top_empty_way`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Way {
    /// It calls `CurrReport.Break()` in OnPreDataItem.
    Break,
    /// It reads Integer through a view that matches no row.
    ViewEmpty,
    /// It reads a table of the app through no view and the table holds no row.
    TableEmpty,
}

/// The data items of a report whose every top-level item yields no row in one of the three ways (`Way`) corpus pull requests 1717,
/// 1991 and 2013 measure (reports/layouts-word-render/WrSaveAsNestedNoRows.al, WrSaveAsBranchNoRows.al and WrSaveAsMixedTops.al,
/// `top_empty_way`), whatever the tree below them and however many top-level items there are, in any mix and order (BC gives the
/// empty-report error exactly when no top-level item yields a row: WrSaveAsMixedTops.al:403-:693 the pairs, :1868-:2092 three and
/// four items):
/// - `TreeTopsBreak` when every top-level item breaks;
/// - `TreeTopsBreakAndView` when they yield no row in more than one way, a Break and an empty view among them (the RDLC layout
///   measures this mix, WrSaveAsMixedTops.al:2870-:2983);
/// - `TreeTopsEmpty` for every other way or mix.
///
/// Every item below a top-level one reads Integer through `DataItemTableView = where(Number = const(1))` and declares no
/// trigger, every item has a column, and the report declares no Labels block and no column with IncludeCaption. The run then
/// writes no dataset row, and runs no AL code of an item but the Break.
fn tops_empty_at_once(program: &al_ir::Program, schema: &Schema) -> Option<DataItems> {
    let report = schema.report();
    let below = report
        .items
        .iter()
        .filter(|i| i.parent.is_some())
        .all(|i| no_item_trigger(i) && item_source(program, i, Some(VIEW_ONE)));
    let plain = report
        .items
        .iter()
        .all(|i| !i.columns.is_empty() && i.columns.iter().all(|c| !c.include_caption))
        && report.labels.is_empty();
    let ways: Option<Vec<Way>> = report
        .items
        .iter()
        .filter(|i| i.parent.is_none())
        .map(|t| top_empty_way(program, schema, t))
        .collect();
    let ways = ways.filter(|w| below && plain && !w.is_empty())?;
    Some(if ways.iter().all(|w| *w == Way::Break) {
        DataItems::TreeTopsBreak
    } else if ways.contains(&Way::Break) && ways.contains(&Way::ViewEmpty) {
        DataItems::TreeTopsBreakAndView
    } else {
        DataItems::TreeTopsEmpty
    })
}

/// `DataItemTableView` of every item of the probe's reports but the empty top-level items (WrSaveAsNestedNoRows.al:64, :68,
/// :132, :136, :140, :366, :394, :423, :427; WrSaveAsBranchNoRows.al, every item).
const VIEW_ONE: &str = "where(Number = const(1))";

/// The three ways the probe's top-level item yields no row:
/// - on Integer through `VIEW_ONE`, declaring only OnPreDataItem, with no local variable and a body that is exactly
///   `CurrReport.Break()` (reports 91741 and 91743, WrSaveAsNestedNoRows.al:62-76, :130-149);
/// - on Integer through `DataItemTableView = where(Number = filter('1&2'))`, with no trigger (reports 91821 and 91823, :360-369,
///   :417-431);
/// - on a table of the app that states no TableType, with no view and no trigger (report 91822 on table 91820, :389-397,
///   :338-351); the save's row requires a run that wrote no dataset row, and this item has a column, so its table held no row.
fn top_empty_way(program: &al_ir::Program, schema: &Schema, top: &al_ir::ReportItem) -> Option<Way> {
    use al_builtins::builtin_id::ids;
    use al_ir::{Expr, Stmt};
    const VIEW_NONE: &str = "where(Number = filter('1&2'))";
    let breaks = top.on_pre.and_then(|r| program.objects[schema.object].routines.get(r)).is_some_and(|pre| {
        let body: Vec<&Stmt> = pre.body.stmts().iter().filter(|s| !matches!(s, Stmt::Pos(_))).collect();
        matches!(
            body.as_slice(),
            [Stmt::Expr(Expr::Builtin { id, receiver: None, args, .. })] if *id == ids::REPORT_BREAK_1 && args.is_empty()
        ) && pre.locals.is_empty()
    });
    let only_pre = top.on_after_get.is_none() && top.on_post.is_none();
    if breaks && only_pre && item_source(program, top, Some(VIEW_ONE)) {
        return Some(Way::Break);
    }
    if no_item_trigger(top) && item_source(program, top, Some(VIEW_NONE)) {
        return Some(Way::ViewEmpty);
    }
    (no_item_trigger(top) && top.view.is_none() && app_table_without_type(program, top)).then_some(Way::TableEmpty)
}

fn no_item_trigger(item: &al_ir::ReportItem) -> bool {
    item.on_pre.is_none() && item.on_after_get.is_none() && item.on_post.is_none()
}

/// Whether the data item reads the Integer table through exactly `view`.
fn item_source(program: &al_ir::Program, item: &al_ir::ReportItem, view: Option<&str>) -> bool {
    item.table.and_then(|t| program.objects[t].id) == Some(crate::reports::INTEGER_TABLE)
        && item.view.as_deref() == view
}

/// The `TableType` the data item's table states, when that table is one of the app's ids (below the platform's 2000000000):
/// `Some(None)` for a table that states none, `None` for any other source.
fn app_table_type(program: &al_ir::Program, item: &al_ir::ReportItem) -> Option<Option<al_ir::TableType>> {
    const PLATFORM_IDS: u32 = 2_000_000_000;
    let table = &program.objects[item.table?];
    table.id.filter(|id| *id < PLATFORM_IDS)?;
    Some(al_ir::ObjectFacts::of(table).table_type)
}

/// Whether the data item's table is one of the app's ids that states no TableType, as table 91820
/// (WrSaveAsNestedNoRows.al:338-351).
fn app_table_without_type(program: &al_ir::Program, item: &al_ir::ReportItem) -> bool {
    app_table_type(program, item) == Some(None)
}

/// Whether the reportextension (object index) only adds columns to the report's data items.
fn adds_columns_only(program: &al_ir::Program, ext: usize) -> bool {
    extension_shape(program, ext, false, |x| !x.adds.is_empty())
}

/// Whether the reportextension adds columns and an OnPreReport, and no OnPostReport, OnPreRendering, data item, label or `modify`.
fn adds_columns_and_on_pre_report(program: &al_ir::Program, ext: usize) -> bool {
    extension_shape(program, ext, true, |x| !x.adds.is_empty())
}

/// Whether the reportextension adds no column either: what it adds then is layouts (`ir::Report::extension_layouts`).
fn adds_nothing_to_the_run(program: &al_ir::Program, ext: usize) -> bool {
    extension_shape(program, ext, false, |x| x.adds.is_empty())
}

/// The reportextension has an OnPreReport exactly when `on_pre`, no OnPostReport, OnPreRendering, data item, label or `modify`, and `adds`
/// holds for its `add(Item)` blocks.
fn extension_shape(
    program: &al_ir::Program,
    ext: usize,
    on_pre: bool,
    adds: impl Fn(&al_ir::ReportExt) -> bool,
) -> bool {
    program.objects[ext].report_ext.as_ref().is_some_and(|x| {
        x.on_pre.is_some() == on_pre
            && x.on_post.is_none()
            && x.on_pre_rendering.is_none()
            && x.modifies.is_empty()
            && x.added.is_empty()
            && x.labels.is_empty()
            && adds(x)
    })
}

/// Whether every data item is as the false answers measured it (corpus:report:"RXD Decl Word"): it declares
/// no OnPreDataItem, OnAfterGetRecord or OnPostDataItem, and every column's source is a stored field of the item's own table
/// (`column(RowId; Id)`, `column(RowTxt; Txt)`), so a run before the false answer runs no AL code.
pub(super) fn data_items_as_measured_for_false(schema: &Schema, tables: &crate::tables::Tables) -> bool {
    schema.report().items.iter().all(|i| {
        let table = i.table.and_then(|t| tables.get(t)?.as_deref());
        i.on_pre.is_none()
            && i.on_after_get.is_none()
            && i.on_post.is_none()
            && i.columns.iter().all(|c| {
                c.unsupported.is_none()
                    && c.value_unsupported.is_none()
                    && c.field.and_then(|p| table?.fields.get(p)).is_some_and(|f| f.stored)
            })
    })
}
