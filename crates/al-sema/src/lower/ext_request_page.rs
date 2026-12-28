//! The request page of a report whose reportextensions change the run: why the test client cannot drive it (`reasons`), the
//! one shape with OnOpenPage and OnClosePage on the base's and the extensions' request pages that the corpus pins for two
//! independent apps (`pinned_request_page`, al-runner issue 7358; its order reaches the linked page through
//! `DrivenCtx::request_page_order`, and it marks the report `ir::Report::request_page_ok_only` for the VM's call gate, al-vm
//! `pages/request_ok_only.rs`), and the triggers of the other run-changing extensions, which run as ordinary code on each
//! extension's instance (`unmeasured_trigger_step` refuses the steps no corpus case measures, al-runner issue 10580).
//!
//! A field of such an extension bound to its own variable reaches the run (corpus:"LT WD Report Ext Request Page"/WD_ReportExt_RequestPageFieldsReachTheRun
//! WD_ReportExt_RequestPageFieldsReachTheRun, al-runner issue 6302), as does one bound to a field of a data item or of its own
//! record variable (corpus:"W3 RpExt Probe"/BindSeed, corpus:"W3 RpExt Probe"/BindControls, corpus:"W3 RpExt Probe"/Bind_ExtControlOnBaseVariable_SetAlone_ReachesTheRun, corpus:"W3 RpExt Probe"/BindExtOnlyHandler, corpus:"W3 RpExt Probe"/Bind_ExtControlThenBaseControl_SameVariable_ReachesTheRun, corpus:"W3 RpExt Probe"/BindExtThenBaseHandler, corpus:"W3 RpExt Probe"/Bind_BaseControlThenExtControl_SameVariable_ReachesTheRun, corpus:"W3 RpExt Probe"/BindBaseThenExtHandler, corpus:"W3 RpExt Probe"/Bind_ExtControlOnDataItemField_ReachesTheRun, corpus:"W3 RpExt Probe"/BindRowFieldHandler, corpus:"W3 RpExt Probe"/Bind_ExtControlOnOwnVariable_ReachesTheRun, corpus:"W3 RpExt Probe"/BindOwnHandler, corpus:"W3 RpExt Probe"/Bind_RunRequestPage_ParametersText_AllBindings, corpus:"W3 RpExt Probe"/BindAllHandler, corpus:"LT OR RpExt Own Record"/Run_OwnRecordControls_ReachOnBeforePreDataItemAndPreReport). A field bound to a variable of the report reads
//! apart from the report's own control (corpus:"W3 RpExt Probe"/Seed `after ext after=6: main=[5]`) and SaveValues keeps the
//! extension's variables (corpus:"LT AQ Saved Ext Tests"/SavedExt_2_NextRunShows): neither is built, so both stay refused, as does a
//! field bound to anything else. SaveValues: the SaveAsXml and Cancel closes are pinned (al-language-onprem/reports/
//! corpus:"LT Y60 OP Ext SaveAsXml"); the VM refuses the other closes (`refuse_ext_save_values_close`).
//!
//! Entry points: `pinned_request_page`, `reasons`, `request_page_triggers_run`, `request_trigger_assumes`.

use crate::workspace::{ObjKind, Resolution, Workspace};
use al_ir as ir;
use al_syntax::SyntaxKind;
use al_syntax::ast;
use std::collections::HashSet;

