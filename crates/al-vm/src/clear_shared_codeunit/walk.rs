//! The walk of `ClearAll()` over the codeunit instances that one global of the owner reaches (NP issue 9512). BC resets
//! each reached instance that is not SingleInstance in place, each once, and keeps every codeunit link, so another holder
//! of a reached instance sees the reset (merged corpus PR 1810, ClearSharedCodeunitSaleTreeIfaceView*.al; open corpus
//! PR 1824, ClearSharedCodeunitWalkFacts.al and ClearSharedCodeunitWalkFactsNested.al). The reset itself is
//! `Session::reset_once`; the walk decides only whether it may run, by facts of the instances it reaches, not by their
//! positions in a tree. Entry point: `Session::clear_all_walk_in_place`, called by `Session::clear_all_in_place` where
//! main's cells serve no answer.

use super::*;

/// What the walk found for one global of the owner.
#[derive(Default)]
struct Walk {
    /// Every instance the walk resets, each once.
    reached: Vec<Rc<RefCell<Instance>>>,
    /// Per reached instance (by address), the references the walk itself accounts for: the codeunit links of reached
    /// instances, and for the root the owner's global and the copy of the globals `ClearAll` takes.
    links: Vec<(*const RefCell<Instance>, usize)>,
    /// A fact of a reached instance that no probe measures.
    unmeasured: bool,
    /// The codeunit objects of the instances on the path from the root to the one being visited.
    path: Vec<usize>,
}

impl Walk {
    fn link(&mut self, rc: &Rc<RefCell<Instance>>, n: usize) {
        match self.links.iter_mut().find(|(p, _)| *p == Rc::as_ptr(rc)) {
            Some((_, c)) => *c += n,
            None => self.links.push((Rc::as_ptr(rc), n)),
        }
    }

    /// Whether a reference the walk does not account for holds a reached instance: a variable, a parameter, a Variant or
    /// a SingleInstance codeunit outside the walk, which sees an in-place reset and would not see main's fresh instance.
    fn held_outside(&self) -> bool {
        self.reached.iter().any(|rc| {
            let own = self
                .links
                .iter()
                .find(|(p, _)| *p == Rc::as_ptr(rc))
                .map_or(0, |(_, n)| *n);
            // One count is the walk's own `reached` entry.
            Rc::strong_count(rc) - 1 > own
        })
    }
}

impl Session {
    /// `ClearAll()` in `owner` of its global `root` (a codeunit that is not SingleInstance, declared as a codeunit or an
    /// interface) where none of main's cells ([`Session::measured_cell`]) gives the answer. When a reference outside the
    /// walk holds an instance the walk reaches, and every fact the walk met is measured, the instances are reset in place,
    /// the links kept (assumption clear-all-walk) and the global is kept: returns true. Otherwise returns false and the
    /// caller keeps main's answer: main's fresh instance equals the reset when nothing outside holds a reached instance;
    /// an unmeasured fact keeps main's refusal or main's fresh instance.
    ///
    /// A global declared as an interface (`iface`) keeps its binding and its instance is reset in place even when nothing
    /// outside holds it (ClearSharedCodeunitWalkFacts.al Bridge_IfaceVar_ViewInSessionInterface :606, 'View[0|] is Yes';
    /// ClearSharedCodeunitSaleTreeIfaceViewIfaceVar.al Tree_SessionClearAll_OverDirtyTree :454): the binding is what AL
    /// code reads, so that reset is always observable.
    pub(super) fn clear_all_walk_in_place(&mut self, owner: usize, root: &Rc<RefCell<Instance>>, iface: bool) -> bool {
        // The owners of open corpus PR 1824 (ClearSharedCodeunitWalkFacts.al C12_Owner_Plain :810, _Normal :833,
        // _TableNo :856, _Report :879, _SingleInstanceNotSession :902) and of corpus PR 1810 (a test codeunit,
        // ClearSharedCodeunitSaleTreeIfaceView.al Tree_ClearAllAtEnd :655, and the SingleInstance session,
        // Tree_SessionClearAll_OverDirtyTree :685) reset the same instances.
        let mut walk = Walk {
            unmeasured: self.owner_kind(owner).is_none(),
            ..Walk::default()
        };
        walk.link(root, 2);
        self.walk_reach(root, &mut walk);
        // A temporary table that holds rows or that a record outside shares, in an instance the walk reaches: no probe of
        // the walk measures one (main's cells measure it at the root).
        let observable = !walk.reached.is_empty() && (iface || walk.held_outside());
        if walk.unmeasured || !observable || self.temp_hold(&Value::Codeunit(root.clone())) != TempHold::Empty {
            return false;
        }
        drop(walk);
        assume(Assumption::ClearAllWalk);
        self.reset_keeping_rows(root);
        true
    }

