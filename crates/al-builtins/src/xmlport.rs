//! The document side of XmlPort import and export (Format = Xml): a plain element tree, a
//! reader built on the XML DOM parser, a writer, and the text of field values.
//!
//! What the corpus pins is the content of the document (element and attribute names, values,
//! nesting). Its whitespace, XML declaration and line endings are not pinned by any test; the
//! choices below are listed in docs/probes-needed.md.
//!
//! Entry points: `Elem`, `Node`, `ReadFailure`, `parse`.

use crate::describe::Describe;
use crate::value::{RtType, Value};
use rust_decimal::Decimal;

#[derive(Debug, Clone, PartialEq)]
pub struct Elem {
    /// The name as the document writes it: `p:Name` for a prefixed element.
    pub name: String,
    /// The namespace uri the element is in (a read document: resolved by the declarations in scope, whatever prefix or
    /// declaration put it there; empty for none and for an element made in code).
    pub ns: String,
    pub attrs: Vec<(String, String)>,
    pub children: Vec<Node>,
    /// Read from `<x />`: an element the document closed in its start tag. `<x></x>` is false (an XmlPort import runs a leaf
    /// text element's OnAfterAssignVariable twice for the first form only: corpus:"LT QR XP Container Tests" TR_EmptyLeaf_Import, writer
    /// TR's branch al-runtime-rs-staging-tr). An element made in code is false.
    pub self_closed: bool,
    /// Whether the text directly inside the element came from CDATA sections, from plain text, or from both. Only an Xml
    /// import with PreserveWhiteSpace tells them apart: a CDATA section of white space only is kept, plain white space is not
    /// (corpus:"LT Y91 Empty Forms Tests"/Y91_Empty_Preserve_1#'cdata_space' `cdata_space`, corpus:"LT Y91 Empty Forms Tests"/Y91_Empty_Preserve_3#'n_cdata_space' `n_cdata_space`).
    pub text_source: TextSource,
    /// The document stops being well-formed inside this element: the reader's error, which an import raises when it has read
    /// what the element holds (`parse_broken`). `None` for every element of a well-formed document.
    pub broken: Option<String>,
}

/// How a document stops being well-formed inside its root element, for `parse_broken`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum BreakKind {
    /// The text ends between two nodes of an open element.
    EndOfFile,
    /// The text ends right after the prefixed name of a start tag.
    EndOfFileInName,
    /// An end tag has another name than the open element.
    EndTag,
    /// The name of a start tag has a prefix the document does not declare.
    UndeclaredPrefix,
}

/// What `parse_broken` reads of a document that is not well-formed.
#[derive(Debug, Clone, PartialEq)]
pub struct BrokenTree {
    /// The root element with everything before the failure; the innermost open element carries the error (`Elem::broken`).
    pub root: Elem,
    /// How many elements were open, the root included.
    pub open: usize,
    pub kind: BreakKind,
    /// The error text with its place.
    pub message: String,
}

impl TextSource {
    /// The source after one more text node, from CDATA or not.
    pub fn with(self, cdata: bool) -> TextSource {
        match (self, cdata) {
            (TextSource::None, false) | (TextSource::Plain, false) => TextSource::Plain,
            (TextSource::None, true) | (TextSource::CData, true) => TextSource::CData,
            _ => TextSource::Mixed,
        }
    }
}

/// Where the text directly inside an element came from.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum TextSource {
    /// No text.
    #[default]
    None,
    /// Plain text only.
    Plain,
    /// CDATA sections only.
    CData,
    /// Plain text and CDATA sections.
    Mixed,
}

#[derive(Debug, Clone, PartialEq)]
pub enum Node {
    Elem(Elem),
    Text(String),
}

impl Elem {
    pub fn new(name: &str) -> Elem {
        Elem {
            name: name.to_string(),
            ns: String::new(),
            attrs: Vec::new(),
            children: Vec::new(),
            self_closed: false,
            text_source: TextSource::None,
            broken: None,
        }
    }

    pub fn attr(&self, name: &str) -> Option<&str> {
        self.attrs.iter().find(|(n, _)| n == name).map(|(_, v)| v.as_str())
    }

