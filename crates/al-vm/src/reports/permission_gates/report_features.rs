//! The features of a declaring report that cells of corpus PR 2136 measured (ReportInherentTwins.al at 7dd3814e1d, "LT RIT Twin
//! Tests", letters X, E, B, each equal to its twin without the property). `covered` serves a report only when every feature it has is
//! one of: rounds 1 to 5 (:6569-8680: OnInitReport absent, empty or logging; OnPre/OnPostReport calling a codeunit; item triggers; a
//! nested item with DataItemLink; column kinds; a request page; a reportextension; FCB, the combined cell), round 6 (:9172-11030: P1 to
//! P5 ProcessingOnly, R1 to R4 RDLC), round 7 (:12359-13147: C1, C2, S1, C3A to C3M) and round 10 (`LT RIT Twin10 Tests`,
//! ReportInherentTwins10Tests.al at 659d839750: the item structures of cells 1 to 10, 19 and 20, the bodies of cell 11, the request page
//! of 11c, the ProcessingOnly bodies of 22 to 27). It returns the `Starts` those cells made. Several features in one start form rest on
//! a combined cell (FCB; R4 and C2 for SaveAs; P1, P4 and C1 for Run) or on the chain of measured shapes (CLAUDE.md rule 3); a feature
//! without a cell refuses.
//!
//! Bodies are not read, except `init_body::measured` (OnInitReport) and the one walk of `quit_unmeasured`. The cells ran these effects
//! in an unlowered session, where the property adds no permission check to anything a body does, and in every one X, E and B equal N:
//! - OnPreReport (G2_11 and G2_11a :3377-:3667 of Twin10): a log call, an Insert, a Modify and a Delete of a table with and without
//!   `Commit`, and an error raised after them; G5_22 to G5_27 (:2963-:3153): OnPreReport and OnPostReport alone or both, in
//!   ProcessingOnly bodies that delete, read a query, call an interface with `Insert(true)`, show a message and ask a Confirm.
//! - OnPostReport (G2_11b1 to b4 :3677-:3887): a codeunit call, a read, a write and an error.
//! - the three item triggers (G2_11e :4100-:4190) and a reportextension's OnPreReport (G2_11d :4010-:4070), with a plain added column in FRX (ReportInherentTwins.al :7229 and on; `extensions_measured`).
//! - OnInitReport: empty, one call `Log.Add('init')` on a global codeunit variable of the report (no other expression gives the codeunit) of a public procedure with one unbounded Text parameter by value and no result, whose one statement is `Entries += Tag + '<literal>'` on an unbounded global Text of its codeunit, and that call followed by
//!   `CurrReport.Quit()`. No cell read another table, wrote, raised an error or has a `with` there, so such a body keeps main's refusal
//!   (`init_body`); a `Quit` keeps it too (`quit_unmeasured`).
//!
//! A form that would run a request page trigger (`Run(Id, true)`) is no start form of the gate (`Call::of_run`).

use super::twin_forms::Page;
use al_ir as ir;

/// The starts the cells of a report's features made (`Kind::serves` reads them).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Starts {
    /// Only features of rounds 1 to 5: the static `Report.Run(Id, false)`, and for RDLC the static `SaveAs` to Xml.
    Earlier,
    /// RDLC with a rendering section and no feature of round 6, whose items are top-level siblings over one table (G1_S1 to G1_S3,
    /// RN: Run, SaveAs without and with a RecordRef).
    EarlierSiblings,
    /// RDLC with a rendering section whose only feature of round 6 is a local procedure (G2_11 RN: `Run(Id, false)`; the SaveAs forms rest
    /// on the chain with R2 and R3).
    RenderedLocal,
    /// ProcessingOnly with a feature of round 6 that was run by `Report.Run`: the static `Report.Run(Id, false)` (P1, P3, P4, P5).
    StaticRun,
    /// ProcessingOnly with a public procedure: a variable's `Run` after its procedure and `UseRequestPage(false)` (P2).
    VariableRun,
    /// ProcessingOnly with a public procedure and other features of round 6: the static `Run(Id, false)` and the variable of P2 (C1).
    StaticAndVariableRun,
    /// RDLC with a feature of round 6: the static `SaveAs` to Xml (R1 to R4).
    StaticSaveXml,
    /// RDLC with a temporary item at the top level (R8): the static `SaveAs` to Xml with a RecordRef, no cell ran it without one.
    StaticSaveXmlRef,
}

