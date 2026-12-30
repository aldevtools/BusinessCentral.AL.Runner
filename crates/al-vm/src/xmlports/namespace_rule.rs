//! BC's namespace rule of an XmlPort: how an export writes prefixes and `xmlns`, and what an import answers to the namespaces of
//! a document. One rule per direction for every combination of `Namespaces`, DefaultNamespace, UseDefaultNamespace and the
//! nodes' prefixes (assumption `xmlport-empty-namespace-prefix`; al-sema `xmlports/empty_prefix.rs` decides which ports).

use super::{Elem, prefixed_import, schema_error, xerr};
use crate::Signal;
use al_builtins::assumptions::Assumption;
use al_builtins::xmlport::{Node, ReadFailure};
use al_ir as ir;

/// The port takes this rule.
pub(super) fn applies(xp: &ir::XmlPort) -> bool {
    xp.assumes.contains(&Assumption::XmlportEmptyNamespacePrefix)
}

fn named(xp: &ir::XmlPort) -> impl DoubleEndedIterator<Item = &(String, String)> {
    xp.namespaces.iter().filter(|(p, _)| !p.is_empty())
}

fn uri_of<'a>(xp: &'a ir::XmlPort, prefix: &str) -> Option<&'a str> {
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

/// The error an import stops with at an element (`stop_at`); `None` for an element of the document.
pub(super) fn stopped(e: &Elem) -> Option<Signal> {
    match &e.attrs[..] {
        [(code, message)] if e.name.is_empty() => Some(xerr(message.clone(), code)),
        _ => None,
    }
}

/// Puts `error` in the place of an element: what stands before it is read, with its triggers, and then the import fails.
fn stop_at(e: &mut Elem, error: Signal) {
    if let Signal::Error(error) = error {
        e.name = String::new();
        e.attrs = vec![(error.code.to_string(), error.message.to_string())];
        e.children.clear();
    }
}

struct Port<'a> {
    xp: &'a ir::XmlPort,
    /// The namespace of a node without a prefix.
    plain: &'a str,
    /// The namespaces the reader takes for a node without a prefix.
    free: Vec<&'a str>,
}

impl<'a> Port<'a> {
    fn prefix(&self, i: usize) -> Option<&'a str> {
        self.xp.nodes[i].ns_prefix.as_deref()
    }

    fn uri(&self, i: usize) -> &'a str {
        self.prefix(i).and_then(|p| uri_of(self.xp, p)).unwrap_or(self.plain)
    }

    fn name(&self, i: usize) -> String {
        let local = &self.xp.nodes[i].xml_name;
        self.prefix(i).map_or(local.clone(), |p| format!("{p}:{local}"))
    }

    fn elements(&self, parent: usize) -> impl Iterator<Item = usize> + '_ {
        (0..self.xp.nodes.len()).filter(move |&i| {
            self.xp.nodes[i].parent == Some(parent)
                && !matches!(
                    self.xp.nodes[i].kind,
                    ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::FieldAttr
                )
        })
    }

    /// The failure of the port alone, whatever the document: a plain element below one that names a prefix; with a `""` entry a
    /// child that is as plain as the root below an element that is not.
    fn broken(&self, top: usize, entry: Option<&str>, parent: usize) -> Option<Signal> {
        let plain = |i: usize| self.prefix(i).is_none();
        self.elements(parent).find_map(|c| {
            match entry {
                None if !plain(parent) && plain(c) => return Some(prefixed_import::empty_prefix_error()),
                Some(uri) if parent != top && plain(c) == plain(top) && plain(parent) != plain(top) => {
                    let uri = self.prefix(c).and_then(|p| uri_of(self.xp, p)).unwrap_or(uri);
                    let local = &self.xp.nodes[c].xml_name;
                    return Some(xerr(
                        format!("The '{uri}:{local}' element is not declared."),
                        "XmlPortImport:XmlSchema",
                    ));
                }
                _ => {}
            }
            self.broken(top, entry, c)
        })
    }

    /// The first element below `parent` whose namespace or written prefix fails becomes the place the import stops at.
    /// `valid`: the document's root is in the schema's namespace, so the schema check comes before the reader's.
    /// Whether it stopped; `None` when no cell has the element the reader would name.
    fn check(&self, parent: usize, e: &mut Elem, valid: bool) -> Option<bool> {
        let nodes: Vec<usize> = self.elements(parent).collect();
        let (written, local, ns) = (e.name.clone(), local_name(&e.name).to_string(), e.ns.clone());
        let names: Vec<Option<String>> = e
            .children
            .iter()
            .map(|c| match c {
                Node::Elem(c) if c.name.contains(':') => Some(c.name.clone()),
                _ => None,
            })
            .collect();
        for (at, c) in e.children.iter_mut().enumerate() {
            let Node::Elem(c) = c else { continue };
            let Some(&node) = nodes
                .iter()
                .find(|&&n| self.xp.nodes[n].xml_name == local_name(&c.name))
            else {
                continue;
            };
            // With a used default namespace and a `""` entry, a plain node below one that names a prefix is in the entry's uri.
            let entry = uri_of(self.xp, "").filter(|_| {
                self.xp.default_ns.is_some() && self.prefix(parent).is_some() && self.prefix(node).is_none()
            });
            let (uri, name) = (entry.unwrap_or(self.uri(node)), &self.xp.nodes[node].xml_name);
            let in_ns = |ns: &str| match ns {
                "" => String::new(),
                ns => format!(" in namespace '{ns}'"),
            };
            if valid && c.ns != uri {
                let error = schema_error(format!(
                    "The element '{local}'{} has invalid child element '{name}'{}. List of possible elements expected: '{name}'{}.",
                    in_ns(&ns),
                    in_ns(&c.ns),
                    in_ns(uri)
                ));
                stop_at(c, error);
                return Some(true);
            }
            if c.name != self.name(node) || (self.prefix(node).is_none() && !self.free.contains(&c.ns.as_str())) {
                // The reader names the element it stands on. Below a parent with a prefix it passes over children without one, back
                // to the parent; to a later child that has a prefix is pinned only below the root, in the entry's uri, with one
                // named prefix.
                let passes =
                    written.contains(':') && !c.name.contains(':') && (self.prefix(node).is_some() || entry.is_some());
                let next = names[at..].iter().flatten().next().filter(|_| passes);
                let top = self.xp.nodes[parent].parent.is_none();
                if next.is_some() && !(top && entry.is_some() && named(self.xp).count() == 1) {
                    return None;
                }
                let received = next.unwrap_or(if passes { &written } else { &c.name });
                let error = xerr(
                    format!(
                        "The Element <{name}> is expected by Min Occurs value: Once. Element received: <{received}>."
                    ),
                    "XmlPortMetadata",
                );
                stop_at(c, error);
                return Some(true);
            }
            if self.check(node, c, valid)? {
                return Some(true);
            }
        }
        Some(false)
    }
}

