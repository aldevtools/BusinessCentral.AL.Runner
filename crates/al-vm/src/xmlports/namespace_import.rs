//! What an import of a rule port (`namespace_rule::applies`) answers to the namespaces of the port and of the document.
//!
//! BC writes one XML schema per namespace prefix from the port, compiles the set, and validates the document while it reads
//! it. This file does the same: `schemas` builds the set, `Schemas::compile` holds the errors of the port alone, `Walk` reads
//! the document against it. Assumption `xmlport-empty-namespace-prefix`.
//!
//! `Ok(None)` of `document` is a document outside the cells, which main's code answers: another root name, elements that are
//! missing, repeated or in another order, text before or between child elements, an attribute with a prefix (unless the
//! namespace of the root's first child is already wrong, `first_child_refused`), a `""` entry after a named one.

use super::{Elem, attribute_not_declared, prefixed_import, schema_error, xerr};
use crate::Signal;
use al_builtins::xmlport::{Node, ReadFailure};
use al_ir as ir;

/// The namespace uri and the local name of an element.
type Name<'a> = (&'a str, &'a str);

/// An element the schema of namespace `ns` declares.
struct Decl<'a> {
    node: usize,
    ns: &'a str,
    kids: Vec<Kid<'a>>,
}

/// A child in the content model of a declared element.
enum Kid<'a> {
    /// Declared in place: the child has the prefix of its parent.
    Own(Decl<'a>),
    /// A reference to an element that the schema of another prefix has to declare.
    Ref(usize, Name<'a>),
}

/// The schema set of a port: the main schema's root element first, then the elements each other prefix entry declares.
struct Schemas<'a> {
    port: Port<'a>,
    targets: Vec<&'a str>,
    globals: Vec<Decl<'a>>,
}

#[derive(Clone, Copy)]
struct Port<'a> {
    xp: &'a ir::XmlPort,
}

impl<'a> Port<'a> {
    /// The prefix entry a node belongs to; `""` for a node without a prefix.
    fn class(self, i: usize) -> &'a str {
        self.xp.nodes[i].ns_prefix.as_deref().unwrap_or_default()
    }

    fn uri(self, class: &str) -> Option<&'a str> {
        super::namespace_rule::uri_of(self.xp, class)
    }

    fn local(self, i: usize) -> &'a str {
        &self.xp.nodes[i].xml_name
    }

    /// The name as the reader expects it in the document.
    fn written(self, i: usize) -> String {
        match self.class(i) {
            "" => self.local(i).to_string(),
            prefix => format!("{prefix}:{}", self.local(i)),
        }
    }

    fn is_attribute(self, i: usize) -> bool {
        matches!(
            self.xp.nodes[i].kind,
            ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::FieldAttr
        )
    }

    fn children(self, parent: usize, attributes: bool) -> impl Iterator<Item = usize> + 'a {
        let nodes = 0..self.xp.nodes.len();
        nodes.filter(move |&i| self.xp.nodes[i].parent == Some(parent) && self.is_attribute(i) == attributes)
    }

    fn elements(self, parent: usize) -> Vec<usize> {
        self.children(parent, false).collect()
    }

    /// The namespaces the reader takes; it never reads an element of any other.
    fn known(self, uri: &str) -> bool {
        uri == self.xp.default_ns.as_deref().unwrap_or_default() || self.xp.namespaces.iter().any(|(_, u)| u == uri)
    }
}

impl<'a> Schemas<'a> {
    /// The schema set, or the error of a reference to a node without a prefix where the port has no `""` entry to write.
    fn build(port: Port<'a>, top: usize) -> Result<Self, Signal> {
        let root = port.class(top);
        let main = port.xp.default_ns.as_deref().or(port.uri(root)).unwrap_or_default();
        let mut declared = Vec::new();
        let first = declare(port, top, main, &mut vec![root], &mut declared)?;
        let mut targets = vec![main];
        let mut globals = vec![first];
        for (entry, uri) in port.xp.namespaces.iter().filter(|(p, _)| p != root) {
            targets.push(uri);
            for (_, decl) in declared.iter_mut().filter(|(class, _)| class == entry) {
                globals.extend(decl.take());
            }
        }
        Ok(Schemas { port, targets, globals })
    }

