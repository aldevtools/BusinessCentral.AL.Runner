//! AL0797 `Table 'X' is moved. Reason: R. Tag: T.` for a local Record variable of a procedure whose table name finds a
//! Moved stub from an app that names the stub's app as a dependency and not the live table's app
//! (`Workspace::moved_stub_named_alone`; must-not-compile 4120 and 4122 of corpus PR 1939, assumption
//! `moved-table-stub-of-dependency`). `Database::` of such a name is the checker's (`check/infer.rs`, case 4121).
//!
//! Every other shape keeps main's result: a global variable, a parameter, a return type, a trigger's variable, a
//! temporary variable, an id (not measured).

use super::{offset_of, push};
use crate::workspace::{Diagnostic, ObjKind, Resolution, Workspace};
use al_syntax::{SyntaxKind, ast};

/// The AL0797 diagnostics of the Record variables of object `oi` (see the module).
pub(super) fn check(ws: &Workspace, oi: usize, decls: &[ast::VarDecl], out: &mut Vec<Diagnostic>) {
    let file = ws.objects[oi].file;
    for d in decls {
        let in_procedure = d.syntax().ancestors().any(|a| a.kind() == SyntaxKind::Procedure);
        let Some(t) = d
            .type_ref()
            .filter(|t| in_procedure && !t.is_temporary() && t.type_name().eq_ignore_ascii_case("Record"))
        else {
            continue;
        };
        let parts = t.object_name_parts();
        if parts.first().is_none_or(|p| p.parse::<u32>().is_ok()) {
            continue;
        }
        if let Resolution::Found(found) = ws.resolve_ref(file, ObjKind::Table, &parts)
            && let Some(message) = ws.moved_stub_named_alone(file, found)
        {
            push(out, ws, file, offset_of(t.syntax()), "AL0797", message);
        }
    }
}
