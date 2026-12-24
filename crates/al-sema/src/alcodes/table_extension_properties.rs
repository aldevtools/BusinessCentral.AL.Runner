//! The properties a table extension sets and does not take (al-runner issue 11264), each at the property:
//! - AL0404: `Clustered` and `Unique` on a key it adds (must-not-compile 1491), `AutoIncrement` (1415) and `SqlTimestamp`
//!   (1498) on a field it adds, with the name as written.
//! - AL0246: `AutoIncrement` and `SqlTimestamp` in a `modify`, with the property's own letter case.
//! - AL0124: any of them with its name in quotes, whatever its value.
//!
//! The pinned cases set each to `true` on an added key or field; every other form, AL0246 and AL0124 rest on assumption
//! `table-extension-property-forms`. alc reports the kinds in turns and stops at the first it finds in the app: the errors
//! of member order (alcodes.rs `check_workspace_parts`), AL0124, AL0404, AL0246 ([`Found::first`]).
//!
//! Not judged, as alc gives another error there and none of these: a value that is no boolean literal under a plain name
//! (AL0220, must-not-compile 5417 and 5426 of corpus pull request 2640) and a `modify` of a field it cannot change (AL0295,
//! AL0356, AL0433, AL0699 or AL0797, 5427 and 5430) or of a base table the workspace lacks (AL0247, 5428). The runner reports none of
//! these errors, so it still compiles such an extension. Beside such a property the others keep their diagnostic, where alc
//! gives only the other error: the app compiles in neither. An added key or field keeps its AL0404 without the base table
//! too, where alc gives only the AL0247: the workspace may lack a table that exists (1415 extends Customer).

use std::collections::BTreeMap;

use super::{offset_of, property_not_in_context, push};
use crate::features::for_each_property;
use crate::members::{modify_properties, own_field};
use crate::workspace::{Diagnostic, ObjKind, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::ast::{self, significant_green_tokens, unquote_ident};

const MODIFY: &str = "tableextension/fields/modify";

/// Per element kind of `features.rs`, the properties it does not take.
const NOT_ALLOWED: &[(&str, [&str; 2])] = &[
    ("tableextension/keys/key", ["Clustered", "Unique"]),
    ("tableextension/fields/field", ["AutoIncrement", "SqlTimestamp"]),
    (MODIFY, ["AutoIncrement", "SqlTimestamp"]),
];

/// The diagnostics of one app, by the turn in which alc reports them.
#[derive(Default)]
struct Found {
    quoted: Vec<Diagnostic>,
    added: Vec<Diagnostic>,
    modified: Vec<Diagnostic>,
}

impl Found {
    /// What alc reports: the first turn that finds an error is the last (must-not-compile 5420 and 5424).
    fn first(self) -> Vec<Diagnostic> {
        [self.quoted, self.added, self.modified]
            .into_iter()
            .find(|d| !d.is_empty())
            .unwrap_or_default()
    }
}

/// The diagnostics for the table extensions among `objects`, app by app.
pub(super) fn check(ws: &Workspace, objects: impl Iterator<Item = usize>, out: &mut Vec<Diagnostic>) {
    let mut apps: BTreeMap<usize, Found> = BTreeMap::new();
    for oi in objects.filter(|&oi| ws.objects[oi].kind == ObjKind::TableExtension) {
        find(ws, oi, apps.entry(ws.objects[oi].app).or_default());
    }
    out.extend(apps.into_values().flat_map(Found::first));
}

/// Adds the diagnostics of table extension `oi` to `found`, in source order.
fn find(ws: &Workspace, oi: usize, found: &mut Found) {
    // A compile refusal ends before any test runs, so it carries no flagged-pass mark; naming the entry here makes its
    // deletion at the pin lead to this check.
    let _rests_on = Assumption::TableExtensionPropertyForms;
    let file = ws.objects[oi].file;
    let base = ws.extension_target(oi);
    for_each_property(ws, oi, |ctx, p| {
        let Some((_, names)) = NOT_ALLOWED.iter().find(|(kind, _)| *kind == ctx) else {
            return;
        };
        // The name as written, a quoted one with its quotes.
        let Some(written) = significant_green_tokens(p.syntax()).next().map(|t| t.text) else {
            return;
        };
        let name = unquote_ident(written);
        let Some(property) = names.iter().find(|n| n.eq_ignore_ascii_case(&name)) else {
            return;
        };
        let at = offset_of(p.syntax());
        if written.starts_with('"') {
            let message = property_not_in_context(written);
            push(&mut found.quoted, ws, file, at, "AL0124", message);
            return;
        }
        let value = p.value_text();
        let boolean = ["true", "false"].iter().any(|b| value.trim().eq_ignore_ascii_case(b));
        if !boolean {
            return;
        }
        if ctx != MODIFY {
            let message = format!("Property '{written}' is not allowed on a table extension.");
            push(&mut found.added, ws, file, at, "AL0404", message);
        } else if base.is_some_and(|base| modifies_a_field(ws, oi, base, p)) {
            let message = not_customizable(property);
            push(&mut found.modified, ws, file, at, "AL0246", message);
        }
    });
}

fn not_customizable(property: &str) -> String {
    format!("The property '{property}' cannot be customized.")
}

/// Whether `text` is an AL0246 this check decides; alc's text goes on after it from the second oldest supported major on.
pub(super) fn is_decided_al0246(text: &str) -> bool {
    let (_, names) = NOT_ALLOWED[NOT_ALLOWED.len() - 1];
    names.iter().any(|n| text.starts_with(&not_customizable(n)))
}

/// Whether the `modify` of table extension `oi` around property `p` names a field that it can change: a field of the table
/// `base` or of an extension of `base`, declared in an app that `oi`'s app names as a dependency (5422 and 5429; one it only
/// reaches through another app has the AL0295 of an unknown field, 5430) or in its own app, there by an extension with an id
/// not above its own; neither Removed nor Moved; and named by no other `modify` of `oi`.
fn modifies_a_field(ws: &Workspace, oi: usize, base: usize, p: &ast::Property) -> bool {
    let modify = p.syntax().ancestors().find_map(ast::Section::cast);
    let Some(name) = modify.and_then(|m| m.args().into_iter().next()) else {
        return false;
    };
    let times = modify_properties(ws, oi)
        .iter()
        .filter(|(n, _)| n.eq_ignore_ascii_case(&name))
        .count();
    let own = &ws.objects[oi];
    let reached = |o: &usize| {
        let other = &ws.objects[*o];
        if other.app == own.app {
            *o == base || other.id <= own.id
        } else {
            ws.declares_dependency(own.app, &ws.apps[other.app].id)
        }
    };
    let field = std::iter::once(base)
        .chain(ws.extensions_of(base).iter().copied())
        .filter(reached)
        .find_map(|o| own_field(ws, o, &name));
    let gone = |f: &crate::members::FieldInfo| {
        f.properties.iter().any(|(k, v)| {
            k.eq_ignore_ascii_case("ObsoleteState")
                && ["Removed", "Moved"].iter().any(|s| v.trim().eq_ignore_ascii_case(s))
        })
    };
    times == 1 && field.is_some_and(|f| !gone(&f))
}
