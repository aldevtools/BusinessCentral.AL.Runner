//! The child-order check of an imported element against the schema.

use super::*;

/// Checks the child elements of an imported element against the schema's sequence: the children
/// in declaration order, each once (a table element any number of times) unless it is optional
/// (`MinOccurs = Zero`). The messages are .NET's schema validation messages
/// (corpus:"Probe XmlPort Contracts"/XmlPortImport_SchemaMismatch_ThrowsXmlPortInvalidXml).
pub(super) struct Sequence {
    /// `UseLax = true` on the port.
    lax: bool,
    /// The port's default namespace when it also declares prefixes: its elements are named `'X' in namespace 'uri'` in an error.
    qualify: Option<String>,
    decl: Vec<usize>,
    parent: String,
    pos: usize,
    seen: usize,
    /// An element of another namespace was skipped (UseLax) since the last element read: the current element does not repeat.
    after_any: bool,
    optional: Vec<bool>,
    repeat: Vec<bool>,
    /// The name an element has in the document: `prefix:Name` for a prefixed field element.
    names: Vec<String>,
    /// The name as an error lists it, quoted: `'Name'`, or `'Name' in namespace 'uri'` for a prefixed element.
    shown: Vec<String>,
    /// The namespace of each node's prefix, `None` for a node without one.
    uris: Vec<Option<String>>,
    /// How a measured prefixed layout names the parent and an invalid child (`prefixed_import.rs`).
    naming: super::prefixed_import::Naming,
}

impl Sequence {
    pub(super) fn new(schema: &Schema, node: usize) -> Sequence {
        let decl: Vec<usize> = schema
            .children(node)
            .into_iter()
            .filter(|&c| {
                !matches!(
                    schema.node(c).kind,
                    ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::FieldAttr
                )
            })
            .collect();
        let qualify = schema
            .xp()
            .default_ns
            .clone()
            .filter(|_| !schema.xp().namespaces.is_empty());
        let qualify_for_shown = qualify.clone();
        let naming = super::prefixed_import::Naming::of(schema, node);
        Sequence {
            lax: schema.xp().use_lax,
            parent: match qualify.as_ref().or(naming.parent_ns.as_ref()) {
                // read as `'{parent}'`: `'Item' in namespace 'uri'`
                Some(ns) => format!("{}' in namespace '{ns}", schema.node(node).xml_name),
                None => schema.node(node).xml_name.clone(),
            },
            naming,
            qualify,
            pos: 0,
            seen: 0,
            after_any: false,
            uris: decl
                .iter()
                .map(|&c| {
                    let p = schema.node(c).ns_prefix.as_deref()?;
                    schema
                        .xp()
                        .namespaces
                        .iter()
                        .find(|(q, _)| q == p)
                        .map(|(_, u)| u.clone())
                })
                .collect(),
            optional: decl.iter().map(|&c| schema.node(c).min_zero).collect(),
            repeat: decl.iter().map(|&c| repeats(schema, c)).collect(),
            names: decl.iter().map(|&c| doc_name(schema, c)).collect(),
            shown: decl
                .iter()
                .map(|&c| {
                    let n = schema.node(c);
                    match n
                        .ns_prefix
                        .as_deref()
                        .and_then(|p| schema.xp().namespaces.iter().find(|(q, _)| q == p))
                    {
                        Some((_, uri)) => format!("'{}' in namespace '{uri}'", n.xml_name),
                        None => match &qualify_for_shown {
                            Some(ns) => format!("'{}' in namespace '{ns}'", n.xml_name),
                            None => format!("'{}'", n.xml_name),
                        },
                    }
                })
                .collect(),
            decl,
        }
    }

    /// The names that may come next.
    pub(super) fn expected(&self) -> Vec<String> {
        let mut out = Vec::new();
        if self.pos >= self.decl.len() {
            return out;
        }
        let done = self.seen >= 1 || self.optional[self.pos];
        if self.seen == 0 || (self.repeat[self.pos] && !self.after_any) {
            out.push(self.shown[self.pos].clone());
        }
        if done {
            for j in self.pos + 1..self.decl.len() {
                out.push(self.shown[j].clone());
                if !self.optional[j] {
                    break;
                }
            }
        }
        out
    }

