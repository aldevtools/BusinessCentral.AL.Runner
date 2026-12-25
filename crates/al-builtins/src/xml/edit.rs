//! Inserting, detaching and replacing nodes in a tree.

use super::*;
use crate::assumptions::{Assumption, assume};
use crate::format::{FormatCtx, format_value};
use crate::library_kind::LibraryKind;
use crate::native::format_fns::format_fail;
use crate::refusal::keys;
use crate::refuse;
use std::borrow::Cow;

/// Standard format 9 reads no language, region or member name.
struct Invariant;

impl FormatCtx for Invariant {
    fn enum_name(&self, _: u32, _: i32) -> String {
        String::new()
    }
}

/// Nodes from `Content: Any*` arguments; a node that already has a parent is copied.
pub(super) fn content_nodes(args: &[Value]) -> Result<Vec<Handle>, Signal> {
    let mut out = Vec::new();
    for a in args {
        let h = match a {
            Value::Library(name, h)
                if matches!(&*h.borrow(), LibraryValue::Empty)
                    && matches!(name.as_str(), "XmlDocumentType" | "XmlDeclaration") =>
            {
                return Err(uninitialized(name));
            }
            Value::Library(_, h) if is_xml(h) => h.clone(),
            // Text is accepted as content and becomes a text node
            // (corpus:"Probe Xml Contracts"/XmlElement_Add_Text_IsAccepted_AndAdjacentTextsMerge).
            // The XML tree holds Rust strings: half of a surrogate pair cannot be kept in it (ADR-068). BC raises on
            // WriteTo of such a text (corpus:"LT XmT Doc ReadWrite"/WriteTo_Char_Not_Allowed_In_Xml); what its other readers give is not pinned.
            Value::Text(t) | Value::Code(t) if t.has_lone() => {
                return unsupported("a text with half of a surrogate pair as XML content (not pinned)");
            }
            Value::Text(t) | Value::Code(t) => {
                out.push(new_node(XData::Text(t.to_string())));
                continue;
            }
            other => {
                return unsupported(format!(
                    "{} as XML content (only XML nodes and text are pinned)",
                    other.describe()
                ));
            }
        };
        if with(&h, |d| matches!(d, XData::Document { .. })) {
            // corpus:"PA Xml Contracts"/Add_NodeIntoWrongContainer_Error, `document_into_element_via_add_node`.
            return Err(nav_argument());
        }
        out.push(if parent_of(&h).is_some() { deep_clone(&h) } else { h });
    }
    Ok(out)
}

/// Nodes of content arguments given to an element, and whether one of them was an empty string.
///
/// An empty string gives an element no node: BC keeps the element without child nodes, and an element that ends with no
/// child node, no matter where the empty string stood, holds the empty string as its content: it is written `<P></P>` and
/// `IsEmpty` is No (the end-tag mark; `Create`, `Add`, `AddFirst`, `ReplaceNodes` and `ReplaceWith` of the only child, measured on
/// 27.5, 28.5 and 29.0 by corpus-pr2393:"LT PnA Xml Empty Text" `c1`, `c2`, `c4`, `c8`..`c11`, `c18`, `c23`, `c30`, `c31`,
/// `c34`, `c35`, `c42`, `c50`, `c53`, `c56`, `c60`..`c64`, `c67`, `c68` and `c72`). Next to other content the empty string
/// leaves no trace (`c5`, `c36`, `c38`, `c80`).
/// A document drops it too and holds nothing for it (`c100`..`c107`, `c109`; `Create` and `Add` also corpus:"LT PnA Xml NodeAdds"
/// TT_EmptyOrBlankTextIntoXmlDocument).
pub(super) struct Content {
    pub(super) nodes: Vec<Handle>,
    pub(super) empty_string: bool,
}

pub(super) fn is_empty_string(a: &Value) -> bool {
    matches!(a, Value::Text(t) | Value::Code(t) if t.is_empty())
}

