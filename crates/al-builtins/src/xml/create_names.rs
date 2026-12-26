//! The name check of XmlElement.Create and XmlAttribute.Create (al-runner issue 7964 item 1). A plain name goes on as before
//! (`check_name`). A name that is not plain raises BC's error only in the cells the pinned corpus covers, per entry point:
//! [`pinned`] (corpus:"LT XmT Element", corpus:"LT XmT Attributes") and [`measured`] (corpus:"LT XmN Name Validity"); every other name
//! keeps `check_name`'s refusal. A character XML does not allow in a name goes first ([`check_forbidden`]), also for
//! XmlElement.SetAttribute and XmlProcessingInstruction.Create.

use super::*;

/// The entry point that checks the name, with the namespace argument of the namespace forms.
#[derive(Clone, Copy)]
pub(super) enum Site<'a> {
    /// `XmlElement.Create(Name)`, no content.
    Element,
    /// `XmlElement.Create(Name, Ns)`, no content.
    ElementNs(&'a str),
    /// `XmlAttribute.Create(Name, Value)`.
    Attribute,
    /// `XmlAttribute.Create(Name, Ns, Value)`.
    AttributeNs(&'a str),
}

/// How a name that is not plain breaks the rules, as the probe's names do.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Fault {
    Empty,
    /// The first character cannot begin a name.
    Begins(char),
    /// The first bad character, after one or more ASCII letters.
    Includes(char),
}

fn fault_of(name: &str) -> Option<Fault> {
    let first = name.chars().next()?;
    if !first.is_ascii_alphabetic() {
        return Some(Fault::Begins(first));
    }
    name.chars().find(|c| !c.is_ascii_alphabetic()).map(Fault::Includes)
}

/// Whether the pinned corpus covers `name`'s fault at `site`: XmlElement.Create(Name) with '', '1a', 'a b', 'a<b', 'a:b',
/// 'a/b', '-a' and 'a&b' (corpus:"LT XmT Element"/Create_InvalidNames); XmlAttribute.Create(Name, Value) with '', 'a b', '1a', 'a=b' and
/// 'xml:lang' (corpus:"LT XmT Attributes"/Attribute_Create_InvalidName).
fn pinned(fault: Fault, site: Site<'_>) -> bool {
    match site {
        Site::Element => matches!(
            fault,
            Fault::Empty | Fault::Begins('1' | '-') | Fault::Includes(' ' | '<' | ':' | '/' | '&')
        ),
        Site::Attribute => matches!(
            fault,
            Fault::Empty | Fault::Begins('1') | Fault::Includes(' ' | '=' | ':')
        ),
        Site::ElementNs(_) | Site::AttributeNs(_) => false,
    }
}

/// Whether corpus:"LT XmN Name Validity" covers `name`'s fault at `site`: the empty name at every entry point (corpus:"LT XmN Name Validity"/Element_Create_IssueNames, corpus:"LT XmN Name Validity"/Element_Create_WithNamespace, corpus:"LT XmN Name Validity"/Attribute_Create_Names, corpus:"LT XmN Name Validity"/Attribute_Create_WithNamespace);
/// '1.0' at every entry point (corpus:"LT XmN Name Validity"/Element_Create_IssueNames, corpus:"LT XmN Name Validity"/Element_Create_WithNamespace, corpus:"LT XmN Name Validity"/Attribute_Create_Names, corpus:"LT XmN Name Validity"/Attribute_Create_WithNamespace); '9abc' without a namespace (corpus:"LT XmN Name Validity"/Element_Create_NeighborNames, corpus:"LT XmN Name Validity"/Attribute_Create_NeighborNames); '.a' and ':a' with
/// XmlElement.Create(Name) (corpus:"LT XmN Name Validity"/Element_Create_ColonAndDotNames); ':' after letters ('urn:Example-Namespace:TEST', 'p:name', 'a:') and ' ' after letters
/// ('name with space') at every entry point (corpus:"LT XmN Name Validity"/Element_Create_IssueNames, corpus:"LT XmN Name Validity"/Element_Create_NeighborNames, corpus:"LT XmN Name Validity"/Element_Create_ColonAndDotNames, corpus:"LT XmN Name Validity"/Element_Create_WithNamespace, corpus:"LT XmN Name Validity"/Element_Create_WithNamespace_Prefix, corpus:"LT XmN Name Validity"/Attribute_Create_Names, corpus:"LT XmN Name Validity"/Attribute_Create_NeighborNames, corpus:"LT XmN Name Validity"/Attribute_Create_WithNamespace, corpus:"LT XmN Name Validity"/Attribute_Create_WithNamespace_Prefix). The namespace forms used
/// 'urn:x'; XmlElement.Create('p:name', '') (corpus:"LT XmN Name Validity"/Element_Create_WithNamespace_Prefix) used the empty namespace.
fn measured(fault: Fault, site: Site<'_>) -> bool {
    let common = matches!(fault, Fault::Empty | Fault::Begins('1') | Fault::Includes(':' | ' '));
    match site {
        Site::Element => common || matches!(fault, Fault::Begins('9' | '.' | ':')),
        Site::Attribute => common || fault == Fault::Begins('9'),
        Site::ElementNs("urn:x") | Site::AttributeNs("urn:x") => common,
        Site::ElementNs("") => fault == Fault::Includes(':'),
        Site::ElementNs(_) | Site::AttributeNs(_) => false,
    }
}

