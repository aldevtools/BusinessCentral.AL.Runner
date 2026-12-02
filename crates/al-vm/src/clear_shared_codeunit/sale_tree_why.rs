//! Why a codeunit tree is no tree of `sale_tree.rs`: the first fact of the rule of [`Session::sale_tree_checked`] it
//! fails, as the refusal of `ClearAll()` names it ([`Session::unmeasured_why`]). A diagnostic only (ADR-009): which trees
//! are served is `sale_tree.rs`'s alone; this file only words the fact that rule returned.
//! Entry point: `TreeFail::describe` (from `Session::unmeasured_why`).

/// The first fact of the rule of [`Session::sale_tree_checked`] a tree fails.
pub(super) enum TreeFail {
    /// The owner is neither a Test codeunit nor a SingleInstance codeunit.
    Owner,
    /// The SingleInstance owner sits two levels below no one codeunit it holds, or the store is outside that tree.
    Root,
    /// The root is SingleInstance.
    RootSingle { root: usize },
    /// More than one SingleInstance node, or one not at level 2.
    Singles { root: usize },
    /// A node deeper than the deepest level measured.
    Depth { object: usize, level: usize },
    /// A node that is no node of any measured tree.
    Node {
        object: usize,
        level: usize,
        fact: Option<NodeFact>,
    },
    /// Every node is of some measured tree, but not every node of the same one: `sale` is no sale or view node, `iface`
    /// no interface tree node.
    Mixed { sale: usize, iface: usize },
    /// More than one view codeunit.
    Views { root: usize },
    /// The one view codeunit sits where no file measures one.
    ViewPosition { view: usize },
    /// The nodes other than the root and the SingleInstance node hold a cycle.
    Cycle { root: usize },
}

/// What makes a codeunit neither a sale node nor a view node ([`Session::node_fact`]).
pub(super) enum NodeFact {
    /// No codeunit, or one with a TableNo.
    TableNo,
    /// It implements more than one interface.
    Interfaces(usize),
    /// It implements one interface and is SingleInstance.
    SingleInstanceView,
    /// Global `slot` is of no kind the rule lists: of a sale node, or of a view node (`view`).
    Global { slot: usize, view: bool },
}

impl TreeFail {
    /// Whether the owner and the root are a tree's, so the tree rule is the one the store failed.
    pub(super) fn past_root(&self) -> bool {
        !matches!(self, TreeFail::Owner | TreeFail::Root)
    }

    /// The fact, as a refusal names it.
    pub(super) fn describe(&self, objects: &al_ir::Objects) -> String {
        let name = |o: usize| &objects[o].name;
        match *self {
            TreeFail::Owner => "the owner is neither a Test codeunit nor a SingleInstance codeunit".to_string(),
            TreeFail::Root => {
                "the session sits two levels below no one codeunit it holds, or the store is outside that tree"
                    .to_string()
            }
            TreeFail::RootSingle { root } => {
                format!("the root \"{}\" of the codeunit tree is SingleInstance", name(root))
            }
            TreeFail::Singles { root } => format!(
                "the codeunit tree of \"{}\" has more than one SingleInstance codeunit, or one not at level 2",
                name(root)
            ),
            TreeFail::Depth { object, level } => {
                format!(
                    "codeunit \"{}\" sits at level {level} of the codeunit tree, deeper than 4",
                    name(object)
                )
            }
            TreeFail::Node {
                object,
                level,
                ref fact,
            } => {
                let fact = match *fact {
                    Some(NodeFact::TableNo) => "it has a TableNo".to_string(),
                    Some(NodeFact::Interfaces(n)) => format!("it implements {n} interfaces"),
                    Some(NodeFact::SingleInstanceView) => {
                        "it implements an interface and is SingleInstance".to_string()
                    }
                    Some(NodeFact::Global { slot, view: false }) => format!(
                        "its global \"{}\" is of a kind no cell of the codeunit tree declares",
                        objects[object].globals[slot].name
                    ),
                    Some(NodeFact::Global { slot, view: true }) => format!(
                        "it implements an interface and its global \"{}\" is no JsonObject, JsonArray, Guid, Boolean or Enum",
                        objects[object].globals[slot].name
                    ),
                    None => "it is no interface tree node".to_string(),
                };
                format!(
                    "codeunit \"{}\" at level {level} of the codeunit tree is no node a cell measures: {fact}",
                    name(object)
                )
            }
            TreeFail::Mixed { sale, iface } => format!(
                "codeunit \"{}\" is no node of the plain codeunit tree and codeunit \"{}\" no node of the interface tree",
                name(sale),
                name(iface)
            ),
            TreeFail::Views { root } => format!(
                "the codeunit tree of \"{}\" has more than one codeunit that implements an interface",
                name(root)
            ),
            TreeFail::ViewPosition { view } => format!(
                "codeunit \"{}\" implements an interface and is the root, or is not held, through one global each, by \
                 exactly the SingleInstance codeunit, by it and the one codeunit at level 1 that holds it, or by one \
                 codeunit at level 2 that this codeunit alone holds twice",
                name(view)
            ),
            TreeFail::Cycle { root } => format!(
                "the codeunits of the tree of \"{}\" other than the root and the SingleInstance codeunit hold a cycle",
                name(root)
            ),
        }
    }
}
