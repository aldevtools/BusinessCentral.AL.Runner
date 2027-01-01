//! Serialising a node tree to XML text.

use super::*;

// ---------------------------------------------------------- serialising

pub(crate) fn escape_text(s: &str, out: &mut String) {
    for c in s.chars() {
        match c {
            '&' => out.push_str("&amp;"),
            '<' => out.push_str("&lt;"),
            '>' => out.push_str("&gt;"),
            '\r' => out.push_str("&#xD;"),
            c => out.push(c),
        }
    }
}

/// Text of a DOM node: a carriage return stays as it is, and the writer turns every line end into CR LF
/// (corpus:"LT XmT Entities Misc"/Entities_CharRefs, `&#13;` writes `\r\n`).
pub(super) fn escape_dom_text(s: &str, out: &mut String) {
    for c in s.chars() {
        match c {
            '&' => out.push_str("&amp;"),
            '<' => out.push_str("&lt;"),
            '>' => out.push_str("&gt;"),
            c => out.push(c),
        }
    }
}

/// Whether `el` is an element as corpus:"Xml Invalid Chars Paths" and corpus:"Xml Invalid Chars Elem Paths" wrote it: without a
/// prefix, and with one thing only, a namespace, an attribute or a child.
pub(super) fn holds_one_thing(el: &Handle) -> bool {
    with(el, |d| match d {
        XData::Element {
            prefix,
            ns,
            attrs,
            children,
            ..
        } => prefix.is_empty() && usize::from(!ns.is_empty()) + attrs.len() + children.len() == 1,
        _ => false,
    })
}

pub(crate) fn escape_attr(s: &str, out: &mut String) {
    for c in s.chars() {
        match c {
            '&' => out.push_str("&amp;"),
            '<' => out.push_str("&lt;"),
            '>' => out.push_str("&gt;"),
            '"' => out.push_str("&quot;"),
            '\n' => out.push_str("&#xA;"),
            '\r' => out.push_str("&#xD;"),
            '\t' => out.push_str("&#x9;"),
            c => out.push(c),
        }
    }
}

/// The prefix mapping visible while writing: `(prefix, uri)`, innermost last.
pub(super) type Scope = Vec<(String, String)>;

pub(super) fn mapped(scope: &Scope, prefix: &str) -> Option<String> {
    scope.iter().rev().find(|(p, _)| p == prefix).map(|(_, u)| u.clone())
}

/// The state of .NET's indenting text writer, which BC writes through: two spaces per level, LF,
/// and no indentation inside an element that has text (mixed content). The rules, each pinned by
/// corpus:"Probe Xml Contracts"/XmlDocument_WriteTo_HasDeclarationAndTwoSpaceIndentation,
/// :XmlElement_WriteTo_MixedContentIsNotIndented and
/// :XmlDocument_ReadFrom_KeepsWhiteSpaceInsideAndOutsideTheRoot.
pub(super) struct Writer {
    out: String,
    indent: bool,
    level: usize,
    /// The current element has had text, CDATA or white space written into it.
    mixed: bool,
    /// `mixed` of the enclosing elements.
    saved: Vec<bool>,
    /// Where the last text ended; a markup node starts on a new line when more was written since.
    text_end: usize,
    scope: Scope,
    /// Line ends in text are written as CR LF (not in `InnerXml`).
    crlf: bool,
    /// Which characters are written as references.
    char_refs: CharRefs,
    /// Stop at a character XML 1.0 does not allow in a measured place ([`serialize_checked`]).
    check: bool,
    /// Where the check stopped.
    bad: Option<Unwritable>,
}

/// Where `WriteTo` met the first character XML 1.0 does not allow ([`serialize_checked`]).
pub(super) struct Unwritable {
    /// The character; U+FFFD for half of a surrogate pair, which `half` holds.
    pub(super) c: char,
    /// The value, when it holds half of a surrogate pair (`lone_halves`).
    pub(super) half: Option<Txt>,
    /// It is in the value of a text node (not CDATA, a comment, a processing instruction, an attribute value or a namespace).
    pub(super) in_text: bool,
    /// How many elements it is inside: 0 for a value of the node written or of the root's start tag.
    pub(super) level: usize,
    /// What was written before the node that holds it.
    pub(super) written: String,
    /// What was written up to the start of the value that holds it, markup before the value included, in the places 77583 and
    /// 77586 measured (XmlWriteToStreamWriters.al:155, XmlWriteToStreamReceivers.al:296-:418), with that place:
    /// the value of a text, CDATA or comment inside an element or written on its own, of a processing instruction on its own,
    /// beside the root or one level down with no text before it, of the first attribute of an element, or of the second
    /// attribute of the element written on its own, where the element and the attributes have no namespace or prefix
    /// ([`Lead`]); and up to the namespace of the element written or of the root, where it has no prefix, attributes or children
    /// (corpus:"Xml Invalid Chars Paths"/NamespaceUri_u0001_AllPaths). `None` in every other place.
    pub(super) value_start: Option<(String, Place)>,
}

