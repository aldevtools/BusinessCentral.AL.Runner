//! AL0797 for the table names of an object's own members that find a table with `ObsoleteState = Moved` and no live table
//! in sight (`Workspace::moved_table_named`; al-runner issue 10956, assumption `moved-table-without-live-app`): a field's
//! `TableRelation` in a table (must-not-compile 5523 of corpus PR 2377), in a table extension (5524), in one branch of a
//! conditional relation (5525), onto a field of the moved table (5526), in a `modify` block and in a page field; a
//! FlowField's `CalcFormula`; a page's `SourceTable`. The diagnostic is at the member that holds the name.
//!
//! A Record type and `Database::` of such a name are the owners' of those sites (`moved_stub_variables.rs`,
//! `check/infer.rs`), which ask the same `Workspace::moved_table_named`. Not covered, main's result: a `Permissions` entry,
//! a report or query data item, a table name in a procedure's `Codeunit`, `Page` or `Report` variable.

use super::{offset_of, push};
use crate::workspace::{Diagnostic, ObjKind, Resolution, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::ast;

/// AL0797 for each moved table the members of object `oi` name (see the module).
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    // Until corpus pull request 2377 is pinned. A compile refusal ends before any test runs, so it carries no flagged-pass
    // mark; naming the entry here makes its deletion at the pin lead to this check.
    let _rests_on = Assumption::MovedTableWithoutLiveApp;
    let file = ws.objects[oi].file;
    let mut report = |at: usize, resolved: Resolution| {
        if let Resolution::Found(t) = resolved
            && let Some(message) = ws.moved_table_named(oi, t)
        {
            push(out, ws, file, at, "AL0797", message);
        }
    };
    if ws.objects[oi].kind == ObjKind::Page
        && let Some(source) = obj.properties().find(|p| p.name().eq_ignore_ascii_case("SourceTable"))
    {
        let name = crate::types::property_object_name(&source.value_text());
        report(
            offset_of(source.syntax()),
            ws.resolve_ref(file, ObjKind::Table, &crate::types::qualified_parts(&name)),
        );
    }
    for section in ast::sections_in(obj.syntax()) {
        let at = offset_of(section.syntax());
        for p in section.properties() {
            let text = p.value_text();
            if p.name().eq_ignore_ascii_case("TableRelation") {
                for arm in crate::relation::parse(&text).unwrap_or_default() {
                    // The whole path names the table, or all but the last part do and the last is a field of it (5526).
                    let found = [arm.path.len(), arm.path.len().saturating_sub(1)]
                        .into_iter()
                        .filter(|&n| n > 0)
                        .map(|n| ws.resolve_relation_target(file, ObjKind::Table, &arm.path[..n]))
                        .find(|r| matches!(r, Resolution::Found(_)));
                    report(at, found.unwrap_or(Resolution::Missing));
                }
            } else if p.name().eq_ignore_ascii_case("CalcFormula")
                && let Ok(formula) = crate::calcformula::parse(&text)
            {
                report(at, ws.resolve_ref(file, ObjKind::Table, &formula.table_path));
            }
        }
    }
}
