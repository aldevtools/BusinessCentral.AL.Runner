//! The features of a report that declares InherentPermissions or InherentEntitlements, in a session whose permissions no test lowered:
//! the unrestricted twin cells (`permission_gates::Twin`) serve a report only when every feature it has is one a cell measured, and
//! only for the starts the cells of that feature made.
//! Corpus PR 2136, ReportInherentTwins.al at 512b86907, codeunit "LT RIT Twin Tests", every cell with the three letters (X, E, B), equal
//! to the twin without the property (the entry `report-inherent-permissions-execute` carries them).
//! Rounds 1 to 5 (:6569-8680, one feature per report family, `Report.Run(Id, false)` and `Report.SaveAs(Id, '', Xml, OutStream)`):
//! OnInitReport absent (FIA), empty (FIM), logging (FIL) and with `CurrReport.Quit` (FIQ, also static Execute); OnPreReport and OnPostReport
//! that call a codeunit writing a second table (FCU); OnPreDataItem (FDP), OnAfterGetRecord with Skip and a global (FDG), OnPostDataItem
//! (FDD); a nested data item with DataItemLink (FND); columns of a field, an expression and a codeunit result (FCO); a request page with
//! OnOpenPage and two fields (FRP); a reportextension with its own OnPreReport and a column (FRX); several together (FCB).
//! Round 6 (:9172-11030), each feature with the starts of its cells only (`Starts`):
//! - ProcessingOnly: P1 no data item, local procedures called by OnPreReport and OnPostReport (one writes a table), a `Permissions`
//!   property, a request page with one field, `Run(Id, false)`; P2 a public procedure sets a global on a variable, then
//!   `UseRequestPage(false)` and `Run()`; P3 Confirm and Message, `CurrReport.Quit` in a local procedure, `Run(Id, false)`; P4
//!   RequestFilterFields, OnAfterGetRecord, OnPostDataItem and a request page with OnQueryClosePage, `Run(Id)` with OK and Cancel and
//!   `Run(Id, false)`; P5 four sibling data items, `Run(Id, false)`.
//! - RDLC: R1 `DefaultLayout` and `RDLCLayout` instead of a rendering section; R2 a nested temporary data item without DataItemLink filled by
//!   a local procedure, RequestFilterFields and `Permissions`; R3 a column from a local procedure, `Caption`, `IncludeCaption`, labels; R4 all
//!   of them; each with the static `Report.SaveAs(Id, '', Xml, OutStream)` with and without a RecordRef, directly and through a helper.
//!
//! Round 7 (:12359-13147): the whole batch job C1 (ProcessingOnly, public setter with local procedures, a Permissions list, a request page
//! with a Boolean field in a group, OnPreReport and OnPostReport, no data item) for the static Run by id and false and the variable start
//! (`Starts::StaticAndVariableRun`); the whole document report C2 (RDLC, no report-level trigger, RequestFilterFields without UseRequestPage)
//! and S1 (the dropped result with a RecordRef from a Variant) for the static SaveAs to Xml; the single facts C3A to C3M. ApplicationArea and
//! Caption are report properties of those cells. The number of grants, fields, columns and labels decides nothing.
//!
//! That several measured features together are served rests on the combined cells (FCB, R4; P1 and P4 for ProcessingOnly) and on the chain of
//! measured shapes (CLAUDE.md rule 3). A feature without a cell keeps main's refusal.

use al_ir as ir;

/// The starts the cells of a report's features made: the start forms `twin_served` serves for it.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Starts {
    /// Only features of rounds 1 to 5: every start of those cells.
    Earlier,
    /// ProcessingOnly with a feature of round 6 that was run by `Report.Run`: a static `Report.Run` by id and false, and by id alone for a report
    /// with a request page (P1, P3, P4, P5); not RunModal or the other argument forms.
    StaticRun,
    /// ProcessingOnly with a public procedure: a variable's `Run` after its procedure and `UseRequestPage(false)` (P2).
    VariableRun,
    /// ProcessingOnly with a public procedure and other features of round 6: the static Run by id and false and the variable of
    /// P2 (C1, the whole batch job).
    StaticAndVariableRun,
    /// RDLC with a feature of round 6: the static `SaveAs` to Xml (R1 to R4).
    StaticSaveXml,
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
    // ProcessingOnly: sibling data items, any number (P5 measured the kind). RDLC: an item, or an item with one nested item (FND, R2).
    let shape_ok = if po {
        r.items.iter().all(|i| i.parent.is_none())
    } else {
        r.items.len() <= 2
    };
    if !shape_ok {
        return Err("a data item shape no cell has");
    }
    // No data item at all: the Pin cells (ProcessingOnly, OnPreReport) and P1 to P3 (a procedure, OnPostReport, a request page with one field).
    if r.items.is_empty() && !(po && r.on_init.is_none() && r.on_pre.is_some() && r.extensions.is_empty()) {
        return Err("a report without a data item");
    }
    let mut temporary_item = false;
    let mut request_filter = false;
    let mut column_properties = false;
    for i in &r.items {
        let nested_without_link = i.parent.is_some() && i.link.is_empty();
        // R2: the nested item is a temporary one, without a link.
        let temporary = i.stated_properties.iter().any(|p| p == "usetemporary");
        if nested_without_link && !(temporary && !po) {
            return Err("a nested data item without DataItemLink that is no temporary item of an RDLC report");
        }
        if temporary && !nested_without_link {
            return Err("UseTemporary on a data item that is no nested item without a link");
        }
        temporary_item |= temporary;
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
    } else if rdlc_round6 {
        Starts::StaticSaveXml
    } else {
        Starts::Earlier
    })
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

