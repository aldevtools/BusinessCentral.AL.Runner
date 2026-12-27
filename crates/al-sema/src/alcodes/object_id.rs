//! AL0114: a number that a declaration needs and does not have. An object of a kind that has an id, declared without one
//! (must-not-compile 5510-5522, one per kind; the pinned corpus does not hold them yet: assumption
//! `object-id-required`), and an enum value declared by its name alone, `value(A)`, which is AL0104 `';' expected` too
//! (must-not-compile 0328), or with an empty slot, `value(; A)`, AL0114 alone (6367 of corpus PR 2960). A number of any
//! size in the slot is another rule's; no number and no name, or another literal, gives more errors and is not judged.

use super::member_order::Unread;
use super::push;
use crate::workspace::{Diagnostic, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::{SyntaxKind, ast};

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

pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, unread: &Unread, out: &mut Vec<Diagnostic>) {
    let _rests_on = Assumption::ObjectIdRequired;
    if let Some(at) = obj
        .name_in_id_slot()
        .filter(|_| KINDS_WITH_ID.contains(&obj.kind().as_str()))
    {
        push(out, ws, ws.objects[oi].file, at, "AL0114", INTEGER_EXPECTED.into());
    }
    enum_value_numbers(ws, oi, obj, unread, out);
}

/// The values of an enum or an enum extension that alc reads: AL0114 then AL0104, both at the name, for a name alone
/// (0328), and AL0114 at the `;` for `value(; A)`.
fn enum_value_numbers(ws: &Workspace, oi: usize, obj: &ast::Object, unread: &Unread, out: &mut Vec<Diagnostic>) {
    if !matches!(obj.kind().as_str(), "enum" | "enumextension") {
        return;
    }
    let file = ws.objects[oi].file;
    for value in obj.sections().filter(|s| s.name().eq_ignore_ascii_case("value")) {
        if unread.stops_before(value.syntax()) {
            continue;
        }
        let is_name = |i: usize| value.arg_name_parts(i).is_some_and(|p| p.len() == 1);
        match (value.args_raw().as_slice(), value.arg_offset(0)) {
            ([_], Some(at)) if is_name(0) => {
                push(out, ws, file, at, "AL0114", INTEGER_EXPECTED.into());
                push(out, ws, file, at, "AL0104", "Syntax error, ';' expected".into());
            }
            ([_, _], None) if is_name(1) => {
                let mut tokens = value.syntax().descendants_with_tokens().filter_map(|e| e.into_token());
                if let Some(semicolon) = tokens.find(|t| t.kind() == SyntaxKind::Semicolon) {
                    let at = semicolon.text_range().start().into();
                    push(out, ws, file, at, "AL0114", INTEGER_EXPECTED.into());
                }
            }
            _ => {}
        }
    }
}