/// The arguments as the content of `container`: a value that is no XML node and no string becomes the Text
/// `Format(V, 0, 9)` gives, when the container is an element. It then joins the strings next to it and adds nothing when
/// empty, like any other string. Every other value and every other container keeps `content_nodes`' refusal.
///
/// | value | text | measured by |
/// |---|---|---|
/// | Integer (also negative), BigInteger | `5`, `-12`, `12345678901` | corpus PR 2442 `..._IntegerContent_..`, `..._BigIntegerContent_..` |
/// | Decimal | `1234.5`, `0.123456789`, `0` | corpus PR 2442 `..._DecimalContent_..`, `..._DecimalZeroContent_..` |
/// | Boolean | `true`, `false` | corpus PR 2442 `..._BooleanTrueContent_..`, `..._BooleanFalseContent_..` |
/// | Date, `0D`, Time, `0T`, `0DT`, DateTime | `2026-03-05`, empty, `14:30:15` | corpus PR 2442 `..._DateContent_..`, `..._TimeContent_..`, `..._Undefined*`, `..._DateTimeContent_..` |
/// | Duration, Guid | `P0DT0H1M30.0S`, `{..}` | corpus PR 2442 `..._DurationContent_..`, `..._GuidContent_..`, `..._EmptyGuidContent_..` |
/// | Option, Enum | the ordinal | corpus PR 2442 `..._OptionContent_..`, `..._EnumContent_..` |
/// | Char | the character | corpus PR 2442 `..._CharContent_..` |
/// | empty RecordId | empty | corpus PR 2442 `..._EmptyRecordIdContent_..` |
/// | Decimal field with DecimalPlaces | `5`, no forced places | probe `RecDecimal` |
/// | Label, DateFormula, Byte below 0x80 | `La <b>`, `1M+2D`, `A` | probe `LabelV`, `DateFormulaV`, `ByteV` |
/// | Variant or record field of the above | as the value | probe `VariantDate`, `VariantDec`, `RecDate`, `RecOption` |
///
/// An XML declaration given to an element next to a value or a non-empty string becomes its markup text here, before the
/// strings are joined (corpus PR 2762, `Declaration_NextToValue_*`).
///
/// Adjacent values and strings, mixed content, `0D`, a closing date and the other insert methods: cells of the reporter of
/// al-runner issue 11627 and of our probe (assumption `xml-content-of-values`). Probe: a local standalone app, test
/// codeunit "Obs Xml Values". A RecordId that holds a record is measured (its `Format`) and still refused: the text needs
/// the table's name, which this module cannot read.
pub(super) fn as_content<'a>(container: &Handle, args: &'a [Value]) -> Result<Cow<'a, [Value]>, Signal> {
    let string = |a: &Value| !is_empty_string(a) && matches!(a, Value::Text(_) | Value::Code(_));
    let joins = args.iter().any(is_converted)
        || args.iter().any(|a| declaration_markup(a).is_some()) && args.iter().any(string);
    if kind(container) != "XmlElement" || !joins {
        return Ok(Cow::Borrowed(args));
    }
    assume(Assumption::XmlContentOfValues);
    let out = args.iter().map(|a| {
        if let Some(markup) = declaration_markup(a) {
            return Ok(Value::Text(markup.into()));
        }
        if !is_converted(a) {
            return Ok(a.clone());
        }
        Ok(Value::Text(standard_text(a)?.into()))
    });
    Ok(Cow::Owned(out.collect::<Result<_, Signal>>()?))
}

/// `Format(V, 0, 9)`.
fn standard_text(a: &Value) -> Result<String, Signal> {
    format_value(a, 0, 9, &Invariant).map_err(format_fail)
}

/// The markup of an argument that holds an XML declaration.
pub(super) fn declaration_markup(a: &Value) -> Option<String> {
    match a {
        Value::Library(_, h) if is_xml(h) => markup_of(h),
        _ => None,
    }
}

fn markup_of(h: &Handle) -> Option<String> {
    with(h, |d| match d {
        XData::Declaration {
            version,
            encoding,
            standalone,
            explicit,
        } => Some(declaration_text(version, encoding, standalone, *explicit)),
        _ => None,
    })
}

/// `Doc.Add(V)` of one value of the measured types raises an Argument error and answers No with the result used; `0D` adds
/// nothing and answers Yes (corpus PR 2762, `XmlDocument_Add_Value*`). `None`: not such a call.
pub(super) fn add_value_to_document(used: bool, container: &Handle, args: &[Value]) -> Option<NResult> {
    let [a] = args else { return None };
    let measured = match a {
        Value::Date(..) | Value::Integer(_) | Value::Decimal(_) | Value::Boolean(_) => true,
        // A text raises as a statement through `check_fits`; only the used result differs.
        Value::Text(t) | Value::Code(t) => used && !t.has_lone() && !t.to_string().trim().is_empty(),
        _ => false,
    };
    if !measured {
        return None;
    }
    if kind(container) != "XmlDocument" {
        return None;
    }
    assume(Assumption::XmlContentOfValues);
    Some(match standard_text(a) {
        Ok(t) if t.is_empty() => Ok(Value::Boolean(true)),
        Ok(_) if used => Ok(Value::Boolean(false)),
        Ok(_) => Err(nav_argument()),
        Err(e) => Err(e),
    })
}