/// What the cells measured of a report: its `Starts` and the request page of an RDLC report (`Page`).
#[derive(Clone, Copy)]
pub(super) struct Covered {
    pub starts: Starts,
    pub page: Page,
    /// The items have a structure only the SaveAs cells with the result used ran (G1_S1 to G1_S10: SA and SAR, never a dropped result).
    pub used_only: bool,
    /// An item has a view or a link that only the SaveAs cells ran (`save_only_item`), so `Run(Id, false)` keeps main's refusal.
    pub save_only: bool,
}

impl Covered {
    /// Whether the cells ran `twin` on a report with this request page and these items, besides what its `Kind` serves.
    pub(super) fn serves(self, twin: super::twin_forms::Twin) -> bool {
        use super::twin_forms::Twin;
        self.page.serves(twin)
            && !(self.used_only && matches!(twin, Twin::SaveXmlDropped | Twin::SaveXmlRefDropped))
            && !(self.save_only && twin == Twin::RunIdFalse)
    }
}

/// The starts of the declaring report `object`, or the first feature that no cell measured.
pub(super) fn covered(engine: &crate::Engine, object: usize) -> Result<Covered, &'static str> {
    let objects = &engine.program.objects;
    let o = &objects[object];
    let Some(r) = o.report.as_ref() else {
        return Err("a report without a body");
    };
    let po = r.processing_only;
    let props: Vec<String> = o.properties.iter().map(|(n, _)| n.to_ascii_lowercase()).collect();
    let stated = |p: &str| props.iter().any(|n| n == p);
    // The properties the cells' reports state, and nothing else: `Caption`, `TransactionType`, `FormatRegion` and the rest have no cell.
    if !props.iter().all(|n| {
        matches!(
            n.as_str(),
            "usagecategory"
                | "inherentpermissions"
                | "inherententitlements"
                | "defaultrenderinglayout"
                | "processingonly"
                | "userequestpage"
                | "permissions"
                | "applicationarea"
                | "caption"
                | "defaultlayout"
                | "rdlclayout"
        )
    }) {
        return Err("a report property no cell states");
    }
    if stated("permissions")
        && !o
            .properties
            .iter()
            .any(|(n, v)| n.eq_ignore_ascii_case("permissions") && tabledata_grants_only(v))
    {
        return Err("a Permissions property with an entry that is no tabledata grant of letters out of rimd");
    }
    // The layout: the rendering section of the earlier cells, or `DefaultLayout = RDLC` with `RDLCLayout` and no rendering section (R1).
    let layout_props = stated("defaultlayout") || stated("rdlclayout");
    if layout_props
        && !(stated("defaultlayout")
            && stated("rdlclayout")
            && r.layout_properties == ["rdlc"]
            && r.rendering_layouts.is_empty())
    {
        return Err("DefaultLayout and RDLCLayout other than as a pair of an RDLC layout without a rendering section");
    }
    if po && (layout_props || !r.labels.is_empty()) {
        return Err("a layout or a labels section of a ProcessingOnly report");
    }
    if !po && r.layout != ir::ReportLayout::Rdlc {
        return Err("a layout other than RDLC");
    }
    if r.on_pre_rendering.is_some() {
        return Err("OnPreRendering");
    }
    if r.on_init
        .is_some_and(|init| !super::init_body::measured(objects, object, init))
    {
        return Err("an OnInitReport body no cell ran");
    }
    if quit_unmeasured(engine, object) {
        return Err("CurrReport.Quit where no cell measured it");
    }
    if r.extension_order.is_some() {
        return Err("an extension order");
    }
    // The procedures of the cells: local ones (P1, P3, R2, R3) and a public one (P2); the column routines are the cells' columns.
    let procedures = || {
        o.routines
            .iter()
            .filter(|x| !x.is_trigger && !x.name.starts_with("__column_"))
    };
    if procedures().any(|x| x.internal) {
        return Err("an internal procedure of the report");
    }
    let local_procedure = procedures().any(|x| x.local);
    let public_procedure = procedures().any(|x| !x.local);
    if public_procedure && !po {
        return Err("a public procedure of an RDLC report");
    }
    // ProcessingOnly: sibling data items (P5 measured the kind). RDLC: the item structures a cell ran (`rdlc_items_measured`).
    let shape_ok = if po {
        r.items.iter().all(|i| i.parent.is_none())
    } else {
        rdlc_items_measured(engine, &r.items)
    };
    if !shape_ok {
        return Err("a data item shape no cell has");
    }
    // A public procedure of a ProcessingOnly report: P2, C1 and Twin10 P2 ran it on reports without a data item. A report with a
    // public procedure and an item has no cell, whatever the number of its items.
    if po && public_procedure && !r.items.is_empty() {
        return Err("a public procedure of a ProcessingOnly report with a data item");
    }
    // No data item at all: the Pin cells (ProcessingOnly, OnPreReport), P1 to P3 (a procedure, OnPostReport, a request page with one field)
    // and G5_22 to G5_27 (:2963-:3153: OnPreReport and OnPostReport, each alone or both, no request page).
    if r.items.is_empty()
        && !(po && r.on_init.is_none() && (r.on_pre.is_some() || r.on_post.is_some()) && r.extensions.is_empty())
    {
        return Err("a report without a data item");
    }
    let mut temporary_item = false;
    let mut top_level_temporary = false;
    let mut request_filter = false;
    let mut column_properties = false;
    for (n, i) in r.items.iter().enumerate() {
        let nested_without_link = i.parent.is_some() && i.link.is_empty();
        // R2: the nested item is a temporary one, without a link.
        let temporary = states_temporary(i);
        // `UseTemporary = false`, or a table that is temporary by its own `TableType`: no cell ran either.
        if temporary != temporary_record(o, i) || temporary_table(engine, i) {
            return Err("a data item whose record is not what its UseTemporary says");
        }
        if nested_without_link && !(temporary && !po) {
            return Err("a nested data item without DataItemLink that is no temporary item of an RDLC report");
        }
        // R8 (:13644-:13734): a non-temporary item first, then a temporary one over another table, both at the top level.
        let top_temporary = temporary
            && !po
            && n == 1
            && i.parent.is_none()
            && i.link.is_empty()
            && !states_temporary(&r.items[0])
            && i.table != r.items[0].table;
        if temporary && !nested_without_link && !top_temporary {
            return Err("UseTemporary on a data item that is no item without a link of an RDLC report");
        }
        temporary_item |= temporary;
        top_level_temporary |= top_temporary;
        // `DataItemLinkReference` names the item's parent in every cell that states it (G1_S4 :1583 and on, G5_19 :2693): the one reference served.
        let reference = i.stated_properties.iter().any(|p| p == "dataitemlinkreference");
        if !i.stated_properties.iter().all(|p| {
            matches!(
                p.as_str(),
                "dataitemtableview" | "dataitemlink" | "dataitemlinkreference" | "usetemporary" | "requestfilterfields"
            )
        }) || i.max_iteration.is_some()
            || i.print_only_if_detail
            || !i.calc_fields.is_empty()
            || i.link_item.is_some() != reference
            || (reference && (i.link.is_empty() || i.link_item != i.parent))
            // Every linked item of the tree cells states its parent (G1_S4 to G1_S10); the one link without it is FND's tree (:16079): a
            // top-level item with one linked child and nothing else.
            || (!reference && !i.link.is_empty() && !matches!(r.items.as_slice(), [a, b] if a.parent.is_none() && b.parent == Some(0)))
        {
            return Err("a data item property");
        }
        if !view_measured(engine, i) {
            return Err("a data item view no cell has");
        }
        request_filter |= i.request_filter_fields.is_some();
        if !columns_measured(po, i) {
            return Err("a column property");
        }
        column_properties |= i.columns.iter().any(|c| !c.stated_properties.is_empty());
    }
    if !extensions_measured(engine, object, r) {
        return Err("a reportextension beyond OnPreReport and a column");
    }
    let page_triggers_close = o
        .page
        .as_ref()
        .is_some_and(|p| p.triggers.iter().any(|(n, _)| n == "onqueryclosepage"));
    let save_only = r.items.iter().any(|i| save_only_item(engine, i));
    let used_only = save_only || used_only_structure(r);
    let mut page = Page::Free;
    if r.has_request_page {
        if po {
            if !po_request_page_unshown(o, r) {
                return Err("a request page beyond the cells'");
            }
        } else {
            page = request_page_measured(o, r).ok_or("a request page beyond the cells'")?;
        }
    }
    // The starts. A ProcessingOnly report without a feature of round 6 keeps the starts of its earlier cells.
    let po_round6 = po
        && (local_procedure
            || public_procedure
            || stated("permissions")
            || request_filter
            || page_triggers_close
            || (r.items.is_empty() && (r.on_post.is_some() || r.has_request_page)));
    // A local procedure is the one feature of round 6 that a cell ran under `Run(Id, false)` of a report with a rendering section (G2_11 RN).
    let rdlc_beyond_local = layout_props
        || !r.labels.is_empty()
        || stated("permissions")
        || request_filter
        || temporary_item
        || column_properties;
    let rdlc_round6 = !po && (rdlc_beyond_local || local_procedure);
    // G1_S1 to G1_S3 RN (:1133-:1553): top-level items over one table, no trigger, no extension, no request page, plain field columns.
    let siblings = !po
        && r.items.len() >= 2
        && r.items.iter().all(|i| {
            i.parent.is_none()
                && i.link.is_empty()
                && i.table == r.items[0].table
                && i.on_pre.is_none()
                && i.on_after_get.is_none()
                && i.on_post.is_none()
                && i.columns.iter().all(|c| c.field.is_some())
        })
        && r.on_init.is_none()
        && r.on_pre.is_none()
        && r.on_post.is_none()
        && r.extensions.is_empty()
        && !r.has_request_page;
    if po_round6 && public_procedure {
        // P2 ran a public procedure alone, on a variable. With any other feature the whole-report cell C1 (a public procedure, local
        // procedures, Permissions, a request page with a group, OnPostReport) ran both the static Run by id and false and the variable.
        let others = local_procedure
            || stated("permissions")
            || request_filter
            || page_triggers_close
            || r.has_request_page
            || r.on_post.is_some();
        let starts = if others {
            Starts::StaticAndVariableRun
        } else {
            Starts::VariableRun
        };
        return Ok(Covered {
            starts,
            page,
            used_only,
            save_only,
        });
    }
    let starts = if po_round6 {
        Starts::StaticRun
    } else if rdlc_round6 && top_level_temporary {
        Starts::StaticSaveXmlRef
    } else if rdlc_round6 && !rdlc_beyond_local {
        Starts::RenderedLocal
    } else if rdlc_round6 {
        Starts::StaticSaveXml
    } else if siblings {
        Starts::EarlierSiblings
    } else {
        Starts::Earlier
    };
    Ok(Covered {
        starts,
        page,
        used_only,
        save_only,
    })
}

