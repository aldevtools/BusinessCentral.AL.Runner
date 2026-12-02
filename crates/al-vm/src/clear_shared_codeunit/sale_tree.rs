//! The store cell of `ClearAll()` over a wide codeunit tree that a SingleInstance session shares
//! ([`super::Store::SaleTree`], assumption clear-all-sale-tree, open corpus PR 1789,
//! tests/al-language/codeunits/clear-instance/ClearSharedCodeunitSaleTree.al and ClearSharedCodeunitTreeKinds.al,
//! TreeDiamond.al, TreeTwice.al, TreeSiDeep.al): the shape of a POS sale codeunit that holds itself, a setup and a front end
//! (the same instances in four holders), two lines that hold the sale back, and a SingleInstance session two levels down
//! that holds the front end, the sale, the same setup and nodes only it holds (al-runner issue 9512).
//! BC resets every instance of the tree that is not SingleInstance in place, each once, and keeps every link and the
//! identity of every instance (`Session::reset_once` does this); a SingleInstance node keeps its state and so do the nodes
//! only it holds. The owner is a Test codeunit whose `[Test]` method runs the `ClearAll`, or the SingleInstance session
//! itself (its own globals and the nodes only it holds are reset the way main does it).
//! A tree whose nodes implement interfaces or hold Interface globals is served by the cells of corpus PR 1805 (merged,
//! awaiting pin) instead (`iface_tree.rs`, [`super::Store::IfaceTree`]): the walk, the holders and the stack below read
//! the few facts that differ.
//! A tree of PR 1789 with one view codeunit ([`Session::view_node`], "CSX View": one interface, JSON, Guid, Boolean and
//! Enum globals) in one of the three positions corpus PR 1810 measures ([`Session::view_as_measured`]) is one of PR 1810
//! (merged, awaiting pin; [`super::Store::ViewTree`], assumption clear-all-sale-tree-view): the same cells, holders and
//! stack, with the same values (ClearSharedCodeunitSaleTreeIfaceView.al). The fact a refused tree fails is named by
//! `sale_tree_why.rs`.
//! A RecordRef array element the tree holds is served only in the state the cells measure ([`record_refs_as_measured`]); any
//! other state refuses.
//! Which codeunits form the tree, and its store kind, is [`Session::sale_tree_checked`]'s, which holders the cells measure
//! [`Session::sale_tree_as_measured`]'s; the (owner, holding) cell is [`super::measured`]'s.
//! Entry points: `Session::sale_tree` (from `Session::measured_cell`, after the cells of the other stores) and `Session::sale_tree_as_measured` (from
//! `Session::measured_cell`).

use super::*;
use al_builtins::library_kind::LibraryKind as K;

/// The deepest level (shortest path from the store) a node of the tree sits at: "CSB Refresh Leaf" below "CSB Sess" below
/// "CSB Front" below "CSB Sale" (ClearSharedCodeunitSaleTree.al:233-236, :499).
pub(super) const MAX_DEPTH: usize = 4;

/// The level of the one SingleInstance codeunit of the tree: "CSB Sess" under "CSB Front" under "CSB Sale"
/// (ClearSharedCodeunitSaleTree.al Tree_ClearAllAtEnd), "CSB S1 Node" to "CSB S3 Node" under "Mid" under "Store"
/// (ClearSharedCodeunitTreeSiDeep.al).
const SINGLE_INSTANCE_LEVEL: usize = 2;

/// What [`Session::sale_tree_as_measured`] reads of one instance of the tree.
struct Reached {
    at: *const RefCell<Instance>,
    object: usize,
    /// `Rc::strong_count` when the walk first met it.
    holders: usize,
    /// The codeunit globals of instances of the tree that hold it.
    links: usize,
}

impl Session {
    /// The root of the tree `ClearAll()` in `owner` resets for its global `store` and the store kind of the tree, when
    /// `store` is a node of a tree corpus PR 1789, PR 1805 or PR 1810 measures and no other store shape names
    /// ([`Session::sale_tree_checked`]).
    pub(super) fn sale_tree(&self, owner: usize, store: usize) -> Option<(usize, Store)> {
        self.sale_tree_checked(owner, store).ok()
    }