    /// The text directly inside the element (text and CDATA nodes, concatenated).
    pub fn text(&self) -> String {
        self.children
            .iter()
            .filter_map(|c| match c {
                Node::Text(t) => Some(t.as_str()),
                Node::Elem(_) => None,
            })
            .collect()
    }

    pub fn elements(&self) -> impl Iterator<Item = &Elem> {
        self.children.iter().filter_map(|c| match c {
            Node::Elem(e) => Some(e),
            Node::Text(_) => None,
        })
    }
}

/// Why a document could not be read.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ReadFailure {
    /// Not well-formed XML, with the .NET exception message where the runtime knows it.
    Malformed(Option<String>),
    /// Well-formed, but uses something the runtime does not read yet.
    Unsupported(String),
    /// Well-formed, with the root element in namespace `ns` (by `prefix`, empty for a default namespace), which the port
    /// reports (al-vm xmlports/import_xml.rs).
    RootInNamespace { prefix: String, local: String, ns: String },
}

/// Whether a malformed-document message of `parse` is that of a prefix the document does not declare.
pub fn is_undeclared_prefix(message: &str) -> bool {
    message.contains(crate::xml::UNDECLARED_PREFIX)
}

/// Reads the root element of `text`.
pub fn parse(text: &str) -> Result<Elem, ReadFailure> {
    crate::xml::read_tree(text.strip_prefix('\u{feff}').unwrap_or(text), None)
}

/// Reads the root element of `text` as `parse` does, and a root written with `prefix` in namespace `uri` as well: its name
/// keeps the prefix (`p:Items`) and its declaration of the prefix stays an attribute (al-vm xmlports/prefixed_import.rs).
pub fn parse_prefixed_root(text: &str, prefix: &str, uri: &str) -> Result<Elem, ReadFailure> {
    crate::xml::read_tree(text.strip_prefix('\u{feff}').unwrap_or(text), Some((prefix, uri)))
}

/// What an import reads of a document that stops being well-formed inside its root, a root written with `prefix` in namespace
/// `uri`; `None` for every other document.
pub fn parse_broken(text: &str, prefix: &str, uri: &str) -> Option<BrokenTree> {
    crate::xml::read_broken_tree(text.strip_prefix('\u{feff}').unwrap_or(text), prefix, uri)
}

/// What an import into a port whose elements are all in one namespace (`UseDefaultNamespace = true`) finds in a document.
#[derive(Debug, Clone, PartialEq)]
pub enum InNamespace {
    /// Every element is in the namespace; names are local and the declarations of that namespace are dropped.
    Tree(Elem),
    /// The root element is in another namespace, or in none (`ns` is empty).
    RootElsewhere { local: String, ns: String },
    /// The root is in the namespace and its first child element is in no namespace: the local names of both.
    FirstChildInNone { root: String, child: String },
    /// The root is in the namespace and carries an attribute prefixed into that namespace: the attribute's local name (the
    /// first such attribute).
    RootAttributeInNamespace(String),
}

/// Reads the root element of `text` for a port whose elements are all in namespace `ns`; `root_decls` are the Namespaces of a
/// port that no element uses, else empty (see `xml::read_tree_in`).
pub fn parse_in_namespace(text: &str, ns: &str, root_decls: &[(String, String)]) -> Result<InNamespace, ReadFailure> {
    let text = text.strip_prefix('\u{feff}').unwrap_or(text);
    match crate::xml::read_tree_in(text, ns, root_decls) {
        Ok(Ok(e)) => Ok(e),
        Ok(Err(message)) => Err(ReadFailure::Malformed(message)),
        Err(why) => Err(ReadFailure::Unsupported(why)),
    }
}

/// The refusal of an import document a port whose `Namespaces` no element uses is not measured for.
pub const UNUSED_PREFIX_DOCUMENT_OTHER: &str =
    "an XmlPort document other than the measured ones, for a port whose Namespaces no element uses (not pinned)";

/// Whether an import document is one a port whose `Namespaces` no element uses (`decls`) is measured for (corpus PR 2280
/// XpNestedNsImportTests.al; `xml::read_tree_in` checks the same for a port with a default namespace).
pub fn unused_prefix_document_measured(text: &str, decls: &[(String, String)]) -> bool {
    crate::xml::unused_prefix_document_measured(text.strip_prefix('\u{feff}').unwrap_or(text), decls)
}