/// Where the value [`Unwritable::value_start`] names sits.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum Place {
    /// A text, CDATA, comment or processing instruction written on its own.
    Alone,
    /// A text inside an element.
    TextInElement,
    /// A CDATA or comment inside an element.
    MarkupInElement,
    /// A processing instruction that is a child of the element written or of the root of the document written, where that
    /// element has no text before it.
    PiInTree,
    /// A processing instruction beside the root of the document written.
    PiBesideRoot,
    /// The first or second attribute of the element written, or the first of the root of the document written.
    OwnAttribute,
    /// The first attribute of an element inside another.
    NestedAttribute,
    /// The namespace of the element written or of the root of the document written.
    OwnNamespace,
}

/// What stands between what is written and the start of a checked value ([`Unwritable::value_start`]). The markup is built
/// only when the check stops.
#[derive(Clone, Copy)]
enum Lead<'a> {
    /// The text, CDATA, comment or processing instruction node `h` holds the value.
    Node(&'a Handle),
    /// The value of the attribute `name` of the element `local`, after the attribute `earlier` (name, value) when it is the
    /// second.
    Attribute {
        local: &'a str,
        name: &'a str,
        earlier: Option<(&'a str, &'a str)>,
    },
    /// The namespace of the element `local`, which has no prefix, attributes or children.
    Namespace { local: &'a str },
}

/// The characters a public identifier of a document type cannot hold beyond those XML 1.0 does not allow, as measured: tab and
/// U+007F (corpus PR 1856, XmlWriteToErrors.al:365 DocumentType_PublicId_WriteTo).
const PUBLIC_ID_MEASURED: &[char] = &['\t', '\u{7F}'];

/// Which value of an element [`element_values`] yields.
#[derive(Clone, Copy)]
enum Slot {
    Namespace,
    AttributeNamespace,
    /// The value of the attribute at this position. A namespace declaration is an attribute, so its URI is one.
    Attribute(usize),
}

/// The values an element holds itself, in the order `WriteTo` checks them: its namespace, then the namespace and value of
/// each of `attrs`.
fn element_values<'a>(
    ns: &'a str,
    attrs: impl Iterator<Item = (&'a str, &'a Txt)> + 'a,
) -> impl Iterator<Item = (Slot, Txt)> + 'a {
    let of_attrs = attrs
        .enumerate()
        .flat_map(|(i, (ans, av))| [(Slot::AttributeNamespace, ans.into()), (Slot::Attribute(i), av.clone())]);
    std::iter::once((Slot::Namespace, ns.into())).chain(of_attrs)
}

/// The values of `d` that `WriteTo` checks: whether each is a text node's value, the characters it refuses beyond those XML
/// 1.0 does not allow, and whether [`Lead::Node`] names its place. An element's values are [`element_values`].
fn checked_values(d: &XData) -> Vec<(Txt, bool, &'static [char], bool)> {
    match d {
        XData::Text(t) => vec![(t.clone(), true, &[], true)],
        XData::CData(t) | XData::Comment(t) => vec![(t.clone(), false, &[], true)],
        XData::Pi { data, .. } => vec![(data.clone(), false, &[], true)],
        XData::Attribute { value, .. } => vec![(value.clone(), false, &[], false)],
        XData::DocType { public, subset, .. } => {
            vec![
                (public.as_deref().unwrap_or("").into(), false, PUBLIC_ID_MEASURED, false),
                (subset.as_deref().unwrap_or("").into(), false, &[], false),
            ]
        }
        _ => Vec::new(),
    }
}

impl Writer {
    fn new(indent: bool) -> Writer {
        Writer {
            out: String::new(),
            indent,
            level: 0,
            mixed: false,
            saved: Vec::new(),
            text_end: 0,
            scope: Vec::new(),
            crlf: true,
            char_refs: CharRefs::No,
            check: false,
            bad: None,
        }
    }

    /// With the check on, stops at the first character of `value` XML 1.0 does not allow, or one of `also`, with the error
    /// `WriteTo` raises. `lead`: where the value starts ([`Unwritable::value_start`]).
    fn guard(&mut self, value: &str, in_text: bool, also: &[char], lead: Option<Lead>) -> Result<(), Signal> {
        if !self.check {
            return Ok(());
        }
        match value
            .chars()
            .find(|c| parse::is_invalid_xml_char(*c) || also.contains(c))
        {
            Some(c) => self.stop(c, None, in_text, lead),
            None => Ok(()),
        }
    }

    /// [`Self::guard`] of the value of a node, which may hold half of a surrogate pair.
    fn guard_value(&mut self, value: &Txt, in_text: bool, also: &[char], lead: Option<Lead>) -> Result<(), Signal> {
        if self.check && value.has_lone() {
            return self.stop('\u{FFFD}', Some(value.clone()), in_text, lead);
        }
        self.guard(value, in_text, also, lead)
    }

