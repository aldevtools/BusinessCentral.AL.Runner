//! AL0404 for a property that a key or a field a table extension adds does not take (al-runner issue 11264): `Clustered`
//! and `Unique` on a key (must-not-compile 1491), `AutoIncrement` (1415) and `SqlTimestamp` (1498) on a field. The cases
//! set each to `true`; the value `false`, another letter case of the name or the value, and the other states of the key,
//! the field and the base table rest on assumption `table-extension-property-forms`. The diagnostic is at the property,
//! with its name as written.
//!
//! Not judged, because alc gives another error there: a value that is no boolean literal (AL0220), and any property of an
//! app in which member order finds an error (alcodes.rs `check_workspace_parts`), both under the same assumption. Not
//! judged either, no case measures them: a name in quotes and a field the extension modifies.

use super::{offset_of, push};
use crate::features::for_each_property;
use crate::workspace::{Diagnostic, ObjKind, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::ast::significant_green_tokens;

/// Per element kind of `features.rs`, the properties it does not take.
const NOT_ALLOWED: &[(&str, [&str; 2])] = &[
    ("tableextension/keys/key", ["Clustered", "Unique"]),
    ("tableextension/fields/field", ["AutoIncrement", "SqlTimestamp"]),
];

/// AL0404 for each property of [`NOT_ALLOWED`] in table extension `oi`, in source order.
pub(super) fn check(ws: &Workspace, oi: usize, out: &mut Vec<Diagnostic>) {
    if ws.objects[oi].kind != ObjKind::TableExtension {
        return;
    }
    // A compile refusal ends before any test runs, so it carries no flagged-pass mark; naming the entry here makes its
    // deletion at the pin lead to this check.
    let _rests_on = Assumption::TableExtensionPropertyForms;
    let file = ws.objects[oi].file;
    for_each_property(ws, oi, |ctx, p| {
        let Some((_, names)) = NOT_ALLOWED.iter().find(|(kind, _)| *kind == ctx) else {
            return;
        };
        // The name as written, a quoted one with its quotes.
        let Some(name) = significant_green_tokens(p.syntax()).next().map(|t| t.text) else {
            return;
        };
        let value = p.value_text();
        let boolean = ["true", "false"].iter().any(|b| value.trim().eq_ignore_ascii_case(b));
        if boolean && names.iter().any(|n| n.eq_ignore_ascii_case(name)) {
            let message = format!("Property '{name}' is not allowed on a table extension.");
            push(out, ws, file, offset_of(p.syntax()), "AL0404", message);
        }
    });
}
