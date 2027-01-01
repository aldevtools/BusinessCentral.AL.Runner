//! The one thing read from the `SymbolReference.json` of a dependency package without AL source: the type, name and id
//! of its objects (ADR-013, amendment 2026-12-26). The types below name the only keys that are taken.

use al_ir::{ObjKind, UnsourcedObject};
use serde::Deserialize;

#[derive(Deserialize)]
#[serde(rename_all = "PascalCase")]
struct Namespace {
    #[serde(default)]
    name: String,
    #[serde(default)]
    namespaces: Vec<Namespace>,
    #[serde(default)]
    tables: Vec<Object>,
    #[serde(default)]
    codeunits: Vec<Object>,
    #[serde(default)]
    pages: Vec<Object>,
    #[serde(default)]
    reports: Vec<Object>,
    #[serde(default)]
    xml_ports: Vec<Object>,
    #[serde(default)]
    queries: Vec<Object>,
}

#[derive(Deserialize)]
#[serde(rename_all = "PascalCase")]
struct Object {
    id: i32,
    name: String,
}

/// The objects `symbols` lists, the nested namespaces included. `None` when the file is not a symbol file that can be
/// read: the package then gives no names.
pub fn listed_objects(symbols: &[u8]) -> Option<Vec<UnsourcedObject>> {
    let bytes = symbols.strip_prefix(b"\xef\xbb\xbf").unwrap_or(symbols);
    // Some packages pad the file with zero bytes after the JSON value.
    let top: Namespace = serde_json::Deserializer::from_slice(bytes).into_iter().next()?.ok()?;
    let mut out = Vec::new();
    collect(top, "", &mut out);
    Some(out)
}

fn collect(scope: Namespace, path: &str, out: &mut Vec<UnsourcedObject>) {
    let namespace = match (path, scope.name.as_str()) {
        (path, "") => path.to_string(),
        ("", name) => name.to_string(),
        (path, name) => format!("{path}.{name}"),
    };
    for (kind, list) in [
        (ObjKind::Table, scope.tables),
        (ObjKind::Codeunit, scope.codeunits),
        (ObjKind::Page, scope.pages),
        (ObjKind::Report, scope.reports),
        (ObjKind::XmlPort, scope.xml_ports),
        (ObjKind::Query, scope.queries),
    ] {
        out.extend(list.into_iter().map(|o| UnsourcedObject {
            kind,
            namespace: namespace.clone(),
            name: o.name,
            id: o.id,
        }));
    }
    for child in scope.namespaces {
        collect(child, &namespace, out);
    }
}