    fn find(&self, name: Name) -> Option<&Decl<'a>> {
        let mut globals = self.globals.iter();
        globals.find(|d| (d.ns, self.port.local(d.node)) == name)
    }

    /// Compiles the set: an element declared twice, then the first reference that nothing declares, in the order of .NET, which
    /// takes the content models from a stack.
    fn compile(&self) -> Result<(), Signal> {
        for (at, d) in self.globals.iter().enumerate() {
            let name = (d.ns, self.port.local(d.node));
            if self.globals[..at]
                .iter()
                .any(|e| (e.ns, self.port.local(e.node)) == name)
            {
                return Err(xerr(
                    format!("The global element '{}:{}' has already been declared.", name.0, name.1),
                    "XmlPortImport:XmlSchema",
                ));
            }
        }
        let mut stack: Vec<&Decl> = self.globals.iter().collect();
        while let Some(d) = stack.pop() {
            for kid in &d.kids {
                match kid {
                    Kid::Own(d) => stack.push(d),
                    Kid::Ref(_, name) if self.find(*name).is_none() => {
                        return Err(xerr(
                            format!("The '{}:{}' element is not declared.", name.0, name.1),
                            "XmlPortImport:XmlSchema",
                        ));
                    }
                    Kid::Ref(..) => {}
                }
            }
        }
        Ok(())
    }

    fn name_of(&self, kid: &Kid<'a>) -> Name<'a> {
        match kid {
            Kid::Own(d) => (d.ns, self.port.local(d.node)),
            Kid::Ref(_, name) => *name,
        }
    }
}

/// Declares `node` in namespace `ns`. Children of other prefixes go to `declared`, except below a node that has that prefix
/// already (`open`): BC does not write such an element a second time, so nothing declares it.
fn declare<'a>(
    port: Port<'a>,
    node: usize,
    ns: &'a str,
    open: &mut Vec<&'a str>,
    declared: &mut Vec<(&'a str, Option<Decl<'a>>)>,
) -> Result<Decl<'a>, Signal> {
    let mut kids = Vec::new();
    for k in port.elements(node) {
        let class = port.class(k);
        if class == port.class(node) {
            kids.push(Kid::Own(declare(port, k, ns, open, declared)?));
            continue;
        }
        let uri = port.uri(class).ok_or_else(prefixed_import::empty_prefix_error)?;
        kids.push(Kid::Ref(k, (uri, port.local(k))));
        let place = (!open.contains(&class)).then(|| {
            declared.push((class, None));
            declared.len() - 1
        });
        open.push(class);
        let decl = declare(port, k, uri, open, declared)?;
        open.pop();
        if let Some(place) = place {
            declared[place].1 = Some(decl);
        }
    }
    Ok(Decl { node, ns, kids })
}

/// Why a walk ends before the end of the document.
enum Stop {
    Error(Signal),
    /// A shape without a cell.
    Unmeasured,
}

/// Reads the document below its root. `path` holds the positions in `Elem::children` that lead to the current element; after a
/// stop it leads to the place of the error.
struct Walk<'a> {
    schemas: &'a Schemas<'a>,
    root: &'a Elem,
    path: Vec<usize>,
    /// The first element with text after its last child element: the reader stops there.
    stuck: Option<Vec<usize>>,
}