/// The document text as an export writes it: the declaration, a carriage return and a line feed, then the root with
/// two spaces of indentation per level. An element without content is `<X />`; an element with
/// text only is on one line (corpus:"Probe XmlPort Contracts"/XmlPortExport_Document_FullText reads it line by line, which drops the CR; the lengths in corpus:"LT XpT Export Basic" count it).
pub fn serialize(root: &Elem) -> String {
    serialize_as(root, "UTF-16")
}

/// [`serialize`] with the encoding named in the declaration.
pub fn serialize_as(root: &Elem, encoding: &str) -> String {
    let mut out = format!("<?xml version=\"1.0\" encoding=\"{encoding}\" standalone=\"no\"?>\r\n");
    write_elem(root, 0, &mut out);
    out
}

/// A document of several root elements one after the other, as an xmlport whose root is a table element writes one root
/// element per row (corpus:"LT AG XP Import"/QX_RootTableElement_Export_TwoRows).
pub fn serialize_roots(roots: &[Elem], encoding: &str) -> String {
    let mut out = format!("<?xml version=\"1.0\" encoding=\"{encoding}\" standalone=\"no\"?>\r\n");
    for (i, r) in roots.iter().enumerate() {
        if i > 0 {
            out.push_str("\r\n");
        }
        write_elem(r, 0, &mut out);
    }
    out
}

/// An element on one line with no indentation: `<Item><Id>1</Id></Item>`. `None` when an element has no text (how an
/// empty value is written without indentation is not pinned) or holds attributes.
pub fn compact(e: &Elem) -> Option<String> {
    // Attributes in order and an element without content as `<Name />` (corpus:"BD XmlPort Tests"/BdInlineSchema_Attributes
    // BdInlineSchema_Attributes, corpus:"BD XmlPort Tests"/BdInlineSchema_FieldTypesEmptyValues: `<Row Id="1" ... Note="">`, `<Name />`). An
    // element with attributes and no content is not pinned.
    fn go(e: &Elem, out: &mut String) -> Option<()> {
        let empty = e.children.iter().all(|c| matches!(c, Node::Text(t) if t.is_empty()));
        if empty && !e.attrs.is_empty() {
            return None;
        }
        out.push('<');
        out.push_str(&e.name);
        if empty {
            out.push_str(" />");
            return Some(());
        }
        for (n, v) in &e.attrs {
            out.push(' ');
            out.push_str(n);
            out.push_str("=\"");
            escape_with_refs(v, out, crate::xml::escape_attr);
            out.push('"');
        }
        out.push('>');
        for c in &e.children {
            match c {
                Node::Elem(c) => go(c, out)?,
                Node::Text(t) if t.is_empty() => {}
                Node::Text(t) => escape_with_refs(t, out, crate::xml::escape_text),
            }
        }
        out.push_str("</");
        out.push_str(&e.name);
        out.push('>');
        Some(())
    }
    let mut out = String::new();
    go(e, &mut out)?;
    Some(out)
}

/// `escape` of `s`, with a control character other than tab, line feed and carriage return written as a character reference
/// in capital hex digits, `&#x1;`, `&#xB;`, `&#x1B;` (corpus:"LT Y83 Misc Tests"/Xml_ControlChar_Export_1, corpus:"LT Y83 Misc Tests"/Xml_ControlChar_Export_2, corpus:"LT Y83 Misc Tests"/Xml_ControlChar_Export_3,
/// needs the corpus bump; XML 1.0 and 1.1 ports alike). DEL, NEL and the line separator stay as they are.
fn escape_with_refs(s: &str, out: &mut String, escape: fn(&str, &mut String)) {
    let mut start = 0;
    for (i, c) in s.char_indices() {
        if c < ' ' && !matches!(c, '\t' | '\n' | '\r') {
            escape(&s[start..i], out);
            out.push_str(&format!("&#x{:X};", c as u32));
            start = i + c.len_utf8();
        }
    }
    escape(&s[start..], out);
}

