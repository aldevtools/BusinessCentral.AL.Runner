//! AL0797 for the table names of an object's own members and properties that find a table with `ObsoleteState = Moved`
//! (`Workspace::moved_table_named`; al-runner issue 10956, assumption `moved-table-without-live-app`). The diagnostic is
//! at the member or property that holds the name. Sites, in every kind of object that has them:
//! - a section's `TableRelation` (table and table extension fields, a `modify` block, page and page extension fields, a
//!   request page's fields; must-not-compile 5523 to 5526 of corpus PR 2377: the table, a table extension, one branch of a
//!   conditional relation, a field of the table) and `CalcFormula`;
//! - the table of a `dataitem` (report, report extension, query) and of a `tableelement` (XmlPort);
//! - `Database::` in the attribute of an `[EventSubscriber]` (5540, 5556, 5577);
//! - the properties `SourceTable`, `TableNo` and the entries of `Permissions` (`PermissionForms`: `tabledata X = R` by name or
//!   id in a table, page, XmlPort, query, codeunit and report; `tabledata` and `table` by name in a permission set and its
//!   extension; corpus 5548 to 5552 and 5604 to 5611).
//!
//! What holds the name is read at one place, from the syntax node that holds it (`Naming::held_at`): the member of a
//! relation, a formula, and of a Record type or `Database::` in a trigger. A Record type and `Database::` of such a name are
//! the owners' of those sites (`moved_stub_variables.rs`, `check/infer.rs`), which ask the same
//! `Workspace::moved_table_named`. Not covered, main's result: a table name in a procedure's `Codeunit`, `Page` or `Report`
//! variable, the `Permissions` of a table extension, page extension or report extension.

use super::{offset_of, permissions_property, push};
use crate::workspace::{Diagnostic, Naming, ObjKind, Resolution, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::ast::{self, NodeText};

/// AL0797 for each moved table the members and properties of object `oi` name (see the module).
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    // Until the matrix cases are pinned. A compile refusal ends before any test runs, so it carries no flagged-pass
    // mark; naming the entry here makes its deletion at the pin lead to this check.
    let _rests_on = Assumption::MovedTableWithoutLiveApp;
    let file = ws.objects[oi].file;
    let kind = ws.objects[oi].kind;
    let report = |at: usize, parts: &[String], naming: Naming, out: &mut Vec<Diagnostic>| {
        if let Resolution::Found(t) = ws.resolve_ref(file, ObjKind::Table, parts)
            && let Some(message) = ws.moved_table_named(oi, t, &naming)
        {
            push(out, ws, file, at, "AL0797", message);
        }
    };
    for p in obj.properties() {
        let name = p.name();
        let at = offset_of(p.syntax());
        let wanted = (name.eq_ignore_ascii_case("SourceTable") && kind == ObjKind::Page)
            || (name.eq_ignore_ascii_case("TableNo") && kind == ObjKind::Codeunit);
        if wanted {
            let parts = crate::types::property_object_parts(&p.value_text());
            report(at, &parts, Naming::of_parts(&parts), out);
        } else if name.eq_ignore_ascii_case("Permissions")
            && let Some(forms) = PermissionForms::of(kind)
        {
            for entry in permissions_property::entries(&p.value_text()) {
                if let Some(parts) = permission_table(entry, forms.words) {
                    let naming = Naming::of_parts(&parts);
                    if forms.by_id || !naming.by_id {
                        report(at, &parts, naming, out);
                    }
                }
            }
        }
    }
    // `[EventSubscriber(ObjectType::Table, Database::"X", ...)]`: `Database::` gives AL0797 for a qualified name too (5540,
    // 5556), whatever the state of the procedure (5577).
    for attr in ast::routines_in(obj.syntax())
        .into_iter()
        .flat_map(|r| r.attributes().collect::<Vec<_>>())
        .filter(|a| a.name().eq_ignore_ascii_case("EventSubscriber"))
    {
        let args: Vec<String> = attr
            .args()
            .map(|a| a.children().map(|c| c.text_string()).collect())
            .unwrap_or_default();
        let name = args.get(1).and_then(|a| {
            a.split_once("::")
                .filter(|(q, _)| q.trim().eq_ignore_ascii_case("Database"))
                .map(|(_, n)| n)
        });
        let is_table = args
            .first()
            .is_some_and(|a| a.replace(' ', "").eq_ignore_ascii_case("ObjectType::Table"));
        if let Some(name) = name.filter(|_| is_table) {
            let parts = crate::types::property_object_parts(name);
            // `Database::<id>` is a syntax error (4146): main's result.
            if !Naming::of_parts(&parts).by_id {
                report(
                    offset_of(attr.syntax()),
                    &parts,
                    Naming::of_parts(&parts).after_database(),
                    out,
                );
            }
        }
    }
    for section in ast::sections_in(obj.syntax()) {
        let at = offset_of(section.syntax());
        let section_name = section.name();
        // The table of a data item or a table element.
        if (section_name.eq_ignore_ascii_case("dataitem")
            && matches!(kind, ObjKind::Report | ObjKind::ReportExtension | ObjKind::Query))
            || (section_name.eq_ignore_ascii_case("tableelement") && kind == ObjKind::XmlPort)
        {
            // A table id (`dataitem(D; 50100)`) is one part (5559, 5560).
            let id = section
                .args()
                .get(1)
                .filter(|a| !a.is_empty() && a.bytes().all(|b| b.is_ascii_digit()))
                .cloned();
            if let Some(parts) = section.arg_name_parts(1).or(id.map(|a| vec![a])) {
                report(at, &parts, Naming::of_parts(&parts), out);
            }
            continue;
        }
        for p in section.properties() {
            let text = p.value_text();
            if p.name().eq_ignore_ascii_case("TableRelation") {
                // Conditions with `filter(...)` are arms too (`parse` drops the whole relation: the entry's `filter` cell).
                for arm in crate::relation::parse_lenient(&text).unwrap_or_default() {
                    // The whole path names the table, or all but the last part do and the last is a field of it (5526).
                    let found = [arm.path.len(), arm.path.len().saturating_sub(1)]
                        .into_iter()
                        .filter(|&n| n > 0)
                        .map(|n| (n, ws.resolve_relation_target(file, ObjKind::Table, &arm.path[..n])))
                        .find(|(_, r)| matches!(r, Resolution::Found(_)));
                    if let Some((n, Resolution::Found(t))) = found {
                        let naming = Naming::of_parts(&arm.path[..n]).held_at(p.syntax());
                        if !naming.by_id
                            && let Some(message) = ws.moved_table_named(oi, t, &naming)
                        {
                            push(out, ws, file, at, "AL0797", message);
                        }
                    }
                }
            } else if p.name().eq_ignore_ascii_case("CalcFormula")
                && let Ok(formula) = crate::calcformula::parse(&text)
            {
                let naming = Naming::of_parts(&formula.table_path).held_at(p.syntax());
                if !naming.by_id
                    && let Resolution::Found(t) = ws.resolve_ref(file, ObjKind::Table, &formula.table_path)
                    && let Some(message) = ws.moved_table_named(oi, t, &naming)
                {
                    push(out, ws, file, at, "AL0797", message);
                }
            }
        }
    }
}

