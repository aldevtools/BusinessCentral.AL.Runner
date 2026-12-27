//! Tells an XmlNode or XmlAttribute variable that was never assigned apart from one that holds no node for another reason.
//!
//! All of them hold `LibraryValue::Empty`, and every reader that does not ask here answers them alike, as main did. The
//! corpus measures IsXmlText, IsXmlDocument and GetParent on a never-assigned node (xml/XmlNodes.al:331-335
//! Node_Uninitialized), IsXmlText also after a SelectSingleNode that found nothing (xml/XmlXPathNamespaces.al:690
//! SelectSingleNode_Missing_Into_Unassigned), and on a cleared node only IsXmlElement and AsXmlElement
//! (xml/xml/UlClearXmlRef.al:120-138 ClearXmlNode_SecondVariable). So `Clear` and `ClearAll` ([`mark_cleared`]) and a
//! SelectSingleNode that found nothing ([`mark_not_found`]) mark the cell they leave, and those three members answer
//! only for the state their pin measured ([`never_assigned`], [`not_found`]). An XmlAttribute carries the same marks,
//! also from an XmlAttributeCollection.Get that found nothing: SelectNodes and SelectSingleNode read them
//! (`attr_context.rs`). The mark is keyed by the cell: a copy that shares the cell keeps it, a new value clears it, the
//! login image carries it to the new cell ([`emptied_of`], [`set_emptied_of`]).

use super::*;
use std::cell::Cell;

/// Why an empty XmlNode or XmlAttribute cell holds no node. Kept by the login image (al-vm `login_image/library.rs`) and
/// written by the state render, so a thaw that lost it differs in the login replay check.
#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Emptied {
    Cleared,
    /// `measured`: the call was XmlDocument.SelectSingleNode(path, N), the shape xml/XmlXPathNamespaces.al:689 measures.
    NotFound {
        measured: bool,
    },
    /// Handed to a call as its output while empty, and still empty: the call failed or found nothing. Only `Format` asks
    /// ([`untouched`]); every other reader answers as for a never-assigned variable, as main does ([`unmarked`]).
    Output,
}

/// The registry length below which [`mark`] never drops dead entries.
const PRUNE_FLOOR: usize = 64;

thread_local! {
    /// The empty XmlNode and XmlAttribute cells that `Clear`, `ClearAll`, a SelectSingleNode or an
    /// XmlAttributeCollection.Get that found nothing left on this thread.
    static EMPTIED: RefCell<Vec<(Weak<RefCell<LibraryValue>>, Emptied)>> = const { RefCell::new(Vec::new()) };
    /// The registry length at which [`mark`] next drops dead entries.
    static PRUNE_AT: Cell<usize> = const { Cell::new(PRUNE_FLOOR) };
}

fn mark(cell: &Handle, how: Emptied) {
    EMPTIED.with(|e| {
        let mut e = e.borrow_mut();
        if e.len() >= PRUNE_AT.with(Cell::get) {
            e.retain(|(w, _)| w.strong_count() > 0);
            PRUNE_AT.with(|p| p.set((2 * e.len()).max(PRUNE_FLOOR)));
        }
        match e.iter_mut().find(|(w, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(cell))) {
            Some(entry) => entry.1 = how,
            None => e.push((Rc::downgrade(cell), how)),
        }
    });
}

/// Marks `cell`, the new cell a thaw made for an empty XmlNode or XmlAttribute whose original carried `how`.
pub fn set_emptied_of(cell: &Handle, how: Emptied) {
    mark(cell, how);
}

/// The mark of `cell`, an XmlNode or XmlAttribute cell (none on any other cell).
pub fn emptied_of(cell: &Handle) -> Option<Emptied> {
    EMPTIED.with(|e| {
        e.borrow()
            .iter()
            .find(|(w, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(cell)))
            .map(|&(_, how)| how)
    })
}

/// `cell` is neither cleared nor left empty by a call that found nothing, as far as the readers other than `Format` go.
pub(super) fn unmarked(cell: &Handle) -> bool {
    matches!(emptied_of(cell), None | Some(Emptied::Output))
}

/// The cell of `v` when it is an empty XmlNode or XmlAttribute.
fn empty_node(v: &Value) -> Option<&Handle> {
    empty_of(v, &["XmlNode", "XmlAttribute"])
}