fn write_elem(e: &Elem, level: usize, out: &mut String) {
    for _ in 0..level {
        out.push_str("  ");
    }
    out.push('<');
    out.push_str(&e.name);
    for (n, v) in &e.attrs {
        out.push(' ');
        out.push_str(n);
        out.push_str("=\"");
        escape_with_refs(v, out, crate::xml::escape_attr);
        out.push('"');
    }
    if e.children.iter().all(|c| matches!(c, Node::Text(t) if t.is_empty())) {
        out.push_str(" />");
        return;
    }
    out.push('>');
    // Text next to elements (a field element's value before the nodes below it) puts the whole element on one line, without
    // indentation inside it (corpus:"LT AF XmlPort Attr Children"/AF_FieldElement_With_TextElement_Child, corpus:"LT AF XmlPort Attr Children"/AF_FieldElement_With_FieldElement_Child: `<Name>Alpha<Child>c1</Child></Name>`).
    let mixed = e.children.iter().any(|c| matches!(c, Node::Text(t) if !t.is_empty()))
        && e.children.iter().any(|c| matches!(c, Node::Elem(_)));
    // The own text of a container follows its last child: the children are indented, the text comes right after the last one and
    // the end tag right after the text (corpus PR 2280 XpNestedNsOwnTextTests.al XNS_O1_Export, XNS_O4_Export:
    // `<Severity>a</Severity>\r\n    <Detail>b</Detail>grp</Status>`).
    let first_text = e
        .children
        .iter()
        .position(|c| matches!(c, Node::Text(t) if !t.is_empty()));
    if let Some(at @ 1..) = first_text.filter(|&at| e.children[at..].iter().all(|c| matches!(c, Node::Text(_)))) {
        out.push_str("\r\n");
        let (elems, texts) = e.children.split_at(at);
        for (k, c) in elems.iter().enumerate() {
            if k > 0 {
                out.push_str("\r\n");
            }
            if let Node::Elem(c) = c {
                write_elem(c, level + 1, out);
            }
        }
        for c in texts {
            if let Node::Text(t) = c {
                escape_with_refs(t, out, crate::xml::escape_text);
            }
        }
    } else if mixed {
        for c in &e.children {
            match c {
                Node::Elem(c) => write_elem(c, 0, out),
                Node::Text(t) => escape_with_refs(t, out, crate::xml::escape_text),
            }
        }
    } else if e.children.iter().any(|c| matches!(c, Node::Elem(_))) {
        out.push_str("\r\n");
        for c in &e.children {
            match c {
                Node::Elem(c) => {
                    write_elem(c, level + 1, out);
                    out.push_str("\r\n");
                }
                Node::Text(t) => escape_with_refs(t, out, crate::xml::escape_text),
            }
        }
        for _ in 0..level {
            out.push_str("  ");
        }
    } else {
        for c in &e.children {
            if let Node::Text(t) = c {
                escape_with_refs(t, out, crate::xml::escape_text);
            }
        }
    }
    out.push_str("</");
    out.push_str(&e.name);
    out.push('>');
}

/// Whether an element's text, or the text of an element below it, holds a line end (a carriage return or a line feed).
pub fn has_line_end(e: &Elem) -> bool {
    e.children.iter().any(|c| match c {
        Node::Elem(c) => has_line_end(c),
        Node::Text(t) => t.contains(['\r', '\n']),
    })
}

/// The element with every line end of its texts (CR LF, a lone CR, a lone LF) made a single line feed, for
/// [`line_feeds_to_crlf`] after serializing.
pub fn line_ends_to_lf(e: &mut Elem) {
    for c in e.children.iter_mut() {
        match c {
            Node::Elem(c) => line_ends_to_lf(c),
            Node::Text(t) if t.contains('\r') => *t = t.replace("\r\n", "\n").replace('\r', "\n"),
            Node::Text(_) => {}
        }
    }
}