    /// [`Session::sale_tree`], or the first fact of the rule the tree fails (for the refusal text). The root is `store` for
    /// a Test codeunit owner, and for the SingleInstance session the one codeunit global of it from which the session is
    /// reached [`SINGLE_INSTANCE_LEVEL`] levels down. The tree is every codeunit reached through codeunit globals from the
    /// root ([`Session::tree_levels`]). The rule:
    /// - the root is not SingleInstance; at most one node is, at level [`SINGLE_INSTANCE_LEVEL`] (the owner, when the owner
    ///   is the session); no node is deeper than [`MAX_DEPTH`];
    /// - every node is a [`Session::sale_node`] ([`Store::SaleTree`]); or every node passes [`Session::iface_tree_node`]
    ///   and one is no sale node ([`Store::IfaceTree`], PR 1805); or every node is a sale node or a
    ///   [`Session::view_node`], one codeunit is a view node, and it sits where [`Session::view_as_measured`] says
    ///   ([`Store::ViewTree`], PR 1810);
    /// - the nodes other than the root and the SingleInstance node hold no cycle among themselves (every cell of the
    ///   corpus cycles through the root, a self link or a back link, or through the SingleInstance node: "CSB Front" and
    ///   "CSB Sess").
    pub(super) fn sale_tree_checked(&self, owner: usize, store: usize) -> Result<(usize, Store), TreeFail> {
        let program = &self.engine.program;
        let root = match self.owner_kind(owner) {
            Some(Owner::Test) => store,
            Some(Owner::SingleInstance) => {
                let mut roots = (program.objects[owner].globals.iter())
                    .filter_map(|g| match g.ty {
                        RtType::Codeunit(c) => Some(c as usize),
                        _ => None,
                    })
                    .filter(|c| {
                        self.plain_codeunit(*c)
                            && match self.tree_levels(*c).get(&owner) {
                                Some(level) => *level == SINGLE_INSTANCE_LEVEL,
                                None => self.session_holder(owner, *c),
                            }
                    });
                let root = roots.next().ok_or(TreeFail::Root)?;
                if roots.any(|c| c != root) || !self.tree_levels(root).contains_key(&store) {
                    return Err(TreeFail::Root);
                }
                root
            }
            _ => return Err(TreeFail::Owner),
        };
        let levels = self.tree_levels(root);
        let singles: Vec<usize> = (levels.keys().copied())
            .filter(|o| self.engine.object_facts[*o].single_instance)
            .collect();
        if !self.plain_codeunit(root) {
            return Err(TreeFail::RootSingle { root });
        }
        if !match singles.as_slice() {
            [] => true,
            [s] => levels[s] == SINGLE_INSTANCE_LEVEL,
            _ => false,
        } {
            return Err(TreeFail::Singles { root });
        }
        if let Some((object, level)) = levels.iter().find(|(_, l)| **l > MAX_DEPTH) {
            return Err(TreeFail::Depth {
                object: *object,
                level: *level,
            });
        }
        let sale_or_view = |o: &usize| self.sale_node(*o) || self.view_node(*o);
        let kind =
            if !levels.keys().all(|o| self.sale_node(*o)) && levels.keys().all(|o| self.iface_tree_node(*o, root)) {
                Store::IfaceTree
            } else if levels.keys().all(sale_or_view) {
                let views: Vec<usize> = levels.keys().copied().filter(|o| self.view_node(*o)).collect();
                match views.as_slice() {
                    [] => Store::SaleTree,
                    [view] if self.view_as_measured(*view, root, &levels, &singles) => Store::ViewTree,
                    [view] => return Err(TreeFail::ViewPosition { view: *view }),
                    _ => return Err(TreeFail::Views { root }),
                }
            } else {
                let first = |ok: &dyn Fn(&usize) -> bool| levels.iter().find(|(o, _)| !ok(o)).map(|(o, l)| (*o, *l));
                return Err(match first(&|o| sale_or_view(o) || self.iface_tree_node(*o, root)) {
                    Some((object, level)) => TreeFail::Node {
                        object,
                        level,
                        fact: self.node_fact(object),
                    },
                    None => TreeFail::Mixed {
                        sale: first(&sale_or_view).map_or(root, |(o, _)| o),
                        iface: first(&|o| self.iface_tree_node(*o, root)).map_or(root, |(o, _)| o),
                    },
                });
            };
        if !self.sale_plain_acyclic(root, &levels) {
            return Err(TreeFail::Cycle { root });
        }
        Ok((root, kind))
    }