    /// Several possible elements are listed in one pair of quotes, `'Opt, Once'` (corpus:"W7 XmlPort Probes"/Occurrence_TextElements_MissingAndOptional); with a
    /// namespace among them the form is not pinned.
    pub(super) fn list(&self, head: String) -> Result<String, Signal> {
        let expected = self.expected();
        // A UseLax port's schema allows an element of another namespace between its elements (xmlports/shapes-properties/
        // corpus:"LT Y83 Misc Tests"/Lax_Nested_1, corpus:"LT Y83 Misc Tests"/Lax_Nested_2, corpus:"LT Y83 Misc Tests"/Lax_Nested_3, corpus:"LT Y83 Misc Tests"/Lax_Nested_4, needs the corpus bump): the list ends `as well as any element in namespace
        // '##other'`. Several names with it are not pinned.
        if self.lax {
            return match expected.len() {
                0 => Ok(format!(
                    "{head} List of possible elements expected: any element in namespace '##other'."
                )),
                1 => Ok(format!(
                    "{head} List of possible elements expected: {} as well as any element in namespace '##other'.",
                    expected[0]
                )),
                _ => unsupported(
                    "a UseLax schema error that lists several possible elements (the list form is not pinned)",
                ),
            };
        }
        match expected.len() {
            0 => Ok(head),
            1 => Ok(format!("{head} List of possible elements expected: {}.", expected[0])),
            // All in the namespace of a `Prefixed` port: `'Name, Qty' in namespace 'urn:xp'` (XpPrefixedImportWhole.al:1022
            // MinOccursZero_AllPrefixed `doc Name missing, plain Name present`).
            _ if self.naming.parent_ns.is_some() && expected.iter().all(|e| e.ends_with(&self.naming.shown_ns())) => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportPrefixedImport);
                let suffix = self.naming.shown_ns();
                let names: Vec<&str> = expected
                    .iter()
                    .map(|e| e.trim_end_matches(&suffix).trim_matches('\''))
                    .collect();
                Ok(format!(
                    "{head} List of possible elements expected: '{}'{suffix}.",
                    names.join(", ")
                ))
            }
            _ if expected.iter().any(|e| e.contains(" in namespace ")) => unsupported(
                "a schema error that lists several possible elements, one of them in a namespace (the list form is not pinned)",
            ),
            _ => {
                let names: Vec<&str> = expected.iter().map(|e| e.trim_matches('\'')).collect();
                Ok(format!(
                    "{head} List of possible elements expected: '{}'.",
                    names.join(", ")
                ))
            }
        }
    }

    /// The schema node that reads child element `ce`, `None` for an element a UseLax port skips.
    /// An element that declares a default namespace (`xmlns="uri"`) is in that namespace, which no node of the port is: a strict
    /// port names it in the error, a UseLax port skips it (corpus:"LT Y XmlPort Tests"/UseLax_Import_AcceptsUnknownElements). A UseLax port's
    /// schema ends every sequence with "any element in namespace '##other'", which its error lists. Both are pinned only for an
    /// element after the last element of the sequence; elsewhere the list is not pinned and is refused.
    pub(super) fn accept(&mut self, schema: &Schema, ce: &Elem) -> Result<Option<usize>, Signal> {
        let name = ce.name.as_str();
        if let Some(ns) = ce.attr("xmlns").filter(|ns| !ns.is_empty()) {
            if let Some(e) = self.default_ns_in_port_uri(schema, ce, ns) {
                return Err(e);
            }
            // A UseLax port skips an element of another namespace wherever it stands (Lax_Nested_2 `lax other ns between
            // children`, `lax other ns in child before field`; corpus:"LT Y XmlPort Tests"/UseLax_Import_AcceptsUnknownElements); the
            // element after it can no longer repeat the one before it.
            if self.lax {
                if self.seen >= 1 {
                    self.after_any = true;
                }
                return Ok(None);
            }
            let local = name.rsplit_once(':').map_or(name, |(_, l)| l);
            return Err(schema_error(self.list(format!(
                "The element '{}' has invalid child element '{local}' in namespace '{ns}'.",
                self.parent
            ))?));
        }
        if let Some(found) = self.accept_name(schema, name)? {
            return Ok(Some(found));
        }
        let shown_name = match &self.qualify {
            Some(ns) => format!("{name}' in namespace '{ns}"),
            None => self.naming.child(name),
        };
        Err(schema_error(self.list(format!(
            "The element '{}' has invalid child element '{shown_name}'.",
            self.parent
        ))?))
    }

    /// The error of an element `ce` that `walk_tree` left with its resolved namespace `ns` as `xmlns`: an unprefixed element in a
    /// default namespace of a `Prefixed` port (`default_ns::default_ns_measured`), or a prefixed one whose prefix is not the
    /// port's for `ns`. In the namespace of the node of that local name the schema accepts it and the port does not find
    /// it: `The Element <{expected}> is expected by Min Occurs value: Once. Element received: <{name}>.` when an element
    /// is still required (the first one not optional from the current position, the current one only before it was read),
    /// else `The Element <{name}> is unexpected.` (corpus PR 2281, XpDefaultNsMatrix.al, axes A to F; corpus PR 2263, XpDefaultNsShapes.al,
    /// cells `T0_*`, `T1_*`, `F<k>_*`, `Mz*_F*`). In another namespace of the port it is a schema error like any other
    /// namespace (`None`). `None` for a namespace the port does not have.
    fn default_ns_in_port_uri(&self, schema: &Schema, ce: &Elem, ns: &str) -> Option<Signal> {
        if !self.naming.is_port_uri(ns) {
            return None;
        }
        let name = &ce.name;
        let local = name.rsplit_once(':').map_or(name.as_str(), |(_, l)| l);
        let own = self.decl.iter().position(|&d| schema.node(d).xml_name == local)?;
        if self.uris[own].as_deref() != Some(ns) {
            return None;
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XmlportPrefixedImport);
        let required = (self.pos..self.decl.len()).find(|&j| !self.optional[j] && (j > self.pos || self.seen == 0));
        Some(match required {
            Some(j) => xerr(
                format!(
                    "The Element <{}> is expected by Min Occurs value: Once. Element received: <{name}>.",
                    schema.node(self.decl[j]).xml_name
                ),
                "XmlPortMetadata",
            ),
            None => xerr(
                format!("The Element <{name}> is unexpected."),
                "XmlPortUnexpectedElement",
            ),
        })
    }

    /// The schema node of the sequence named `name`, `None` when none may come here.
    pub(super) fn accept_name(&mut self, _schema: &Schema, name: &str) -> Result<Option<usize>, Signal> {
        if self.pos < self.decl.len() {
            let cur = self.pos;
            if self.names[cur] == name && (self.seen == 0 || (self.repeat[cur] && !self.after_any)) {
                self.seen += 1;
                self.after_any = false;
                return Ok(Some(self.decl[cur]));
            }
            if self.seen >= 1 || self.optional[cur] {
                for j in cur + 1..self.decl.len() {
                    if self.names[j] == name {
                        self.pos = j;
                        self.seen = 1;
                        self.after_any = false;
                        return Ok(Some(self.decl[j]));
                    }
                    if !self.optional[j] {
                        break;
                    }
                }
            }
        }
        Ok(None)
    }

    pub(super) fn finish(&self, _schema: &Schema) -> Result<(), Signal> {
        if self.decl.is_empty() {
            return Ok(());
        }
        let done = self.seen >= 1 || self.optional[self.pos];
        if done && (self.pos + 1..self.decl.len()).all(|j| self.optional[j]) {
            return Ok(());
        }
        Err(schema_error(self.list(format!(
            "The element '{}' has incomplete content.",
            self.parent
        ))?))
    }
}