    fn stop(&mut self, c: char, half: Option<Txt>, in_text: bool, lead: Option<Lead>) -> Result<(), Signal> {
        let value_start = lead.and_then(|lead| self.value_start(lead));
        self.bad = Some(Unwritable {
            c,
            half,
            in_text,
            level: self.level,
            written: self.out.clone(),
            value_start,
        });
        Err(nav_argument())
    }

    /// [`Unwritable::value_start`] of a value at `lead`, in the places 77583 measured (XmlWriteToStreamWriters.al:155): a
    /// text, CDATA or comment inside an element (forms 1, 2, 9-12, 14) or written on its own (forms 4-6, 13), a processing
    /// instruction written on its own (form 7), the first attribute of an element inside another (forms 9 and 10); and those
    /// 77586 measured (XmlWriteToStreamReceivers.al:296-:418): the first attribute of the element written (`own attr`, :302)
    /// or of the root of the document written (`document own attr`, :338), the second attribute of the element written
    /// (`own attr second`, :331), a processing instruction that is a child of the element written or of the root, after an
    /// element or first, (`element pi`, :352, :403) or beside the root (`document pi`, :380).
    fn value_start(&self, lead: Lead) -> Option<(String, Place)> {
        let (inside, receiver) = (self.level > 0, (self.level, self.out.is_empty()) == (0, true));
        let place = |p: Place| if receiver { Place::Alone } else { p };
        match lead {
            Lead::Attribute { local, name, earlier } => {
                let before = match earlier {
                    None => String::new(),
                    Some((n, v)) => {
                        let mut s = format!(" {n}=\"");
                        escape_attr(v, &mut s);
                        s.push('"');
                        s
                    }
                };
                let at = format!("{}{}<{local}{before} {name}=\"", self.out, self.pending_break());
                Some((
                    at,
                    if inside {
                        Place::NestedAttribute
                    } else {
                        Place::OwnAttribute
                    },
                ))
            }
            Lead::Namespace { local } => Some((
                format!("{}{}<{local} xmlns=\"", self.out, self.pending_break()),
                Place::OwnNamespace,
            )),
            Lead::Node(h) => with(h, |d| match d {
                XData::Text(_) if inside || receiver => Some((self.out.clone(), place(Place::TextInElement))),
                XData::CData(_) if inside || receiver => {
                    Some((format!("{}<![CDATA[", self.out), place(Place::MarkupInElement)))
                }
                XData::Comment(_) if inside || receiver => Some((
                    format!("{}{}<!--", self.out, self.pending_break()),
                    place(Place::MarkupInElement),
                )),
                // Measured at document level and one level down, not after text (77586 forms 29-31, 33, 36).
                XData::Pi { target, .. } if (self.level <= 1, self.mixed) == (true, false) => Some((
                    format!("{}{}<?{target} ", self.out, self.pending_break()),
                    place(if inside { Place::PiInTree } else { Place::PiBesideRoot }),
                )),
                _ => None,
            }),
        }
    }

    /// [`Self::guard`] on each value of the node `h` that [`checked_values`] names.
    fn guard_node(&mut self, h: &Handle) -> Result<(), Signal> {
        if self.check {
            for (value, in_text, also, lead) in with(h, |d| checked_values(d)) {
                self.guard_value(&value, in_text, also, lead.then_some(Lead::Node(h)))?;
            }
        }
        Ok(())
    }

    /// The line end and indentation a markup node starts with here.
    fn pending_break(&self) -> String {
        if self.indent && !self.mixed && self.out.len() != self.text_end {
            format!("\r\n{}", "  ".repeat(self.level))
        } else {
            String::new()
        }
    }

    fn break_line(&mut self) {
        let b = self.pending_break();
        self.out.push_str(&b);
    }

    /// Every line end the writer is given is written as CR LF, as .NET's writer replaces them (corpus
    /// corpus:"Probe Xml Contracts", corpus:"LT PnA Xml WriteTo": `\r\n` where the source has `\n`).
    fn push_text(&mut self, s: &str) {
        if self.crlf && s.contains(['\n', '\r']) {
            self.out
                .push_str(&s.replace("\r\n", "\n").replace('\r', "\n").replace('\n', "\r\n"));
        } else {
            self.out.push_str(s);
        }
    }

    fn text(&mut self, s: &str) {
        self.mixed = true;
        self.push_text(s);
        self.text_end = self.out.len();
    }

    /// White space between the nodes of a document (outside the root): written as it is and not content of any element, so
    /// it does not make the root's content mixed (corpus:"Probe Xml Contracts"/XmlDocument_ReadFrom_KeepsWhiteSpaceInsideAndOutsideTheRoot).
    fn document_text(&mut self, s: &str) {
        self.push_text(s);
        self.text_end = self.out.len();
    }

    fn markup(&mut self, s: &str) {
        self.break_line();
        self.push_text(s);
    }

