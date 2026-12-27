//! AL0114: an object of a kind that has an id, declared without one. Must-not-compile 5510-5522, one per kind; the
//! pinned corpus does not hold them yet: assumption `object-id-required`.

use super::{offset_of, push};
use crate::workspace::{Diagnostic, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::ast;

/// The object keywords that take an id. An interface, a control add-in, a profile, a page customization and the like
/// have none.
const WITH_ID: &[&str] = &[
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

pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    let _rests_on = Assumption::ObjectIdRequired;
    if obj.id().is_none() && WITH_ID.contains(&obj.kind().as_str()) {
        let text = "Syntax error, integer literal expected. Provide a numeric value (e.g., 0, 1, 42).";
        push(
            out,
            ws,
            ws.objects[oi].file,
            offset_of(obj.syntax()),
            "AL0114",
            text.into(),
        );
    }
}