fn local_name(name: &str) -> &str {
    name.rsplit_once(':').map_or(name, |(_, local)| local)
}

/// The document of an import by the rule: the tree without namespace declarations, holding the place the import stops at if it
/// does, or the error that comes before anything is read. `Ok(None)`: a document outside the cells, main answers it (another
/// root name; three prefix declarations directly before `xmlns`; two prefixes on a used default namespace; a reader error
/// that names a later element in a shape without a cell).
pub(super) fn document(xp: &ir::XmlPort, top: usize, text: &str) -> Result<Option<Elem>, Signal> {
    let entry = uri_of(xp, "");
    let used = xp.default_ns.as_deref();
    let port = Port {
        xp,
        plain: used.or(entry).unwrap_or_default(),
        free: std::iter::once(used.unwrap_or_default()).chain(entry).collect(),
    };
    if used.is_some_and(|d| named(xp).filter(|(_, u)| u == d).count() > 1) {
        return Ok(None);
    }
    if let Some(e) = port.broken(top, entry, top) {
        return Err(e);
    }
    let parsed = match al_builtins::xmlport::parse(text) {
        Err(ReadFailure::RootInNamespace { prefix, ns, .. }) => {
            al_builtins::xmlport::parse_prefixed_root(text, &prefix, &ns)
        }
        other => other,
    };
    let Ok(mut root) = parsed else { return Ok(None) };
    let node = &xp.nodes[top];
    if local_name(&root.name) != node.xml_name {
        return Ok(None);
    }
    let ns = root.ns.clone();
    let sharing = xp.namespaces.iter().filter(|(_, u)| *u == ns).count();
    let own = match port.prefix(top) {
        None => port.free.contains(&ns.as_str()),
        Some(_) => port.uri(top) == ns,
    };
    if sharing > 0 && (!own || (used.is_some_and(|d| d != ns) && sharing > 1)) {
        return Err(prefixed_import::not_declared(&ns, &node.xml_name));
    }
    if root.name != port.name(top) || (port.prefix(top).is_none() && !port.free.contains(&ns.as_str())) {
        return Err(super::import_xml::element_not_found(&node.xml_name));
    }
    let declared = root.attrs.iter().take_while(|(n, _)| n.starts_with("xmlns:")).count();
    let then_default = root.attrs.get(declared).is_some_and(|(n, _)| n == "xmlns");
    if then_default && declared > 2 {
        return Ok(None);
    }
    if then_default && declared == 1 {
        if let Some(Node::Elem(first)) = root.children.iter_mut().find(|c| matches!(c, Node::Elem(_))) {
            let error = xerr("The Attribute <xmlns> is unexpected.", "XmlPortUnexpectedAttribute");
            stop_at(first, error);
        }
    } else {
        let schema = used.unwrap_or_else(|| port.uri(top));
        if port.check(top, &mut root, ns == schema).is_none() {
            return Ok(None);
        }
    }
    fn undeclare(e: &mut Elem) {
        if !e.name.is_empty() {
            e.attrs.retain(|(n, _)| n != "xmlns" && !n.starts_with("xmlns:"));
        }
        for c in e.children.iter_mut() {
            if let Node::Elem(c) = c {
                undeclare(c);
            }
        }
    }
    undeclare(&mut root);
    Ok(Some(root))
}
