//! The interface cells of `ClearAll()` over a wide codeunit tree that a SingleInstance session shares
//! ([`super::Store::IfaceTree`], assumption clear-all-interface-tree, merged corpus PR 1805, awaiting pin,
//! tests/al-language/codeunits/clear-instance/ClearSharedCodeunitTreeIface.al, ClearSharedCodeunitTreeIfaceVar.al and
//! ClearSharedCodeunitTreeIfaceTestGlobal.al; al-runner issue 9512): the tree of `sale_tree.rs` whose nodes implement
//! interfaces, hold Interface globals, or both, and whose owner holds Interface globals.
//! BC never unassigns an Interface variable there, whether it is a global of the owner, of a node or of the test codeunit:
//! the instance it holds is reset in place and keeps its identity, as a codeunit variable's is.
//! Which trees are such trees is [`Session::iface_tree`]'s, which Interface globals of a node the cells measure
//! [`Session::iface_slot_as_measured`]'s, and what happens to the owner's own Interface globals
//! [`Session::clear_all_iface_globals`]'s. The rest of the shape (holders, stack, cells) is `sale_tree.rs`'s.
//! Entry points: `Session::iface_tree` (from `Session::measured_cell` and `Session::sale_tree_as_measured`),
//! `Session::clear_all_iface_globals` (from `Session::clear_all_in_place`).

use super::sale_tree::{MAX_DEPTH, Walk};
use super::*;

impl Session {
    /// Whether the tree of root codeunit `root` ([`Session::sale_tree`]) is one of corpus PR 1805: a node fails the node
    /// rule of PR 1789 ([`Session::sale_node`]) and every node passes [`Session::iface_tree_node`]. Then the level of each
    /// codeunit of the tree ([`Session::tree_levels`]), else `None`.
    pub(super) fn iface_tree(&self, root: usize) -> Option<std::collections::BTreeMap<usize, usize>> {
        let levels = self.tree_levels(root);
        (!levels.keys().all(|o| self.sale_node(*o)) && levels.keys().all(|o| self.iface_tree_node(*o, root)))
            .then_some(levels)
    }

    /// Whether codeunit `object` may be a node of a tree of corpus PR 1805: no TableNo and no Label, and, when it implements
    /// no interface, every global an Integer, a codeunit or an Interface ("CSI A Front", "CSI B Mid", "CSI B Sess", "CSI C
    /// Store"), else [`Session::iface_node`].
    pub(super) fn iface_tree_node(&self, object: usize, root: usize) -> bool {
        let o = &self.engine.program.objects[object];
        o.kind == al_ir::ObjKind::Codeunit
            && o.rec_slot.is_none()
            && if self.implements_no_interface(object) {
                (o.globals.iter())
                    .all(|g| !g.label && matches!(g.ty, RtType::Integer | RtType::Codeunit(_) | RtType::Interface(_)))
            } else {
                self.iface_node(object, root)
            }
    }

    /// Whether codeunit `object` is a node that implements an interface as corpus PR 1805 measures one: not SingleInstance, no
    /// TableNo, every global an Integer or a codeunit of the root `root` ("CSI V2" to "CSI SV", one or two interfaces,
    /// ClearSharedCodeunitTreeIface.al:40-128; "CSI C Node" with its back link, ClearSharedCodeunitTreeIfaceTestGlobal.al).
    fn iface_node(&self, object: usize, root: usize) -> bool {
        let o = &self.engine.program.objects[object];
        o.kind == al_ir::ObjKind::Codeunit
            && o.rec_slot.is_none()
            && !self.implements_no_interface(object)
            && !self.engine.object_facts[object].single_instance
            && (o.globals.iter()).all(|g| {
                !g.label
                    && (matches!(g.ty, RtType::Integer) || matches!(g.ty, RtType::Codeunit(c) if c as usize == root))
            })
    }

    /// Whether an Interface global of an instance of codeunit `holder` that holds instance `m` is one the cells of corpus
    /// PR 1805 measure: the tree is one of PR 1805, `holder` is a codeunit of it whose level leaves `m` at most
    /// [`MAX_DEPTH`] levels down ("CSI B Low" IV4 at level 4, ClearSharedCodeunitTreeIfaceVar.al), and `m` is an instance
    /// of an [`Session::iface_node`] (a SingleInstance one is not).
    pub(super) fn iface_slot_as_measured(&self, walk: &Walk<'_>, holder: usize, m: &Rc<RefCell<Instance>>) -> bool {
        let (Some(levels), Ok(m)) = (walk.iface, m.try_borrow()) else {
            return false;
        };
        levels.get(&holder).is_some_and(|l| *l < MAX_DEPTH) && self.iface_node(m.object as usize, walk.root)
    }