/// A serialized document with every line feed that no carriage return comes before written as a carriage return and a line
/// feed, as an XmlPort export writes a line end of a text value: LF, CR LF and a lone CR all become CR LF (corpus PR 896,
/// corpus:"LT NP4 XmlPort Tests" Y9_XmlPort_Export_LineFeed_Plain `n1\r\nn2\r\nn3\r\nn4`, 149 bytes; Np4XmlPort.al:264,
/// :300, :320 `len=161`/`177`). The serializer writes only CR LF between elements, so a bare line feed comes from text
/// ([`line_ends_to_lf`] first).
pub fn line_feeds_to_crlf(text: &str) -> String {
    let mut out = String::with_capacity(text.len() + 8);
    for ch in text.chars() {
        if ch == '\n' && !out.ends_with('\r') {
            out.push('\r');
        }
        out.push(ch);
    }
    out
}

/// The bytes of an exported document: UTF-16 little endian after a byte order mark.
pub fn utf16_bom_bytes(text: &str) -> Vec<u8> {
    let mut out = vec![0xFF, 0xFE];
    out.extend(text.encode_utf16().flat_map(u16::to_le_bytes));
    out
}

/// The text an exported field value is written as. `Err` names a type whose text is not pinned.
///
/// Pinned: Integer as its digits (corpus:"Test XmlPort Object":`<EntryNo>1</EntryNo>`), Text
/// and Code as they are (`<TextValue>Second</TextValue>`), Decimal with two decimal places
/// (corpus:"Test XmlPort Advanced":`Amount="15.00"`; only values that need no rounding to two
/// places are written).
pub fn field_text(v: &Value) -> Result<String, String> {
    match v {
        Value::Integer(i) => Ok(i.to_string()),
        Value::Text(s) | Value::Code(s) => Ok(s.to_string()),
        // Two places and a comma between thousands: `1,234.50`, `-0.50`
        // (corpus:"Probe XmlPort Contracts"/XmlPortExport_Document_FullText).
        // A positive value that needs rounding is rounded half away from zero (1.005 -> 1.01, 0.125 -> 0.13,
        // 0.00001 -> 0.00; corpus:"LT Y83 Misc Tests"/Decimal_Export_Xml, Decimal_Export_Text_Formats;
        // needs the corpus bump). A negative one that needs rounding is not pinned.
        Value::Decimal(d) if d.normalize().scale() <= 2 || !d.is_sign_negative() => {
            let rounded = d.round_dp_with_strategy(2, rust_decimal::RoundingStrategy::MidpointAwayFromZero);
            let text = format!("{rounded:.2}");
            let (sign, digits) = text.strip_prefix('-').map_or(("", text.as_str()), |t| ("-", t));
            let (int, frac) = digits.split_once('.').unwrap_or((digits, ""));
            let mut grouped = String::new();
            for (i, c) in int.chars().enumerate() {
                if i > 0 && (int.len() - i) % 3 == 0 {
                    grouped.push(',');
                }
                grouped.push(c);
            }
            Ok(format!("{sign}{grouped}.{frac}"))
        }
        Value::Decimal(d) => Err(format!(
            "the negative Decimal {d}, which needs rounding to two places (not pinned)"
        )),
        other => Err(format!("a value of type {}", type_name(other))),
    }
}