/// The columns of an item state only what the cells' columns do: `Caption` and `IncludeCaption = true` (R3), on an RDLC report.
fn columns_measured(po: bool, i: &ir::ReportItem) -> bool {
    i.columns.iter().all(|c| {
        let states = |name: &str| c.stated_properties.iter().any(|p| p == name);
        let plain = (c.stated_properties.iter()).all(|p| matches!(p.as_str(), "caption" | "includecaption"));
        // A `Caption` the runner does not implement refuses the column on the twin as well (the twin principle: the same refusal).
        (c.unsupported.is_none() || states("caption"))
            && plain
            && (c.include_caption || !states("includecaption"))
            && !(po && (!c.stated_properties.is_empty() || c.include_caption))
    })
}

/// The reportextensions of the report are what the cells' are (FRX :7229 and on; G2_11d :4010-:4070 of Twin10, OnPreReport alone): an OnPreReport of its own and plain columns added to
/// items of the report, no property. `Report::items` holds none of what an extension adds, so a data item, a `modify` block, labels and a
/// layout refuse here. An extension that changes no run (`Report::extensions` leaves it out: a request page alone) has no cell either.
fn extensions_measured(engine: &crate::Engine, object: usize, r: &ir::Report) -> bool {
    let objects = &engine.program.objects;
    // The page of the report lists the extensions that have a `requestpage` section, whether the report has one or not.
    let request_page = objects[object]
        .page
        .as_ref()
        .is_some_and(|p| !p.extensions.is_empty() || !p.ext_triggers.is_empty());
    r.extension_layouts.is_empty()
        && !request_page
        && crate::reports::excel_sheets::extensions_of(objects, object).all(|e| {
            let x = &objects[e];
            r.extensions.contains(&e)
                && x.properties.is_empty()
                && x.routines.iter().all(|x| {
                    if x.is_trigger {
                        x.name.eq_ignore_ascii_case("onprereport")
                    } else {
                        x.name.starts_with("__column_")
                    }
                })
                && x.report_ext.as_ref().is_some_and(|x| {
                    x.added.is_empty()
                        && x.modifies.is_empty()
                        && x.labels.is_empty()
                        && x.adds.iter().all(|a| {
                            matches!(a.item, ir::ItemAnchor::Base(_))
                                && a.columns
                                    .iter()
                                    .all(|c| c.stated_properties.is_empty() && c.unsupported.is_none())
                        })
                })
        })
}

