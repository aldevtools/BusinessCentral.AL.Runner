//! The SingleInstance object graph of a session as an arena with no `Rc`: every handle a global
//! reaches (an instance, an array, a List, a Dictionary, a record, a table globals set, a library cell, a Blob buffer, a
//! temporary table, a fetched row, a query, a DotNet object the runtime serves) is one node, numbered by first sight; a value is plain or a node number. So
//! two places that hold one handle hold one node, a cycle ends at a node already numbered, and the arena is `Send + Sync`
//! by its types.

use super::plain::{Plain, PlainFilterExpr};
use al_builtins::query_column_filter::ColumnFilterCall;

/// The number of a node: its index in [`Arena::nodes`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) struct NodeId(pub(crate) u32);

/// A value of the graph: plain, or the number of the node that is its handle.
#[derive(Debug, Clone)]
pub(crate) enum Frozen {
    Plain(Plain),
    /// A `TestPage` of the page object that is exactly a closed page (`pages::state::never_opened`): what a declared one
    /// holds, so a new session's is the same value.
    ClosedPage(u32),
    Node(NodeId),
    /// A Blob slot whose variable saved the buffer, with that save's count (`BlobRef::saved_at`). The state is the slot's,
    /// not the buffer node's: two slots may share one buffer and only one of them have saved it.
    SavedBlob(NodeId, u32),
}

/// The graph: every handle once, in the order the walk first saw it.
#[derive(Debug, Default)]
pub(crate) struct Arena {
    pub(crate) nodes: Vec<Node>,
}

impl Arena {
    #[cfg(test)]
    pub(crate) fn node(&self, id: NodeId) -> &Node {
        &self.nodes[id.0 as usize]
    }
}

/// One handle and what it holds.
#[derive(Debug)]
pub(crate) enum Node {
    /// `Rc<RefCell<Instance>>`.
    Instance(InstanceNode),
    /// `Value::Array`.
    Array(Vec<Frozen>),
    /// `Value::List` (`ListVec`: its items, its change count, whether it is read-only).
    List {
        items: Vec<Frozen>,
        version: u64,
        read_only: bool,
    },
    /// `Value::Dictionary`: the entries in the order they are stored, removed ones included.
    Dictionary(Vec<(Frozen, Frozen)>),
    /// `Rc<RefCell<RecordState>>`.
    Record(Box<super::record::RecordNode>),
    /// A shared `TableGlobals` set: the instances of the table's globals, and its xRec set when one was made.
    Globals {
        instances: Vec<(u32, NodeId)>,
        xrec: Option<NodeId>,
    },
    /// `Rc<RefCell<LibraryValue>>`.
    Library(al_builtins::library_kind::LibraryKind, super::library::LibraryNode),
    /// `Arc<BlobCell>`: a deep copy of the buffer.
    Blob(Box<al_builtins::stream::BlobBuf>),
    /// A temporary table, by its id (`TempId`): every record that shares it names this node.
    TempTable(super::temps::TempImage),
    /// The row a record's load buffer fetched (`FetchedRow`'s `Rc`).
    Row(Vec<Frozen>),
    /// `Rc<RefCell<QueryState>>` without a result set.
    Query(Box<QueryNode>),
    /// `Rc<DotNetObject>` of a kind the runtime serves itself (an enum value, an internal object such as
    /// `ALConfigSettings.Instance`): the ones the check renders exactly. An object of the .NET process is never imaged.
    DotNet(DotNetNode),
    /// Seen, not walked yet (only while the walk runs).
    Pending,
}

/// A codeunit instance (al-builtins `Instance`), every field but `live` (a new count goes with the new instance) and
/// `unmeasured` (an image requires `None`).
#[derive(Debug, Clone)]
pub(crate) struct InstanceNode {
    pub(crate) object: u32,
    pub(crate) globals: Vec<Frozen>,
    pub(crate) initialized: bool,
    pub(crate) rerun: bool,
    /// The instance it extends, while that lives (a `Weak`).
    pub(crate) base: Option<NodeId>,
    pub(crate) exts: Vec<(u32, NodeId)>,
    pub(crate) xp_text: Vec<(u8, String)>,
    /// `Born`, written explicitly at thaw: its default reads a thread-local.
    pub(crate) born: bool,
    pub(crate) single: bool,
}

/// A .NET object the runtime serves itself (al-builtins `DotNetKind::Internal`). The image takes the ones measured on a
/// real login only, with an empty state: `ALConfigSettings.Instance` and a `GraphQuery` (`freeze.rs` `MEASURED_DOTNET`).
#[derive(Debug)]
pub(crate) enum DotNetNode {
    Internal { type_name: String, state: Vec<Frozen> },
}

/// A query variable that has not run (al-builtins `QueryState` with `run: None`).
#[derive(Debug)]
pub(crate) struct QueryNode {
    pub(crate) object: u32,
    pub(crate) filters: Vec<(usize, PlainFilterExpr, ColumnFilterCall)>,
    pub(crate) filter_replaced: bool,
    pub(crate) filter_calls: Vec<(usize, ColumnFilterCall)>,
    pub(crate) top: Option<i32>,
    pub(crate) security_filtering: Option<i32>,
    pub(crate) changed_while_open: bool,
    pub(crate) instance: Option<NodeId>,
    pub(crate) in_before_open: bool,
    pub(crate) closed: bool,
    pub(crate) plain_variable: bool,
}

// The arena is part of the image any thread may keep.
const _: fn() = || {
    fn both<T: Send + Sync>() {}
    both::<Arena>();
};