/// `Some(order)` only for the request page of report `oi` that the corpus pins with triggers on its extensions' request
/// pages; each fact is required by equality:
/// - the report's request page is the measured one (`base_anchor`; corpus:report:"RPT XA Indep One");
/// - its request page extensions `request_exts` are its run-changing extensions `changing`, and there are two or more
///   (corpus:reportextension:"RPT Indep One Zulu", corpus:reportextension:"RPT Indep One Alpha");
/// - they are of apps with no dependency path between any two (`ExtOrder::independent_apps`; xapp-b, -d, -f and -m app.json), two or more;
/// - each extension's request page is the measured one (`extension_anchor`), and both add after the one field of the
///   report's request page (corpus:report:"RPT XA Indep One", corpus:reportextension:"RPT Indep One Zulu", corpus:reportextension:"RPT Indep One Alpha").
///
/// `order` is the order the extensions apply to the request page: the run order (`ext_order`), app B before app D. Their
/// triggers run in it after the report's own (corpus:"RPT Indep Ext Tests"/IndependentApps_ReportOne_RequestPageOrder, corpus:"RPT Indep Ext Tests"/IndependentApps_ReportTwo_RequestPageOrder `A:rp open;B:rp open;D:rp open;
/// A:rp close;B:rp close;D:rp close;`), and the parameters text lists their fields in it after the report's (corpus:"RPT Indep Ext Tests"/IndependentApps_ReportOne_RequestPageOrder, corpus:"RPT Indep Ext Tests"/IndependentApps_ReportTwo_RequestPageOrder:
/// BaseOptionValue, BFieldValue, DFieldValue; `request_parameters` writes the base's controls, then each extension's in this
/// order). Both extensions add after the same field, so the later one lands next to it (controls: base, D, B): no pinned
/// call reads that order, and the VM lets the handler touch no control of this page (al-vm `pages/request_ok_only.rs`).
/// The test's call and the page's close are gated there as well. The run order rests on the assumption `ext_order` names,
/// which the report raises on every run (`ir::Report::assumes`).
pub(crate) fn pinned_request_page(
    ws: &Workspace,
    oi: usize,
    request_exts: &[usize],
    changing: &[usize],
) -> Option<Vec<usize>> {
    let base_anchor = base_anchor(ws, oi)?;
    if !same_extensions(request_exts, changing) || request_exts.len() < 2 {
        return None;
    }
    let order = super::ext_order::report_extension_order(ws, oi, changing).ok()?;
    if !order.independent_apps {
        return None;
    }
    let anchors: Vec<String> = order
        .exts
        .iter()
        .map(|&e| extension_anchor(ws, e))
        .collect::<Option<_>>()?;
    anchors.iter().all(|a| *a == base_anchor).then_some(order.exts)
}

/// The name (lower case) of the one field of report `oi`'s request page when that page is exactly the measured one
/// (corpus:report:"RPT XA Indep One"): no property and no variable; the triggers OnOpenPage and OnClosePage and no other
/// routine, each only calling a procedure of a SingleInstance codeunit variable of the report with one text literal
/// (`calls_single_instance_codeunit`); a `layout` that holds one `area(Content)` that holds one field, bound to a Boolean
/// variable of the report (corpus:report:"RPT XA Indep One"), stating ApplicationArea and Caption and nothing else, with no trigger.
fn base_anchor(ws: &Workspace, oi: usize) -> Option<String> {
    let report = ws.object_ast(oi);
    let rp = only_request_page(&report)?;
    logging_open_and_close(ws, oi, &report, &rp)?;
    let layout = only_section(&rp, "layout")?;
    no_properties(&layout)?;
    let area = only_section(&layout, "area")?;
    no_properties(&area)?;
    let [content]: [String; 1] = area.args().try_into().ok()?;
    if !content.eq_ignore_ascii_case("Content") {
        return None;
    }
    pinned_field(&report, &only_section(&area, "field")?)
}

/// The anchor (lower case) of reportextension `e`'s request page when it is exactly the measured one
/// (corpus:reportextension:"RPT Indep One Zulu"): no property and no variable; the triggers OnOpenPage and OnClosePage and no
/// other routine, each only calling a procedure of a SingleInstance codeunit variable of the extension with one text
/// literal (`calls_single_instance_codeunit`); a `layout` with one `addafter(<field>)` that adds one field, bound to a
/// Boolean variable of the extension (corpus:reportextension:"RPT Indep One Zulu"), stating ApplicationArea and Caption and nothing
/// else, with no trigger.
fn extension_anchor(ws: &Workspace, e: usize) -> Option<String> {
    let ext = ws.object_ast(e);
    let rp = only_request_page(&ext)?;
    logging_open_and_close(ws, e, &ext, &rp)?;
    let layout = only_section(&rp, "layout")?;
    no_properties(&layout)?;
    let add = only_section(&layout, "addafter")?;
    no_properties(&add)?;
    let [anchor] = add.args().try_into().ok()?;
    pinned_field(&ext, &only_section(&add, "field")?)?;
    Some(anchor.to_ascii_lowercase())
}

/// The one `requestpage` section of `object`, when it states no property and declares no variable.
fn only_request_page(object: &ast::Object) -> Option<ast::Section> {
    let mut sections = object
        .sections()
        .filter(|s| s.name().eq_ignore_ascii_case("requestpage"));
    let (Some(rp), None) = (sections.next(), sections.next()) else {
        return None;
    };
    (rp.properties().next().is_none() && rp.var_decls().next().is_none()).then_some(rp)
}

