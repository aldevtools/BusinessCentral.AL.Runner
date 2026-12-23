//! The store cell of `ClearAll()` over a codeunit instance that holds itself, or that codeunits nested in it hold back
//! ([`super::Store::SelfTree`], assumption clear-all-self-holding-tree, open corpus PR 1672,
//! tests/al-language/codeunits/clear-instance/ClearSharedCodeunitSelfHold.al and ClearSharedCodeunitSelfHoldNested.al):
//! the shape of a sale codeunit whose `Init` stores the caller's variable in a global of its own type, shared with a
//! SingleInstance session codeunit. BC resets every instance of the tree in place, each once, and replaces no codeunit
//! reference: the self link, the back links and every holder stay on the same instances (`Session::reset_once` does
//! this). Which codeunits form the tree is [`Session::self_tree`]'s, which holders the probe measures
//! [`Session::self_tree_as_measured`]'s; the (owner, holding) cell is [`super::measured`]'s.
//! A plain holder of the store that the owner also holds is reset in place with it ([`Session::self_tree_holder`]).
//! Entry points: `Session::self_tree` (from `Session::store_kind_in`), `Session::self_tree_as_measured` and
//! `Session::self_tree_runs` (from `Session::measured_cell`), `Session::self_tree_holder` (from
//! `Session::clear_all_in_place`).

use super::*;

/// The deepest level a codeunit global of the tree sits at, the store counted again where a back link reaches it: "CSH
/// Deep L3" holds the store at level 4 (ClearSharedCodeunitSelfHoldNested.al:713-717, DeepSess_ClearAll :874) and "CSH
/// Chain C4" sits at level 4 (:1073, ChainSess_ClearAll :1146).
const MAX_DEPTH: u8 = 4;

/// What [`Session::self_tree_as_measured`] reads of one instance of the tree.
struct Reached {
    at: *const RefCell<Instance>,
    object: u32,
    /// `Rc::strong_count` when the walk first met it.
    holders: usize,
    /// The codeunit globals of instances of the tree that hold it.
    links: usize,
    /// Every Integer global reads 0, the declared value of an AL Integer, and no codeunit global holds an instance a call
    /// made. A global of any other kind counts as written: no cell measures one unwritten.
    unwritten: bool,
}

impl Session {
    /// Whether codeunit `store` is the store of a tree corpus PR 1672 measures and no other store shape names: a codeunit
    /// that is not SingleInstance, has no TableNo and lists no interface, whose every global is an Integer or a codeunit,
    /// each codeunit global [`MAX_DEPTH`] levels deep at most and one of: the store itself (the self link "Myself",
    /// ClearSharedCodeunitSelfHold.al:36-38; the back links of "CSH Line" :77, "CSH Deep L1" to "L3" and "CSH Deep Pay",
    /// ClearSharedCodeunitSelfHoldNested.al:635-748), a codeunit of the same kind met nowhere else in the tree ("CSH Deep
    /// Front" :772-775, the chain "CSH Chain C1" to "C4" :1014-1076), or, one level below the store, a SingleInstance
    /// codeunit with no TableNo whose globals are Integers ("CSH Deep Setup" :788-793). No interface: no Interface, List
    /// or Dictionary of Interface can hold an instance of the tree, a holder no cell measures.
    pub(super) fn self_tree(&self, store: usize) -> bool {
        self.self_tree_node(store) && self.self_tree_level(store, store, 0, &mut vec![store])
    }

    /// Whether codeunit `object` may be a node of a [`Session::self_tree`]: not SingleInstance, no TableNo, no interface.
    fn self_tree_node(&self, object: usize) -> bool {
        self.plain_codeunit(object)
            && self.engine.program.objects[object].rec_slot.is_none()
            && self.implements_no_interface(object)
    }

    /// Whether every global of codeunit `object`, `depth` levels below `store`, is one [`Session::self_tree`] admits;
    /// `seen` holds the codeunits already met.
    fn self_tree_level(&self, store: usize, object: usize, depth: u8, seen: &mut Vec<usize>) -> bool {
        let objects = &self.engine.program.objects;
        objects[object].globals.iter().all(|g| {
            !g.label
                && match g.ty {
                    RtType::Integer => true,
                    RtType::Codeunit(c) => {
                        let (c, d) = (c as usize, depth + 1);
                        d <= MAX_DEPTH
                            && (c == store
                                || d == 1 && self.self_tree_setup(c)
                                || self.self_tree_node(c) && !seen.contains(&c) && {
                                    seen.push(c);
                                    self.self_tree_level(store, c, d, seen)
                                })
                    }
                    _ => false,
                }
        })
    }