impl Walk<'_> {
    /// `decl` is the declaration of `e`; without one nothing is validated until a child that is declared.
    fn children(&mut self, node: usize, e: &Elem, decl: Option<&Decl>) -> Result<(), Stop> {
        let port = self.schemas.port;
        for (i, ((at, x), t)) in elements_of(e).zip(port.elements(node)).enumerate() {
            self.path.push(at);
            if let Some(stuck) = &self.stuck {
                return Err(Stop::Error(not_expected(port.local(t), &self.after_text(stuck))));
            }
            let name = (x.ns.as_str(), local_name(&x.name));
            let own = match decl {
                None => self.schemas.find(name),
                Some(d) => {
                    let kid = d.kids.get(i).ok_or(Stop::Unmeasured)?;
                    if self.schemas.name_of(kid) != name {
                        return Err(self.invalid_child(e, name, d, i));
                    }
                    match kid {
                        Kid::Own(d) => Some(d),
                        Kid::Ref(_, name) => self.schemas.find(*name),
                    }
                }
            };
            // Two nodes of one name: the element is validated against the declaration of the other one.
            if let Some(other) = own.map(|d| d.node).filter(|&n| n != t) {
                let has = |a: &str| port.children(other, true).any(|n| port.local(n) == a);
                if let Some(a) = attributes(x).find(|a| !has(a)) {
                    return Err(Stop::Error(attribute_not_declared(a)));
                }
            }
            if x.name != port.written(t) || !port.known(&x.ns) {
                return Err(Stop::Error(not_expected(port.local(t), &self.next_known())));
            }
            if let (Some(d), Some(text)) = (own, x.children.iter().position(is_text)) {
                let table = port.xp.nodes[d.node].kind == ir::XmlNodeKind::Table;
                if table && d.kids.is_empty() && port.children(d.node, true).next().is_some() {
                    self.path.push(text);
                    return Err(Stop::Error(schema_error(
                        "The element cannot contain text. Content model is empty.",
                    )));
                }
            }
            self.children(t, x, own)?;
            if self.stuck.is_none() && elements_of(x).next().is_some() && x.children.iter().any(is_text) {
                self.stuck = Some(self.path.clone());
            }
            self.path.pop();
        }
        Ok(())
    }

    /// The schema's error at child `i` of `e`. The schema lets a text or table element repeat, a field element not, so the
    /// child before it is still possible in the first case.
    fn invalid_child(&self, e: &Elem, found: Name, decl: &Decl, i: usize) -> Stop {
        let port = self.schemas.port;
        let mut expected: Vec<(&str, Vec<&str>)> = Vec::new();
        for (at, kid) in decl.kids.iter().enumerate().take(i + 1).skip(i.saturating_sub(1)) {
            let node = match kid {
                Kid::Own(d) => d.node,
                Kid::Ref(node, _) => *node,
            };
            if at < i && port.xp.nodes[node].max_unbounded.is_some() {
                return Stop::Unmeasured;
            }
            if at < i && port.xp.nodes[node].kind == ir::XmlNodeKind::Field {
                continue;
            }
            let (ns, local) = self.schemas.name_of(kid);
            match expected.last_mut() {
                Some((last, names)) if *last == ns => names.push(local),
                _ => expected.push((ns, vec![local])),
            }
        }
        let in_ns = |ns: &str| match ns {
            "" => String::new(),
            ns => format!(" in namespace '{ns}'"),
        };
        let expected: Vec<String> = expected
            .iter()
            .map(|(ns, names)| format!("'{}'{}", names.join(", "), in_ns(ns)))
            .collect();
        Stop::Error(schema_error(format!(
            "The element '{}'{} has invalid child element '{}'{}. List of possible elements expected: {}.",
            local_name(&e.name),
            in_ns(&e.ns),
            found.1,
            in_ns(found.0),
            expected.join(" as well as ")
        )))
    }

    /// The element the reader stands on when it reads the element at `path`: it passes over elements in a namespace it does not
    /// know, with their content, to the next element or end tag of one it knows.
    fn next_known(&self) -> String {
        let port = self.schemas.port;
        for depth in (0..self.path.len()).rev() {
            let parent = element_at(self.root, &self.path[..depth]);
            // The element at `path` itself counts; of the elements around it only what follows them.
            let from = self.path[depth] + usize::from(depth + 1 < self.path.len());
            if let Some((_, x)) = elements_of(parent).find(|(at, x)| *at >= from && port.known(&x.ns)) {
                return x.name.clone();
            }
            if port.known(&parent.ns) {
                return parent.name.clone();
            }
        }
        String::new()
    }

    /// The name at the reader's place after the text of the element at `stuck`: from that text it moved on by one text or end tag
    /// for each element that ended up to the current one. A text has no name.
    fn after_text(&self, stuck: &[usize]) -> String {
        let ended = stuck.len() - self.path.len() + 1;
        let mut places = vec![String::new()];
        for depth in (self.path.len()..=stuck.len()).rev() {
            let e = element_at(self.root, &stuck[..depth]);
            if depth < stuck.len() && e.children.iter().any(is_text) {
                places.push(String::new());
            }
            places.push(e.name.clone());
        }
        places.swap_remove(ended)
    }
}

fn not_expected(expected: &str, received: &str) -> Signal {
    xerr(
        format!("The Element <{expected}> is expected by Min Occurs value: Once. Element received: <{received}>."),
        "XmlPortMetadata",
    )
}