/// The request page `rp` of object `o` declares exactly the triggers OnOpenPage and OnClosePage, each calling a procedure
/// of a SingleInstance codeunit with one text literal (corpus:report:"RPT XA Indep One",
/// corpus:reportextension:"RPT Indep One Zulu").
fn logging_open_and_close(ws: &Workspace, o: usize, object: &ast::Object, rp: &ast::Section) -> Option<()> {
    let routines: Vec<ast::Routine> = rp.triggers().collect();
    let mut names: Vec<String> = routines.iter().map(|r| r.name().to_ascii_lowercase()).collect();
    names.sort_unstable();
    (names == ["onclosepage", "onopenpage"]
        && routines
            .iter()
            .all(|r| r.is_trigger() && calls_single_instance_codeunit(ws, o, object, r)))
    .then_some(())
}

/// The name (lower case) of `field` when it is bound to a Boolean variable of `object` and states ApplicationArea and
/// Caption and nothing else (corpus:report:"RPT XA Indep One", corpus:reportextension:"RPT Indep One Zulu").
fn pinned_field(object: &ast::Object, field: &ast::Section) -> Option<String> {
    let [name, source]: [String; 2] = field.args_raw().try_into().ok()?;
    let source = crate::pages::plain_name(&source)?;
    let boolean = object
        .var_decls()
        .find(|v| v.names().iter().any(|n| n.eq_ignore_ascii_case(&source)))
        .and_then(|v| v.type_ref())
        .is_some_and(|t| t.text().eq_ignore_ascii_case("Boolean"));
    let mut props: Vec<String> = field.properties().map(|p| p.name().to_ascii_lowercase()).collect();
    props.sort_unstable();
    (boolean && props == ["applicationarea", "caption"] && field.sections().next().is_none())
        .then(|| al_syntax::ast::unquote_ident(&name).to_ascii_lowercase())
}

/// The one section of `parent` when it is named `name` and declares no trigger (`parent` holds no other section).
fn only_section(parent: &ast::Section, name: &str) -> Option<ast::Section> {
    let mut sections = parent.sections();
    let (Some(s), None) = (sections.next(), sections.next()) else {
        return None;
    };
    (s.name().eq_ignore_ascii_case(name) && s.triggers().next().is_none()).then_some(s)
}

/// `s` states no property.
fn no_properties(s: &ast::Section) -> Option<()> {
    s.properties().next().is_none().then_some(())
}

/// Whether trigger `r` of object `e` (a report or a reportextension) has no parameter and no local variable, and its body is
/// one statement that calls a procedure of a global variable of the object whose type is a SingleInstance codeunit, with one
/// text literal (corpus:reportextension:"RPT Indep One Zulu" `Log.Add('B:rp open');`, corpus:report:"RPT XA Indep One"),
/// and that procedure is the only one of its name in the codeunit, has no attribute and takes one Text by value
/// (corpus:"RPT XA Indep Log"). What the procedure's body does is not checked here: an error it raises on the page
/// is refused at run time (al-vm `pages/request_ok_only.rs`).
fn calls_single_instance_codeunit(ws: &Workspace, e: usize, ext: &ast::Object, r: &ast::Routine) -> bool {
    if r.params().next().is_some() || r.local_var_decls().next().is_some() {
        return false;
    }
    let Some(body) = r.body() else {
        return false;
    };
    let kids = |n: &al_syntax::SyntaxNode, kind: SyntaxKind| -> Option<Vec<al_syntax::SyntaxNode>> {
        (n.kind() == kind).then(|| n.children().collect())
    };
    let Some([stmt]) = kids(&body, SyntaxKind::Block).and_then(|k| <[_; 1]>::try_from(k).ok()) else {
        return false;
    };
    let Some([call]) = kids(&stmt, SyntaxKind::ExprStmt).and_then(|k| <[_; 1]>::try_from(k).ok()) else {
        return false;
    };
    let Some([callee, args]) = kids(&call, SyntaxKind::CallExpr).and_then(|k| <[_; 2]>::try_from(k).ok()) else {
        return false;
    };
    let Some([var, member]) = kids(&callee, SyntaxKind::MemberExpr).and_then(|k| <[_; 2]>::try_from(k).ok()) else {
        return false;
    };
    let Some([arg]) = kids(&args, SyntaxKind::ArgList).and_then(|k| <[_; 1]>::try_from(k).ok()) else {
        return false;
    };
    let literal = arg.kind() == SyntaxKind::Literal
        && al_syntax::ast::first_significant_green_token(&arg).is_some_and(|t| t.kind() == SyntaxKind::StringLit);
    if var.kind() != SyntaxKind::NameRef || !literal {
        return false;
    }
    let name = al_syntax::ast::unquote_ident(&var.text().to_string());
    let Some(ty) = ext
        .var_decls()
        .find(|v| v.names().iter().any(|n| n.eq_ignore_ascii_case(&name)))
        .and_then(|v| v.type_ref())
    else {
        return false;
    };
    let Some(cu) = single_instance_codeunit(ws, e, &ty) else {
        return false;
    };
    let codeunit = ws.object_ast(cu);
    let procedure = al_syntax::ast::unquote_ident(member.text().to_string().trim());
    let mut named = codeunit
        .routines()
        .filter(|p| p.name().eq_ignore_ascii_case(&procedure));
    let (Some(callee), None) = (named.next(), named.next()) else {
        return false;
    };
    let params: Vec<ast::Param> = callee.params().collect();
    let text_by_value = matches!(params.as_slice(), [p] if !p.is_var()
        && p.type_ref().is_some_and(|t| t.text().eq_ignore_ascii_case("Text")));
    callee.attributes().next().is_none() && text_by_value
}