/// The value an imported text becomes in a field of type `ty`.
pub fn field_value(text: &str, ty: &RtType) -> Result<Value, FieldFailure> {
    match ty {
        RtType::Integer => text
            .parse::<i32>()
            .map(Value::Integer)
            .map_err(|_| FieldFailure::Invalid(format!("'{text}' is not an Integer"))),
        RtType::Decimal => text
            .parse::<Decimal>()
            .map(Value::Decimal)
            .map_err(|_| FieldFailure::Invalid(format!("'{text}' is not a Decimal"))),
        RtType::Text(_) | RtType::Code(_) => crate::ops::convert(Value::Text(text.to_string().into()), ty)
            .map_err(|e| FieldFailure::Unsupported(e.describe())),
        other => Err(FieldFailure::Unsupported(format!(
            "a field of type {}",
            other.describe()
        ))),
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum FieldFailure {
    /// The text is not a value of the field's type.
    Invalid(String),
    /// Assigning to this field type is not pinned.
    Unsupported(String),
}

fn type_name(v: &Value) -> &'static str {
    match v {
        Value::Boolean(_) => "Boolean",
        Value::BigInteger(_) => "BigInteger",
        Value::Date(..) => "Date",
        Value::Time(_) => "Time",
        Value::DateTime(_) => "DateTime",
        Value::Duration(_) => "Duration",
        Value::Guid(_) => "Guid",
        Value::Option(..) => "Option",
        Value::Enum(..) => "Enum",
        Value::Blob(_) => "Blob",
        _ => "this type",
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_document_in_the_ports_namespace_reads_with_local_names() {
        let elsewhere = |ns: &str| InNamespace::RootElsewhere {
            local: "a".into(),
            ns: ns.into(),
        };
        let ns = "urn:n";
        let Ok(InNamespace::Tree(e)) = parse_in_namespace("<p:a xmlns:p=\"urn:n\"><p:b>1</p:b></p:a>", ns, &[]) else {
            panic!()
        };
        assert_eq!((e.name.as_str(), e.attrs.len()), ("a", 0));
        assert_eq!(e.elements().next().map(|b| b.name.as_str()), Some("b"));
        assert!(matches!(
            parse_in_namespace("<a xmlns=\"urn:n\"><b/></a>", ns, &[]),
            Ok(InNamespace::Tree(_))
        ));
        assert_eq!(
            parse_in_namespace("<a><b/></a>", ns, &[]),
            Ok(elsewhere(""))
        );
        assert_eq!(
            parse_in_namespace("<a xmlns=\"urn:o\"/>", ns, &[]),
            Ok(elsewhere("urn:o"))
        );
        assert_eq!(
            parse_in_namespace("<a xmlns=\"urn:n\"><b xmlns=\"\"/></a>", ns, &[]),
            Ok(InNamespace::FirstChildInNone {
                root: "a".into(),
                child: "b".into()
            })
        );
        // A root attribute prefixed into the namespace (writer TF's branch, corpus:"LT SG XP Occurs Tests" TF_NsAttr_Import_Qualified).
        assert_eq!(
            parse_in_namespace("<p:a xmlns:p=\"urn:n\" p:V=\"1\"><p:b p:W=\"2\"/></p:a>", ns, &[]),
            Ok(InNamespace::RootAttributeInNamespace("V".into()))
        );
        // A port whose Namespaces no element uses (corpus PR 1663, XpUnusedNsPrefix.al:486; corpus PR 2280 XpNestedNsImportTests.al
        // XNS_B1_Import): its own export, the default namespace alone and a root elsewhere that declares the port's prefixes or
        // none are read; any other document is refused (declarations reordered, partial or foreign, a plain attribute on the
        // root, a prefixed root or element, a declaration below the root: cells R1 to R11 are not measured yet).
        let decls = [
            ("xsd".to_string(), "urn:xsd".to_string()),
            ("xsi".to_string(), "urn:xsi".to_string()),
        ];
        let read = |doc: &str| parse_in_namespace(doc, ns, &decls);
        let Ok(InNamespace::Tree(e)) =
            read("<a xmlns:xsd=\"urn:xsd\" xmlns:xsi=\"urn:xsi\" xmlns=\"urn:n\"><b V=\"1\"/></a>")
        else {
            panic!()
        };
        assert_eq!((e.name.as_str(), e.attrs.len()), ("a", 0));
        assert!(matches!(read("<a xmlns=\"urn:n\"><b/></a>"), Ok(InNamespace::Tree(_))));
        for doc in [
            "<a><b/></a>",
            "<a xmlns:xsd=\"urn:xsd\" xmlns:xsi=\"urn:xsi\"><b/></a>",
            "<a xmlns:xsd=\"urn:xsd\" xmlns:xsi=\"urn:xsi\" xmlns=\"urn:other\"><b/></a>",
        ] {
            assert!(
                matches!(read(doc), Ok(InNamespace::RootElsewhere { local, .. }) if local == "a"),
                "{doc}"
            );
        }
        for doc in [
            "<a xmlns:xsi=\"urn:xsi\" xmlns:xsd=\"urn:xsd\" xmlns=\"urn:n\"><b/></a>",
            "<a xmlns:xsd=\"urn:xsd\" xmlns=\"urn:n\"><b/></a>",
            "<a xmlns:zz=\"urn:zz\" xmlns=\"urn:n\"><b/></a>",
            "<a Ver=\"1\" xmlns=\"urn:n\"><b/></a>",
            "<xsd:a xmlns:xsd=\"urn:xsd\"/>",
            "<p:a xmlns:p=\"urn:n\"><p:b/></p:a>",
            "<a xmlns=\"urn:n\" xmlns:p=\"urn:n\"><p:b/></a>",
            "<a xmlns:xsd=\"urn:xsd\" xmlns:xsi=\"urn:xsi\" xmlns=\"urn:n\"><b xmlns=\"\"/></a>",
            "<a xmlns:xsd=\"urn:xsd\" xmlns:xsi=\"urn:xsi\" xmlns=\"urn:n\"><xsd:b/></a>",
            "<a xmlns:xsd=\"urn:xsd\" xmlns:xsi=\"urn:xsi\" xmlns=\"urn:n\"><b xmlns:xsd=\"urn:xsd\"/></a>",
        ] {
            assert!(matches!(read(doc), Err(ReadFailure::Unsupported(_))), "{doc}");
        }
        // Not pinned: a later child elsewhere, an element in a third namespace, another namespace declared.
        for doc in [
            "<a xmlns=\"urn:n\"><b/><c xmlns=\"\"/></a>",
            "<a xmlns=\"urn:n\"><b><c xmlns=\"urn:o\"/></b></a>",
            "<a xmlns=\"urn:n\" xmlns:z=\"urn:z\"><b/></a>",
        ] {
            assert!(
                matches!(parse_in_namespace(doc, ns, &[]), Err(ReadFailure::Unsupported(_))),
                "{doc}"
            );
        }
    }

    #[test]
    fn a_document_is_written_indented_with_a_declaration() {
        let mut row = Elem::new("U");
        row.attrs.push(("Attr".into(), "a\"b&<c>".into()));
        let mut id = Elem::new("EntryNo");
        id.children.push(Node::Text("1".into()));
        row.children.push(Node::Elem(id));
        row.children.push(Node::Elem(Elem::new("Txt")));
        let mut root = Elem::new("Root");
        root.children.push(Node::Elem(row));
        // corpus:"Probe XmlPort Contracts"/XmlPortExport_Document_FullText
        assert_eq!(
            serialize(&root),
            "<?xml version=\"1.0\" encoding=\"UTF-16\" standalone=\"no\"?>\r\n<Root>\r\n  <U Attr=\"a&quot;b&amp;&lt;c&gt;\">\r\n    <EntryNo>1</EntryNo>\r\n    <Txt />\r\n  </U>\r\n</Root>"
        );
    }

    #[test]
    fn the_bytes_start_with_a_byte_order_mark() {
        assert_eq!(utf16_bom_bytes("<a"), vec![0xFF, 0xFE, b'<', 0, b'a', 0]);
    }

    #[test]
    fn malformed_and_namespaced_documents_are_told_apart() {
        assert!(matches!(parse("<a><b></a>"), Err(ReadFailure::Malformed(Some(_)))));
        // An element that inherits a default namespace is not carried over; the element that declares it keeps the declaration
        // as its `xmlns` attribute (the port names or skips it, corpus:"LT Y XmlPort Tests"/UseLax_Import_AcceptsUnknownElements).
        assert!(matches!(
            parse("<a><c xmlns=\"u\"><b/></c></a>"),
            Err(ReadFailure::Unsupported(_))
        ));
        // A root element in a namespace is told apart for the port to report (al-vm xmlports.rs); an empty default namespace
        // is none.
        assert_eq!(
            parse("<a xmlns=\"u\"/>"),
            Err(ReadFailure::RootInNamespace {
                prefix: String::new(),
                local: "a".into(),
                ns: "u".into()
            })
        );
        // A root in the namespace of the port's prefix, written with that prefix, is read with its prefix; any other root in a
        // namespace stays told apart.
        let Ok(e) = parse_prefixed_root("<p:a xmlns:p=\"u\"><p:b/></p:a>", "p", "u") else {
            panic!()
        };
        assert_eq!((e.name.as_str(), e.attr("xmlns:p")), ("p:a", Some("u")));
        for doc in ["<x:a xmlns:x=\"u\"/>", "<p:a xmlns:p=\"v\"/>", "<a xmlns=\"u\"/>"] {
            assert!(
                matches!(
                    parse_prefixed_root(doc, "p", "u"),
                    Err(ReadFailure::RootInNamespace { .. })
                ),
                "{doc}"
            );
        }
        assert!(matches!(parse("<a xmlns=\"\"/>"), Ok(e) if e.attr("xmlns") == Some("")));
        assert!(parse("<a><b xmlns=\"u\"/></a>").is_ok());
    }

    #[test]
    fn field_values_use_the_pinned_text_forms() {
        assert_eq!(field_text(&Value::Integer(7)).unwrap(), "7");
        assert_eq!(field_text(&Value::Decimal(Decimal::from(15))).unwrap(), "15.00");
        assert_eq!(field_text(&Value::Decimal("2.5".parse().unwrap())).unwrap(), "2.50");
        assert_eq!(
            field_text(&Value::Decimal("1234.5".parse().unwrap())).unwrap(),
            "1,234.50"
        );
        assert_eq!(field_text(&Value::Decimal("-0.5".parse().unwrap())).unwrap(), "-0.50");
        // corpus:"LT Y83 Misc Tests"/Decimal_Export_Xml (needs the corpus bump):
        // a positive value that needs rounding is rounded to two places, halves away from zero.
        for (v, t) in [
            ("1.005", "1.01"),
            ("0.125", "0.13"),
            ("123456.789", "123,456.79"),
            ("0.00001", "0.00"),
            ("1234567.891234", "1,234,567.89"),
        ] {
            assert_eq!(field_text(&Value::Decimal(v.parse().unwrap())).unwrap(), t, "{v}");
        }
        // a negative value that needs rounding is not pinned
        assert!(field_text(&Value::Decimal("-1.234".parse().unwrap())).is_err());
        assert!(field_text(&Value::Boolean(true)).is_err());
        assert!(matches!(field_value("15.00", &RtType::Decimal), Ok(Value::Decimal(d)) if d == Decimal::from(15)));
        assert!(matches!(
            field_value("x", &RtType::Integer),
            Err(FieldFailure::Invalid(_))
        ));
    }
    #[test]
    fn attr_finds_an_attribute_by_exact_name() {
        let mut e = Elem::new("X");
        e.attrs.push(("a".into(), "1".into()));
        e.attrs.push(("b".into(), "2".into()));
        assert_eq!(e.attr("a"), Some("1"));
        assert_eq!(e.attr("b"), Some("2"));
        assert_eq!(e.attr("c"), None);
        assert_eq!(e.attr("A"), None);
    }

    #[test]
    fn control_characters_are_written_as_references() {
        // corpus:"LT Y83 Misc Tests"/Xml_ControlChar_Export_1, corpus:"LT Y83 Misc Tests"/Xml_ControlChar_Export_2, corpus:"LT Y83 Misc Tests"/Xml_ControlChar_Export_3 (needs the corpus bump)
        let mut out = String::new();
        escape_with_refs(
            "a\u{1}b\u{B}c\u{1B}d\u{7f}e\u{85}f\t&",
            &mut out,
            crate::xml::escape_text,
        );
        assert_eq!(out, "a&#x1;b&#xB;c&#x1B;d\u{7f}e\u{85}f\t&amp;");
    }

    #[test]
    fn an_unpinned_field_type_is_refused_by_naming_the_type() {
        for (v, name) in [
            (Value::Boolean(true), "Boolean"),
            (Value::BigInteger(1), "BigInteger"),
            (Value::Date(0, false), "Date"),
            (Value::Time(0), "Time"),
            (Value::DateTime(0), "DateTime"),
            (Value::Duration(0), "Duration"),
            (Value::Guid([0; 16]), "Guid"),
            (Value::Option(0, Vec::<String>::new().into()), "Option"),
            (Value::Enum(1, 0), "Enum"),
            (Value::Blob(crate::stream::new_blob()), "Blob"),
            (Value::Null, "this type"),
        ] {
            assert_eq!(field_text(&v), Err(format!("a value of type {name}")), "{name}");
        }
    }
}