/// A call that writes its content up to the first node it cannot take.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Writes {
    AddFirst,
    ReplaceNodes,
    Sibling,
}

/// With a value among the arguments, BC writes what stands before the first node the call cannot take and then raises.
/// A document type is such a node for all three; an attribute for `AddFirst` and the sibling calls, which also leave out
/// the strings right before it (corpus PR 2762, `AddFirst_ValueAndAttribute_*`, `SiblingCall_*_WrittenBeforeTheError`,
/// `ParentCall_ValueThenDocumentType_WrittenBeforeTheError`). `args` are the arguments `nodes` were made from, one each.
/// Gives the kind of that node. `empty` says whether an argument was `''` or an empty value: measured for `AddFirst` only.
pub(super) fn cut_at_refused(
    call: Writes,
    empty: bool,
    args: &[Value],
    nodes: &mut Vec<Handle>,
) -> Result<Option<&'static str>, Signal> {
    let holds_back = call != Writes::ReplaceNodes;
    let Some((at, refused)) = nodes.iter().enumerate().find_map(|(i, n)| match kind(n) {
        "XmlDocumentType" => Some((i, "XmlDocumentType")),
        "XmlAttribute" if holds_back => Some((i, "XmlAttribute")),
        _ => None,
    }) else {
        return Ok(None);
    };
    if empty && call != Writes::AddFirst {
        return unsupported(
            "an attribute or document type next to a value and an empty string or value in this call (not measured)",
        );
    }
    let pending = args[..at]
        .iter()
        .rev()
        .take_while(|a| holds_back && matches!(a, Value::Text(_) | Value::Code(_)))
        .count();
    nodes.truncate(at - pending);
    Ok(Some(refused))
}

/// The end of a call [`cut_at_refused`] cut: an Argument error as a statement. With the result used only `AddFirst` of an
/// attribute is measured: it answers No.
pub(super) fn raise_cut(used: bool, call: Writes, refused: &str) -> NResult {
    if !used {
        return Err(nav_argument());
    }
    if call == Writes::AddFirst && refused == "XmlAttribute" {
        return Ok(Value::Boolean(false));
    }
    unsupported(
        "the result used of a call that cannot take an attribute or document type next to a value (not measured)",
    )
}

/// The value types the table of [`as_content`] lists.
pub(super) fn is_converted(a: &Value) -> bool {
    match a {
        Value::Boolean(_)
        | Value::Integer(_)
        | Value::BigInteger(_)
        | Value::Decimal(_)
        | Value::Char(_)
        | Value::Date(..)
        | Value::Time(_)
        | Value::DateTime(_)
        | Value::Duration(_)
        | Value::Guid(_)
        | Value::Option(..)
        | Value::Enum(..)
        | Value::TextConst(..)
        | Value::DateFormula(_) => true,
        Value::Byte(b) => *b < 0x80,
        Value::Library(LibraryKind::RecordId, h) => matches!(&*h.borrow(), LibraryValue::Empty),
        _ => false,
    }
}

/// Strings given one after the other make one text node, an empty one adds nothing (an XmlText node stays its own;
/// corpus-pr2393:"LT PnA Xml Empty Text" `c7`, `c110`..`c116`).
pub(super) fn join_strings(args: &[Value]) -> Vec<Value> {
    let mut joined: Vec<Value> = Vec::with_capacity(args.len());
    for a in args.iter().filter(|a| !is_empty_string(a)) {
        match (joined.last_mut(), a) {
            (Some(Value::Text(prev) | Value::Code(prev)), Value::Text(t) | Value::Code(t))
                if !prev.has_lone() && !t.has_lone() =>
            {
                *prev = format!("{prev}{t}").into();
            }
            _ => joined.push(a.clone()),
        }
    }
    joined
}

pub(super) fn element_content(container: &Handle, args: &[Value]) -> Result<Content, Signal> {
    Ok(cut_element_content(container, args, None)?.0)
}