    /// Whether codeunit `object` is SingleInstance, has no TableNo and declares only Integers ("CSH Deep Setup",
    /// ClearSharedCodeunitSelfHoldNested.al:788-793): it keeps its state (DeepSess_ClearAll :874, 'setup' 6).
    fn self_tree_setup(&self, object: usize) -> bool {
        self.leaf_codeunit(object, true, &|g| !g.label && matches!(g.ty, RtType::Integer))
    }

    /// Whether every reference to store instance `rc` of a [`Session::self_tree`], and to each instance of the tree below it,
    /// sits where corpus PR 1672 measures one, `ClearAll()` running in `site` of an owner of kind `owner`. A reference to
    /// `rc` is a codeunit global of the tree (the self link, a back link), the owner's global, the copy of the globals
    /// `ClearAll` takes, the frame of the store's own routine when the `ClearAll` runs on `rc`, or a global
    /// [`Session::self_tree_outside`] finds, in the pairs [`self_tree_pair`] names. A reference to another instance of the
    /// tree is a codeunit global of the tree, or a local of the `[Test]` method that runs the `ClearAll`, declared as that
    /// instance's codeunit, of a codeunit other than the store, one at most (a test local on "CSH Line",
    /// ClearSharedCodeunitSelfHoldNested.al LineSess_LineHandle_ClearAll :204, on "CSH Deep L3", DeepSess_L3Handle_ClearAll
    /// :896). Another instance of the store's codeunit is held only by codeunit globals of the tree, any number of them,
    /// and is unwritten ([`Reached::unwritten`]): the instance a read through an unassigned link made (SelfSess_NoInit_ClearAll ClearSharedCodeunitSelfHold.al:259,
    /// LineSess_NoInit_ClearAll ClearSharedCodeunitSelfHoldNested.al:232, each at 0 before the `ClearAll`). Any reference
    /// found nowhere else (a local, a parameter, a Variant, an array element, a temporary) is one no cell measures.
    pub(super) fn self_tree_as_measured(
        &self,
        owner: Owner,
        rc: &Rc<RefCell<Instance>>,
        site: &ClearAllSite<'_>,
    ) -> bool {
        let mut reached = vec![Reached {
            at: Rc::as_ptr(rc),
            object: rc.borrow().object,
            holders: Rc::strong_count(rc),
            links: 0,
            unwritten: false,
        }];
        self.self_tree_walk(rc, &mut reached);
        let Some((mine, mut outside)) = self.self_tree_outside(&reached, site.instance) else {
            return false;
        };
        let running = Rc::ptr_eq(rc, site.instance);
        let held_by = |r: &Reached, g: &Value| matches!(g, Value::Codeunit(m) if Rc::as_ptr(m) == r.at);
        let root = &reached[0];
        let copy = site.globals.iter().filter(|g| held_by(root, g)).count();
        if root.holders != root.links + mine + outside.len() + copy + usize::from(running)
            || mine != usize::from(!running)
            || !self_tree_pair(owner, running, &mut outside)
        {
            return false;
        }
        let objects = &self.engine.program.objects;
        let test = self.is_test_method(site.object, site.routine);
        let slots = &objects[site.object].routines[site.routine].locals;
        let mut nested = 0;
        for r in &reached[1..] {
            let locals = (site.locals.iter().zip(slots))
                .filter(|(v, slot)| test && matches!(slot.ty, RtType::Codeunit(c) if c == r.object) && held_by(r, v))
                .count();
            let other_store = r.object == root.object;
            if r.holders != r.links + locals || other_store && (locals > 0 || !r.unwritten) {
                return false;
            }
            nested += locals;
        }
        nested <= 1
    }

