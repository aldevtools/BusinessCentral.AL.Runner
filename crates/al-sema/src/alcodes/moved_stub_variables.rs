//! AL0797 for a Record type that names a Moved stub by its plain name or its id from an app that names the stub's app
//! as a dependency and does not see the live table's app (`Workspace::moved_stub_named_alone`; assumption
//! `moved-table-stub-of-dependency`, must-not-compile cases of corpus PR 1939): a variable of a procedure (4120, 4122),
//! a global variable (4124), a parameter (4125), a trigger's variable (4126), a temporary variable (4127), a named
//! return value (4128), an id (4129), a name found through `using` (4132). `Database::` of such a name is the checker's
//! (`check/infer.rs`, cases 4121, 4130, 4131).
//!
//! A namespace-qualified name compiles (4133, 4134): `Workspace::moved_table_named` gives it no AL0797. A Moved table with
//! no table of its name in view is the same check (assumption `moved-table-without-live-app`).

use super::{offset_of, push};
use crate::workspace::{Diagnostic, Naming, ObjKind, Resolution, Workspace};
use al_syntax::{SyntaxKind, SyntaxNode, ast};

/// The AL0797 diagnostics of the Record types of object `oi`: those of its variables `decls`, and of its parameters
/// and return values among `types` (see the module).
pub(super) fn check(
    ws: &Workspace,
    oi: usize,
    decls: &[ast::VarDecl],
    types: &[SyntaxNode],
    out: &mut Vec<Diagnostic>,
) {
    let file = ws.objects[oi].file;
    let signature = types
        .iter()
        .filter(|t| {
            t.parent()
                .is_some_and(|p| matches!(p.kind(), SyntaxKind::Param | SyntaxKind::ReturnSpec))
        })
        .filter_map(|t| ast::TypeRef::cast(t.clone()));
    for t in decls.iter().filter_map(|d| d.type_ref()).chain(signature) {
        if !t.type_name().eq_ignore_ascii_case("Record") {
            continue;
        }
        let parts = t.object_name_parts();
        if let Resolution::Found(found) = ws.resolve_ref(file, ObjKind::Table, &parts)
            && let Some(message) = ws.moved_table_named(oi, found, &Naming::of_parts(&parts).held_at(t.syntax()))
        {
            push(out, ws, file, offset_of(t.syntax()), "AL0797", message);
        }
    }
}