    /// Whether view codeunit `view` of the tree of `root` (levels `levels`, SingleInstance nodes `singles`) sits where a
    /// file of corpus PR 1810 (merged, awaiting pin; assumption clear-all-sale-tree-view) measures one: it is not the root,
    /// the tree has one SingleInstance node, held by one node of the tree, at level 1 ("CSX Front"), and the view's holders
    /// among the nodes, each through one codeunit global, are exactly
    /// - the SingleInstance node ("CSX Sess" View, ClearSharedCodeunitSaleTreeIfaceView.al:351);
    /// - the SingleInstance node and that level-1 node ("CSX1 Sess" View and "CSX1 Front" View,
    ///   ClearSharedCodeunitSaleTreeIfaceViewShared.al); or
    /// - one codeunit at level 2 that the level-1 node alone holds, through two globals ("CSX3 Stack" View, held by
    ///   "CSX3 Front" StackA and StackB, ClearSharedCodeunitSaleTreeIfaceViewDeep.al).
    fn view_as_measured(
        &self,
        view: usize,
        root: usize,
        levels: &std::collections::BTreeMap<usize, usize>,
        singles: &[usize],
    ) -> bool {
        let objects = &self.engine.program.objects;
        let holds = |h: usize, o: usize| {
            (objects[h].globals.iter())
                .filter(|g| matches!(g.ty, RtType::Codeunit(c) if c as usize == o))
                .count()
        };
        let holders = |o: usize| -> Vec<usize> { levels.keys().copied().filter(|h| holds(*h, o) > 0).collect() };
        let ([single], false) = (singles, view == root) else {
            return false;
        };
        let [front] = holders(*single)[..] else {
            return false;
        };
        let viewers = holders(view);
        levels[&front] == 1
            && viewers.iter().all(|h| holds(*h, view) == 1)
            && match viewers[..] {
                [s] if s == *single => true,
                [a, b] => (a, b) == (*single, front) || (b, a) == (*single, front),
                [stack] => {
                    stack != front && levels[&stack] == 2 && holders(stack) == [front] && holds(front, stack) == 2
                }
                _ => false,
            }
    }

    /// Whether `object` is a SingleInstance codeunit with no TableNo and no interface whose globals are Integers and one
    /// codeunit global, of `root`: the session of ClearSharedCodeunitTreeKinds.al "CSB K Sess" (:155-162), which holds the
    /// root and is no node of its tree.
    fn session_holder(&self, object: usize, root: usize) -> bool {
        let o = &self.engine.program.objects[object];
        self.engine.object_facts[object].single_instance
            && o.kind == al_ir::ObjKind::Codeunit
            && o.rec_slot.is_none()
            && self.implemented_interfaces(object) == 0
            && (o
                .globals
                .iter()
                .filter(|g| matches!(g.ty, RtType::Codeunit(c) if c as usize == root))
                .count()
                == 1)
            && o.globals
                .iter()
                .all(|g| !g.label && matches!(g.ty, RtType::Integer | RtType::Codeunit(_)))
            && o.globals.iter().filter(|g| matches!(g.ty, RtType::Codeunit(_))).count() == 1
    }