    fn node(&mut self, h: &Handle) -> Result<(), Signal> {
        self.guard_node(h)?;
        enum Plan {
            Element {
                prefix: String,
                local: String,
                ns: String,
                attrs: Vec<Handle>,
                children: Vec<Handle>,
                open: bool,
            },
            Text(String),
            CData(String),
            Markup(String),
            Quote,
            Skip,
        }
        let plan = with(h, |d| match d {
            XData::Element {
                prefix,
                local,
                ns,
                attrs,
                children,
                end_tag,
                ..
            } => Plan::Element {
                prefix: prefix.clone(),
                local: local.clone(),
                ns: ns.clone(),
                attrs: attrs.clone(),
                children: children.clone(),
                open: *end_tag != EndTag::No,
            },
            XData::Text(t) => {
                let mut s = String::new();
                escape_dom_text(t, &mut s);
                Plan::Text(self.char_refs.text(s))
            }
            // An end marker inside the text splits the section (corpus:"LT XmT Nodes"/CData_Create `contains_end`: `a]]>b` is written
            // `<![CDATA[a]]]]><![CDATA[>b]]>`).
            XData::CData(t) => Plan::CData(format!("<![CDATA[{}]]>", t.replace("]]>", "]]]]><![CDATA[>"))),
            // Two hyphens in a row are separated by a blank (corpus:"LT XmT Nodes"/Comment_Create `double_dash`: `a--b` is written `<!--a- -b-->`).
            XData::Comment(t) => Plan::Markup(format!(
                "<!--{}{}-->",
                t.replace("--", "- -"),
                if t.ends_with('-') { " " } else { "" }
            )),
            // The end marker inside the data is written `? >` (corpus:"LT P90 PI Read"/WriteTo_Contents_2#'pi-end-x' `pi-end-x`,
            // corpus:"LT P90 PI Read"/SetValue_Special_2 `pi-end-doc`).
            XData::Pi { target, data } => Plan::Markup(if data.is_empty() {
                format!("<?{target}?>")
            } else {
                format!("<?{target} {}?>", data.replace("?>", "? >"))
            }),
            XData::DocType {
                name,
                public,
                system,
                subset,
                args,
            } => {
                let quote = [&public, &system]
                    .iter()
                    .any(|i| i.as_ref().is_some_and(|i| i.contains('"')));
                if quote {
                    // A quote cannot be written inside the quoted identifiers; measured with all three present
                    // (corpus:"LT P83 DocType Setters"/WriteToVariants, af214).
                    if public.is_some() && system.is_some() && subset.is_some() {
                        Plan::Quote
                    } else {
                        Plan::Skip
                    }
                } else {
                    // Two arguments with '' are pinned (corpus:"LT P142 DocType Args"/P142_Create_TwoArguments).
                    if *args == 3 && public.as_deref() == Some("") {
                        crate::assumptions::assume(crate::assumptions::Assumption::XmlDocumentTypeOptionalParts);
                    }
                    node_types::doctype_markup(name, public.as_deref(), system.as_deref(), subset.as_deref())
                        .map_or(Plan::Skip, Plan::Markup)
                }
            }
            XData::Declaration {
                version,
                encoding,
                standalone,
                explicit,
            } => Plan::Markup(declaration_text(version, encoding, standalone, *explicit)),
            XData::Attribute { .. } | XData::Document { .. } => Plan::Skip,
        });
        match plan {
            Plan::Text(s) | Plan::CData(s) => self.text(&s),
            Plan::Markup(s) => self.markup(&s),
            Plan::Quote => return Err(nav_argument()),
            Plan::Skip => return unsupported(format!("serialising {} as markup", kind(h))),
            Plan::Element {
                prefix,
                local,
                ns,
                attrs,
                children,
                open,
            } => self.element(&prefix, &local, &ns, &attrs, &children, open)?,
        }
        Ok(())
    }

    /// [`Self::guard`] on each of [`element_values`]; `items` are the attributes as (prefix, local, namespace, value).
    fn guard_element(
        &mut self,
        prefix: &str,
        local: &str,
        ns: &str,
        own_namespace: bool,
        items: &[(String, String, String, Txt)],
    ) -> Result<(), Signal> {
        let alone = (self.level, self.out.is_empty()) == (0, true);
        // The start tag up to the value, for the first attribute of an element without a namespace or prefix, when neither
        // has one (77583 `element attr`: `<c x="`), and for the second of the element written on its own when both are
        // plain (77586 `own attr second`: `<a x="1" y="`).
        let plain = |j: usize| {
            let (p, l, n, _) = &items[j];
            (prefix, ns, p.as_str(), n.as_str()) == ("", "", "", "") && l != "xmlns"
        };
        let attrs = items.iter().map(|(_, _, ans, av)| (ans.as_str(), av));
        for (slot, value) in element_values(ns, attrs) {
            let lead = match slot {
                Slot::Namespace => own_namespace.then_some(Lead::Namespace { local }),
                Slot::Attribute(0) if plain(0) => Some(Lead::Attribute {
                    local,
                    name: &items[0].1,
                    earlier: None,
                }),
                Slot::Attribute(1) if plain(0) && plain(1) && alone => Some(Lead::Attribute {
                    local,
                    name: &items[1].1,
                    earlier: Some((items[0].1.as_str(), items[0].3.as_str())),
                }),
                _ => None,
            };
            self.guard_value(&value, false, &[], lead)?;
        }
        Ok(())
    }