    /// Adds `rc` and every instance its codeunit links reach to `walk`, each once, and the facts of each.
    fn walk_reach(&self, rc: &Rc<RefCell<Instance>>, walk: &mut Walk) {
        // An instance no call made yet stays as it is (`reset_once`), and a SingleInstance codeunit keeps its state
        // (ClearSharedCodeunitSaleTreeIfaceView.al: the session "CSX Sess" keeps its globals, :17-19).
        if !rc.borrow().initialized
            || !self.plain_codeunit(rc.borrow().object as usize)
            || walk.reached.iter().any(|r| Rc::ptr_eq(r, rc))
        {
            return;
        }
        walk.reached.push(rc.clone());
        let object = rc.borrow().object as usize;
        walk.path.push(object);
        self.walk_children(rc, object, walk);
        walk.path.pop();
    }

    /// The facts of the globals of reached instance `rc` of codeunit `object` and the links it holds.
    fn walk_children(&self, rc: &Rc<RefCell<Instance>>, object: usize, walk: &mut Walk) {
        // Unmeasured in a reached instance: a TableNo codeunit, an instance bound by BindSubscription, a codeunit whose
        // routine runs (the owner's own among them), all cells C13, C17 and C14 of the probe list of issue 9512.
        if self.engine.program.objects[object].rec_slot.is_some()
            || self.holds_bound_codeunit(&Value::Codeunit(rc.clone()))
            || self.frames.contains(&object)
        {
            walk.unmeasured = true;
            return;
        }
        let inst = rc.borrow();
        for (g, slot) in inst.globals.iter().zip(&self.engine.program.objects[object].globals) {
            match (&slot.ty, g) {
                // A codeunit global of a plain codeunit that holds no made instance and whose type is, or reaches by
                // codeunit globals, a codeunit on the path (a self link or a cycle of types): no probe of the walk
                // measures one (main refuses it). A made instance linked back, the store itself among them, is visited
                // once and the link kept (ClearSharedCodeunitSaleTreeIfaceView.al "CSX Sale" Myself :546;
                // ClearSharedCodeunitTreeIface.al "CSI A Store" Myself :244, header: "Store links (myself, back) ...
                // still point at the same store"). A SingleInstance codeunit is not walked: the session global of
                // ClearSharedCodeunitTreeIface.al "CSI A Front" :201 keeps its state.
                (RtType::Codeunit(c), g)
                    if self.plain_codeunit(*c as usize)
                        && !matches!(g, Value::Codeunit(n) if n.borrow().initialized)
                        && self.type_reaches(*c as usize, &walk.path) =>
                {
                    walk.unmeasured = true
                }
                (RtType::Codeunit(_), Value::Codeunit(n)) => self.walk_edge(n, walk),
                // An interface on a plain implementing codeunit is reset in place and stays bound
                // (ClearSharedCodeunitSaleTreeIfaceViewIfaceVar.al Tree_SessionClearAll_OverDirtyTree :454;
                // ClearSharedCodeunitWalkFacts.al Bridge_IfaceVar_ViewInSessionInterface :590). One on a SingleInstance
                // codeunit is not measured (cell C10).
                (RtType::Interface(_), Value::Codeunit(n)) => {
                    walk.unmeasured |= !self.plain_codeunit(n.borrow().object as usize);
                    self.walk_edge(n, walk);
                }
                // An interface that holds no instance stays so: nothing to reset.
                (RtType::Interface(_), _) => {}
                (RtType::Array(_, e), Value::Array(items)) if matches!(**e, RtType::Codeunit(_)) => {
                    for e in items.borrow().iter() {
                        if let Value::Codeunit(n) = e {
                            self.walk_edge(n, walk);
                        }
                    }
                }
                (RtType::Variant, g) => walk.unmeasured |= walk_value_kind(g),
                _ => walk.unmeasured |= !walk_kind(slot),
            }
        }
    }

