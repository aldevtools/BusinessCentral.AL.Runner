//! The gate of a default namespace (`xmlns="uri"`, declared or inherited) on an unprefixed element below the prefixed root of
//! a `Prefixed` port (`prefixed_import::walk_tree`). Entry: `default_ns_measured`.
//!
//! What the import answers for such an element is the schema sequence (`Sequence::accept`, on the element's resolved
//! namespace): row history, field count and triggers are the normal import path's. This gate holds only what the probe fixes
//! (corpus PR 2281, tests/al-language/xmlports/import/XpDefaultNsMatrix.al, 651 tests; identical on BC 27.5, 28.5 and 29.0),
//! served through the assumption `xmlport-prefixed-import`: the namespace, and what the element carries.

use super::*;
use al_builtins::xmlport::Node;

/// The one namespace outside the port's own that the probe's documents declare as a default namespace.
pub(super) const FOREIGN: &str = "urn:z";

/// Whether the unprefixed element `e`, in the default namespace `uri`, is one the probe measured: `uri` is a namespace of the
/// port or `FOREIGN`, the element carries that namespace only (no attribute beside it), and no node of the port has a trigger
/// (the probe's triggers run in ports the import refuses elsewhere: OnAfterAssignField).
pub(super) fn default_ns_measured(xp: &ir::XmlPort, e: &Elem, uri: &str) -> bool {
    e.attrs.len() == 1
        && (uri == FOREIGN || xp.namespaces.iter().any(|(_, u)| u == uri))
        && xp.nodes.iter().all(|n| n.triggers.is_empty())
}

/// Whether the document `root`, which declares a default namespace below its root, is one the probe measured: its documents are
/// written without white space between the elements, so no element holds text and elements together.
pub(super) fn document_measured(root: &Elem) -> bool {
    fn declares(e: &Elem) -> bool {
        e.elements()
            .any(|c| (!c.name.contains(':') && c.attr("xmlns").is_some_and(|d| !d.is_empty())) || declares(c))
    }
    fn mixed(e: &Elem) -> bool {
        let text = e.children.iter().any(|c| matches!(c, Node::Text(_)));
        (text && e.elements().next().is_some()) || e.elements().any(mixed)
    }
    !declares(root) || !mixed(root)
}