    fn element(
        &mut self,
        prefix: &str,
        local: &str,
        ns: &str,
        attrs: &[Handle],
        children: &[Handle],
        open: bool,
    ) -> Result<(), Signal> {
        let mut spaces = Vec::with_capacity(attrs.len());
        for a in attrs {
            note_reserved(a);
            spaces.push(space::written_value(a, self.crlf)?);
        }
        let mark = self.scope.len();
        // A generated prefix is only pinned for the outermost element (corpus:"LT TF Xml Ns Prefixes"/Attribute_PrefixNumbering).
        let outermost = self.level == 0;
        let items: Vec<(String, String, String, Txt)> = attrs // prefix, local, ns, value
            .iter()
            .zip(spaces)
            .map(|(a, space)| {
                with(a, |d| match d {
                    XData::Attribute {
                        prefix,
                        local,
                        ns,
                        value,
                    } => (
                        prefix.clone(),
                        local.clone(),
                        ns.clone(),
                        space.map_or_else(|| value.clone(), Txt::from),
                    ),
                    _ => unreachable!("attributes hold attributes"),
                })
            })
            .collect();
        if self.check {
            let own_namespace = (self.level, prefix, attrs.len(), children.len()) == (0, "", 0, 0);
            self.guard_element(prefix, local, ns, own_namespace, &items)?;
        }
        // Every declaration of the element is known before the first name is written, whatever the order they were added in
        // (Decl7208_AttributeInNamespace `attrbefore`).
        for (ap, al, ans, av) in &items {
            if ans == XMLNS_URI {
                self.scope
                    .push((if ap == "xmlns" { al.clone() } else { String::new() }, av.to_string()));
            }
        }
        // An element in a namespace without a prefix of its own is written with the last prefix declared for it, unless the
        // default namespace is that one (Decl7208_TwoPrefixes, Decl7208_DeclarationBeforeChildren).
        let mut eff = prefix.to_string();
        if prefix.is_empty() && !ns.is_empty() && mapped(&self.scope, "").as_deref() != Some(ns) {
            if let Some(p) = scope_prefix(&self.scope, ns) {
                eff = p;
            }
        }
        // The element's own name may need a declaration the tree does not carry; it is written after everything else.
        let mut extra = String::new();
        let visible = mapped(&self.scope, &eff);
        if visible.as_deref().unwrap_or("") != ns {
            let mut s = String::new();
            escape_attr(ns, &mut s);
            extra = if eff.is_empty() {
                format!(" xmlns=\"{s}\"")
            } else {
                format!(" xmlns:{eff}=\"{s}\"")
            };
            self.scope.push((eff.clone(), ns.to_string()));
        }
        // Attributes and declarations in the order they were added; prefixes the writer makes up come after them, the last
        // made first (Attribute_PrefixNumbering `four_on_element`). A made-up prefix is `p` and the number of prefixes bound
        // so far (the element's own counts), as .NET's writer does.
        let mut bound: Vec<String> = vec![eff.clone()];
        let mut generated: Vec<(String, String)> = Vec::new();
        let mut attr_text = String::new();
        for (ap, al, ans, av) in &items {
            let s = self.char_refs.attribute(av, prefix, attrs, children);
            if ans == XMLNS_URI {
                let declared = if ap == "xmlns" { al.clone() } else { String::new() };
                if !bound.contains(&declared) {
                    bound.push(declared.clone());
                }
                attr_text.push_str(&if declared.is_empty() {
                    format!(" xmlns=\"{s}\"")
                } else {
                    format!(" xmlns:{declared}=\"{s}\"")
                });
            } else if ap.is_empty() && al == "xmlns" && ans.is_empty() {
                // `XmlAttribute.Create('xmlns', Uri)` on an element: the same URI as the element's own namespace is written once,
                // another one raises when the start tag is written (xml/DeXmlWriteLeads.al:246-310). On an element
                // with a prefix it is not pinned.
                if !prefix.is_empty() {
                    return unsupported("an xmlns attribute on an element with a prefix (not pinned)");
                }
                if av != ns {
                    return Err(xml_data_error(
                        &format!(
                            "The prefix '' cannot be redefined from '{ns}' to '{av}' within the same start element tag."
                        ),
                        0,
                        0,
                    ));
                }
                if ns.is_empty() {
                    return unsupported("an empty xmlns attribute on an element without a namespace (not pinned)");
                }
            } else {
                let use_prefix = if ans.is_empty() {
                    String::new()
                } else if !ap.is_empty() && mapped(&self.scope, ap).as_deref() == Some(ans.as_str()) {
                    ap.clone()
                } else if ap == "xml" && ans == XML_URI {
                    // The `xml` prefix is bound without a declaration and written as it is (corpus:"LT XmT Doc ReadWrite"/ReadFrom_Whitespace_TextNode
                    // ReadFrom_Whitespace_TextNode `xmlspace`: `<a xml:space="preserve">` is written back unchanged).
                    ap.clone()
                } else if let Some(p) = scope_prefix(&self.scope, ans) {
                    p
                } else if ap.is_empty() && outermost && eff.is_empty() {
                    // The writer makes up `p1` and declares it after the attributes (corpus:"LT XmT Attributes"/Collection_Set
                    // `<e a="2" p1:a="3" xmlns:p1="urn:x" />`; Attribute_PrefixNumbering). A number that is taken is not pinned.
                    let made = format!("p{}", bound.len());
                    if mapped(&self.scope, &made).is_some() {
                        return unsupported("a made-up prefix that is already taken (not pinned)");
                    }
                    bound.push(made.clone());
                    self.scope.push((made.clone(), ans.clone()));
                    generated.push((made.clone(), ans.clone()));
                    made
                } else {
                    return unsupported("serialising a namespaced attribute without a declared prefix");
                };
                attr_text.push_str(&format!(" {}=\"{s}\"", qname(&use_prefix, al)));
            }
        }
        for (p, uri) in generated.iter().rev() {
            let mut s = String::new();
            escape_attr(uri, &mut s);
            attr_text.push_str(&format!(" xmlns:{p}=\"{s}\""));
        }
        attr_text.push_str(&extra);
        self.break_line();
        self.level += 1;
        // An element inside mixed content is written inline with everything it holds, as .NET's indenting writer does (the
        // mixed-content bit is inherited, then restored at the end tag): corpus:"LT P90 CData Edit"/AfterSelf_Attached_ExistingNodes `k12`.
        self.saved.push(self.mixed);
        self.out.push('<');
        self.out.push_str(&qname(&eff, local));
        self.out.push_str(&attr_text);
        if children.is_empty() && !open {
            self.out.push_str(" />");
            self.level -= 1;
        } else {
            self.out.push('>');
            let content_start = self.out.len();
            let outside = self.char_refs;
            self.char_refs = outside.inside(prefix, attrs);
            for c in children {
                self.node(c)?;
            }
            self.char_refs = outside;
            self.level -= 1;
            if self.out.len() != content_start {
                // The end tag goes on its own line, unless the element has text.
                self.break_line();
            }
            self.out.push_str("</");
            self.out.push_str(&qname(&eff, local));
            self.out.push('>');
        }
        self.mixed = self.saved.pop().unwrap_or(false);
        self.scope.truncate(mark);
        Ok(())
    }
}