    /// Whether codeunit `c` or a codeunit its globals name, through any depth of codeunit-typed globals, is one of `on`.
    fn type_reaches(&self, c: usize, on: &[usize]) -> bool {
        let mut seen = vec![c];
        let mut i = 0;
        while let Some(&o) = seen.get(i) {
            if on.contains(&o) {
                return true;
            }
            for g in &self.engine.program.objects[o].globals {
                if let RtType::Codeunit(n) = g.ty {
                    if !seen.contains(&(n as usize)) {
                        seen.push(n as usize);
                    }
                }
            }
            i += 1;
        }
        false
    }

    /// A codeunit link of a reached instance to `n`: one reference the walk accounts for.
    fn walk_edge(&self, n: &Rc<RefCell<Instance>>, walk: &mut Walk) {
        walk.link(n, 1);
        self.walk_reach(n, walk);
    }
}

/// Whether a Variant global holds a value the walk does not measure there: a codeunit or interface instance, which BC
/// may keep or reset. The Variant of ClearSharedCodeunitSaleTreeIfaceView.al "CSX Front" (:283) holds none.
fn walk_value_kind(v: &Value) -> bool {
    matches!(v, Value::Codeunit(_) | Value::Array(_))
}

/// Whether global `g` of a reached instance is of a kind a probe resets in a codeunit below the owner's global: the kinds
/// of the Whse. register tree ([`tree_kind`], corpus PR 1620), the scalars of ClearSharedCodeunitGlobalKinds.al
/// ([`scalar_kind`]), and the other kinds the nodes of ClearSharedCodeunitSaleTreeIfaceView.al declare: JsonObject and
/// JsonArray (:84-85, :104-105), a List of Text (:282), a Dictionary of [Integer, Integer], of [Integer, Dictionary of
/// [Text, Text]] (:140-141), of [Text, Text] and of [Text, Boolean] (:184-185); and an array of RecordRef, the node
/// "CSB K Node" of ClearSharedCodeunitTreeKinds.al (corpus PR 1789, merged, not pinned) :38.
fn walk_kind(g: &al_ir::Slot) -> bool {
    use al_builtins::library_kind::LibraryKind as K;
    let text_text = |k: &RtType, v: &RtType| matches!((k, v), (RtType::Text(_), RtType::Text(_)));
    tree_kind(g)
        || scalar_kind(&g.ty)
        || match &g.ty {
            RtType::Library(k) => matches!(k, K::JsonObject | K::JsonArray),
            RtType::Array(_, e) => matches!(**e, RtType::Library(K::RecordRef)),
            RtType::List(e) => matches!(**e, RtType::Text(_)),
            RtType::Dictionary(k, v) => match (&**k, &**v) {
                (RtType::Integer, RtType::Integer) => true,
                (RtType::Integer, RtType::Dictionary(k, v)) => text_text(k, v),
                (RtType::Text(_), RtType::Text(_) | RtType::Boolean) => true,
                _ => false,
            },
            _ => false,
        }
}
