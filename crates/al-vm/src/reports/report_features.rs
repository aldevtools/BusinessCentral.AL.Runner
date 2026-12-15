//! The features of a report that declares InherentPermissions or InherentEntitlements, in a session whose permissions no test lowered:
//! the unrestricted twin cells (`permission_gates::Twin`) serve a report only when every feature it has is one a cell measured.
//! Corpus PR 2136, ReportInherentTwins.al at d08312ec5, codeunit "LT RIT Twin Tests", one feature per report family, each with
//! `Report.Run(Id, false)` and `Report.SaveAs(Id, '', Xml, OutStream)`, every letter (X, E, B), equal to the twin without the property
//! (the entry `report-inherent-permissions-execute` carries them): OnInitReport absent (FIA), empty (FIM), logging (FIL) and with
//! `CurrReport.Quit` (FIQ, also static Execute); OnPreReport and OnPostReport that call a codeunit writing a second table (FCU);
//! OnPreDataItem (FDP), OnAfterGetRecord with Skip and a global (FDG), OnPostDataItem (FDD); a nested data item with DataItemLink (FND);
//! columns of a field, an expression and a codeunit result (FCO); a request page with OnOpenPage and two fields (FRP); a reportextension
//! with its own OnPreReport and a column (FRX); and one report with several of them (FCB). That several measured features together are
//! served rests on FCB and on the chain of measured shapes (CLAUDE.md rule 3). A feature without a cell keeps main's refusal.

use al_ir as ir;

/// The first feature of the declaring report `object` that no cell measured, or `None` when every feature has one.
pub(super) fn uncovered(engine: &crate::Engine, object: usize) -> Option<&'static str> {
    let objects = &engine.program.objects;
    let o = &objects[object];
    let r = o.report.as_ref()?;
    // The properties the cells' reports state, and nothing else: `Permissions`, `Caption`, `RDLCLayout`, `DefaultLayout`,
    // `TransactionType`, `FormatRegion` and the rest have no cell.
    if !o.properties.iter().all(|(n, _)| {
        matches!(
            n.to_ascii_lowercase().as_str(),
            "usagecategory"
                | "inherentpermissions"
                | "inherententitlements"
                | "defaultrenderinglayout"
                | "processingonly"
                | "userequestpage"
        )
    }) {
        return Some("a report property no cell states");
    }
    // The cells' reports have no labels section and one to two data items.
    if !r.labels.is_empty() {
        return Some("a labels section");
    }
    // Without a data item only the Pin cells' report: ProcessingOnly, no request page, an OnPreReport and nothing else.
    let pin = r.processing_only
        && !r.has_request_page
        && r.use_request_page == Some(false)
        && r.on_init.is_none()
        && r.on_post.is_none()
        && r.on_pre.is_some()
        && r.extensions.is_empty();
    if r.items.is_empty() && !pin {
        return Some("a report without a data item");
    }
    // The cells' reports have an RDLC layout (a ProcessingOnly report has its own cells and no layout).
    if !r.processing_only && r.layout != ir::ReportLayout::Rdlc {
        return Some("a layout other than RDLC");
    }
    if r.on_pre_rendering.is_some() {
        return Some("OnPreRendering");
    }
    if r.extension_order.is_some() {
        return Some("an extension order");
    }
    // A procedure of the report is no cell (the column routines are the cells' columns).
    if o.routines
        .iter()
        .any(|x| !x.is_trigger && !x.name.starts_with("__column_"))
    {
        return Some("a procedure of the report");
    }
    if r.items.len() > 2 {
        return Some("more than two data items");
    }
    for i in &r.items {
        if i.parent.is_some() && i.link.is_empty() {
            return Some("a nested data item without DataItemLink");
        }
        let plain = i
            .stated_properties
            .iter()
            .all(|p| matches!(p.as_str(), "dataitemtableview" | "dataitemlink"));
        if !plain
            || i.max_iteration.is_some()
            || i.print_only_if_detail
            || !i.calc_fields.is_empty()
            || i.request_filter_fields.is_some()
            || i.link_item.is_some()
        {
            return Some("a data item property");
        }
        if i.columns
            .iter()
            .any(|c| !c.stated_properties.is_empty() || c.unsupported.is_some() || c.include_caption)
        {
            return Some("a column property");
        }
    }
    for &e in &r.extensions {
        // Its own OnPreReport and added columns.
        let beyond = !objects[e].properties.is_empty()
            || objects[e].routines.iter().any(|x| {
                if x.is_trigger {
                    !x.name.eq_ignore_ascii_case("onprereport")
                } else {
                    !x.name.starts_with("__column_")
                }
            });
        if beyond {
            return Some("a reportextension beyond OnPreReport and a column");
        }
    }
    if r.has_request_page && !r.processing_only && !request_page_measured(o, r) {
        return Some("a request page beyond OnOpenPage and two fields");
    }
    None
}

/// The request page of the FRP cells: an OnOpenPage trigger and two fields, no field trigger, no page extension.
fn request_page_measured(o: &ir::Object, r: &ir::Report) -> bool {
    let Some(p) = o.page.as_ref() else {
        return false;
    };
    let fields: Vec<_> = p
        .controls
        .iter()
        .filter(|c| c.kind != ir::ControlKind::DataItem)
        .collect();
    !r.request_page_ext_triggers
        && p.extensions.is_empty()
        && p.ext_triggers.is_empty()
        && matches!(p.triggers.as_slice(), [(name, _)] if name == "onopenpage")
        && fields.len() == 2
        && fields
            .iter()
            .all(|c| c.kind == ir::ControlKind::Field && c.triggers.is_empty())
}

/// Whether the OnInitReport of the declaring report calls `CurrReport.Quit` (the cells FIQ measured it for the static Run, SaveAs and
/// Execute only, so the static start sites admit it before the trigger and every other start refuses it).
pub(super) fn init_quits(engine: &crate::Engine, object: usize) -> bool {
    let o = &engine.program.objects[object];
    let Some(init) = o.report.as_ref().and_then(|r| r.on_init) else {
        return false;
    };
    let mut found = false;
    ir::types::for_each_expr_post(o.routines[init].body.stmts(), &mut |e| {
        found |= matches!(e, ir::Expr::Builtin { id, .. } if *id == al_builtins::builtin_id::ids::REPORT_QUIT_1);
    });
    found
}