/// The codeunit (object index) that `ty`, a type written in object `e`, names when it states `SingleInstance = true`.
pub(super) fn single_instance_codeunit(ws: &Workspace, e: usize, ty: &ast::TypeRef) -> Option<usize> {
    if !ty.type_name().eq_ignore_ascii_case("codeunit") {
        return None;
    }
    let Resolution::Found(cu) = ws.resolve_ref(ws.objects[e].file, ObjKind::Codeunit, &ty.object_name_parts()) else {
        return None;
    };
    ws.object_ast(cu)
        .properties()
        .any(|p| p.name().eq_ignore_ascii_case("SingleInstance") && p.value_text().trim().eq_ignore_ascii_case("true"))
        .then_some(cu)
}

/// The request page `section` states `SaveValues = true`.
pub(super) fn save_values(section: Option<&ast::Section>) -> bool {
    section.is_some_and(|s| {
        s.properties()
            .any(|p| p.name().eq_ignore_ascii_case("SaveValues") && p.value_text().trim().eq_ignore_ascii_case("true"))
    })
}

/// Why the test client cannot drive the request page of `base` (its `request` layout and `request_section`) for each
/// extension of `exts` that is one of the run-changing extensions `changing`. `pinned`: `pinned_request_page` admitted it, and
/// the triggers on the extensions' request pages are no reason. Otherwise the triggers are served as ordinary code and only
/// `unmeasured_trigger_step` refuses (al-runner issue 10580).
pub(crate) fn reasons(
    ws: &Workspace,
    (request, request_section): (&crate::pages::Layout, Option<&ast::Section>),
    (base, items): (&ast::Object, &[crate::reports::RawItem]),
    exts: &[(usize, ast::Object)],
    changing: &[usize],
    pinned: bool,
) -> Vec<String> {
    let save_values = save_values(request_section);
    let mut out = Vec::new();
    for (e, ext) in exts.iter().filter(|(e, _)| changing.contains(e)) {
        let own: HashSet<String> = ext
            .var_decls()
            .flat_map(|v| v.names())
            .map(|n| n.to_lowercase())
            .collect();
        let foreign = foreign_request_control(request, *e, &own, base, items);
        let triggers = !pinned && request_page_triggers(ext);
        let why = match (save_values, foreign, triggers) {
            (true, Some(_), _) => Some("a request page with SaveValues".to_string()),
            // SaveValues is measured with OnOpenPage alone among the extension's triggers (corpus:"LT Y42 Rx Request Page").
            (true, None, true) if !only_open_page(ext) => Some("a request page with SaveValues".to_string()),
            (true, None, true) => unmeasured_trigger_step(request_section, exts, changing, ext),
            (false, Some(c), _) => Some(format!("field {} not bound to a variable of the extension", c.name)),
            (false, None, true) => unmeasured_trigger_step(request_section, exts, changing, ext),
            (_, None, false) => None,
        };
        if let Some(why) = why {
            out.push(format!(
                "reportextension `{}` changes the run and extends the request page: {why} (not supported yet)",
                ws.objects[*e].name
            ));
        }
    }
    out
}