/// Whether a declaration has an encoding of its own: one read with it, or set by AL, also as ''.
fn has_encoding(encoding: &str, explicit: bool) -> bool {
    explicit || !encoding.is_empty()
}

/// An XML declaration as BC writes it: the encoding and standalone attributes are written even when empty for one made by
/// `Create`.
pub(super) fn declaration_text(version: &str, encoding: &str, standalone: &str, explicit: bool) -> String {
    let mut t = format!("<?xml version=\"{version}\"");
    if has_encoding(encoding, explicit) {
        t.push_str(&format!(" encoding=\"{encoding}\""));
    }
    if explicit || !standalone.is_empty() {
        t.push_str(&format!(" standalone=\"{standalone}\""));
    }
    t.push_str("?>");
    t
}

/// The text of `h` as BC writes it. A document gets its XML declaration first (its own, else
/// `version="1.0" encoding="utf-16"`). The namespace declarations of `h`'s ancestors do not
/// matter when a node is written on its own: it declares what it needs.
pub(super) fn serialize(h: &Handle) -> Result<String, Signal> {
    serialize_with(h, true)
}

/// An attribute written on its own: `name="value"` with the value escaped as in an element
/// (corpus:"LT P97 Attr WriteTo"/WriteTo_Text_Kinds `t1`..`t4`, `t9`, `t10`, `newline_tab`;
/// corpus:"LT P97 Attr WriteTo"/WriteTo_Detached_And_Removed, attached and removed alike; corpus:"LT XmT Attributes"/Attribute_Create). A namespace
/// declaration is `xmlns:prefix="uri"` (`t7`); a detached attribute with a namespace and no prefix gets `p0` (`t5`, `t6`,
/// `t8`). Other namespaced shapes (a prefix of its own, attached to an element, `xmlns="uri"`) are not pinned. `None` for a
/// node that is no attribute.
pub(super) fn attribute_markup(h: &Handle) -> Option<Result<String, Signal>> {
    let (prefix, local, ns, value) = with(h, |d| match d {
        XData::Attribute {
            prefix,
            local,
            ns,
            value,
        } => Some((prefix.clone(), local.clone(), ns.clone(), value.to_string())),
        _ => None,
    })?;
    note_reserved(h);
    let value = match space::written_value(h, true) {
        Ok(trimmed) => trimmed.unwrap_or(value),
        Err(refused) => return Some(Err(refused)),
    };
    let mut v = String::new();
    escape_attr(&value, &mut v);
    let name = if ns.is_empty() && prefix.is_empty() {
        local
    } else if ns == XMLNS_URI && prefix == "xmlns" {
        format!("xmlns:{local}")
    } else if ns == XML_URI && prefix == "xml" && origin_of(h) == Origin::Reserved {
        format!("xml:{local}")
    } else if !ns.is_empty() && prefix.is_empty() && parent_of(h).is_none() {
        format!("p0:{local}")
    } else {
        return Some(unsupported(
            "serialising a namespaced attribute on its own (a prefix of its own, attached, or a default namespace declaration; not pinned)",
        ));
    };
    Some(Ok(format!("{name}=\"{v}\"")))
}