/// The request page of a ProcessingOnly cell (:4747-4868, P1, P4): one Text field without a trigger, no page extension, and no
/// trigger or only OnQueryClosePage (P4). The data items' own controls (their filter tabs) stand beside the one field.
pub(super) fn po_request_page_measured(o: &ir::Object, r: &ir::Report) -> bool {
    let Some(p) = o.page.as_ref() else {
        return false;
    };
    let fields = page_controls(p);
    !r.request_page_ext_triggers
        && p.extensions.is_empty()
        && p.ext_triggers.is_empty()
        && p.triggers.len() <= 1
        && p.triggers.iter().all(|(n, _)| n == "onqueryclosepage")
        && fields.len() == 1
        && fields[0].kind == ir::ControlKind::Field
        && fields[0].triggers.is_empty()
        && matches!(fields[0].binding, ir::Binding::Var(slot)
            if matches!(o.globals.get(slot).map(|g| &g.ty), Some(al_builtins::value::RtType::Text(_))))
}

/// Whether the declaring report calls `CurrReport.Quit` in any routine of its own: OnInitReport or a procedure it calls (the cells FIQ
/// measured it for the static Run, SaveAs and Execute only, so the static start sites admit it before the trigger and every other
/// start refuses it).
pub(super) fn init_quits(engine: &crate::Engine, object: usize) -> bool {
    let o = &engine.program.objects[object];
    if o.report.as_ref().and_then(|r| r.on_init).is_none() {
        return false;
    }
    let mut found = false;
    for routine in &o.routines {
        ir::types::for_each_expr_post(routine.body.stmts(), &mut |e| {
            found |= matches!(e, ir::Expr::Builtin { id, .. } if *id == al_builtins::builtin_id::ids::REPORT_QUIT_1);
        });
    }
    found
}

#[cfg(test)]
mod tests {
    use super::tabledata_grants_only as grants;

    #[test]
    fn every_tabledata_grant_of_letters_out_of_rimd_is_a_list_entry() {
        // Every non-empty subset of the four letters, in the written order, one grant or a list of all of them.
        let mut all = Vec::new();
        for mask in 1u8..16 {
            let letters: String = "rimd"
                .chars()
                .enumerate()
                .filter(|(i, _)| mask & (1 << i) != 0)
                .map(|(_, c)| c)
                .collect();
            assert!(grants(&format!("tabledata T = {letters}")), "{letters}");
            all.push(format!("tabledata \"Some Table {mask}\" = {letters}"));
        }
        assert!(grants(&all.join(",\n    ")));
        // The order and the repetition of the letters, the spacing, a quoted name.
        assert!(grants("tabledata T = dmir"));
        assert!(grants("tabledata T = rr"));
        assert!(grants("tabledata   \"A B\"  =   r ,tabledata C=i"));
    }

    #[test]
    fn anything_else_in_the_list_refuses_the_whole_property() {
        for bad in [
            "",
            ",",
            "tabledata T = r,",
            "tabledata T = RIMD",
            "tabledata T = Rimd",
            "tabledata T = rx",
            "tabledata T = x",
            "tabledata T =",
            "tabledata T = r = i",
            "tabledata = r",
            "tabledata T r",
            "table T = r",
            "TableData T = r",
            "codeunit * = X",
            "report 5 = X",
            "system \"Allow Action Export To Excel\" = X",
            "tabledata T = r, codeunit * = X",
            "codeunit * = X, tabledata T = r",
            "tabledata T = r, tabledata U = RX",
        ] {
            assert!(!grants(bad), "{bad:?}");
        }
    }
}