/// The request page extensions `request_exts` are the run-changing extensions `changing`.
fn same_extensions(request_exts: &[usize], changing: &[usize]) -> bool {
    let sorted = |v: &[usize]| {
        let mut v = v.to_vec();
        v.sort_unstable();
        v
    };
    sorted(request_exts) == sorted(changing)
}

/// The order the request page extensions of report `oi` apply in when some of them are of another app than the others and an
/// extension declares a trigger on its request page: the run order of the extensions (`ext_order::report_extension_order`;
/// dependency order pinned by corpus:"LT Y64 Xapp Run Order"/Y64_XappReportExtensions_RequestPageOk
/// (Y64XappRunOrder.al:130-146: `A-base:rp open;A-ext:rp open;B-ext:rp open;C-ext:rp open;M-ext:rp open`, queryclose and
/// close in the same order), the order of apps no path orders by `report_extension_order` itself). `None`: one app
/// (`page_extensions` keeps its order), no trigger, or an order the corpus does not pin (the report refuses its run).
pub(crate) fn cross_app_request_order(
    ws: &Workspace,
    oi: usize,
    request_exts: &[usize],
    changing: &[usize],
) -> Option<Vec<usize>> {
    let one_app = request_exts
        .windows(2)
        .all(|w| ws.objects[w[0]].app == ws.objects[w[1]].app);
    if !same_extensions(request_exts, changing)
        || one_app
        || !request_exts.iter().any(|&e| request_page_triggers(&ws.object_ast(e)))
    {
        return None;
    }
    super::ext_order::report_extension_order(ws, oi, changing)
        .ok()
        .map(|o| o.exts)
}

/// Whether a run-changing extension of report `oi` that `pinned_request_page` does not take declares a trigger on its request
/// page: its triggers then run on the extension's own instance (`ir::Report::request_page_ext_triggers`).
pub(crate) fn request_page_triggers_run(exts: &[(usize, ast::Object)], changing: &[usize], pinned: bool) -> bool {
    !pinned
        && exts
            .iter()
            .any(|(e, ext)| changing.contains(e) && request_page_triggers(ext))
}

/// The assumptions the triggers on the request pages of `exts` rest on, marked when the page opens: the order of the
/// extensions (`ext_order::order_assumption`), and `RpextRequestPageSteps` when an extension is of another app than the
/// report (corpus PR 1960 cell 19, corpus PR 2391 `XApp_*`) or the report's page `rp` and an extension's both declare
/// OnQueryClosePage (corpus PR 2391 `N1_Query_*`, `N2_Query_*`), or an extension's declares OnLookup, OnAssistEdit or
/// OnDrillDown (corpus PR 2391 `N1_Kind_*`).
pub(crate) fn request_trigger_assumes(
    ws: &Workspace,
    (oi, rp): (usize, Option<&ast::Section>),
    exts: &[(usize, ast::Object)],
) -> Vec<al_builtins::assumptions::Assumption> {
    use al_builtins::assumptions::Assumption;
    let query_close = |s: &ast::Section| {
        s.triggers()
            .any(|t| t.is_trigger() && t.name().eq_ignore_ascii_case("OnQueryClosePage"))
    };
    let both_query_close = rp.is_some_and(query_close)
        && exts
            .iter()
            .flat_map(|(_, x)| x.sections())
            .any(|s| s.name().eq_ignore_ascii_case("requestpage") && query_close(&s));
    let other_app = exts.iter().any(|(e, _)| ws.objects[*e].app != ws.objects[oi].app);
    fn field_kind(s: &ast::Section) -> bool {
        const KINDS: [&str; 3] = ["OnLookup", "OnAssistEdit", "OnDrillDown"];
        s.triggers()
            .any(|t| t.is_trigger() && KINDS.iter().any(|k| t.name().eq_ignore_ascii_case(k)))
            || s.sections().any(|c| field_kind(&c))
    }
    let unpinned_kind = exts
        .iter()
        .flat_map(|(_, x)| x.sections())
        .any(|s| s.name().eq_ignore_ascii_case("requestpage") && field_kind(&s));
    Vec::from_iter(
        super::ext_order::order_assumption(ws, exts)
            .into_iter()
            .chain((other_app || both_query_close || unpinned_kind).then_some(Assumption::RpextRequestPageSteps)),
    )
}