/// [`element_content`] of a call that writes part of it before it raises (`cut_at_refused`): the content up to there, and
/// the kind of the node the call cannot take.
pub(super) fn cut_element_content(
    container: &Handle,
    args: &[Value],
    call: Option<Writes>,
) -> Result<(Content, Option<&'static str>), Signal> {
    let has_value = args.iter().any(is_converted);
    let args = as_content(container, args)?;
    let converted = matches!(args, Cow::Owned(_));
    let args = &*args;
    let strings = args
        .iter()
        .filter(|a| !is_empty_string(a) && matches!(a, Value::Text(_) | Value::Code(_)))
        .count();
    let joined = join_strings(args);
    let empty_string = args.iter().any(is_empty_string);
    let strings_joined = joined
        .iter()
        .filter(|a| matches!(a, Value::Text(_) | Value::Code(_)))
        .count()
        < strings;
    if strings_joined {
        assume(Assumption::XmlEmptyStringContent);
    }
    let mut nodes = content_nodes(&joined)?;
    let mut refused = None;
    if converted {
        if let Some(call) = call.filter(|_| has_value) {
            refused = cut_at_refused(call, empty_string, &joined, &mut nodes)?;
        }
        nodes = append_strings_to_text(None, &joined, nodes);
    }
    Ok((Content { empty_string, nodes }, refused))
}

/// Content with a converted value in it: a string behind a text node is appended to that node, as .NET's XML tree does
/// it. The text node is the sibling the content lands behind (`previous`) or the one an earlier argument gave (an XmlText
/// argument or a string). A CDATA node takes no string, an XmlText argument stays its own node, and an attribute does not
/// part two strings (corpus PR 2762, `XmlElement_Content_*BehindText*` and `*_TextNodeThenValue`). `args` are the
/// arguments `nodes` were made from, one each.
pub(super) fn append_strings_to_text(previous: Option<Handle>, args: &[Value], nodes: Vec<Handle>) -> Vec<Handle> {
    let is_text = |h: &Handle| with(h, |d| matches!(d, XData::Text(_)));
    let mut last = previous.filter(is_text);
    let mut out = Vec::with_capacity(nodes.len());
    for (arg, node) in args.iter().zip(nodes) {
        match (&last, arg) {
            (Some(before), Value::Text(t) | Value::Code(t)) => with(before, |d| {
                if let XData::Text(x) = d {
                    x.push_str(t);
                }
            }),
            _ => {
                if kind(&node) != "XmlAttribute" {
                    last = Some(node.clone()).filter(is_text);
                }
                out.push(node);
            }
        }
    }
    out
}

impl Content {
    /// Inserts the nodes, then lets the empty string settle (`settle_empty_string`).
    pub(super) fn insert_into(self, container: &Handle, at: Option<usize>) -> Result<(), Signal> {
        insert(container, at, self.nodes)?;
        settle_empty_string(container, self.empty_string);
        Ok(())
    }
}