    /// The global slots outside the tree `reached` that hold one of its instances, read from every live instance of the
    /// thread ([`al_builtins::instance_cycles::for_each_live`]): how many globals of `me`, the instance `ClearAll()` runs
    /// on, hold the store instance `reached[0]`, and the kind ([`Session::self_tree_holder_kind`]) of each other codeunit
    /// whose global holds it. Each slot is declared as the store's codeunit. `None` when a global outside the tree holds
    /// an instance of the tree in any other slot or object, or holds an instance below the store, or an instance is
    /// borrowed now (its globals cannot be read).
    fn self_tree_outside(&self, reached: &[Reached], me: &Rc<RefCell<Instance>>) -> Option<(usize, Vec<Owner>)> {
        let objects = &self.engine.program.objects;
        let store = reached[0].object;
        let (mut mine, mut kinds, mut known) = (0, Vec::new(), true);
        let test = self.running_test();
        al_builtins::instance_cycles::for_each_live(|h| {
            if !known || reached.iter().any(|r| r.at == Rc::as_ptr(h)) {
                return;
            }
            let Ok(inst) = h.try_borrow() else {
                known = false;
                return;
            };
            let object = inst.object as usize;
            for (v, slot) in inst.globals.iter().zip(&objects[object].globals) {
                let Value::Codeunit(m) = v else { continue };
                match reached.iter().position(|r| r.at == Rc::as_ptr(m)) {
                    None => {}
                    Some(0) if matches!(slot.ty, RtType::Codeunit(c) if c == store) => {
                        if Rc::ptr_eq(h, me) {
                            mine += 1;
                        } else if let Some(kind) =
                            self.self_tree_holder_kind(object, store as usize, test == Some(Rc::as_ptr(h)))
                        {
                            kinds.push(kind);
                        } else {
                            known = false;
                        }
                    }
                    Some(_) => known = false,
                }
            }
        });
        known.then_some((mine, kinds))
    }

    /// The kind of codeunit `object` whose global, declared as codeunit `store`, holds a store instance in a cell corpus PR
    /// 1672 measures: the test codeunit, its instance the one the running `[Test]` method runs on (`running_test`;
    /// [`Owner::Test`], "CSH Self Tests" ClearSharedCodeunitSelfHold.al:139-146, SelfSess_HolderClearAll :405), or a
    /// codeunit with no TableNo, no Subtype and no interface that declares exactly one global, of the store's codeunit,
    /// SingleInstance ([`Owner::SingleInstance`], "CSH Self Sess A" :74-79) or not ([`Owner::Plain`], "CSH Self Holder"
    /// :118-121). `None` for any other.
    fn self_tree_holder_kind(&self, object: usize, store: usize, running_test: bool) -> Option<Owner> {
        let kind = self.owner_kind(object)?;
        let one_store = matches!(self.engine.program.objects[object].globals.as_slice(),
            [g] if !g.label && matches!(g.ty, RtType::Codeunit(c) if c as usize == store))
            && self.implements_no_interface(object);
        match kind {
            Owner::Test if running_test => Some(kind),
            Owner::SingleInstance | Owner::Plain if one_store => Some(kind),
            _ => None,
        }
    }

    /// The instance the lowest `[Test]` method on the call stack runs on: the test codeunit that runs the test.
    fn running_test(&self) -> Option<*const RefCell<Instance>> {
        self.running_test_method().map(|(_, f)| f.instance)
    }

    /// The object and the frame of the lowest `[Test]` method on the call stack.
    pub(crate) fn running_test_method(&self) -> Option<(usize, &crate::CallFrame)> {
        (self.frames.iter().zip(&self.call_stack))
            .find(|(o, f)| self.is_test_method(**o, f.routine))
            .map(|(o, f)| (*o, f))
    }

    /// Notes in `reached` each instance that is not SingleInstance a codeunit global of instance `rc` holds, with one more
    /// link, and walks each instance a call made once.
    fn self_tree_walk(&self, rc: &Rc<RefCell<Instance>>, reached: &mut Vec<Reached>) {
        let inst = rc.borrow();
        for g in &inst.globals {
            let Value::Codeunit(m) = g else { continue };
            if !self.plain_codeunit(m.borrow().object as usize) {
                continue;
            }
            if let Some(r) = reached.iter_mut().find(|r| r.at == Rc::as_ptr(m)) {
                r.links += 1;
                continue;
            }
            let held = m.borrow();
            reached.push(Reached {
                at: Rc::as_ptr(m),
                object: held.object,
                holders: Rc::strong_count(m),
                links: 1,
                unwritten: held.globals.iter().all(|v| match v {
                    Value::Integer(n) => *n == 0,
                    Value::Codeunit(c) => !c.borrow().initialized,
                    _ => false,
                }),
            });
            if held.initialized {
                drop(held);
                self.self_tree_walk(m, reached);
            }
        }
    }