/// [`serialize`] with or without the indentation (`XmlWriteOptions.PreserveWhitespace` writes none).
pub(super) fn serialize_with(h: &Handle, indent: bool) -> Result<String, Signal> {
    let mut w = Writer::new(indent);
    write_tree(h, &mut w)?;
    Ok(w.out)
}

/// [`serialize`], the characters of an element's text that `enc` has no byte for as references.
pub(super) fn serialize_for(h: &Handle, enc: declared_encoding::DeclaredEncoding) -> Result<String, Signal> {
    let mut w = Writer::new(true);
    w.char_refs = CharRefs::Unheld(enc);
    write_tree(h, &mut w)?;
    Ok(w.out)
}

/// [`serialize_with`] for `WriteTo`, which raises `NavNCLArgumentException` with code `Argument` for a
/// character XML 1.0 does not allow (U+0001 to U+0008, U+000B, U+000C, U+000E to U+001F, U+FFFE, U+FFFF) in the places corpus
/// PR 1856 measured (assumed `xml-invalid-chars`): the value of a text, CDATA, comment, processing instruction and attribute, a
/// namespace of an element or an attribute, a namespace declaration, a comment or processing instruction beside the root, the
/// public identifier and the subset of a document type (XmlInvalidChars.al:313-:500, XmlWriteToErrors.al:286-:325, :365-:391).
/// With XmlWriteOptions the caller raises only in the pinned shapes (`first_stops`).
/// A declaration's values are written as given (XmlWriteToErrors.al:349, :357). `Err` names where it stopped; a document type
/// or declaration written on its own is not checked.
pub(super) fn serialize_checked(h: &Handle, indent: bool) -> Result<Result<String, Unwritable>, Signal> {
    let mut w = Writer::new(indent);
    w.check = matches!(
        kind(h),
        "XmlDocument"
            | "XmlElement"
            | "XmlText"
            | "XmlCData"
            | "XmlComment"
            | "XmlProcessingInstruction"
            | "XmlAttribute"
    );
    match write_tree(h, &mut w) {
        Ok(()) => Ok(Ok(w.out)),
        Err(e) => w.bad.take().map(Err).ok_or(e),
    }
}

fn write_tree(h: &Handle, w: &mut Writer) -> Result<(), Signal> {
    if let Some(t) = attribute_markup(h) {
        w.guard_node(h)?;
        w.out = t?;
        return Ok(());
    }
    let is_doc = with(h, |d| matches!(d, XData::Document { .. }));
    if is_doc {
        let decl = with(h, |d| match d {
            XData::Document { decl, .. } => decl.clone(),
            _ => None,
        });
        // A read declaration that names an encoding is written as its own node; one without an encoding is replaced by the
        // writer's (corpus:"LT XmT Entities Misc"/Declaration_Roundtrip#'with_nl' `with_nl`, corpus:"LT PnA Xml WriteTo"/Layout_Declarations: a line end after
        // `<?xml version="1.0"?>` is written once).
        // `Some(explicit)`: the declaration written is the document's own, read with an encoding (`false`) or set by AL.
        let own_decl = decl.as_ref().and_then(|d| {
            with(d, |x| match x {
                XData::Declaration { encoding, explicit, .. } if has_encoding(encoding, *explicit) => Some(*explicit),
                _ => None,
            })
        });
        let text = match decl {
            Some(d) => with(&d, |x| match x {
                XData::Declaration {
                    version,
                    encoding,
                    standalone,
                    explicit,
                } => {
                    // A declaration read without an encoding is written with `utf-16` in a document (misc/lt-probes-needed-1/
                    // corpus:"LT PnA Xml WriteTo"/Layout_Declarations `version-only`, `standalone-no`).
                    let encoding = if encoding.is_empty() && !*explicit {
                        "utf-16"
                    } else {
                        encoding.as_str()
                    };
                    declaration_text(version, encoding, standalone, *explicit)
                }
                _ => unreachable!("a declaration slot holds a declaration"),
            }),
            None => "<?xml version=\"1.0\" encoding=\"utf-16\"?>".to_string(),
        };
        w.markup(&text);
        let kids = children_of(h);
        let has = |f: fn(&XData) -> bool| kids.iter().any(|c| with(c, |d| f(d)));
        if !has(|d| matches!(d, XData::Element { .. })) {
            // A document without a root element cannot be written (corpus:"LT P83 DocType In Doc"/DocumentCreate_WithDocType, af82;
            // corpus:"LT P83 DocType Read"/Read_RootMismatch, af147: the document a failed read left).
            return Err(error(
                "The requested operation cannot be performed in this context.",
                "InvalidOperation",
            ));
        }
        for (i, c) in kids.into_iter().enumerate() {
            match with(&c, |d| match d {
                XData::Text(s) => Some(s.clone()),
                _ => None,
            }) {
                Some(s) => {
                    if i == 0 {
                        end_declaration_line(w, h, own_decl, &s);
                    }
                    let mut esc = String::new();
                    escape_dom_text(&s, &mut esc);
                    w.document_text(&esc);
                }
                None => w.node(&c)?,
            }
        }
    } else {
        w.node(h)?;
    }
    Ok(())
}