/// A data item by the facts the structure cells vary: where it stands in the tree, whether it has a `DataItemLink` and whether it is
/// temporary.
#[derive(Clone, Copy, PartialEq)]
enum Node {
    /// At the top level, no link, not temporary.
    Top,
    /// Nested, with a link, not temporary.
    Linked,
    /// Nested, no link, temporary.
    NestedTemp,
    /// At the top level, no link, temporary (R8).
    TopTemp,
}

/// The item states `UseTemporary`; `covered` refuses one whose record is not temporary (`temporary_record`), so it says `true`.
pub(super) fn states_temporary(i: &ir::ReportItem) -> bool {
    i.stated_properties.iter().any(|p| p == "usetemporary")
}

/// The record of the item is a temporary one: `UseTemporary = true`, or a table with `TableType = Temporary`.
fn temporary_record(o: &ir::Object, i: &ir::ReportItem) -> bool {
    use al_builtins::value::RtType;
    let slot = i.slot.and_then(|s| o.globals.get(s));
    slot.is_some_and(|s| matches!(s.ty, RtType::Record(_, true)))
}

/// The table of the item has `TableType = Temporary`.
pub(super) fn temporary_table(engine: &crate::Engine, i: &ir::ReportItem) -> bool {
    i.table
        .is_some_and(|t| engine.object_facts[t].table_type == Some(ir::TableType::Temporary))
}

