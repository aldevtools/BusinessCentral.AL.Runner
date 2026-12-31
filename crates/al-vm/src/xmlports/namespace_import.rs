//! What an import of a rule port (`namespace_rule::applies`) answers to the namespaces of the port and of the document.
//!
//! BC writes one XML schema per namespace prefix from the port, compiles the set, and validates the document while it reads
//! it. This file does the same: `schemas` builds the set, `Schemas::compile` holds the errors of the port alone, `Walk` reads
//! the document against it. Assumption `xmlport-empty-namespace-prefix`.
//!
//! `Ok(None)` of `document` is a document outside the cells; the port without the rule (`ir::XmlPort::without_rule`) answers it:
//! another root name, an attribute with a prefix, text before the first child element, a required child that is missing below the
//! root, an element where the port has none, and the places that say `Stop::Unmeasured`. An error that comes earlier in the
//! document is decided: BC does not read the rest.
//!
//! The import takes only a port without an object trigger (`import_route`). An unreadable document, another root name, an
//! attribute with a prefix on the root and the shape of `unexplained` are declined before the errors of the port alone, every
//! other declined shape only where the schemas compile.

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

/// The content of one element while it is read.
struct Content<'a> {
    schemas: &'a Schemas<'a>,
    /// The declaration the element is validated against, if there is one.
    decl: Option<&'a Decl<'a>>,
    /// The child elements of the port's node.
    nodes: Vec<usize>,
    /// How many of the children the reader has passed or read. The last one may still repeat.
    read: usize,
}

impl<'a> Content<'a> {
    fn kids(&self) -> &'a [Kid<'a>] {
        self.decl.map_or(&[], |d| &d.kids)
    }

    fn node(&self, kid: &Kid) -> &'a ir::XmlNode {
        let (Kid::Own(Decl { node, .. }) | Kid::Ref(node, _)) = kid;
        &self.schemas.port.xp.nodes[*node]
    }

    /// The next child the port requires.
    fn required(&self) -> Option<&'a str> {
        let port = self.schemas.port;
        let mut left = self.nodes.iter().skip(self.read);
        left.find(|&&n| !port.xp.nodes[n].min_zero).map(|&n| port.local(n))
    }

    /// The children the schema takes after the last one: up to and including the first required one.
    fn followers(&self) -> std::ops::Range<usize> {
        let kids = self.kids();
        let required = (self.read..kids.len()).find(|&i| !self.node(&kids[i]).min_zero);
        self.read..required.map_or(kids.len(), |i| i + 1)
    }

    /// The last child where the schema takes it again: a text or table element, never a field element.
    fn repeat(&self) -> Option<usize> {
        let last = self.read.checked_sub(1)?;
        let kid = self.kids().get(last)?;
        (self.node(kid).kind != ir::XmlNodeKind::Field).then_some(last)
    }

    /// The import reads a second element for a table element and for one with nothing below it in the port. BC repeats a
    /// text element with child elements too, which the import does not.
    fn import_repeats(&self, kid: &Kid) -> bool {
        let (Kid::Own(Decl { node, .. }) | Kid::Ref(node, _)) = kid;
        let nodes = &self.schemas.port.xp.nodes;
        nodes[*node].kind == ir::XmlNodeKind::Table || nodes.iter().all(|n| n.parent != Some(*node))
    }

    /// An explicit `MaxOccurs` on the last child: whether it may repeat has no cell.
    fn sets_max(&self) -> bool {
        let last = self.read.checked_sub(1).and_then(|last| self.kids().get(last));
        last.is_some_and(|kid| self.node(kid).max_unbounded.is_some())
    }

    /// The child that takes element `x`, and the declaration `x` is validated against. A follower comes before a repeat.
    fn take(&self, e: &Elem, x: &Elem) -> Result<(usize, Option<&'a Decl<'a>>), Stop> {
        let name = (x.ns.as_str(), local_name(&x.name));
        if self.decl.is_none() {
            let next = self.nodes.get(self.read).map(|&n| self.schemas.port.local(n));
            return match next == Some(name.1) {
                true => Ok((self.read, self.schemas.find(name))),
                false => Err(Stop::Unmeasured),
            };
        }
        let kids = self.kids();
        let named = |i: &usize| self.schemas.name_of(&kids[*i]) == name;
        let Some(at) = self.followers().chain(self.repeat()).find(named) else {
            let what = format!("has invalid child element '{}'{}", name.1, in_ns(name.0));
            return Err(match self.expected()? {
                expected if expected.is_empty() => Stop::Unmeasured,
                expected => content_error(e, &what, &expected),
            });
        };
        if at < self.read && (self.sets_max() || !self.import_repeats(&kids[at])) {
            return Err(Stop::Unmeasured);
        }
        match &kids[at] {
            Kid::Own(d) => Ok((at, Some(d))),
            Kid::Ref(_, name) => Ok((at, self.schemas.find(*name))),
        }
    }

    /// The schema's list of the elements it takes here; empty where it takes none.
    fn expected(&self) -> Result<String, Stop> {
        if self.sets_max() {
            return Err(Stop::Unmeasured);
        }
        let mut groups: Vec<(&str, Vec<&str>)> = Vec::new();
        for at in self.repeat().into_iter().chain(self.followers()) {
            let (ns, local) = self.schemas.name_of(&self.kids()[at]);
            match groups.last_mut() {
                Some((last, names)) if *last == ns => names.push(local),
                _ => groups.push((ns, vec![local])),
            }
        }
        let groups = groups.iter();
        let groups: Vec<String> = groups
            .map(|(ns, names)| format!("'{}'{}", names.join(", "), in_ns(ns)))
            .collect();
        Ok(groups.join(" as well as "))
    }

    /// The error of a text at the current place in `e`; `None` where only the reader stops at it.
    fn text(&self, e: &Elem) -> Result<Option<Signal>, Stop> {
        if self.read == 0 {
            return Err(Stop::Unmeasured);
        }
        let table = |d: &Decl| self.schemas.port.xp.nodes[d.node].kind == ir::XmlNodeKind::Table;
        if self.decl.is_some_and(table) {
            return Err(content_error(e, "cannot contain text", &self.expected()?));
        }
        if self.decl.is_none() && self.read < self.nodes.len() {
            return Err(Stop::Unmeasured);
        }
        Ok(self.required().map(|next| not_expected(next, "")))
    }
}