fn local_name(name: &str) -> &str {
    name.rsplit_once(':').map_or(name, |(_, local)| local)
}

fn is_text(n: &Node) -> bool {
    matches!(n, Node::Text(t) if !t.trim().is_empty())
}

fn is_declaration(name: &str) -> bool {
    name == "xmlns" || name.starts_with("xmlns:")
}

/// The names of the attributes that are no namespace declarations.
fn attributes(e: &Elem) -> impl Iterator<Item = &str> {
    e.attrs.iter().map(|(n, _)| n.as_str()).filter(|n| !is_declaration(n))
}

/// The child elements with their positions in `Elem::children`.
fn elements_of(e: &Elem) -> impl Iterator<Item = (usize, &Elem)> {
    e.children.iter().enumerate().filter_map(|(at, c)| match c {
        Node::Elem(c) => Some((at, c)),
        Node::Text(_) => None,
    })
}

fn element_at<'e>(root: &'e Elem, path: &[usize]) -> &'e Elem {
    path.iter().fold(root, |e, &at| match &e.children[at] {
        Node::Elem(c) => c,
        Node::Text(_) => e,
    })
}

/// The document has the elements of the port, each once and in order, no text before a child element and no attribute with a
/// prefix.
fn same_shape(port: Port, node: usize, e: &Elem) -> bool {
    let nodes = port.elements(node);
    let last = elements_of(e).last().map_or(0, |(at, _)| at);
    elements_of(e).count() == nodes.len()
        && !e.children[..last].iter().any(is_text)
        && !attributes(e).any(|a| a.contains(':'))
        && elements_of(e)
            .zip(nodes)
            .all(|((_, x), n)| local_name(&x.name) == port.local(n) && same_shape(port, n, x))
}

/// The one shape in the cells that this rule does not explain: a table element with a child of its own prefix and name, and
/// such an element in a namespace the reader does not know.
fn unexplained(port: Port, root: &Elem) -> bool {
    fn has(port: Port, name: &str, e: &Elem) -> bool {
        (local_name(&e.name) == name && !port.known(&e.ns)) || elements_of(e).any(|(_, x)| has(port, name, x))
    }
    (0..port.xp.nodes.len())
        .filter(|&i| port.xp.nodes[i].kind == ir::XmlNodeKind::Table)
        .filter(|&i| {
            let twin = |k: usize| port.local(k) == port.local(i) && port.class(k) == port.class(i);
            port.children(i, false).any(twin)
        })
        .any(|i| has(port, port.local(i), root))
}

/// The errors of the root element.
fn check_root(schemas: &Schemas, top: usize, root: &Elem) -> Result<(), Signal> {
    let port = schemas.port;
    let local = local_name(&root.name);
    if schemas.find((&root.ns, local)).is_none() && schemas.targets.contains(&root.ns.as_str()) {
        return Err(prefixed_import::not_declared(&root.ns, local));
    }
    if root.name != port.written(top) || !port.known(&root.ns) {
        return Err(super::import_xml::element_not_found(port.local(top)));
    }
    Ok(())
}

/// Whether the reader meets `xmlns` as an attribute of the root: at every second place, up to the first attribute of the port.
fn reads_xmlns(port: Port, top: usize, root: &Elem) -> bool {
    let has_attributes = port.children(top, true).next().is_some();
    let names = root.attrs.iter().map(|(n, _)| n.as_str());
    let mut read = names.take_while(|n| is_declaration(n) || !has_attributes).enumerate();
    read.any(|(at, n)| at % 2 == 1 && n == "xmlns")
}

/// Whether two sibling elements have one name. What BC answers to such a document is not measured here.
fn has_repeat(e: &Elem) -> bool {
    let mut seen = Vec::new();
    elements_of(e).any(|(_, x)| {
        let repeated = seen.contains(&local_name(&x.name));
        seen.push(local_name(&x.name));
        repeated || has_repeat(x)
    })
}