fn node(i: &ir::ReportItem) -> Option<Node> {
    match (i.parent.is_some(), !i.link.is_empty(), states_temporary(i)) {
        (false, false, false) => Some(Node::Top),
        (true, true, false) => Some(Node::Linked),
        (true, false, true) => Some(Node::NestedTemp),
        (false, false, true) => Some(Node::TopTemp),
        _ => None,
    }
}

/// The link of a nested item as every cell ran it: over the parent's table (an item names its parent, `DataItemLinkReference` the parent
/// at most), each pair the same Integer field on both sides (`Number = field(Number)` FND :16079; `Grp = field(Grp)`, `"No." = field("No.")`
/// G1_S4 :1583; two pairs G5_19 :2693).
fn link_measured(engine: &crate::Engine, items: &[ir::ReportItem], k: usize) -> bool {
    use al_builtins::value::RtType;
    let item = &items[k];
    let Some(parent) = item.parent.and_then(|p| items.get(p)) else {
        return false;
    };
    let integer = |pos: usize| {
        item.table
            .and_then(|t| engine.program.objects[t].table.as_ref())
            .and_then(|t| t.fields.get(pos))
            .is_some_and(|f| matches!(f.ty, RtType::Integer))
    };
    item.parent.is_some_and(|p| p < k)
        && item.table.is_some()
        && item.table == parent.table
        && item.link.iter().all(|&(own, other)| own == other && integer(own))
}