    /// The codeunits reached from `root` through codeunit globals, each with its shortest distance from `root` (0 for the
    /// root).
    pub(super) fn tree_levels(&self, root: usize) -> std::collections::BTreeMap<usize, usize> {
        let objects = &self.engine.program.objects;
        let mut levels = std::collections::BTreeMap::from([(root, 0)]);
        let mut next = vec![root];
        while !next.is_empty() {
            let mut deeper = Vec::new();
            for o in next {
                for g in &objects[o].globals {
                    if let RtType::Codeunit(c) = g.ty
                        && !levels.contains_key(&(c as usize))
                    {
                        levels.insert(c as usize, levels[&o] + 1);
                        deeper.push(c as usize);
                    }
                }
            }
            next = deeper;
        }
        levels
    }

    /// Whether codeunit `object` may be a node of a [`Session::sale_tree`] (corpus PR 1789): a codeunit with no TableNo,
    /// no interface, and every global one of [`sale_kind`].
    pub(super) fn sale_node(&self, object: usize) -> bool {
        self.implemented_interfaces(object) == 0 && self.node_fact(object).is_none()
    }

    /// Whether codeunit `object` is a view node of corpus PR 1810 (merged, awaiting pin; assumption clear-all-sale-tree-view):
    /// "CSX View" (ClearSharedCodeunitSaleTreeIfaceView.al:101-135, NP's "NPR POS View"): a codeunit with no TableNo, not
    /// SingleInstance, exactly one interface after `implements`, and every global one of [`view_kind`], so it holds no
    /// codeunit and nothing back.
    pub(super) fn view_node(&self, object: usize) -> bool {
        self.implemented_interfaces(object) == 1 && self.node_fact(object).is_none()
    }

    /// What makes codeunit `object` neither a [`Session::sale_node`] nor a [`Session::view_node`], `None` when it is one of
    /// them: the one place both rules are read.
    pub(super) fn node_fact(&self, object: usize) -> Option<NodeFact> {
        let o = &self.engine.program.objects[object];
        if !self.codeunit_no_tableno(object) {
            return Some(NodeFact::TableNo);
        }
        match self.implemented_interfaces(object) {
            0 => (o.globals.iter().position(|g| !sale_kind(g))).map(|slot| NodeFact::Global { slot, view: false }),
            1 if self.engine.object_facts[object].single_instance => Some(NodeFact::SingleInstanceView),
            1 => (o.globals.iter().position(|g| !view_kind(g))).map(|slot| NodeFact::Global { slot, view: true }),
            n => Some(NodeFact::Interfaces(n)),
        }
    }

    /// Whether `object` is a codeunit with no TableNo: what every node of a [`Session::sale_tree`] is.
    pub(super) fn codeunit_no_tableno(&self, object: usize) -> bool {
        let o = &self.engine.program.objects[object];
        o.kind == al_ir::ObjKind::Codeunit && o.rec_slot.is_none()
    }
    /// Whether the codeunit globals among the nodes of `levels` that are not SingleInstance, other than `root`, form no
    /// cycle (each node's edges to `root` and from a SingleInstance node are left out).
    fn sale_plain_acyclic(&self, root: usize, levels: &std::collections::BTreeMap<usize, usize>) -> bool {
        let objects = &self.engine.program.objects;
        let edges = |o: usize| -> Vec<usize> {
            (objects[o].globals.iter())
                .filter_map(|g| match g.ty {
                    RtType::Codeunit(c) if c as usize != root && self.plain_codeunit(c as usize) => Some(c as usize),
                    _ => None,
                })
                .collect()
        };
        // Kahn's algorithm over the nodes that stay.
        let mut left: Vec<usize> = (levels.keys().copied())
            .filter(|o| *o != root && self.plain_codeunit(*o))
            .collect();
        while let Some(i) = left.iter().position(|o| edges(*o).iter().all(|e| !left.contains(e))) {
            left.swap_remove(i);
        }
        left.is_empty()
    }

