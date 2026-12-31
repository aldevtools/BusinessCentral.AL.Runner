//! BC's namespace rule of an XmlPort, the export: how it writes prefixes and `xmlns` for every combination of `Namespaces`,
//! DefaultNamespace, UseDefaultNamespace and the nodes' prefixes (assumption `xmlport-empty-namespace-prefix`; al-sema
//! `xmlports/empty_prefix.rs` decides which ports). The import of the same ports is `namespace_import.rs`.

use super::Elem;
use al_builtins::assumptions::Assumption;
use al_builtins::xmlport::Node;
use al_ir as ir;

/// What every answer of the rule rests on; only a port of the rule names it.
pub(super) const ASSUMPTION: Assumption = Assumption::XmlportEmptyNamespacePrefix;

/// The port takes this rule.
pub(super) fn applies(xp: &ir::XmlPort) -> bool {
    xp.assumes.contains(&ASSUMPTION)
}

fn named(xp: &ir::XmlPort) -> impl DoubleEndedIterator<Item = &(String, String)> {
    xp.namespaces.iter().filter(|(p, _)| !p.is_empty())
}

pub(super) fn uri_of<'a>(xp: &'a ir::XmlPort, prefix: &str) -> Option<&'a str> {
    let found = xp.namespaces.iter().find(|(p, _)| p == prefix);
    found.map(|(_, u)| u.as_str())
}

/// Writes the namespaces into the exported tree, whose names carry the nodes' own prefixes. Without a used default namespace a
/// child keeps its own prefix. With one a child is written by its uri: with the last entry of that uri, else without a prefix,
/// and then it declares the default namespace where another is in scope. The root loses its prefix as soon as the document has a
/// default namespace, and its uri becomes that default.
pub(super) fn declare(root: &mut Elem, xp: &ir::XmlPort) {
    fn child(e: &mut Elem, xp: &ir::XmlPort, scope: &str, default: &str) {
        let (prefix, local) = e.name.split_once(':').unwrap_or(("", &e.name));
        let uri = if prefix.is_empty() { None } else { uri_of(xp, prefix) }.unwrap_or(default);
        let last = named(xp).rev().find(|(_, u)| u == uri);
        let mut inner = scope;
        if last.is_none() && scope != default {
            e.attrs.push(("xmlns".into(), default.to_string()));
            inner = default;
        }
        e.name = last.map_or(local.to_string(), |(p, _)| format!("{p}:{local}"));
        below(e, xp, inner, default);
    }
    fn below(e: &mut Elem, xp: &ir::XmlPort, scope: &str, default: &str) {
        for c in e.children.iter_mut() {
            if let Node::Elem(c) = c {
                child(c, xp, scope, default);
            }
        }
    }
    let default = xp.default_ns.as_deref().or_else(|| uri_of(xp, ""));
    let scope = default.map(|default| match root.name.split_once(':') {
        Some((prefix, local)) => {
            let scope = uri_of(xp, prefix).unwrap_or(default);
            root.name = local.to_string();
            scope
        }
        None => default,
    });
    if let (Some(scope), Some(default)) = (scope, xp.default_ns.as_deref()) {
        below(root, xp, scope, default);
    }
    for (at, (prefix, uri)) in named(xp).enumerate() {
        root.attrs.insert(at, (format!("xmlns:{prefix}"), uri.clone()));
    }
    if let Some(scope) = scope {
        root.attrs.push(("xmlns".into(), scope.to_string()));
    }
}