/// The structures of data items an RDLC report's cells ran, each decided by what its items are, never by how many:
/// - a forest of top-level items and nested linked items over one table: siblings (G1_S1 :1133 to G1_S3 :1553), a chain (S4, S5), a parent
///   with several children (S6), mixes (S7, S8, G5_19), and the cells of earlier rounds: one item (R1, R9, S1), a linked nested item
///   (FND :16079, FCB :16939), two top-level items over two tables (C2 :23138);
/// - a top-level item with nested temporary items without a link: one over any table (R2 :21831, R4 :22251, G5_20 :2753 over its parent's
///   own table), several over one table (G1_S9 :2033);
/// - a top-level item, a linked nested item and a nested temporary item below it (G1_S10 :2093);
/// - a top-level item and a temporary top-level item over another table (R8 :25859).
///
/// Every other structure refuses, such as a temporary item below a temporary one or a linked item below a temporary one.
fn rdlc_items_measured(engine: &crate::Engine, items: &[ir::ReportItem]) -> bool {
    use Node::*;
    let Some(nodes) = items.iter().map(node).collect::<Option<Vec<_>>>() else {
        return false;
    };
    let one_table = items.iter().all(|i| i.table == items[0].table);
    match nodes.as_slice() {
        [] => false,
        n if n.iter().all(|x| matches!(x, Top | Linked)) => {
            (one_table || matches!(n, [Top, Top]))
                && (0..n.len()).all(|k| n[k] == Top || link_measured(engine, items, k))
        }
        [Top, NestedTemp, rest @ ..] => {
            items[1..].iter().all(|i| i.parent == Some(0))
                && rest.iter().all(|x| *x == NestedTemp)
                && (rest.is_empty() || one_table)
        }
        [Top, Linked, NestedTemp] => items[2].parent == Some(1) && one_table && link_measured(engine, items, 1),
        [Top, TopTemp] => items[0].table != items[1].table,
        _ => false,
    }
}

/// The `Permissions` property as a list of grants (the cells' `Permissions`): every entry is `tabledata <table> = <letters>`, the letters
/// lowercase out of `rimd`. An object grant (`codeunit`, `report`, `table`...), an uppercase letter or another letter refuses. The number
/// of entries decides nothing.
fn tabledata_grants_only(value: &str) -> bool {
    let entries: Vec<&str> = value.split(',').map(str::trim).collect();
    !entries.is_empty()
        && entries.iter().all(|e| {
            let Some(rest) = e.strip_prefix("tabledata ") else {
                return false;
            };
            let Some((table, letters)) = rest.split_once('=') else {
                return false;
            };
            let letters = letters.trim();
            !table.trim().is_empty()
                && !letters.contains('=')
                && !letters.is_empty()
                && letters.chars().all(|c| "rimd".contains(c))
        })
}

/// The text between the parenthesis that follows `keyword` at the start of `s` (case-insensitively), and what comes after the closing
/// parenthesis. Quotes hide parentheses.
fn group<'a>(s: &'a str, keyword: &str) -> Option<(&'a str, &'a str)> {
    let s = s.trim_start();
    let head = s.get(..keyword.len())?;
    if !head.eq_ignore_ascii_case(keyword) {
        return None;
    }
    let rest = s[keyword.len()..].trim_start().strip_prefix('(')?;
    let (mut depth, mut quote) = (1usize, None);
    for (at, c) in rest.char_indices() {
        match (quote, c) {
            (Some(q), c) if c == q => quote = None,
            (Some(_), _) => {}
            (None, '\'' | '"') => quote = Some(c),
            (None, '(') => depth += 1,
            (None, ')') => {
                depth -= 1;
                if depth == 0 {
                    return Some((&rest[..at], &rest[at + 1..]));
                }
            }
            _ => {}
        }
    }
    None
}

/// The `DataItemTableView` texts of the cells: `sorting(<fields>)`, then optionally `order(descending)`, then optionally
/// `where(<conditions>)`, a condition being `<field> = const(<value>)` or `<field> = filter(<filter>)` (FDP :15500 `sorting("Document Type",
/// "No.") where("Document Type" = const(Order))`, G1_S3 :1433 `where("No." = filter(1 .. 2))`, G5_19 :2693 `sorting(Val) order(descending)
/// where(Grp = const(1), "No." = filter(1 .. 3))`, G5_19 `where(Val = filter('a'|'b'|'e'))`). `None`: any other text, which refuses.
fn view_facts(view: &str) -> Option<ViewFacts> {
    let (keys, rest) = group(view, "sorting")?;
    let (descending, rest) = match group(rest, "order") {
        Some((direction, rest)) if direction.trim().eq_ignore_ascii_case("descending") => (true, rest),
        Some(_) => return None,
        None => (false, rest),
    };
    let mut facts = ViewFacts {
        descending,
        fixed: Vec::new(),
        filtered: Vec::new(),
    };
    let conditions = match group(rest, "where") {
        Some((conditions, after)) if after.trim().is_empty() => crate::views::split_top(conditions, ','),
        None if rest.trim().is_empty() => Vec::new(),
        _ => return None,
    };
    for c in conditions {
        let (field, rhs) = c.split_once('=')?;
        let field = field.trim();
        let value =
            |keyword| group(rhs, keyword).is_some_and(|(v, after)| !v.trim().is_empty() && after.trim().is_empty());
        if value("filter") {
            facts.filtered.push(field.trim_matches('"').to_string());
        } else if value("const") {
            facts.fixed.push(field.trim_matches('"').to_string());
        } else {
            return None;
        }
        if field.is_empty() {
            return None;
        }
    }
    (!keys.trim().is_empty()).then_some(facts)
}