    /// Whether `rc`, the instance of a global of `owner` that nothing else holds, is a plain holder of a store instance that
    /// `ClearAll()` there resets in place as [`super::Store::SelfTree`]: BC resets the holder in place too, and it keeps its
    /// link to the store (SelfHolderGlobal_ClearAll, ClearSharedCodeunitSelfHold.al:488, 'S.SetValue(5) hg' v=5). Measured
    /// for a test codeunit owner, a holder that is not SingleInstance, has no TableNo, lists no interface and declares one
    /// global, of the store's codeunit ("CSH Self Holder" :118-121), a call made it, and that global holds the instance of
    /// another global of the owner declared as the store's codeunit. Any other holder keeps main's fresh instance.
    pub(super) fn self_tree_holder(&self, owner: usize, rc: &Rc<RefCell<Instance>>, globals: &[Value]) -> bool {
        let objects = &self.engine.program.objects;
        let object = rc.borrow().object as usize;
        let [g] = objects[object].globals.as_slice() else {
            return false;
        };
        let RtType::Codeunit(c) = g.ty else { return false };
        if self.self_tree_holder_kind(object, c as usize, false) != Some(Owner::Plain)
            || self.owner_kind(owner) != Some(Owner::Test)
            || self.store_kind_in(owner, c as usize) != Some(Store::SelfTree)
        {
            return false;
        }
        let inst = rc.borrow();
        let Some(Value::Codeunit(held)) = inst.globals.first() else {
            return false;
        };
        inst.initialized
            && (globals.iter().zip(&objects[owner].globals)).any(|(v, slot)| {
                matches!(slot.ty, RtType::Codeunit(s) if s == c)
                    && matches!(v, Value::Codeunit(o) if Rc::ptr_eq(o, held))
            })
    }

    /// Whether a routine of a codeunit of store instance `v` runs, other than the store's own routine on the top frame
    /// when `running`: the `ClearAll` inside the store (SelfSess_StoreClearAllSelf, ClearSharedCodeunitSelfHold.al:432).
    pub(super) fn self_tree_runs(&self, v: &Value, running: bool) -> bool {
        let below = self.frames.len() - usize::from(running && !self.frames.is_empty());
        self.store_runs_in(v, &self.frames[..below], &mut Vec::new())
    }
}

/// Whether the holders `outside` the tree of a store instance, found by [`Session::self_tree_outside`], form a pair
/// corpus PR 1672 measures with an owner of kind `owner`, `running` when the `ClearAll` runs on the store instance:
/// a test owner with none (SelfOnly_ClearAll ClearSharedCodeunitSelfHold.al:177), a SingleInstance holder (SelfSess_ClearAll
/// :202) or a plain one (SelfHolderLocal_ClearAll :459, SelfHolderGlobal_ClearAll :488); a SingleInstance owner with the
/// test codeunit (SelfSess_HolderClearAll :405) or another SingleInstance codeunit (SIOwner_Sess_ClearAll :740); a Subtype
/// Normal owner with none (PlainOwner_NoHolder_ClearAll :718) or a SingleInstance holder (PlainOwner_Sess_ClearAll :687);
/// the store itself, running, with the test codeunit and a SingleInstance codeunit (SelfSess_StoreClearAllSelf :432).
fn self_tree_pair(owner: Owner, running: bool, outside: &mut [Owner]) -> bool {
    use Owner::{Normal, Plain, SingleInstance, Test};
    outside.sort_by_key(|k| *k as u8);
    match (owner, running, &*outside) {
        (Plain, true, [a, b]) => (*a, *b) == (SingleInstance, Test),
        (Test, false, [] | [SingleInstance | Plain]) | (Normal, false, [] | [SingleInstance]) => true,
        (SingleInstance, false, [SingleInstance | Test]) => true,
        _ => false,
    }
}