    /// Whether every reference to every instance of the tree of `store`, an instance of a [`Session::sale_tree`] held by a
    /// global of `owner`, sits where corpus PR 1789 measures one, `ClearAll()` running in `site`. A reference is a
    /// codeunit global of an instance of the tree; a global declared as that instance's codeunit of the owner instance
    /// or of the instance of the test codeunit the running `[Test]` method runs on, one at most; the copy of the globals
    /// `ClearAll` takes; the frame of the routine that runs the `ClearAll` on the owner (the session); or one local of that
    /// `[Test]` method declared as that instance's codeunit (Tree_ClearAllSameTest, "CSB Line" and "CSB Pay" taken through
    /// `GetContext`). A reference found anywhere else (a Variant, a List, an array element, another codeunit's global, a
    /// local of another routine, a parameter) is one no cell measures. No routine of the tree runs, except the one that runs
    /// the `ClearAll` on the session.
    pub(super) fn sale_tree_as_measured(
        &self,
        root: usize,
        store: &Rc<RefCell<Instance>>,
        site: &ClearAllSite<'_>,
    ) -> bool {
        let root_rc = if store.borrow().object as usize == root {
            store.clone()
        } else {
            let found = site.globals.iter().find_map(|g| match g {
                Value::Codeunit(m) if m.borrow().object as usize == root => Some(m.clone()),
                _ => None,
            });
            let Some(found) = found else { return false };
            found
        };
        let mut reached = vec![Reached {
            at: Rc::as_ptr(&root_rc),
            object: root,
            // The clone above is one more holder.
            holders: Rc::strong_count(&root_rc) - 1,
            links: 0,
        }];
        let mut singles = Vec::new();
        let mut ref_unmeasured = false;
        let iface = self.iface_tree(root);
        let walk = Walk {
            root,
            iface: iface.as_ref(),
        };
        if !self.sale_tree_walk(&root_rc, &walk, &mut reached, &mut singles, &mut ref_unmeasured) || ref_unmeasured {
            return false;
        }
        let Some(outside) = self.sale_tree_outside(&reached, &singles, site.instance, iface.is_some()) else {
            return false;
        };
        // Every tree of PR 1805 has a SingleInstance session: a node of the tree ("CSI A Sess", "CSI B Sess"), or one that
        // holds the root ("CSI C Sess"), or the owner itself. A tree with none is one no cell measures.
        let si_owner = self.engine.object_facts[site.object].single_instance;
        if iface.is_some() && singles.is_empty() && outside[0][2] == 0 && !si_owner {
            return false;
        }
        let objects = &self.engine.program.objects;
        let test = self.is_test_method(site.object, site.routine);
        // A test owner runs the `ClearAll` in the `[Test]` method itself in every cell of PR 1789 (a helper routine of the
        // test codeunit is one none of them measures), or in a tree of PR 1805 also in a routine of the test codeunit that
        // the method calls (the stack below); the session runs it in its own routine.
        let helper = iface.is_some() && !test && self.owner_kind(site.object) == Some(Owner::Test);
        if !test && !helper && !si_owner {
            return false;
        }
        let slots = &objects[site.object].routines[site.routine].locals;
        for (r, [ext, test_global, session, stale]) in reached.iter().zip(&outside) {
            let held_by = |g: &Value| matches!(g, Value::Codeunit(m) if Rc::as_ptr(m) == r.at);
            let copy = site.globals.iter().filter(|g| held_by(g)).count();
            let locals = (site.locals.iter().zip(slots))
                .filter(|(v, slot)| test && declared_as(&slot.ty, r.object, iface.is_some()) && held_by(v))
                .count();
            let running = usize::from(r.at == Rc::as_ptr(site.instance));
            if *ext > 1
                || *test_global > 1
                || *session > 1
                || locals > 1
                || r.holders != r.links + ext + test_global + session + stale + copy + locals + running
            {
                return false;
            }
        }
        // The routines on the stack, from the `[Test]` method on, are the cells' own: that method alone (a test owner runs the
        // `ClearAll` itself), or for the session that method, optionally one routine of the same test instance (`Setup()`,
        // which calls `Sess.Construct()`), and the session routine that runs the `ClearAll`
        // (ClearSharedCodeunitSaleTree.al Tree_ClearAllSameTest `Setup()`, Tree_SessionClearAll `Sess.ConstructObserved(Observer)`
        // from the `[Test]` method). A routine of another codeunit between them, or a deeper stack, is one no cell measures.
        let Some(start) =
            (self.frames.iter().zip(&self.call_stack)).position(|(o, f)| self.is_test_method(*o, f.routine))
        else {
            return false;
        };
        let (frames, calls) = (&self.frames[start..], &self.call_stack[start..]);
        // In a tree of PR 1805 no routine on the stack is a trigger: an `OnRun` that `Codeunit.Run` runs is one no cell
        // measures.
        if iface.is_some() && (frames.iter().zip(calls)).any(|(o, f)| objects[*o].routines[f.routine].is_trigger) {
            return false;
        }
        match (frames, calls) {
            ([t], [f]) => test && *t == site.object && f.routine == site.routine,
            // A helper of the test codeunit that the `[Test]` method calls on its own instance, with no parameter, no local
            // and no attribute, as `ClearViaHelper()` (ClearSharedCodeunitTreeIface.al ClearAllInHelper :449, :368-371;
            // ClearSharedCodeunitTreeIfaceVar.al :480). A local or parameter of the helper is no holder above: one that
            // holds an instance of the tree leaves the holders short and refuses.
            ([t, h], [ft, fh]) if helper => {
                let r = &objects[*h].routines[fh.routine];
                *t == site.object
                    && *h == site.object
                    && fh.instance == ft.instance
                    && fh.routine == site.routine
                    && r.params == 0
                    && r.locals.is_empty()
                    && r.attributes.is_empty()
            }
            ([_, s], [_, _]) => !test && !helper && *s == site.object,
            ([_, h, s], [t, f, _]) => {
                !test && !helper && *s == site.object && f.instance == t.instance && !self.is_test_method(*h, f.routine)
            }
            _ => false,
        }
    }