/// Whether OnOpenPage is the only trigger on the request page of the extension `ext`.
fn only_open_page(ext: &ast::Object) -> bool {
    fn all_open(s: &ast::Section) -> bool {
        s.triggers().all(|t| t.name().eq_ignore_ascii_case("OnOpenPage")) && s.sections().all(|c| all_open(&c))
    }
    ext.sections()
        .filter(|s| s.name().eq_ignore_ascii_case("requestpage"))
        .all(|s| all_open(&s))
}

/// Whether no extension of `exts` declares a trigger in a `requestpage` section (`ir::Report::request_page_ext_silent`).
pub(crate) fn silent(exts: &[(usize, ast::Object)]) -> bool {
    !exts.iter().any(|(_, x)| request_page_triggers(x))
}

/// Whether the extension `ext` declares a trigger in a `requestpage` section.
fn request_page_triggers(ext: &ast::Object) -> bool {
    fn has_trigger(s: &ast::Section) -> bool {
        s.triggers().next().is_some() || s.sections().any(|c| has_trigger(&c))
    }
    ext.sections()
        .filter(|s| s.name().eq_ignore_ascii_case("requestpage"))
        .any(|s| has_trigger(&s))
}

/// The page trigger that runs from a BC version on (`unmeasured_trigger_step`), lower case.
const CURRENT_RECORD: &str = "onaftergetcurrrecord";

/// The request page triggers of run-changing extensions are ordinary code on the extension's run instance; no body is read.
/// What is decided here are the boundary steps, each served by its pin or refused (al-runner issue 10580). Served: the
/// extension triggers run on the extension's instance, base OnOpenPage first, then the extensions' by object id
/// (corpus:"LT OR RpExt Own Record"/Run_ExtRequestPageTriggers_OK_OrderAndGlobals; one extension: corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals);
/// OnOpenPage, OnClosePage and OnQueryClosePage of the page, OnBeforeValidate and OnAfterValidate of a `modify` of a field of
/// the report's request page, OnValidate of a field the extension adds. The first step that is not measured, as the reason
/// the page is refused, else `None`:
/// - the report declares no request page, or an extension of the request page does not change the run (state before the run
///   is measured only for run-changing extensions);
/// - the report's request page has a source table and the extension declares OnAfterGetCurrRecord there without the report
///   declaring it: which client steps run such a trigger is measured for open and AssistEdit alone, so the page stays refused;
/// - any other trigger kind on the extension's request page (OnAfterGetRecord, ...: not measured). OnLookup, OnAssistEdit and
///   OnDrillDown of a field the extension adds are corpus PR 2391 `N1_Kind_*`. OnAction is served because no test reaches it:
///   the report's TestRequestPage has no member for an action of an extension (`N1_Kind_DeclaredNotInvoked`).
fn unmeasured_trigger_step(
    rp: Option<&ast::Section>,
    exts: &[(usize, ast::Object)],
    changing: &[usize],
    ext: &ast::Object,
) -> Option<String> {
    let Some(rp) = rp else {
        return Some("the report declares no request page".to_string());
    };
    if !exts.iter().all(|(e, _)| changing.contains(e)) {
        return Some("an extension of the request page does not change the run".to_string());
    }
    let base_fields = base_field_names(rp);
    let current_record = |s: &ast::Section| {
        s.triggers()
            .any(|t| t.is_trigger() && t.name().eq_ignore_ascii_case(CURRENT_RECORD))
    };
    let extension_alone = rp.properties().any(|p| p.name().eq_ignore_ascii_case("SourceTable")) && !current_record(rp);
    for page in ext.sections().filter(|s| s.name().eq_ignore_ascii_case("requestpage")) {
        if extension_alone && current_record(&page) {
            return Some("trigger OnAfterGetCurrRecord on the extension's request page".to_string());
        }
        if let Some(t) = unmeasured_kind(&page, "requestpage", &base_fields) {
            return Some(format!("trigger {t} on the extension's request page"));
        }
    }
    None
}

