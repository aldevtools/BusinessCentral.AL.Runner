//! The child-order check of an imported element against the schema.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// Checks the child elements of an imported element against the schema's sequence: the children
/// in declaration order, each once (a table element any number of times) unless it is optional
/// (`MinOccurs = Zero`). The messages are .NET's schema validation messages
/// (corpus:"Probe XmlPort Contracts"/XmlPortImport_SchemaMismatch_ThrowsXmlPortInvalidXml).
pub(super) struct Sequence {
    /// `UseLax = true` on the port.
    lax: bool,
    /// Whether an element the schema accepts here is also looked up by its written name (`accept_resolved` step 2).
    spelling: bool,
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
            spelling: !schema.xp().use_lax,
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

    /// This sequence without the lookup of the written name: the rest of an import that a Break stopped checks the schema
    /// position of an element below a row only (`prefixed_import::break_measured`).
    pub(super) fn without_spelling(mut self) -> Sequence {
        self.spelling = false;
        self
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
                assume(Assumption::XmlportPrefixedImport);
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
    /// element after the last element of the sequence; elsewhere the list is not pinned and is refused. A `Prefixed` port reads
    /// the element by its resolved namespace instead (`accept_resolved`).
    pub(super) fn accept(&mut self, schema: &Schema, ce: &Elem) -> Result<Option<usize>, Signal> {
        if self.naming.is_prefixed() {
            return self.accept_resolved(schema, ce);
        }
        let name = ce.name.as_str();
        if let Some(ns) = ce.attr("xmlns").filter(|ns| !ns.is_empty()) {
            // A UseLax port skips an element of another namespace wherever it stands (Lax_Nested_2 `lax other ns between
            // children`, `lax other ns in child before field`; corpus:"LT Y XmlPort Tests"/UseLax_Import_AcceptsUnknownElements); the
            // element after it can no longer repeat the one before it.
            if self.lax {
                self.skip();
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

    /// An element of another namespace was skipped (UseLax): the element after it can no longer repeat the one before it.
    fn skip(&mut self) {
        if self.seen >= 1 {
            self.after_any = true;
        }
    }

    /// The child `ce` of a `Prefixed` port, as BC decides it when its reader reaches the element (corpus PR 2281, 651 cells,
    /// BC 27.5, 28.5 and 29.0 equal; pinned XpPrefixedImportWhole.al:1203):
    /// 1. the schema check on (namespace uri, local name) at the current place of the sequence, whatever prefix the document
    ///    writes and wherever a declaration stands: no node there is `The element '<parent>' has invalid child element ...`;
    /// 2. the port's lookup of the written name against the node's own spelling (`p:Item`), after the row's undeclared
    ///    attribute (`row_attribute_error`): a strict port that finds another
    ///    spelling (a default namespace, another prefix of the uri) fails with `The Element <expected> is expected by Min
    ///    Occurs value: Once. Element received: <written>.` while an element is still required, else `The Element <written>
    ///    is unexpected.`; a UseLax port looks at no spelling and imports the element.
    ///
    /// An element of a namespace the sequence has no place for is skipped by a UseLax port only when the port has no node in
    /// that namespace (`##other`); every other port's schema check fails.
    fn accept_resolved(&mut self, schema: &Schema, ce: &Elem) -> Result<Option<usize>, Signal> {
        let local = ce.name.rsplit_once(':').map_or(ce.name.as_str(), |(_, l)| l);
        let here = |j: usize| {
            self.uris[j].as_deref().unwrap_or_default() == ce.ns && schema.node(self.decl[j]).xml_name == local
        };
        if let Some(j) = self.locate(here) {
            if self.spelling && self.names[j] != ce.name {
                // An attribute the element does not declare fails before the spelling does (XpDefaultNsMatrix.al `H_gate_attr_row`,
                // `H2_op_attr_f2`).
                let attribute = super::prefixed_import::row_attribute_error(schema, self.decl[j], ce)
                    .or_else(|| super::prefixed_import::field_attribute_error(schema, self.decl[j], ce));
                return Err(attribute.unwrap_or_else(|| self.spelling_error(schema, &ce.name)));
            }
            // Another spelling that a UseLax port imports: the namespace decided, not the written name.
            if self.names[j] != ce.name {
                assume(Assumption::XmlportPrefixedImport);
            }
            return Ok(Some(self.take(j)));
        }
        assume(Assumption::XmlportPrefixedImport);
        if self.lax && !ce.ns.is_empty() && !self.naming.is_port_uri(&ce.ns) {
            self.skip();
            return Ok(None);
        }
        let shown = match ce.ns.is_empty() {
            true => ce.name.clone(),
            false => format!("{local}' in namespace '{}", ce.ns),
        };
        Err(schema_error(self.list(format!(
            "The element '{}' has invalid child element '{shown}'.",
            self.parent
        ))?))
    }

    /// The head of the error for text before the first element of this element, with the elements expected there.
    pub(super) fn cannot_contain_text(&self) -> Result<String, Signal> {
        self.list(format!("The element '{}' cannot contain text.", self.parent))
    }

    /// The error of an element the schema accepts here that the port does not find by its written name `written`
    /// (`accept_resolved` step 2): the first element not optional from the current place is the one expected (the current
    /// one only before it was read).
    fn spelling_error(&self, schema: &Schema, written: &str) -> Signal {
        assume(Assumption::XmlportPrefixedImport);
        let required = (self.pos..self.decl.len()).find(|&j| !self.optional[j] && (j > self.pos || self.seen == 0));
        match required {
            Some(j) => xerr(
                format!(
                    "The Element <{}> is expected by Min Occurs value: Once. Element received: <{written}>.",
                    schema.node(self.decl[j]).xml_name
                ),
                "XmlPortMetadata",
            ),
            None => xerr(
                format!("The Element <{written}> is unexpected."),
                "XmlPortUnexpectedElement",
            ),
        }
    }

    /// The place in the sequence where `hit` says the element may come: the current one while it may still occur, else a later
    /// one reached over optional ones. Does not move.
    fn locate(&self, hit: impl Fn(usize) -> bool) -> Option<usize> {
        let cur = self.pos;
        if cur >= self.decl.len() {
            return None;
        }
        if hit(cur) && (self.seen == 0 || (self.repeat[cur] && !self.after_any)) {
            return Some(cur);
        }
        if self.seen >= 1 || self.optional[cur] {
            for (j, &optional) in self.optional.iter().enumerate().skip(cur + 1) {
                if hit(j) {
                    return Some(j);
                }
                if !optional {
                    break;
                }
            }
        }
        None
    }

    /// Moves to place `j` found by `locate` and returns its schema node.
    fn take(&mut self, j: usize) -> usize {
        if j == self.pos {
            self.seen += 1;
        } else {
            self.pos = j;
            self.seen = 1;
        }
        self.after_any = false;
        self.decl[j]
    }

    /// The schema node of the sequence named `name`, `None` when none may come here.
    pub(super) fn accept_name(&mut self, _schema: &Schema, name: &str) -> Result<Option<usize>, Signal> {
        Ok(self.locate(|j| self.names[j] == name).map(|j| self.take(j)))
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