    /// Notes in `reached` each instance a codeunit global of instance `rc` holds, with one more link, and walks each
    /// instance a call made once. `false` when an instance is borrowed now.
    fn sale_tree_walk(
        &self,
        rc: &Rc<RefCell<Instance>>,
        walk: &Walk<'_>,
        reached: &mut Vec<Reached>,
        singles: &mut Vec<*const RefCell<Instance>>,
        ref_unmeasured: &mut bool,
    ) -> bool {
        let Ok(inst) = rc.try_borrow() else { return false };
        let slots = &self.engine.program.objects[inst.object as usize].globals;
        for (g, slot) in inst.globals.iter().zip(slots) {
            *ref_unmeasured |= !record_refs_as_measured(g);
            let Value::Codeunit(m) = g else { continue };
            if matches!(slot.ty, RtType::Interface(_)) {
                *ref_unmeasured |= !self.iface_slot_as_measured(walk, inst.object as usize, m);
            }
            // A SingleInstance codeunit variable stands for the session's one instance, whose globals are walked too; no
            // reference to it is counted.
            let object = m.borrow().object as usize;
            if self.engine.object_facts[object].single_instance {
                let Some(single) = self.singletons.get(&object) else {
                    continue;
                };
                if !singles.contains(&Rc::as_ptr(single)) {
                    singles.push(Rc::as_ptr(single));
                    if !self.sale_tree_walk(single, walk, reached, singles, ref_unmeasured) {
                        return false;
                    }
                }
                continue;
            }
            if let Some(r) = reached.iter_mut().find(|r| r.at == Rc::as_ptr(m)) {
                r.links += 1;
                continue;
            }
            let Ok(held) = m.try_borrow() else { return false };
            reached.push(Reached {
                at: Rc::as_ptr(m),
                object: held.object as usize,
                holders: Rc::strong_count(m),
                links: 1,
            });
            let called = held.initialized;
            drop(held);
            if called && !self.sale_tree_walk(m, walk, reached, singles, ref_unmeasured) {
                return false;
            }
        }
        true
    }

