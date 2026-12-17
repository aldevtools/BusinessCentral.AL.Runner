//! The features of a declaring report that cells of corpus PR 2136 measured (ReportInherentTwins.al at 7dd3814e1d, "LT RIT Twin
//! Tests", letters X, E, B, each equal to its twin without the property). `covered` serves a report only when every feature it has is
//! one of: rounds 1 to 5 (:6569-8680: OnInitReport absent, empty or logging; OnPre/OnPostReport calling a codeunit; item triggers; a
//! nested item with DataItemLink; column kinds; a request page; a reportextension; FCB, the combined cell), round 6 (:9172-11030: P1 to
//! P5 ProcessingOnly, R1 to R4 RDLC) and round 7 (:12359-13147: C1, C2, S1, C3A to C3M). It returns the `Starts` those cells made.
//! Several features in one start form rest on a combined cell (FCB; R4 and C2 for SaveAs; P1, P4 and C1 for Run) or on the chain of
//! measured shapes (CLAUDE.md rule 3); a feature without a cell refuses.

use al_ir as ir;

/// The starts the cells of a report's features made (`Kind::serves` reads them).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Starts {
    /// Only features of rounds 1 to 5: the static `Report.Run(Id, false)`, and for RDLC the static `SaveAs` to Xml.
    Earlier,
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

/// The starts of the declaring report `object`, or the first feature that no cell measured.
pub(super) fn covered(engine: &crate::Engine, object: usize) -> Result<Starts, &'static str> {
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
        rdlc_items_measured(&r.items)
    };
    if !shape_ok {
        return Err("a data item shape no cell has");
    }
    // No data item at all: the Pin cells (ProcessingOnly, OnPreReport) and P1 to P3 (a procedure, OnPostReport, a request page with one field).
    if r.items.is_empty() && !(po && r.on_init.is_none() && r.on_pre.is_some() && r.extensions.is_empty()) {
        return Err("a report without a data item");
    }
    let mut temporary_item = false;
    let mut top_level_temporary = false;
    let mut request_filter = false;
    let mut column_properties = false;
    for (n, i) in r.items.iter().enumerate() {
        let nested_without_link = i.parent.is_some() && i.link.is_empty();
        // R2: the nested item is a temporary one, without a link.
        let temporary = i.stated_properties.iter().any(|p| p == "usetemporary");
        if nested_without_link && !(temporary && !po) {
            return Err("a nested data item without DataItemLink that is no temporary item of an RDLC report");
        }
        // R8 (:13644-:13734): a non-temporary item first, then a temporary one over another table, both at the top level.
        let top_temporary = temporary
            && !po
            && n == 1
            && i.parent.is_none()
            && i.link.is_empty()
            && !r.items[0].stated_properties.iter().any(|p| p == "usetemporary")
            && i.table != r.items[0].table;
        if temporary && !nested_without_link && !top_temporary {
            return Err("UseTemporary on a data item that is no item without a link of an RDLC report");
        }
        temporary_item |= temporary;
        top_level_temporary |= top_temporary;
        if !i.stated_properties.iter().all(|p| {
            matches!(
                p.as_str(),
                "dataitemtableview" | "dataitemlink" | "usetemporary" | "requestfilterfields"
            )
        }) || i.max_iteration.is_some()
            || i.print_only_if_detail
            || !i.calc_fields.is_empty()
            || i.link_item.is_some()
        {
            return Err("a data item property");
        }
        request_filter |= i.request_filter_fields.is_some();
        for c in &i.columns {
            let plain = c
                .stated_properties
                .iter()
                .all(|p| matches!(p.as_str(), "caption" | "includecaption"));
            // A `Caption` the runner does not implement refuses the column on the twin as well (the twin principle: the same refusal).
            let stated_caption = c.stated_properties.iter().any(|p| p == "caption");
            if (c.unsupported.is_some() && !stated_caption)
                || !plain
                || (po && (!c.stated_properties.is_empty() || c.include_caption))
            {
                return Err("a column property");
            }
            column_properties |= !c.stated_properties.is_empty();
        }
    }
    for &e in &r.extensions {
        // Its own OnPreReport and added columns, no property.
        let beyond = !objects[e].properties.is_empty()
            || objects[e].routines.iter().any(|x| {
                if x.is_trigger {
                    !x.name.eq_ignore_ascii_case("onprereport")
                } else {
                    !x.name.starts_with("__column_")
                }
            });
        if beyond {
            return Err("a reportextension beyond OnPreReport and a column");
        }
    }
    let page_triggers_close = o
        .page
        .as_ref()
        .is_some_and(|p| p.triggers.iter().any(|(n, _)| n == "onqueryclosepage"));
    if r.has_request_page {
        let measured = if po {
            po_request_page_unshown(o, r)
        } else {
            request_page_measured(o, r)
        };
        if !measured {
            return Err("a request page beyond the cells'");
        }
    }
    // The starts. A ProcessingOnly report without a feature of round 6 keeps the starts of its earlier cells.
    let po_round6 = po
        && (local_procedure
            || public_procedure
            || stated("permissions")
            || request_filter
            || r.items.len() > 2
            || page_triggers_close
            || (r.items.is_empty() && (r.on_post.is_some() || r.has_request_page)));
    let rdlc_round6 = !po
        && (layout_props
            || !r.labels.is_empty()
            || local_procedure
            || stated("permissions")
            || request_filter
            || temporary_item
            || column_properties);
    if po_round6 && public_procedure {
        // P2 ran a public procedure alone, on a variable. With any other feature the whole-report cell C1 (a public procedure, local
        // procedures, Permissions, a request page with a group, OnPostReport) ran both the static Run by id and false and the variable.
        let others = local_procedure
            || stated("permissions")
            || request_filter
            || r.items.len() > 2
            || page_triggers_close
            || r.has_request_page
            || r.on_post.is_some();
        return Ok(if others {
            Starts::StaticAndVariableRun
        } else {
            Starts::VariableRun
        });
    }
    Ok(if po_round6 {
        Starts::StaticRun
    } else if rdlc_round6 && top_level_temporary {
        Starts::StaticSaveXmlRef
    } else if rdlc_round6 {
        Starts::StaticSaveXml
    } else {
        Starts::Earlier
    })
}

