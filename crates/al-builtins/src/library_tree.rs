//! The tree a library value is a node of: a Json token under its container (`json.rs` `JsonCell::parent`), an Xml node
//! under its parent (`xml/dom.rs` `XmlCell::parent`), an XmlAttributeCollection on its element. [`parent_of`] is the one
//! step up for a reader that does not know the kind (al-vm `exec/reach/cells.rs`: a write through one handle of a tree
//! shows in what the handles above it read).

use crate::json::Handle;
use crate::value::LibraryValue;

/// The node `h` is a child of or a view on; `None` for a root, a value that is no tree node, or a handle that is
/// borrowed.
pub fn parent_of(h: &Handle) -> Option<Handle> {
    if let LibraryValue::XmlAttrs(owner) = &*h.try_borrow().ok()? {
        return Some(owner.clone());
    }
    crate::json::parent_of(h).or_else(|| crate::xml::parent_of(h))
}