/// Checks `name` for `site`: a plain name passes; a fault of [`pinned`] or [`measured`] raises BC's error (an empty name the Argument error, any
/// other the XmlException with the character and its position, `verify_ncname`); anything else is refused by `check_name`.
pub(super) fn check_create_name(name: &str, site: Site<'_>) -> Result<(), Signal> {
    if is_ncname(name) {
        return Ok(());
    }
    let fault = if name.is_empty() {
        Some(Fault::Empty)
    } else {
        fault_of(name)
    };
    if !fault.is_some_and(|f| pinned(f, site) || measured(f, site)) {
        return check_name(name);
    }
    verify_ncname(name)?;
    unsupported(format!("XML name `{name}` that the name check accepts (not pinned)"))
}

/// The characters corpus:"Xml Invalid Chars Location" (`ElemName_*`, `SetAttrName_*`, `AttrName_*`, `PITarget_*`) put between two
/// letters of a name.
const FORBIDDEN: &[char] = &[
    '\u{1}',
    '\u{8}',
    '\t',
    '\n',
    '\u{B}',
    '\u{C}',
    '\r',
    '\u{1F}',
    '\u{7F}',
    '\u{85}',
    '\u{D7FF}',
    '\u{E000}',
    '\u{FFFD}',
    '\u{FFFE}',
    '\u{FFFF}',
    '\u{1F600}',
];

/// Those of [`FORBIDDEN`] that corpus:"LT Xml WriteTo Errors" (ElementName_WriteTo, AttributeName_WriteTo, ProcessingInstruction_Target_WriteTo) put
/// at the end of a name, for the three `Create` calls.
const AT_THE_END: &[char] = &['\u{1}', '\t', '\u{B}', '\u{1F}', '\u{7F}', '\u{FFFE}', '\u{FFFF}'];

/// [`check_forbidden`] for `XmlElement.SetAttribute(Name, Value)`: of a character at the end only U+0001 is pinned, and only that the
/// call raises (corpus:"LT Xml WriteTo Errors"/Names_Raise_At_Create_Or_WriteTo), so nobody can read that error.
pub(super) fn check_set_attribute(name: &Txt) -> Result<(), Signal> {
    let text = name.audited_str();
    if text.ends_with(|c: char| c.is_ascii_alphabetic()) {
        return check_forbidden(name);
    }
    let start = text.strip_suffix('\u{1}').unwrap_or_default();
    if !start.is_empty() && start.chars().all(|c| c.is_ascii_alphabetic()) {
        let error = crate::native::unpinned_error_for("XmlElement.SetAttribute with U+0001 at the end of the name");
        return Err(Signal::Error(Box::new(error)));
    }
    Ok(())
}

/// The message of .NET for the character `shown`, with the code `value`, that a name cannot hold.
pub(super) fn not_in_a_name(shown: impl std::fmt::Display, value: u32) -> String {
    format!("The '{shown}' character, hexadecimal value 0x{value:02X}, cannot be included in a name.")
}

/// Raises BC's error for a name with one of [`FORBIDDEN`], or with half of a surrogate pair, between ASCII letters, or
/// with one of [`AT_THE_END`] after them. The calls that were measured ask for it: `XmlElement.Create(Name)`,
/// `XmlAttribute.Create(Name, Value)`, `XmlProcessingInstruction.Create(Target, Data)` and, through [`check_set_attribute`],
/// `XmlElement.SetAttribute(Name, Value)`. Every other name keeps the caller's result.
pub(super) fn check_forbidden(name: &Txt) -> Result<(), Signal> {
    let (text, halves) = (name.audited_str(), name.lone_units());
    let Some((at, bad)) = text.char_indices().find(|(_, c)| !c.is_ascii_alphabetic()) else {
        return Ok(());
    };
    let rest = &text[at + bad.len_utf8()..];
    if at == 0 || !rest.chars().all(|c| c.is_ascii_alphabetic()) {
        return Ok(());
    }
    let measured = if rest.is_empty() { AT_THE_END } else { FORBIDDEN };
    let (shown, value) = match halves {
        // A line feed in an error text reads as a backslash.
        [] if bad == '\n' && measured.contains(&bad) => ("\\".to_string(), 0x0A),
        [] if measured.contains(&bad) => (bad.to_string(), u32::from(bad)),
        // .NET takes the letter after a high half as the low half: U+D800 before `y` is shown with it, the value below zero.
        [(_, 0xD800)] if rest.starts_with('y') => ("\u{FFFD}y".to_string(), 0xFFFF_2479),
        [(_, 0xDC00)] if !rest.is_empty() => (bad.to_string(), 0xDC00),
        _ => return Ok(()),
    };
    let message = not_in_a_name(shown, value);
    let mut error = xml_data_failure(&message, 0, at + 1);
    if let [(_, half)] = halves {
        let units = error.message.encode_utf16();
        let exact: Vec<u16> = units.map(|u| if u == 0xFFFD { *half } else { u }).collect();
        error = crate::native::unpinned_text_error(
            &error.code,
            "other readers of an error text with half of a surrogate pair",
        );
        error.exact_text = Some(Txt::from_units(&exact));
    }
    Err(Signal::Error(Box::new(error)))
}