/// The schema's error about the content of `e`, with the list of the elements it takes there.
fn content_error(e: &Elem, what: &str, expected: &str) -> Stop {
    let mut text = format!("The element '{}'{} {what}.", local_name(&e.name), in_ns(&e.ns));
    if !expected.is_empty() {
        text.push_str(&format!(" List of possible elements expected: {expected}."));
    }
    Stop::Error(schema_error(text))
}

fn in_ns(ns: &str) -> String {
    match ns {
        "" => String::new(),
        ns => format!(" in namespace '{ns}'"),
    }
}

/// Reads the document below its root. `path` holds the positions in `Elem::children` that lead to the current element; after a
/// stop it leads to the place of the error.
struct Walk<'a> {
    schemas: &'a Schemas<'a>,
    root: &'a Elem,
    path: Vec<usize>,
    /// The first element below the root with text after its last child element: the reader stops there.
    stuck: Option<Vec<usize>>,
    /// The number of children of the root that are read: a text after the last one the port requires ends the import.
    end: usize,
}

impl<'a> Walk<'a> {
    /// `decl` is the declaration of `e`; without one nothing is validated until a child that is declared.
    fn children(&mut self, node: usize, e: &Elem, decl: Option<&'a Decl<'a>>) -> Result<(), Stop> {
        let mut content = Content {
            schemas: self.schemas,
            decl,
            nodes: self.schemas.port.elements(node),
            read: 0,
        };
        for (at, child) in e.children.iter().enumerate() {
            self.path.push(at);
            match child {
                Node::Elem(x) => content.read = self.element(&content, e, x)? + 1,
                Node::Text(_) if is_text(child) && !content.nodes.is_empty() => {
                    let error = content.text(e)?;
                    if let Some(error) = error {
                        return Err(match self.stuck {
                            Some(_) => Stop::Unmeasured,
                            None => Stop::Error(error),
                        });
                    }
                    if self.path.len() == 1 {
                        self.end = at;
                        return Ok(());
                    }
                    let here = &self.path[..self.path.len() - 1];
                    self.stuck.get_or_insert_with(|| here.to_vec());
                }
                Node::Text(_) => {}
            }
            self.path.pop();
        }
        self.end_of(&content, e)
    }