/// Whether `node` may be added to `container`. `removed` are children that go first (a replace).
pub(super) fn check_fits(
    container: &Handle,
    node: &Handle,
    removed: &[Handle],
    at: Option<usize>,
) -> Result<(), Signal> {
    if is_ancestor_or_self(node, container) {
        return unsupported("adding an XML node to itself or its own descendant");
    }
    let c_kind = kind(container);
    let n_kind = kind(node);
    let ok = match (c_kind, n_kind) {
        ("XmlDocument", "XmlComment" | "XmlProcessingInstruction" | "XmlDeclaration") => true,
        // One document type, before the root element (corpus:"LT P83 DocType In Doc" DocumentAdd_*).
        ("XmlDocument", "XmlDocumentType") => {
            let kids: Vec<Handle> = children_of(container);
            let keep = |c: &&Handle| !removed.iter().any(|r| Rc::ptr_eq(r, c));
            let has_type = kids
                .iter()
                .filter(keep)
                .any(|c| with(c, |d| matches!(d, XData::DocType { .. })));
            let before: Vec<&Handle> = match at {
                Some(i) => kids.iter().take(i).filter(keep).collect(),
                None => kids.iter().filter(keep).collect(),
            };
            let root_before = before.iter().any(|c| with(c, |d| matches!(d, XData::Element { .. })));
            if has_type || root_before {
                return Err(error(
                    "The requested operation cannot be performed in this context.",
                    "InvalidOperation",
                ));
            }
            true
        }
        ("XmlElement", "XmlDocumentType") => return Err(nav_argument()),
        // An XML declaration added to an element becomes its text (corpus:"LT P90 CData Edit"/AfterSelf_Attached_InvalidKinds `k7`).
        ("XmlElement", "XmlDeclaration") => true,
        ("XmlDocument", "XmlElement") => {
            let has_root = children_of(container)
                .iter()
                .filter(|c| !removed.iter().any(|r| Rc::ptr_eq(r, c)))
                .any(|c| with(c, |d| matches!(d, XData::Element { .. })));
            if has_root {
                // corpus:"Probe Xml Contracts"/XmlDocument_Add_SecondRoot_Throws
                return Err(error(
                    "The requested operation cannot be performed in this context.",
                    "InvalidOperation",
                ));
            }
            true
        }
        ("XmlElement", "XmlElement" | "XmlText" | "XmlCData" | "XmlComment" | "XmlProcessingInstruction") => true,
        ("XmlElement", "XmlAttribute") => true,
        _ => false,
    };
    if ok {
        Ok(())
    } else {
        match (c_kind, n_kind) {
            // An empty or blank text at document level is not pinned (.NET takes white space there): every pin below adds a
            // non-blank text (corpus:"PA Xml Contracts"/Add_NodeIntoWrongContainer_Error, xml/XmlDocReadWrite.al:556, corpus:"LT PnA Xml NodeAdds"/TryOp).
            ("XmlDocument", "XmlText") if with(node, |d| matches!(d, XData::Text(t) if t.trim().is_empty())) => {
                unsupported("an empty or blank text added to an XmlDocument (not pinned)")
            }
            // corpus:"PA Xml Contracts"/Add_NodeIntoWrongContainer_Error: a text or an attribute into a document.
            ("XmlDocument", "XmlText" | "XmlCData" | "XmlAttribute") => Err(nav_argument()),
            _ => unsupported(format!("adding {n_kind} to {c_kind} (error text not pinned yet)")),
        }
    }
}

/// Inserts `nodes` into `container` at child position `at` (`None` appends).
pub(super) fn insert(container: &Handle, at: Option<usize>, nodes: Vec<Handle>) -> Result<(), Signal> {
    for n in &nodes {
        check_fits(container, n, &[], at)?;
    }
    // An XML declaration added to an element is written as text: its markup (escaped on output, corpus:"LT P90 CData Edit" `k7`).
    let nodes: Vec<Handle> = if kind(container) == "XmlElement" {
        nodes
            .into_iter()
            .map(|n| match markup_of(&n) {
                Some(markup) => new_node(XData::Text(markup)),
                None => n,
            })
            .collect()
    } else {
        nodes
    };
    let mut at = at;
    for n in nodes {
        match kind(&n) {
            "XmlAttribute" => {
                let dup = attrs_of(container).iter().any(|a| same_attr_name(a, &n));
                if dup {
                    // corpus:"PA Xml Contracts"/Add_AttributeTwice_Error (the same name, and the same instance)
                    return Err(error(
                        "The requested operation cannot be performed in this context.",
                        "InvalidOperation",
                    ));
                }
                with(container, |d| {
                    if let XData::Element { attrs, .. } = d {
                        attrs.push(n.clone());
                    }
                });
            }
            "XmlDeclaration" => {
                with(container, |d| {
                    if let XData::Document { decl, .. } = d {
                        *decl = Some(n.clone());
                    }
                });
            }
            _ => {
                with(container, |d| {
                    if let XData::Document { children, .. } | XData::Element { children, .. } = d {
                        let pos = at.unwrap_or(children.len()).min(children.len());
                        children.insert(pos, n.clone());
                        at = Some(pos + 1);
                    }
                });
                child_inserted(container);
            }
        }
        set_parent(&n, Some(container));
    }
    Ok(())
}

pub(super) fn same_attr_name(a: &Handle, b: &Handle) -> bool {
    let key = |h: &Handle| {
        with(h, |d| match d {
            XData::Attribute { local, ns, .. } => (local.clone(), ns.clone()),
            _ => (String::new(), String::new()),
        })
    };
    key(a) == key(b)
}