/// The schema's error at the first child of a text element root, when only that child's namespace is wrong: the import stops
/// there, before anything is read, so the rest of the document does not matter. Any other departure from the port is `None`.
fn first_child_refused(schemas: &Schemas, top: usize, root: &Elem) -> Option<Signal> {
    let port = schemas.port;
    let plain_root = port.xp.nodes[top].kind == ir::XmlNodeKind::Text
        && port.children(top, true).next().is_none()
        && attributes(root).next().is_none()
        && check_root(schemas, top, root).is_ok()
        && !reads_xmlns(port, top, root)
        && !has_repeat(root);
    let (at, child) = elements_of(root).next()?;
    if !plain_root || root.children[..at].iter().any(is_text) {
        return None;
    }
    let decl = schemas.find((&root.ns, port.local(top)))?;
    let (ns, local) = schemas.name_of(decl.kids.first()?);
    let found = (child.ns.as_str(), local_name(&child.name));
    if found.1 != local || found.0 == ns {
        return None;
    }
    let walk = Walk {
        schemas,
        root,
        path: vec![at],
        stuck: None,
    };
    match walk.invalid_child(root, found, decl, 0) {
        Stop::Error(error) => Some(error),
        Stop::Unmeasured => None,
    }
}

/// The document of an import by the rule: the tree without namespace declarations, holding the place the import stops at if it
/// does, or the error that comes before anything is read. `Ok(None)`: main answers the document (see the module).
pub(super) fn document(xp: &ir::XmlPort, top: usize, text: &str) -> Result<Option<Elem>, Signal> {
    let port = Port { xp };
    if xp.namespaces.iter().skip(1).any(|(p, _)| p.is_empty()) {
        return Ok(None);
    }
    let schemas = Schemas::build(port, top)?;
    schemas.compile()?;
    let parsed = match al_builtins::xmlport::parse_prefixed_root(text, "", "") {
        Err(ReadFailure::RootInNamespace { prefix, ns, .. }) => {
            al_builtins::xmlport::parse_prefixed_root(text, &prefix, &ns)
        }
        other => other,
    };
    let Ok(mut root) = parsed else { return Ok(None) };
    if local_name(&root.name) != port.local(top) || unexplained(port, &root) {
        return Ok(None);
    }
    if !same_shape(port, top, &root) {
        return first_child_refused(&schemas, top, &root).map_or(Ok(None), Err);
    }
    check_root(&schemas, top, &root)?;
    let mut walk = Walk {
        schemas: &schemas,
        root: &root,
        path: Vec::new(),
        stuck: None,
    };
    let stop = if reads_xmlns(port, top, &root) {
        walk.path.extend(elements_of(&root).next().map(|(at, _)| at));
        Err(Stop::Error(xerr(
            "The Attribute <xmlns> is unexpected.",
            "XmlPortUnexpectedAttribute",
        )))
    } else {
        walk.children(top, &root, schemas.find((&root.ns, port.local(top))))
    };
    let path = walk.path;
    match stop {
        Ok(()) => {}
        Err(Stop::Unmeasured) => return Ok(None),
        Err(Stop::Error(error)) => stop_at(&mut root, &path, error),
    }
    keep_what_is_read(&mut root);
    Ok(Some(root))
}

/// Drops the namespace declarations and the text of an element with child elements: its variable stays empty.
fn keep_what_is_read(e: &mut Elem) {
    e.attrs.retain(|(n, _)| !is_declaration(n));
    if elements_of(e).next().is_some() {
        e.children.retain(|c| matches!(c, Node::Elem(_)));
    }
    for c in e.children.iter_mut() {
        if let Node::Elem(c) = c {
            keep_what_is_read(c);
        }
    }
}

/// Puts `error` in the place at `path`: what stands before it is read, with its triggers, and then the import fails.
fn stop_at(root: &mut Elem, path: &[usize], error: Signal) {
    let Signal::Error(error) = error else { return };
    let mut place = Elem::new("");
    place.attrs = vec![(error.code.to_string(), error.message.to_string())];
    let Some((&last, above)) = path.split_last() else {
        return;
    };
    let mut e = root;
    for &at in above {
        match &mut e.children[at] {
            Node::Elem(c) => e = c,
            Node::Text(_) => return,
        }
    }
    e.children[last] = Node::Elem(place);
}

/// The error an import stops with at an element (`stop_at`); `None` for an element of the document.
pub(super) fn stopped(e: &Elem) -> Option<Signal> {
    match &e.attrs[..] {
        [(code, message)] if e.name.is_empty() => Some(xerr(message.clone(), code)),
        _ => None,
    }
}

#[cfg(test)]
mod tests;