    /// `ClearAll()` in `owner` of its Interface globals `ifaces` (slots of `globals` that hold an instance of a codeunit that
    /// is not SingleInstance), once every codeunit global is done; `reset` holds the instances of the trees of corpus
    /// PR 1805 this `ClearAll` reset in place. The slots kept, which the caller does not reset:
    /// - one that holds an instance of such a tree: kept, the instance reset (TI, ClearSharedCodeunitTreeIfaceTestGlobal.al
    ///   :218-276; "CSI B Sess" ISV, ClearSharedCodeunitTreeIfaceVar.al SessionClearAll :501);
    /// - when such a tree was reset, one nothing else holds of an [`Session::iface_node`] whose globals are Integers only:
    ///   reset in place and kept (TU, ClearSharedCodeunitTreeIfaceTestGlobal.al :218, :237, :255 read 0, "is" Yes).
    ///
    /// When such a tree was reset, any other Interface global refuses, and so does a List or Dictionary global of
    /// Interfaces or a Variant global that holds a codeunit: no cell measures them. Otherwise a shared one refuses (BC
    /// resets it in place for another store only, corpus PR 1564 ClearSharedCodeunitStoreShapes.al
    /// Whse_InterfaceHolder_HolderClearAll :2001; main would clear the interface and leave the instance as it was) and any
    /// other keeps main's answer.
    pub(super) fn clear_all_iface_globals(
        &mut self,
        owner: usize,
        globals: &[Value],
        ifaces: &[usize],
        reset: &mut Vec<*const RefCell<Instance>>,
    ) -> Result<Vec<usize>, Signal> {
        let tree = !reset.is_empty();
        let engine = self.engine.clone();
        let slots = &engine.program.objects[owner].globals;
        if tree
            && (globals.iter().zip(slots)).any(|(v, s)| match &s.ty {
                RtType::List(_) | RtType::Dictionary(..) => holds_iface(&s.ty),
                RtType::Variant => matches!(v, Value::Codeunit(_)),
                _ => false,
            })
        {
            return Err(Signal::unsupported(
                "ClearAll over a codeunit tree that uses interfaces, of an owner whose List, Dictionary or Variant global \
                 holds an interface or a codeunit, in a shape the corpus does not pin",
            ));
        }
        let mut kept = Vec::new();
        for &i in ifaces {
            let Value::Codeunit(rc) = &globals[i] else { continue };
            let object = rc.borrow().object as usize;
            // A leaf has no codeunit global, so the root that `iface_node` reads does not matter for it.
            let leaf = (engine.program.objects[object].globals.iter()).all(|g| matches!(g.ty, RtType::Integer));
            // `ClearAll` takes a copy of the globals: an instance nothing else holds has two holders.
            let shared = Rc::strong_count(rc) > 2;
            if reset.contains(&Rc::as_ptr(rc)) {
                kept.push(i);
            } else if tree && !shared && leaf && self.iface_node(object, object) {
                assume(Assumption::ClearAllInterfaceTree);
                self.reset_once(rc, reset);
                kept.push(i);
            } else if tree && !shared {
                return Err(Signal::unsupported(
                    "ClearAll over a codeunit tree that uses interfaces, of a global interface variable that holds a \
                     codeunit with globals other than Integers, in a shape the corpus does not pin",
                ));
            } else if tree || shared {
                return Err(Signal::unsupported(
                    "ClearAll of a global interface variable whose codeunit instance another variable shares, in a shape \
                     the corpus does not pin",
                ));
            }
        }
        Ok(kept)
    }
}

/// Whether type `t` is an Interface, or a List or Dictionary that holds one.
fn holds_iface(t: &RtType) -> bool {
    match t {
        RtType::Interface(_) => true,
        RtType::List(e) => holds_iface(e),
        RtType::Dictionary(k, v) => holds_iface(k) || holds_iface(v),
        _ => false,
    }
}