/// What a `DataItemTableView` of the cells' form says (`view_facts`, the one reader of the text).
struct ViewFacts {
    /// `order(descending)`.
    descending: bool,
    /// The names of the fields with a `const(..)` condition.
    fixed: Vec<String>,
    /// The names of the fields with a `filter(..)` condition.
    filtered: Vec<String>,
}

/// The type of a field of the item's table.
fn field_type<'a>(
    engine: &'a crate::Engine,
    item: &ir::ReportItem,
    name: &str,
) -> Option<&'a al_builtins::value::RtType> {
    let table = engine.program.objects[item.table?].table.as_ref()?;
    let field = table.fields.iter().find(|f| f.name.eq_ignore_ascii_case(name))?;
    Some(&field.ty)
}

/// The item has no `DataItemTableView`, or one of the cells' form (`view_facts`) whose conditions are on the field types a cell ran:
/// `const(..)` on an Integer (G1_S1 :1133) or an Enum (FDP :15500), `filter(..)` on an Integer (G1_S3 :1433) or a Text (G5_19 :2693).
fn view_measured(engine: &crate::Engine, item: &ir::ReportItem) -> bool {
    use al_builtins::value::RtType::*;
    let Some(view) = item.view.as_deref() else {
        return true;
    };
    view_facts(view).is_some_and(|v| {
        (v.fixed.iter()).all(|f| matches!(field_type(engine, item, f), Some(Integer | Enum(_))))
            && (v.filtered.iter()).all(|f| matches!(field_type(engine, item, f), Some(Integer | Text(_))))
    })
}

/// The controls of a request page that are no data item's filter tab (those stand beside the fields).
fn page_controls(p: &ir::Page) -> Vec<&ir::Control> {
    p.controls
        .iter()
        .filter(|c| c.kind != ir::ControlKind::DataItem)
        .collect()
}

/// The request page of an RDLC report as the cells ran it, started by a form that opens no page: an OnOpenPage trigger and fields only,
/// no page extension, the number of fields deciding nothing. `Page::Frp`: the page of FRP (:7171, :7201: OnOpenPage alone, two fields
/// without a trigger). `Page::Closing`: with OnQueryClosePage or a field's OnAssistEdit (G2_11c :3917, :3947). A start that opens the page
/// (`Run(Id, true)`, :3978) is no form of the gate. `None`: any other page.
fn request_page_measured(o: &ir::Object, r: &ir::Report) -> Option<Page> {
    let p = o.page.as_ref()?;
    let fields = page_controls(p);
    let frp = matches!(p.triggers.as_slice(), [(name, _)] if name == "onopenpage")
        && fields.iter().all(|c| c.triggers.is_empty());
    let page = !r.request_page_ext_triggers
        && p.extensions.is_empty()
        && p.ext_triggers.is_empty()
        && p.triggers.iter().any(|(n, _)| n == "onopenpage")
        && p.triggers
            .iter()
            .all(|(n, _)| matches!(n.as_str(), "onopenpage" | "onqueryclosepage"))
        && !fields.is_empty()
        && fields.iter().all(|c| {
            c.kind == ir::ControlKind::Field
                && matches!(c.binding, ir::Binding::Var(slot)
                    if matches!(o.globals.get(slot).map(|g| &g.ty), Some(al_builtins::value::RtType::Text(_))))
                && c.ext_triggers.is_empty()
                && c.triggers.iter().all(|(n, _)| n == "onassistedit")
        });
    page.then_some(if frp { Page::Frp } else { Page::Closing })
}