/// The cell of `v` when it is empty and of a kind that carries a mark. An XmlElement and an XmlDocument carry one for
/// `Format` alone (`format_node.rs`), measured on a never-assigned one (corpus:"LT XmT Entities Misc"/Format_Of_Uninitialized).
fn markable(v: &Value) -> Option<&Handle> {
    empty_of(v, &["XmlNode", "XmlAttribute", "XmlElement", "XmlDocument"])
}

fn empty_of<'a>(v: &'a Value, kinds: &[&str]) -> Option<&'a Handle> {
    match v {
        Value::Library(name, h) if kinds.contains(&name.as_str()) && matches!(&*h.borrow(), LibraryValue::Empty) => {
            Some(h)
        }
        _ => None,
    }
}

/// Marks `v`, the value `Clear` or `ClearAll` left in an XmlNode or XmlAttribute variable or an array of them, as
/// cleared.
pub fn mark_cleared(v: &Value) {
    match v {
        Value::Array(a) => a.borrow().iter().for_each(mark_cleared),
        _ => {
            if let Some(h) = markable(v) {
                mark(h, Emptied::Cleared);
            }
        }
    }
}

/// Marks `v`, the XmlNode or XmlAttribute variable a call that found nothing wrote no node to, when it was never
/// assigned.
pub(super) fn mark_not_found(v: &Value, measured: bool) {
    if let Some(h) = markable(v).filter(|h| unmarked(h)) {
        mark(h, Emptied::NotFound { measured });
    }
}

/// The receiver is an XmlNode or XmlAttribute that was never assigned: empty and not marked.
pub(super) fn never_assigned(r: &Option<&mut Value>) -> bool {
    r.as_deref().and_then(empty_node).is_some_and(unmarked)
}

/// The receiver is an XmlNode that was never assigned before an XmlDocument.SelectSingleNode(path, N) that found nothing.
pub(super) fn not_found(r: &Option<&mut Value>) -> bool {
    r.as_deref()
        .and_then(empty_node)
        .is_some_and(|h| emptied_of(h) == Some(Emptied::NotFound { measured: true }))
}

/// Marks `v`, the document, element or node variable a call is about to write. Every builtin with such an output calls this
/// before anything that can fail, so that `Format` serves no variable a call left empty.
pub(super) fn mark_output(v: &Value) {
    if let Some(h) = markable(v).filter(|h| emptied_of(h).is_none()) {
        mark(h, Emptied::Output);
    }
}

/// `v` is an XmlDocument, XmlElement, XmlNode or XmlAttribute that was never assigned and never the output of a call.
pub(super) fn untouched(v: &Value) -> bool {
    markable(v).is_some_and(|h| emptied_of(h).is_none())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn node() -> Value {
        Value::Library("XmlNode".into(), Rc::new(RefCell::new(LibraryValue::Empty)))
    }

    #[test]
    fn the_marks_tell_the_states_apart_and_follow_the_cell() {
        let (fresh, cleared, missing, other) = (node(), node(), node(), node());
        mark_cleared(&cleared);
        mark_not_found(&missing, true);
        mark_not_found(&other, false);
        // A cleared node a SelectSingleNode then found nothing for stays cleared.
        mark_not_found(&cleared, true);
        // An output that stayed empty is a never-assigned node to every reader but Format.
        let output = node();
        assert!(untouched(&output));
        mark_output(&output);
        assert!(!untouched(&output));
        assert!(never_assigned(&Some(&mut output.clone())));
        mark_not_found(&output, true);
        assert!(not_found(&Some(&mut output.clone())));
        let mut shared = missing.clone();
        let state = |v: &mut Value| {
            let r = Some(v);
            (never_assigned(&r), not_found(&r))
        };
        assert_eq!(state(&mut fresh.clone()), (true, false));
        assert_eq!(state(&mut cleared.clone()), (false, false));
        assert_eq!(state(&mut missing.clone()), (false, true));
        assert_eq!(state(&mut shared), (false, true));
        assert_eq!(state(&mut other.clone()), (false, false));
    }

    #[test]
    fn dead_marks_are_dropped() {
        for _ in 0..3000 {
            mark_cleared(&node());
        }
        let left = EMPTIED.with(|e| e.borrow().len());
        assert!(left <= 2 * PRUNE_FLOOR, "{left}");
    }
}
