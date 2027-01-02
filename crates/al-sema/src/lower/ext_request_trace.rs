//! The tables of the shared trace that the request page triggers of a report and its reportextensions may log through:
//! what fills `ir::Report::request_page_trace_tables`. Nothing reads that field since those triggers run as ordinary code
//! (`ext_request_page.rs`, al-runner issue 10580): the field, the arm of the reference walk that renumbers it (al-ir
//! `walk.rs`), its test (`tests/report_trace_table_walk.rs`) and this file go together once the owner decides that the
//! field may leave the IR. Entry point: `trace_tables`.

use super::ext_request_page::single_instance_codeunit;
use crate::workspace::{ObjKind, Resolution, Workspace};
use al_syntax::ast;
use std::collections::BTreeSet;

/// The tables (object indices) that `shared_trace_table` finds for the SingleInstance codeunit variables of `objects`
/// report `report` and its extensions; none when no extension trigger runs (`runs`).
pub(super) fn trace_tables(ws: &Workspace, runs: bool, report: usize, exts: &[usize]) -> Vec<u32> {
    let mut out = BTreeSet::new();
    for o in runs
        .then(|| std::iter::once(report).chain(exts.iter().copied()))
        .into_iter()
        .flatten()
    {
        for v in ws.object_ast(o).var_decls() {
            let codeunit = v.type_ref().and_then(|t| single_instance_codeunit(ws, o, &t));
            out.extend(codeunit.and_then(|cu| shared_trace_table(ws, cu)));
        }
    }
    out.into_iter().collect()
}

/// The table (object index) that the `Add` of the shared trace writes when codeunit `cu` is that trace
/// ("SH Trace", corpus a75932351e tests/al-language-support/_fixtures/SHTrace.Codeunit.al:10): the one `Add` of `cu` has one
/// record variable, of a table named "SH Trace Entry".
fn shared_trace_table(ws: &Workspace, cu: usize) -> Option<u32> {
    let codeunit = ws.object_ast(cu);
    let mut adds = codeunit.routines().filter(|r| r.name().eq_ignore_ascii_case("Add"));
    let (Some(add), None) = (adds.next(), adds.next()) else {
        return None;
    };
    let mut locals = add.local_var_decls();
    let (Some(entry), None) = (locals.next(), locals.next()) else {
        return None;
    };
    let entry: ast::TypeRef = entry.type_ref()?;
    if !entry.type_name().eq_ignore_ascii_case("record") {
        return None;
    }
    match ws.resolve_ref(ws.objects[cu].file, ObjKind::Table, &entry.object_name_parts()) {
        Resolution::Found(t) if ws.objects[t].name.eq_ignore_ascii_case("SH Trace Entry") => u32::try_from(t).ok(),
        _ => None,
    }
}