pub(super) fn detach(h: &Handle) {
    let Some(p) = parent_of(h) else { return };
    let was_child = with(&p, |d| match d {
        XData::Document { decl, children } => {
            children.retain(|c| !Rc::ptr_eq(c, h));
            if decl.as_ref().is_some_and(|x| Rc::ptr_eq(x, h)) {
                *decl = None;
            }
            false
        }
        XData::Element { attrs, children, .. } => {
            let before = children.len();
            children.retain(|c| !Rc::ptr_eq(c, h));
            attrs.retain(|c| !Rc::ptr_eq(c, h));
            children.len() < before
        }
        _ => false,
    });
    set_parent(h, None);
    if was_child {
        children_gone(&p);
    }
}

/// A text, CDATA, comment, processing instruction or document type without a parent: every sibling operation and `Remove` on it
/// raises `InvalidOperation` (corpus:"LT P90 CData Edit", "LT P90 Text Edit", "LT P90 PI Edit" and "LT P90 Comment Edit" AfterSelf_Detached_*, BeforeSelf_Detached_*,
/// ReplaceWith_Detached_*, Remove_Detached_Twice; corpus:"LT P83 DocType Node"). Other kinds are not pinned.
pub(super) fn detached_is_invalid(h: &Handle) -> bool {
    with(h, |d| {
        matches!(
            d,
            XData::Text(_)
                | XData::CData(_)
                | XData::Comment(_)
                | XData::Pi { .. }
                | XData::DocType { .. }
                | XData::Declaration { .. }
        )
    })
}

/// Why a sibling operation on an element, attribute or document without a parent fails, before its arguments are read.
/// - A detached attribute raises `InvalidOperation` whatever the arguments are, an unassigned `XmlNode` and an Integer
///   included (corpus:"LT P97 Attr Edit"/AddAfterSelf_Detached_Kinds `k1`..`k18`, *_Detached_Typed).
/// - A document raises `InvalidOperation` for every argument kind, except that an unassigned `XmlNode` argument raises
///   `NotInitialized` first (corpus:"LT P97 Doc Edit":*_Kinds `k14`, *_Typed `t1`..`t11`; corpus:"LT P97 Doc Misc"/Uninitialised_Document_Edits).
/// - An element without a parent raises `InvalidOperation` for element arguments (corpus:"LT XmT Element"/AddAfterSelf_Root_Error
///   AddAfterSelf_Root_Error `lone_after`, `lone_before`; corpus:"LT XmT Element"/ReplaceWith_Root_Unparented `lone`); other arguments are
///   not pinned.
pub(super) fn unparented_sibling_error(h: &Handle, args: &[Value]) -> Signal {
    let invalid = || {
        error(
            "The requested operation cannot be performed in this context.",
            "InvalidOperation",
        )
    };
    match kind(h) {
        "XmlAttribute" => invalid(),
        "XmlDocument" => {
            for a in args {
                if let Value::Library(name, v) = a {
                    if matches!(&*v.borrow(), LibraryValue::Empty) {
                        if name == "XmlNode" {
                            return uninitialized("XmlNode");
                        }
                        return Signal::unsupported(format!(
                            "a sibling operation on a document with an unassigned {name} argument (not pinned)"
                        ));
                    }
                }
            }
            invalid()
        }
        "XmlElement"
            if !args.is_empty()
                && args
                    .iter()
                    .all(|a| matches!(a, Value::Library(_, v) if is_xml(v) && kind(v) == "XmlElement")) =>
        {
            invalid()
        }
        _ => Signal::Unsupported(
            "a sibling operation on an element without a parent with an argument other than an element (not pinned)"
                .into(),
        ),
    }
}

pub(super) fn position_in_parent(h: &Handle, args: &[Value]) -> Result<(Handle, usize), Signal> {
    let Some(p) = parent_of(h) else {
        if detached_is_invalid(h) {
            return Err(error(
                "The requested operation cannot be performed in this context.",
                "InvalidOperation",
            ));
        }
        return Err(unparented_sibling_error(h, args));
    };
    let pos = children_of(&p).iter().position(|c| Rc::ptr_eq(c, h));
    match pos {
        Some(i) => Ok((p, i)),
        // A declaration is no child of its document (corpus:"LT P104 Tree2 Decl" P104_ReplaceWith_*).
        None if with(h, |d| matches!(d, XData::Declaration { .. })) => Err(error(
            "The requested operation cannot be performed in this context.",
            "InvalidOperation",
        )),
        None => unsupported(refuse!(
            keys::XML_SIBLING_ATTRIBUTE_OR_DECLARATION,
            "a sibling operation on an attribute or declaration"
        )),
    }
}