    /// Reads child element `x` of `e`, and says which child of the port it is.
    fn element(&mut self, content: &Content<'a>, e: &Elem, x: &Elem) -> Result<usize, Stop> {
        let port = self.schemas.port;
        if let Some(stuck) = &self.stuck {
            let next = content.required().ok_or(Stop::Unmeasured)?;
            return Err(Stop::Error(not_expected(next, &self.after_text(stuck))));
        }
        let (at, own) = content.take(e, x)?;
        let t = *content.nodes.get(at).ok_or(Stop::Unmeasured)?;
        if has_prefixed_attribute(x) {
            return Err(Stop::Unmeasured);
        }
        // Two nodes of one name: the element is validated against the declaration of the other one.
        if let Some(other) = own.map(|d| d.node).filter(|&n| n != t) {
            let has = |a: &str| port.children(other, true).any(|n| port.local(n) == a);
            if let Some(a) = attributes(x).find(|a| !has(a)) {
                return Err(Stop::Error(attribute_not_declared(a)));
            }
        }
        if x.name != port.written(t) || !port.known(&x.ns) {
            // Measured for the next child only, not for a repeat or after a child that is left out.
            return Err(match at == content.read {
                true => Stop::Error(not_expected(port.local(t), &self.next_known())),
                false => Stop::Unmeasured,
            });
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
        Ok(at)
    }

    /// The end tag of `e`. A required child that is missing has cells for the root only.
    fn end_of(&mut self, content: &Content, e: &Elem) -> Result<(), Stop> {
        let kids = content.kids();
        let complete = match content.decl {
            Some(_) => content.followers().all(|i| content.node(&kids[i]).min_zero),
            None => content.read == content.nodes.len(),
        };
        if complete {
            return Ok(());
        }
        if content.decl.is_none() || self.stuck.is_some() || !self.path.is_empty() {
            return Err(Stop::Unmeasured);
        }
        self.path.push(e.children.len());
        Err(content_error(e, "has incomplete content", &content.expected()?))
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

fn has_prefixed_attribute(e: &Elem) -> bool {
    attributes(e).any(|a| a.contains(':'))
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

/// The document of an import by the rule: the tree without namespace declarations, holding the place the import stops at if it
/// does, or the error that comes before anything is read. `Ok(None)`: the rule does not decide the document (see the module).
pub(super) fn document(xp: &ir::XmlPort, top: usize, text: &str) -> Result<Option<Elem>, Signal> {
    let port = Port { xp };
    let parsed = match al_builtins::xmlport::parse_prefixed_root(text, "", "") {
        Err(ReadFailure::RootInNamespace { prefix, ns, .. }) => {
            al_builtins::xmlport::parse_prefixed_root(text, &prefix, &ns)
        }
        other => other,
    };
    let Ok(mut root) = parsed else { return Ok(None) };
    if local_name(&root.name) != port.local(top) || has_prefixed_attribute(&root) || unexplained(port, &root) {
        return Ok(None);
    }
    let schemas = Schemas::build(port, top)?;
    schemas.compile()?;
    check_root(&schemas, top, &root)?;
    let mut walk = Walk {
        schemas: &schemas,
        root: &root,
        path: Vec::new(),
        stuck: None,
        end: root.children.len(),
    };
    let stop = if reads_xmlns(port, top, &root) {
        walk.path.push(elements_of(&root).next().map_or(walk.end, |(at, _)| at));
        Err(Stop::Error(xerr(
            "The Attribute <xmlns> is unexpected.",
            "XmlPortUnexpectedAttribute",
        )))
    } else {
        walk.children(top, &root, schemas.find((&root.ns, port.local(top))))
    };
    let (path, end) = (walk.path, walk.end);
    match stop {
        Ok(()) => root.children.truncate(end),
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

/// Puts `error` in the place at `path`, which may be the end of an element: what stands before it is read, with its triggers,
/// and then the import fails.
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
    let place = Node::Elem(place);
    match e.children.get_mut(last) {
        Some(child) => *child = place,
        None => e.children.push(place),
    }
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
