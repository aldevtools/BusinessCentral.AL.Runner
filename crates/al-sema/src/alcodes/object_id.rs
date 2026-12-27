//! AL0114: a number that a declaration needs and does not have. An object of a kind that has an id, declared without one
//! (must-not-compile 5510-5522, one per kind; the pinned corpus does not hold them yet: assumption
//! `object-id-required`), and an enum value declared by its name alone, `value(A)`, which is AL0104 `';' expected` too
//! (must-not-compile 0328). `value(; A)` and the values of an enum extension are not judged: no corpus case.

use super::{offset_of, push};
use crate::workspace::{Diagnostic, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::ast;

/// The object keywords that take an id. An interface, a control add-in, a profile, a page customization and the like
/// have none.
pub const KINDS_WITH_ID: &[&str] = &[
    "table",
    "tableextension",
    "page",
    "pageextension",
    "codeunit",
    "report",
    "reportextension",
    "query",
    "xmlport",
    "enum",
    "enumextension",
    "permissionset",
    "permissionsetextension",
];

const INTEGER_EXPECTED: &str = "Syntax error, integer literal expected. Provide a numeric value (e.g., 0, 1, 42).";

pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    enum_value_numbers(ws, oi, obj, out);
    let _rests_on = Assumption::ObjectIdRequired;
    if obj.id().is_none() && KINDS_WITH_ID.contains(&obj.kind().as_str()) {
        push(
            out,
            ws,
            ws.objects[oi].file,
            offset_of(obj.syntax()),
            "AL0114",
            INTEGER_EXPECTED.into(),
        );
    }
}

/// Must-not-compile 0328: an enum's value whose one argument is a name, both diagnostics at that name.
fn enum_value_numbers(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    if obj.kind() != "enum" {
        return;
    }
    for value in obj.sections().filter(|s| s.name().eq_ignore_ascii_case("value")) {
        let name_alone = value.args().len() == 1 && value.arg_name_parts(0).is_some_and(|p| p.len() == 1);
        if let Some(at) = value.arg_offset(0).filter(|_| name_alone) {
            let file = ws.objects[oi].file;
            push(out, ws, file, at, "AL0104", "Syntax error, ';' expected".into());
            push(out, ws, file, at, "AL0114", INTEGER_EXPECTED.into());
        }
    }
}