    /// How many globals outside the tree `reached` hold each of its instances, `[the owner, the test codeunit, a session holder]`, read from every live instance of the thread
    /// ([`al_builtins::instance_cycles::for_each_live`]), in the order of `reached`: the globals of `me`, the instance
    /// `ClearAll()` runs on, and of the instance of the test codeunit the running `[Test]` method runs on, each declared as
    /// the codeunit of the instance it holds. `None` when a global of any other instance outside the tree holds an
    /// instance of it, or a global outside it holds one in another slot, or an instance is borrowed now.
    fn sale_tree_outside(
        &self,
        reached: &[Reached],
        singles: &[*const RefCell<Instance>],
        me: &Rc<RefCell<Instance>>,
        iface: bool,
    ) -> Option<Vec<[usize; 4]>> {
        let objects = &self.engine.program.objects;
        let test = self.running_test();
        let (mut outside, mut known) = (vec![[0; 4]; reached.len()], true);
        // An instance of an earlier test of the codeunit that only references among such instances keep (the sale a test left
        // behind) is one BC's garbage collector has freed: no holder, but its references count in `Rc::strong_count`.
        let garbage = al_builtins::instance_cycles::garbage_now();
        al_builtins::instance_cycles::for_each_live(|h| {
            if !known || singles.contains(&Rc::as_ptr(h)) || reached.iter().any(|r| r.at == Rc::as_ptr(h)) {
                return;
            }
            let Ok(inst) = h.try_borrow() else {
                known = false;
                return;
            };
            if garbage.contains(&Rc::as_ptr(h)) {
                for v in &inst.globals {
                    let Value::Codeunit(m) = v else { continue };
                    if let Some(i) = reached.iter().position(|r| r.at == Rc::as_ptr(m)) {
                        outside[i][3] += 1;
                    }
                }
                return;
            }
            let (is_me, is_test) = (Rc::ptr_eq(h, me), test == Some(Rc::as_ptr(h)));
            for (v, slot) in inst.globals.iter().zip(&objects[inst.object as usize].globals) {
                let Value::Codeunit(m) = v else { continue };
                let Some(i) = reached.iter().position(|r| r.at == Rc::as_ptr(m)) else {
                    continue;
                };
                let declared = declared_as(&slot.ty, reached[i].object, iface);
                if is_me && declared {
                    outside[i][0] += 1;
                } else if is_test && declared {
                    outside[i][1] += 1;
                } else if i == 0
                    && matches!(slot.ty, RtType::Codeunit(c) if c as usize == reached[0].object)
                    && self.session_holder(inst.object as usize, reached[0].object)
                {
                    outside[i][2] += 1;
                } else {
                    known = false;
                }
            }
        });
        known.then_some(outside)
    }
}

/// What [`Session::sale_tree_walk`] reads besides the instances: the codeunit of the root and, in a tree of corpus PR 1805
/// ([`Session::iface_tree`]), the level of each codeunit of the tree ([`Session::tree_levels`]).
pub(super) struct Walk<'a> {
    pub(super) root: usize,
    pub(super) iface: Option<&'a std::collections::BTreeMap<usize, usize>>,
}

/// Whether a global or a local declared as `ty` counts as a holder of an instance of codeunit `object`: declared as that
/// codeunit, or as an Interface in a tree of corpus PR 1805 (`iface`; ClearSharedCodeunitTreeIfaceTestGlobal.al "CSI C
/// Tests" TI :218-276, ClearSharedCodeunitTreeIface.al ClearAllSameTest local IL :425).
fn declared_as(ty: &RtType, object: usize, iface: bool) -> bool {
    matches!(ty, RtType::Codeunit(c) if *c as usize == object) || iface && matches!(ty, RtType::Interface(_))
}

