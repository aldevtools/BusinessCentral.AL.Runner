//! Whether two XML values are equal for a search of a List (`List.Contains`, `IndexOf`, `LastIndexOf`, `Remove`; the call
//! site is `collections.rs`). BC compares the node, never its content: corpus:"COL List Search Xml" pins it for XmlNode,
//! XmlElement, XmlDocument and XmlAttribute in one state each ([`pinned`]). The other states, the other node types and the
//! variables without a node are measured by the open corpus probe "COL List Search Xml States" (assumption
//! `list-search-xml`). Any other pair is [`SearchEq::Refused`].
//! Entry: `list_search_equal`.
//!
//! The runner's node is its cell (`Handle`), so "the same node" is the same cell. That holds only while an edit keeps or
//! replaces the cell where BC keeps or replaces the node; the probe measures it for a node added to a second parent
//! (`edit::content_nodes` copies it), a removed node, and an attribute that is written or removed and set again. It does not
//! hold for an XmlDeclaration set into a second document ([`maybe_one_declaration`]).

use super::*;
use crate::library_kind::LibraryKind as K;

/// The answer for one element of the list against the searched value.
pub(crate) enum SearchEq {
    /// Pinned by corpus:"COL List Search Xml".
    Pinned(bool),
    /// Measured by the open probe: assumption `list-search-xml`.
    Assumed(bool),
    /// One of the two holds no node: the search raises `NotInitialized` naming the type (the open probe).
    AssumedError(Signal),
    /// Refused, with the reason.
    Refused(&'static str),
}

const NOT_MEASURED: &str = "how BC compares them is not measured";
const MAYBE_ONE_ARRAY: &str = "two variables without an assigned value, which are one value in BC when they are elements of one \
                               array, are not supported";

const MAYBE_ONE_DECLARATION: &str = "two XML declarations of documents, which are one node in BC when one declaration was set into \
                                     two documents, are not supported";

/// What an XML value holds.
enum Held {
    /// A node. `true`: a document filled in a variable nobody assigned (`XmlCell::filled_unassigned`).
    Node(bool),
    /// None: never assigned, cleared, or the output of a search without a hit.
    Nothing,
    /// The node of an unassigned XmlElement (`unassigned_element`) or any other content.
    Other,
}

/// A type whose Lists are measured: the ten node types. XmlNodeList, XmlAttributeCollection, XmlNameTable and
/// XmlNamespaceManager have rules of their own in the probe and stay refused.
pub(crate) fn is_searched_type(v: &Value) -> bool {
    matches!(
        v,
        Value::Library(
            K::XmlNode
                | K::XmlElement
                | K::XmlDocument
                | K::XmlAttribute
                | K::XmlText
                | K::XmlCData
                | K::XmlComment
                | K::XmlProcessingInstruction
                | K::XmlDeclaration
                | K::XmlDocumentType,
            _
        )
    )
}

fn held(h: &Handle) -> Held {
    match &*h.borrow() {
        LibraryValue::Xml(c) => Held::Node(c.filled_unassigned),
        LibraryValue::Empty => Held::Nothing,
        _ => Held::Other,
    }
}

/// `stored`, an element of the list, against `needle`, the value searched. Both are of the list's type.
pub(crate) fn list_search_equal(stored: &Value, needle: &Value) -> SearchEq {
    let (Value::Library(ty, a), Value::Library(needle_ty, b)) = (stored, needle) else {
        return SearchEq::Refused(NOT_MEASURED);
    };
    if ty != needle_ty || !is_searched_type(needle) {
        return SearchEq::Refused(NOT_MEASURED);
    }
    let same = Rc::ptr_eq(a, b);
    match (held(a), held(b)) {
        (Held::Node(_), Held::Node(_)) if pinned(ty, a, b) => SearchEq::Pinned(same),
        // The same variable, a copy of it or the same node read again, whatever it holds: the tests *_Search_Unassigned (the
        // pins *_Search_UnassignedVariable have the variable itself; the runner cannot tell a copy or an array element from
        // it), *_Search_Cleared, *_AfterMissedSelect, *_AfterMissedGet, XmlNodeList_Search_NodeOfUnassignedElement,
        // XmlDocumentList_Search_FilledWithoutCreate, and every test of a node.
        _ if same => SearchEq::Assumed(true),
        // Two variables without a node, or two documents filled without an assignment, are another value for BC, but two
        // elements of one array are the same one (*_Search_OtherUnassigned, XmlDocumentList_Search_FilledArrayElement), and
        // the runner has one cell for each.
        (Held::Nothing | Held::Node(true), Held::Nothing | Held::Node(true)) => SearchEq::Refused(MAYBE_ONE_ARRAY),
        (Held::Node(_), Held::Node(_)) if maybe_one_declaration(a, b) => SearchEq::Refused(MAYBE_ONE_DECLARATION),
        (Held::Node(_), Held::Node(_)) => SearchEq::Assumed(false),
        // One of the two holds a node: *_Search_UnassignedAndAssigned, *_Search_ClearedAndAssigned, *_AfterMissedSelect,
        // *_AfterMissedGet.
        (Held::Node(_), Held::Nothing) | (Held::Nothing, Held::Node(_)) => match ty {
            K::XmlNode | K::XmlDocument => SearchEq::Assumed(false),
            _ => SearchEq::AssumedError(uninitialized(ty.as_str())),
        },
        (Held::Other, _) | (_, Held::Other) => SearchEq::Refused(NOT_MEASURED),
    }
}

/// Two declarations that both are or were in a document. BC finds a declaration set into a second document through both
/// (XmlDeclarationList_Search_SecondDocument), the runner copies it (`tree::set_declaration`), so its two cells may be one node.
fn maybe_one_declaration(a: &Handle, b: &Handle) -> bool {
    [a, b].iter().all(|h| kind(h) == "XmlDeclaration" && !never_attached(h))
}

/// Whether a search of an empty list for `needle` is measured (it finds nothing): the pin
/// corpus:"COL List Search Xml"/XmlNodeList_Search_EmptyList has a list never filled; the probe's tests *_Search_EmptyList also have
/// one emptied by Remove or Clear, which is the same here, so every such search runs through the assumption.
pub(crate) fn empty_list_search(needle: &Value) -> bool {
    is_searched_type(needle) && matches!(needle, Value::Library(_, h) if !matches!(held(h), Held::Other))
}

/// Where a node stands, as far as the pins tell nodes apart.
#[derive(Clone, Copy, PartialEq)]
enum Site {
    /// Created and never added to a parent.
    New,
    /// An element that is the root of a document, or an attribute of an element.
    Attached,
    /// A document with a root element.
    WithRoot,
    /// In no pin.
    Other,
}

fn site(ty: &K, h: &Handle) -> Site {
    match (ty, kind(h)) {
        (K::XmlDocument, "XmlDocument") if children_of(h).iter().any(|c| kind(c) == "XmlElement") => Site::WithRoot,
        (K::XmlNode | K::XmlElement, "XmlElement") | (K::XmlAttribute, "XmlAttribute") => match parent_of(h) {
            None if never_attached(h) => Site::New,
            Some(p) if *ty == K::XmlAttribute || kind(&p) == "XmlDocument" => Site::Attached,
            _ => Site::Other,
        },
        _ => Site::Other,
    }
}

/// The states of two nodes in the tests of corpus:"COL List Search Xml", each by equality:
/// - XmlNode: two new elements, the same one (_SameVariable, _CopiedVariable, _RefetchedHandle) or not (_SameContentOtherNode).
/// - XmlElement: the root of a document found; a new element beside it, on either side, or two new ones not found.
/// - XmlDocument: documents with a root element.
/// - XmlAttribute: an attribute of an element found; a new one beside it, on either side, or two new ones not found.
///
/// It reads where the node stands, not what happened to it. So a node in one of these places that was edited, removed and
/// added again or read by ReadFrom is answered without the assumption too; the probe measures the same answer for them
/// (XmlElementList_Search_AfterEdit, XmlAttributeList_Search_AfterWrite, XmlDocumentList_Search_ReadFrom).
fn pinned(ty: &K, stored: &Handle, needle: &Handle) -> bool {
    use Site::*;
    let filled = |h: &Handle| matches!(held(h), Held::Node(true));
    if filled(stored) || filled(needle) {
        return false;
    }
    let sites = (site(ty, stored), site(ty, needle));
    match ty {
        K::XmlNode => sites == (New, New),
        K::XmlDocument => sites == (WithRoot, WithRoot),
        K::XmlElement | K::XmlAttribute if Rc::ptr_eq(stored, needle) => sites == (Attached, Attached),
        K::XmlElement | K::XmlAttribute => matches!(sites, (New, New) | (New, Attached) | (Attached, New)),
        _ => false,
    }
}