/// The first trigger below section `s` (named `kind`) whose kind the corpus does not measure on a request page extension
/// (`unmeasured_trigger_step`), as `Name of section`.
fn unmeasured_kind(s: &ast::Section, kind: &str, base_fields: &HashSet<String>) -> Option<String> {
    let measured: &[&str] = match kind {
        "requestpage" => &["onopenpage", "onclosepage", "onqueryclosepage", CURRENT_RECORD],
        "modify" => &["onbeforevalidate", "onaftervalidate"],
        "field" => &["onvalidate", "onlookup", "onassistedit", "ondrilldown"],
        "action" => &["onaction"],
        _ => &[],
    };
    // A `modify` of anything but a field of the report's request page has no measured trigger.
    let measured = match s.args().first() {
        Some(target) if kind == "modify" && !base_fields.contains(&target.to_lowercase()) => &[][..],
        _ => measured,
    };
    for t in s.triggers().filter(|r| r.is_trigger()) {
        if !measured.contains(&t.name().to_lowercase().as_str()) {
            return Some(format!("{} of {kind}", t.name()));
        }
    }
    s.sections()
        .find_map(|c| unmeasured_kind(&c, &c.name().to_lowercase(), base_fields))
}

/// The names (lower case) of the field controls of the report's request page `rp`.
fn base_field_names(rp: &ast::Section) -> HashSet<String> {
    fn walk(s: &ast::Section, out: &mut HashSet<String>) {
        if s.name().eq_ignore_ascii_case("field") {
            if let Some(n) = s.args().first() {
                out.insert(n.to_lowercase());
            }
        }
        s.sections().for_each(|c| walk(&c, out));
    }
    let mut out = HashSet::new();
    rp.sections().for_each(|s| walk(&s, &mut out));
    out
}

/// The first field control of reportextension `e`'s request page that is bound to none of what a reportextension that changes
/// the run may bind (corpus:"W3 RpExt Probe"/BindSeed, corpus:"W3 RpExt Probe"/BindControls, corpus:"W3 RpExt Probe"/Bind_ExtControlOnBaseVariable_SetAlone_ReachesTheRun, corpus:"W3 RpExt Probe"/BindExtOnlyHandler, corpus:"W3 RpExt Probe"/Bind_ExtControlThenBaseControl_SameVariable_ReachesTheRun, corpus:"W3 RpExt Probe"/BindExtThenBaseHandler, corpus:"W3 RpExt Probe"/Bind_BaseControlThenExtControl_SameVariable_ReachesTheRun, corpus:"W3 RpExt Probe"/BindBaseThenExtHandler, corpus:"W3 RpExt Probe"/Bind_ExtControlOnDataItemField_ReachesTheRun, corpus:"W3 RpExt Probe"/BindRowFieldHandler, corpus:"W3 RpExt Probe"/Bind_ExtControlOnOwnVariable_ReachesTheRun, corpus:"W3 RpExt Probe"/BindOwnHandler, corpus:"W3 RpExt Probe"/Bind_RunRequestPage_ParametersText_AllBindings, corpus:"W3 RpExt Probe"/BindAllHandler): its own variable (`own`), a variable of the base report
/// `base`, a field of one of the report's data items `items`, or a field of its own record variable (corpus:"LT OR RpExt Own Record"/Run_OwnRecordControls_ReachOnBeforePreDataItemAndPreReport
/// Run_OwnRecordControls_ReachOnBeforePreDataItemAndPreReport, corpus PR 1202, al-runner issue 6924).
fn foreign_request_control<'a>(
    request: &'a crate::pages::Layout,
    e: usize,
    own: &HashSet<String>,
    base: &ast::Object,
    items: &[crate::reports::RawItem],
) -> Option<&'a crate::pages::RawControl> {
    let base_vars: HashSet<String> = base
        .var_decls()
        .flat_map(|v| v.names())
        .map(|n| n.to_lowercase())
        .collect();
    request.controls.iter().find(|c| {
        let source = c.section.args_raw().get(1).cloned();
        let named = |names: &HashSet<String>| {
            source
                .as_deref()
                .and_then(crate::pages::plain_name)
                .is_some_and(|n| names.contains(&n.to_lowercase()))
        };
        let item_field = source
            .as_deref()
            .and_then(crate::pages::var_and_field)
            .is_some_and(|(i, _)| items.iter().any(|x| x.name.eq_ignore_ascii_case(&i)));
        let own_record_field = source
            .as_deref()
            .and_then(crate::pages::var_and_field)
            .is_some_and(|(v, _)| own.contains(&v.to_lowercase()));
        c.owner == Some(e)
            && !own_record_field
            && c.kind == ir::ControlKind::Field
            && !c.section.name().eq_ignore_ascii_case("label")
            && !named(own)
            && !named(&base_vars)
            && !item_field
    })
}