/// The entries of a `Permissions` property that name a table, by the kind of object that holds it (the matrix of assumption
/// `moved-table-without-live-app`, same on BC 27, 28 and 29; corpus 5548 to 5552 and 5604 to 5611).
#[derive(Clone, Copy)]
struct PermissionForms {
    /// The entry words that name a table.
    words: &'static [&'static str],
    /// Whether an entry may name the table by id (AL0797); a permission set takes no id (AL0653).
    by_id: bool,
}

impl PermissionForms {
    /// A table, page, XmlPort, query, codeunit and report take `tabledata` by name or id; a permission set and its extension
    /// `tabledata` and `table` by name. A table extension, page extension and report extension cannot hold the property
    /// (AL0246, AL0124): `None`, main's result.
    fn of(kind: ObjKind) -> Option<Self> {
        match kind {
            ObjKind::Table
            | ObjKind::Page
            | ObjKind::XmlPort
            | ObjKind::Query
            | ObjKind::Codeunit
            | ObjKind::Report => Some(Self {
                words: &["tabledata"],
                by_id: true,
            }),
            ObjKind::PermissionSet | ObjKind::PermissionSetExtension => Some(Self {
                words: &["tabledata", "table"],
                by_id: false,
            }),
            _ => None,
        }
    }
}

/// The parts of the table name of a `Permissions` entry (`tabledata "X" = R`, `table Ns."X" = X`) that starts with one of
/// `words`.
fn permission_table(entry: &str, words: &[&str]) -> Option<Vec<String>> {
    let entry = entry.trim_start();
    let word: String = entry.chars().take_while(|c| c.is_ascii_alphanumeric()).collect();
    if !words.iter().any(|w| word.eq_ignore_ascii_case(w)) {
        return None;
    }
    let rest = &entry[word.len()..];
    let mut quoted = false;
    let end = rest
        .char_indices()
        .find(|&(_, c)| {
            quoted ^= c == '"';
            c == '=' && !quoted
        })
        .map_or(rest.len(), |(i, _)| i);
    Some(crate::types::property_object_parts(rest[..end].trim()))
}