/// Whether the RecordRefs of global `g` are in a state corpus PR 1789 measures before the `ClearAll()`: none open, or the
/// first element of an array open on a table with one filter set, no row read, and held by that element alone. The
/// RecordRef array of a node closes in the reset (`reset_once` gives every global its declared value) and so does the
/// session's own (ClearSharedCodeunitTreeKinds.al:272-273 open 'Code: K*' before; :285-286, 302-307, 323-324 closed
/// after, in the reset node and inside the session; ClearSharedCodeunitSaleTree.al:676 a session the end-of-test
/// `ClearAll` does not reach keeps it open with its filter, :694 and :696 closed after its own). A closed element reads the
/// same everywhere (ClearSharedCodeunitSaleTree.al Tree_ClearAllAtEnd, a RecordRef array no node opened). Not measured, so
/// not as measured: a RecordRef that is no array element, an element past the first open, an open one with no filter or
/// more than one, or one that read a row, or a temporary one, or one another variable shares.
fn record_refs_as_measured(g: &Value) -> bool {
    match g {
        Value::Library(k, _) if *k == K::RecordRef => false,
        Value::Array(items) => items.borrow().iter().enumerate().all(|(i, e)| match e {
            Value::Library(k, l) if *k == K::RecordRef => match &*l.borrow() {
                al_builtins::value::LibraryValue::RecordRef(r) => {
                    i == 0
                        && Rc::strong_count(l) == 1
                        && Rc::strong_count(r) == 1
                        && r.try_borrow()
                            .is_ok_and(|r| r.filters.len() == 1 && !r.temporary && crate::state_stamp::no_row_io(&r))
                }
                _ => true,
            },
            _ => true,
        }),
        _ => true,
    }
}

/// Whether global `g` of a [`Session::view_node`] is of a kind "CSX View" declares (ClearSharedCodeunitSaleTreeIfaceView.al
/// :103-108): a JsonObject, a JsonArray, a Guid, a Boolean or an Enum, no Label.
fn view_kind(g: &al_ir::Slot) -> bool {
    !g.label
        && matches!(
            g.ty,
            RtType::Library(K::JsonObject | K::JsonArray) | RtType::Guid | RtType::Boolean | RtType::Enum(_)
        )
}

/// Whether global `g` of a node of a [`Session::sale_tree`] is of a kind the cells of corpus PR 1789 declare: an Integer,
/// Boolean, Decimal, Text, Code, Guid, Enum or Variant, a record (temporary or not), a Label (plain, Locked), a codeunit, a
/// List of Integer or of Text, a Dictionary of [Text, Text], [Text, Boolean], [Text, Integer], [Text, Decimal], [Text, Guid],
/// [Integer, Integer] or [Integer, Dictionary of [Text, Text]], a JsonObject, a JsonArray, or an array of one dimension of
/// RecordRef, none open ("CSB Sess" :237-262, "CSB Front" :40-52, "CSB TaskMgr" :135-141, "CSB Store" :95-99, "CSB View" :112-119,
/// ClearSharedCodeunitTreeKinds.al "CSB K Store").
fn sale_kind(g: &al_ir::Slot) -> bool {
    g.label
        || match &g.ty {
            RtType::List(e) => matches!(**e, RtType::Integer | RtType::Text(_)),
            RtType::Dictionary(k, v) => match (&**k, &**v) {
                (
                    RtType::Text(_),
                    RtType::Text(_) | RtType::Boolean | RtType::Integer | RtType::Decimal | RtType::Guid,
                ) => true,
                (RtType::Integer, RtType::Integer) => true,
                (RtType::Integer, RtType::Dictionary(k, v)) => {
                    matches!((&**k, &**v), (RtType::Text(_), RtType::Text(_)))
                }
                _ => false,
            },
            RtType::Library(k) => matches!(k, K::JsonObject | K::JsonArray),
            RtType::Array(dims, e) => dims.len() == 1 && record_ref(e),
            t => matches!(
                t,
                RtType::Integer
                    | RtType::Boolean
                    | RtType::Decimal
                    | RtType::Text(_)
                    | RtType::Code(_)
                    | RtType::Guid
                    | RtType::Enum(_)
                    | RtType::Variant
                    | RtType::Record(..)
                    | RtType::Codeunit(_)
            ),
        }
}