/// The line end between the declaration and a first child that is a text. The indented form writes one after the
/// document's own declaration, before any such text; the unindented form and the writer's own declaration get none.
/// A single line end read after a read declaration with an encoding, written indented, is pinned
/// (corpus:"LT XmT Doc ReadWrite"/WriteTo_OutStream_RoundTrip `reread_out`). The same bytes where the declaration was
/// moved from another read document or its encoding changed or added, or where AL wrote that line end itself, are
/// measured by corpus PR 3025 (Moved_Lf, Moved_IntoNoDeclaration, Changed_Utf16, Changed_AddedEncoding, the AddedLf
/// tests) and stay unflagged: they are what the runner wrote before. Every result that differs from "one line end
/// there, in both forms, and none elsewhere" is assumed (`xml-declaration-line-break`, corpus PR 3025).
/// A document with a disallowed character keeps that older answer ([`holds_disallowed`]). Corpus PR 3025 measured
/// none like it, and a local BC of the 28 series raises on WriteTo for a document type's identifiers. A declaration
/// value does not count: it is written as it is and the rule above holds (corpus PR 3025, the DisallowedValue tests).
fn end_declaration_line(w: &mut Writer, doc: &Handle, own_decl: Option<bool>, text: &str) {
    let older = own_decl == Some(false) && text == "\n";
    let differs = (w.indent && own_decl.is_some()) != older && !holds_disallowed(doc);
    if differs {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlDeclarationLineBreak);
    }
    if older != differs {
        w.push_text("\n");
    }
}

/// The texts of the node `d` that count for [`holds_disallowed`]: all it writes, names included, but none of a
/// declaration's. Each arm names every field, so a new field has to be looked at here. This is not [`checked_values`],
/// the shorter list `WriteTo` raises on.
fn written_texts(d: &XData) -> Vec<Txt> {
    match d {
        XData::Document { decl: _, children: _ } => Vec::new(),
        XData::Element {
            prefix,
            local,
            ns,
            attrs: _,
            children: _,
            end_tag: _,
        } => vec![prefix.into(), local.into(), ns.into()],
        XData::Attribute {
            prefix,
            local,
            ns,
            value,
        } => vec![prefix.into(), local.into(), ns.into(), value.clone()],
        XData::Text(t) | XData::CData(t) | XData::Comment(t) => vec![t.clone()],
        XData::Pi { target, data } => vec![target.into(), data.clone()],
        XData::DocType {
            name,
            public,
            system,
            subset,
            args: _,
        } => {
            let present = [public, system, subset].into_iter().flatten().map(Into::into);
            std::iter::once(name.into()).chain(present).collect()
        }
        XData::Declaration {
            version: _,
            encoding: _,
            standalone: _,
            explicit: _,
        } => Vec::new(),
    }
}

/// Whether a text of `h`, or of a node it holds, has a character XML 1.0 does not allow, or half of a surrogate pair.
fn holds_disallowed(h: &Handle) -> bool {
    let bad = |value: &Txt| value.has_lone() || value.chars().any(parse::is_invalid_xml_char);
    let (own, attrs) = with(h, |d| {
        let attrs = match d {
            XData::Element { attrs, .. } => attrs.clone(),
            _ => Vec::new(),
        };
        (written_texts(d).iter().any(bad), attrs)
    });
    own || attrs.iter().chain(&children_of(h)).any(holds_disallowed)
}

/// The content of `h` without indentation (`InnerXml`).
pub(super) fn serialize_inner(h: &Handle) -> Result<String, Signal> {
    let mut w = Writer::new(false);
    // InnerXml keeps the line ends the content has (corpus:"PA Xml Contracts": WriteTo_EscapesAndAttributes, `innerxml` has a bare line feed).
    w.crlf = false;
    w.char_refs = CharRefs::of_inner(h);
    for c in children_of(h) {
        w.node(&c)?;
    }
    Ok(w.out)
}

pub(super) fn inner_text(h: &Handle, out: &mut String) {
    for c in children_of(h) {
        let (leaf, is_el) = with(&c, |d| match d {
            XData::Text(t) | XData::CData(t) => (Some(t.clone()), false),
            XData::Element { .. } => (None, true),
            _ => (None, false),
        });
        if let Some(t) = leaf {
            out.push_str(&t);
        } else if is_el {
            inner_text(&c, out);
        }
    }
}

// ------------------------------------------------------------- content