/// The request page of a ProcessingOnly report whose page is not shown (`Run(Id, false)`, `UseRequestPage(false)`): group and field controls
/// only, the fields Text or Boolean variables, field triggers and control properties free (C3H: a Boolean field in a group with Caption,
/// ToolTip and ApplicationArea; C3E: fields with OnValidate and OnAssistEdit; C1), no page extension, no page trigger but OnQueryClosePage.
/// The number of controls and fields decides nothing. A page that is shown keeps `po_request_page_measured` (its handler cells).
fn po_request_page_unshown(o: &ir::Object, r: &ir::Report) -> bool {
    let Some(p) = o.page.as_ref() else {
        return false;
    };
    let controls = page_controls(p);
    let field_ok = |c: &&ir::Control| match c.kind {
        ir::ControlKind::Group => true,
        ir::ControlKind::Field => matches!(c.binding, ir::Binding::Var(slot)
            if matches!(o.globals.get(slot).map(|g| &g.ty),
                Some(al_builtins::value::RtType::Text(_) | al_builtins::value::RtType::Boolean))),
        _ => false,
    };
    !r.request_page_ext_triggers
        && p.extensions.is_empty()
        && p.ext_triggers.is_empty()
        && p.triggers.iter().all(|(n, _)| n == "onqueryclosepage")
        && controls.iter().any(|c| c.kind == ir::ControlKind::Field)
        && controls.iter().all(field_ok)
}

/// The structures that only the Twin10 cells (corpus PR 2136 round 10) ran with the result used, besides `save_only_item`: a
/// `DataItemLinkReference` (every chain, fan and mix of linked items, G1_S4 to G1_S10), a nested temporary item over its parent's own table (G5_20 :2753-:2803), two top-level items over one table (C2's pair is over two tables) and
/// several nested temporary items under one parent (G1_S9 :2033). Their dropped-result forms have no cell. The structures a cell ran with the
/// result dropped are one item (S1 :25594, R9 :25723), a top-level item and a temporary top-level item over another table (R8 :25859) and
/// R4's top-level item with one nested temporary item (Twin10 G3_12 :2153); no item count decides.
fn used_only_structure(r: &ir::Report) -> bool {
    r.items.iter().enumerate().any(|(k, i)| {
        i.parent
            .is_some_and(|p| i.link.is_empty() && r.items[p].table == i.table && k > p)
    }) || r
        .items
        .iter()
        .any(|i| i.stated_properties.iter().any(|p| p == "dataitemlinkreference"))
        || r.items
            .iter()
            .enumerate()
            .any(|(n, i)| i.parent.is_none() && r.items[..n].iter().any(|j| j.parent.is_none() && j.table == i.table))
        || r.items.iter().enumerate().any(|(n, i)| {
            i.parent.is_some()
                && states_temporary(i)
                && r.items[..n].iter().any(|j| j.parent == i.parent && states_temporary(j))
        })
}

/// Whether an item has what only the SaveAs cells of round 10 with the result used ran (G5_19 :2693, no Run and no dropped result): two
/// link pairs, `order(descending)`, or a `filter(..)` on a Text field (`view_measured` admits no other type but Integer).
fn save_only_item(engine: &crate::Engine, item: &ir::ReportItem) -> bool {
    let integer = |name: &String| {
        matches!(
            field_type(engine, item, name),
            Some(al_builtins::value::RtType::Integer)
        )
    };
    let view = item.view.as_deref().and_then(view_facts);
    item.link.len() > 1 || view.is_some_and(|v| v.descending || !v.filtered.iter().all(integer))
}

/// Whether the declaring report calls `CurrReport.Quit` where no cell measured it. P3 and C1 call it in a local procedure of a
/// ProcessingOnly report (Confirm and Quit, called by OnPreReport); no cell quits an RDLC report, from a trigger or from OnInitReport,
/// or calls a procedure that quits from OnInitReport.
fn quit_unmeasured(engine: &crate::Engine, object: usize) -> bool {
    let objects = &engine.program.objects;
    let Some(r) = objects[object].report.as_ref() else {
        return false;
    };
    for routine in std::iter::once(object)
        .chain(r.extensions.iter().copied())
        .flat_map(|o| &objects[o].routines)
    {
        let mut quits = false;
        ir::types::for_each_expr_post(routine.body.stmts(), &mut |e| {
            quits |= matches!(e, ir::Expr::Builtin { id, .. } if *id == al_builtins::builtin_id::ids::REPORT_QUIT_1);
        });
        let measured = r.processing_only && routine.local && !routine.is_trigger && r.on_init.is_none();
        if quits && !measured {
            return true;
        }
    }
    false
}
