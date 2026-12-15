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
/// port or `FOREIGN`, the element carries that namespace only (no attribute beside it), and either no node of the port has a
/// trigger or the element is in the first row (`row` 0: the element is the root's first child or below it). Triggers in a later
/// row are not measured: a Break in OnAfterInitRecord of an earlier row ends the import before the element, where BC still
/// reports it (XpDefaultNsMatrix.al `D_T3_tp_r2_brk1`, `D_T3_tp_r3_brk1`, corpus PR 2281); in the first row the element is read
/// before any trigger of the row runs (XpPrefixedImportWhole.al:1203 `default namespace on the item`, port 74157 with triggers).
pub(super) fn default_ns_measured(xp: &ir::XmlPort, e: &Elem, uri: &str, row: usize) -> bool {
    e.attrs.len() == 1
        && (uri == FOREIGN || xp.namespaces.iter().any(|(_, u)| u == uri))
        && (row == 0 || xp.nodes.iter().all(|n| n.triggers.is_empty()))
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