/// The structures of data items an RDLC report's cells ran, each decided by what its items are (top level or nested, linked, temporary,
/// over which table), never by a count: one top-level item (R1, R9, S1); with a nested linked one (FND :16079, FCB :16939); with a nested
/// temporary one without a link (R2 :21831, R4 :22251); with a second top-level item over another table (C2 :23138); with a top-level
/// temporary one over another table (R8 :25859). Every other structure, such as two top-level items over one table, three siblings or a
/// chain of nested items, has no cell and refuses (the probe round ordered with this review measures them).
fn rdlc_items_measured(items: &[ir::ReportItem]) -> bool {
    let temporary = |i: &ir::ReportItem| i.stated_properties.iter().any(|p| p == "usetemporary");
    match items {
        [only] => only.parent.is_none(),
        [first, second] => {
            first.parent.is_none()
                && !temporary(first)
                && match (second.parent, second.link.is_empty(), temporary(second)) {
                    (Some(0), false, false) | (Some(0), true, true) => true,
                    (None, true, _) => first.table != second.table,
                    _ => false,
                }
        }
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

/// The controls of a request page that are no data item's filter tab (those stand beside the fields).
fn page_controls(p: &ir::Page) -> Vec<&ir::Control> {
    p.controls
        .iter()
        .filter(|c| c.kind != ir::ControlKind::DataItem)
        .collect()
}

/// The request page of the FRP cells: an OnOpenPage trigger and two fields, no field trigger, no page extension.
fn request_page_measured(o: &ir::Object, r: &ir::Report) -> bool {
    let Some(p) = o.page.as_ref() else {
        return false;
    };
    let fields = page_controls(p);
    !r.request_page_ext_triggers
        && p.extensions.is_empty()
        && p.ext_triggers.is_empty()
        && matches!(p.triggers.as_slice(), [(name, _)] if name == "onopenpage")
        && fields.len() == 2
        && fields
            .iter()
            .all(|c| c.kind == ir::ControlKind::Field && c.triggers.is_empty())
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
