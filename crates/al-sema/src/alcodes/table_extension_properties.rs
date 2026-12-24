//! The properties a table extension sets and does not take (al-runner issue 11264), each at the property:
//! - AL0404: `Clustered` and `Unique` on a key it adds (must-not-compile 1491), `AutoIncrement` (1415) and `SqlTimestamp`
//!   (1498) on a field it adds, with the name as written.
//! - AL0246: `AutoIncrement` and `SqlTimestamp` in a `modify`, with the property's own letter case.
//! - AL0124: any of them with its name in quotes, whatever its value.
//!
//! The pinned cases set each to `true` on an added key or field; every other form, AL0246 and AL0124 rest on assumption
//! `table-extension-property-forms`. alc reads the whole app before it judges a plain name: an error of member
//! order or a quoted name leaves no AL0404 and no AL0246 in the app, in whatever object and order they stand (must-not-compile
//! 5434 and 5436 to 5441; 5447 to 5468 for each kind of error [`super::member_order`] gives), and an AL0404 leaves no AL0246
//! (5435). The quoted names stand next to the errors of member order and next to each other, except where alc skips them after
//! the first error of member order ([`Unread`]; 5437, 5440, 5441, 5464 and 5465). Any other error of syntax does the same in alc.
//! This check does not read those, so beside one it keeps the diagnostics of the plain names: the app compiles in neither.
//!
//! Not judged, as alc gives another error there and none of these: a value that is no boolean literal under a plain name
//! (AL0220, 5417 and 5426) and the plain name in a `modify` of a field it cannot change (AL0295, AL0356, AL0433, AL0699 or
//! AL0797, 5427, 5430 and 5432) or of a base table the app does not see (AL0247, 5428 and 5443). The runner reports none of
//! these errors, so it still compiles such an extension. Beside such a property the others keep their diagnostic, where alc
//! gives only the other error: the app compiles in neither. An added key or field keeps its AL0404 without the base table
//! too, where alc gives only the AL0247: the workspace may lack a table that exists (1415 extends Customer).

use std::collections::{BTreeMap, HashMap, HashSet};

use super::member_order::Unread;
use super::{offset_of, property_not_in_context, push};
use crate::features::for_each_property;
use crate::members::{FieldInfo, modify_properties, own_field};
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
    /// What alc reports: the quoted names, and the plain ones only in an app with none of those and no error of member order,
    /// the first turn of them that finds one. `misordered`: member order finds an error in the app.
    fn reported(self, misordered: bool) -> Vec<Diagnostic> {
        if misordered || !self.quoted.is_empty() {
            self.quoted
        } else if !self.added.is_empty() {
            self.added
        } else {
            self.modified
        }
    }
}

/// The diagnostics for the table extensions among `objects`, app by app. `misordered`: the apps in which member order finds
/// an error; `unreads`: what it leaves unread, by object.
pub(super) fn check(
    ws: &Workspace,
    objects: impl Iterator<Item = usize>,
    misordered: &HashSet<usize>,
    unreads: &HashMap<usize, Unread>,
    out: &mut Vec<Diagnostic>,
) {
    let mut apps: BTreeMap<usize, Found> = BTreeMap::new();
    for oi in objects.filter(|&oi| ws.objects[oi].kind == ObjKind::TableExtension) {
        find(ws, oi, unreads.get(&oi), apps.entry(ws.objects[oi].app).or_default());
    }
    out.extend(
        apps.into_iter()
            .flat_map(|(app, found)| found.reported(misordered.contains(&app))),
    );
}

/// Adds the diagnostics of table extension `oi` to `found`, in source order.
fn find(ws: &Workspace, oi: usize, unread: Option<&Unread>, found: &mut Found) {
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
            if unread.is_some_and(|u| u.covers_after_misplaced(p.syntax())) {
                return;
            }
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

/// Whether the `modify` of table extension `oi` around property `p` names a field that it can change: no other `modify` of
/// `oi` names it, and the table `base` or an extension of `base` declares it, neither Removed nor Moved, where `oi` sees it: in
/// an app that BC lets its app see ([`Workspace::sees_on_bc`]; 5422, 5429, 5442 and 5444, not 5430 and 5443), in its own app by
/// an extension with an id not above its own. A live declaration beside a Moved one is the field (5445). Beside a
/// Removed one the compilers give AL0155 for the second name, so that pair is in no app that compiles. Whether an app is seen
/// is asked last, of a declaration that decides the answer: the question may record a use of an implied dependency.
fn modifies_a_field(ws: &Workspace, oi: usize, base: usize, p: &ast::Property) -> bool {
    let modify = p.syntax().ancestors().find_map(ast::Section::cast);
    let Some(name) = modify.and_then(|m| m.args().into_iter().next()) else {
        return false;
    };
    let named = modify_properties(ws, oi)
        .iter()
        .filter(|(n, _)| n.eq_ignore_ascii_case(&name))
        .count();
    let own = &ws.objects[oi];
    let gone = |f: &FieldInfo| {
        f.properties.iter().any(|(k, v)| {
            k.eq_ignore_ascii_case("ObsoleteState")
                && ["Removed", "Moved"].iter().any(|s| v.trim().eq_ignore_ascii_case(s))
        })
    };
    let seen = |app: usize| ws.sees_on_bc(own.app, app) == Some(true);
    named == 1
        && std::iter::once(base)
            .chain(ws.extensions_of(base).iter().copied())
            .filter(|&o| o == base || ws.objects[o].app != own.app || ws.objects[o].id <= own.id)
            .filter(|&o| own_field(ws, o, &name).is_some_and(|f| !gone(&f)))
            .any(|o| seen(ws.objects[base].app) && seen(ws.objects[o].app))
}
