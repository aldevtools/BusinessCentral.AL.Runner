//! The walk of `ClearAll()` over the codeunit instances that one global of the owner reaches (NP issue 9512). BC resets
//! each reached instance that is not SingleInstance in place, each once, and keeps every codeunit link, so another holder
//! of a reached instance sees the reset (merged corpus PR 1810, ClearSharedCodeunitSaleTreeIfaceView*.al; merged corpus
//! PR 1824, ClearSharedCodeunitWalkFacts.al and ClearSharedCodeunitWalkFactsNested.al; neither pinned yet). The reset
//! itself is `Session::reset_once`; the walk decides only whether it may run: by the call shape that reaches the
//! `ClearAll()` ([`Session::walk_site`]), by facts of the instances it reaches, not by their positions in a tree, and by
//! the kind of every holder of a reached instance ([`Session::walk_held`]). Entry point: `Session::clear_all_walk_in_place`, called by `Session::clear_all_in_place` where
//! main's cells serve no answer.

use super::*;
use al_builtins::library_kind::LibraryKind;

/// What the walk found for one global of the owner.
#[derive(Default)]
struct Walk {
    /// Every instance the walk resets, each once; the root first.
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

    /// Per reached instance, the references the walk does not account for (one count is the walk's own `reached` entry).
    fn outside(&self) -> Vec<usize> {
        (self.reached.iter())
            .map(|rc| {
                let own = (self.links.iter().find(|(p, _)| *p == Rc::as_ptr(rc))).map_or(0, |(_, n)| *n);
                Rc::strong_count(rc) - 1 - own
            })
            .collect()
    }

    /// The index in `reached` of instance `m`.
    fn index(&self, m: &Rc<RefCell<Instance>>) -> Option<usize> {
        self.reached.iter().position(|r| Rc::ptr_eq(r, m))
    }
}

/// Where `ClearAll()` runs, in a call shape a probe of the walk measures ([`Session::walk_site`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum WalkSite {
    /// In the running `[Test]` method itself: its locals are holders the walk reads.
    TestMethod,
    /// In a procedure of an owner other than the test codeunit that the `[Test]` method called: the method's Codeunit
    /// locals are read from [`TestLocals`].
    OwnerByTest,
    /// In a procedure a local procedure of the test codeunit runs, or in that local procedure: the locals of the frames
    /// below are not read, so a reference to a reached instance there is one the walk cannot name, and it does not serve.
    Helper,
}

/// The instances the Codeunit locals of the frame the running `[Test]` method runs in hold while a procedure it called
/// runs, noted at that call ([`Session::note_test_locals`]): `ClearAll()` cannot read the locals of a lower frame, and the
/// method's locals do not change while its call runs.
#[derive(Default)]
pub(crate) struct TestLocals {
    /// The `CallFrame::serial` of the call the method made.
    serial: u64,
    /// The address of the instance each Codeunit local holds (compared only, never read).
    held: Vec<*const RefCell<Instance>>,
}

/// A live instance outside the walk whose globals hold a reached instance, of a kind a probe measures as a holder
/// ([`Session::walk_holder`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Holder {
    /// A SingleInstance codeunit with no TableNo and no Subtype.
    Session,
    /// The test codeunit instance the running `[Test]` method runs on.
    Test,
    /// A codeunit with no TableNo, no Subtype, not SingleInstance ([`Owner::Plain`]).
    Plain,
}

impl Holder {
    /// Whether a global declared as `ty` of this holder is a measured holder of a reached instance, the root exactly when
    /// `root`. A Codeunit or Interface global of a SingleInstance codeunit holds a nested node
    /// (ClearSharedCodeunitWalkFactsNested.al C9_UnsharedRoot_NestedHeldBySingleInstance :277; the session of
    /// ClearSharedCodeunitSaleTreeIfaceView.al, "CSX Sess" :17-19; ClearSharedCodeunitWalkFacts.al
    /// Bridge_IfaceVar_ViewInSessionInterface :594) or the root (ClearSharedCodeunitOwnerSlotsCLX.al
    /// PlainCLX_SIGlobal_Written :630). One of the running test codeunit holds a node of the tree an owner other than the
    /// test clears (ClearSharedCodeunitWalkFacts.al C12_Owner_Plain :814 to _SingleInstanceNotSession :906). A plain
    /// codeunit holds the root in a Codeunit, a Variant or an Interface global (ClearSharedCodeunitOwnerSlotsCLX.al
    /// PlainCLX_OtherGlobal_Written :604, PlainCLX_VariantGlobal_Written :913, PlainCLX_IfaceGlobal_Written :978).
    /// Anything else is not measured: a Variant of a SingleInstance codeunit, a nested node in a plain codeunit or a
    /// Variant, any global of another test codeunit (WalkFactsNested.al header, "Not measured"), a List, a Dictionary or
    /// an array.
    fn names(self, ty: &RtType, root: bool) -> bool {
        match (self, ty) {
            (Holder::Session | Holder::Test, RtType::Codeunit(_) | RtType::Interface(_)) => true,
            (Holder::Plain, RtType::Codeunit(_) | RtType::Variant | RtType::Interface(_)) => root,
            _ => false,
        }
    }
}

impl Session {
    /// `ClearAll()` in `owner` (running at `site`) of its global `slot`, which holds `root` (a codeunit that is not
    /// SingleInstance, declared as a codeunit or an interface), where none of main's cells ([`Session::measured_cell`])
    /// gives the answer. When the call shape is one a probe measures ([`Session::walk_site`]), every fact the walk meets is
    /// measured, every reference to a reached instance sits in a holder a probe measures ([`Session::walk_held`]), and one
    /// of them sits outside the walk, the instances are reset in place, the links kept (assumption clear-all-walk) and
    /// the global is kept: returns true. Otherwise returns false and the caller keeps main's answer: main's fresh instance
    /// equals the reset when nothing outside holds a reached instance; an unmeasured fact keeps main's refusal or main's
    /// fresh instance.
    ///
    /// A global declared as an interface (`iface`) keeps its binding and its instance is reset in place even when nothing
    /// outside holds it (ClearSharedCodeunitWalkFacts.al Bridge_IfaceVar_ViewInSessionInterface :610, 'View[0|] is Yes';
    /// ClearSharedCodeunitSaleTreeIfaceViewIfaceVar.al Tree_SessionClearAll_OverDirtyTree :454): the binding is what AL
    /// code reads, so that reset is always observable.
    ///
    /// `walked`: the instances the walk reset for earlier globals of the same `ClearAll()`, each reset once.
    pub(super) fn clear_all_walk_in_place(
        &mut self,
        site: &ClearAllSite<'_>,
        slot: usize,
        root: &Rc<RefCell<Instance>>,
        iface: bool,
        walked: &mut Vec<*const RefCell<Instance>>,
    ) -> Result<bool, Signal> {
        // The owners of corpus PR 1824 (ClearSharedCodeunitWalkFacts.al C12_Owner_Plain :814, _Normal :837, _TableNo
        // :860, _Report :883, _SingleInstanceNotSession :906) and of corpus PR 1810 (a test codeunit,
        // ClearSharedCodeunitSaleTreeIfaceView.al Tree_ClearAllAtEnd :655, and the SingleInstance session,
        // Tree_SessionClearAll_OverDirtyTree :685) reset the same instances.
        let Some(kind) = self.owner_kind(site.object) else {
            return Ok(false);
        };
        let Some(at) = self.walk_site(kind, site) else {
            return Ok(false);
        };
        let mut walk = Walk::default();
        walk.link(root, 2);
        self.walk_reach(root, &mut walk);
        if walk.unmeasured || walk.reached.is_empty() {
            return Ok(false);
        }
        let Some(held) = self.walk_held(kind, at, slot, site, &walk) else {
            return Ok(false);
        };
        // A temporary table that holds rows or that a record outside shares, in an instance the walk reaches: no probe of
        // the walk measures one (main's cells measure it at the root).
        if !(iface || held) || self.temp_hold(&Value::Codeunit(root.clone())) != TempHold::Empty {
            return Ok(false);
        }
        drop(walk);
        assume(Assumption::ClearAllWalk);
        self.reset_once(root, walked)?;
        Ok(true)
    }

    /// The call shape of the `ClearAll()` at `site` in an owner of kind `kind`, when a probe measures it; `None` for any
    /// other. The frames from the running `[Test]` method up to the `ClearAll()` are one of:
    /// - the `[Test]` method itself, the owner the test codeunit (ClearSharedCodeunitWalkFactsNested.al C9_* :160-346,
    ///   ClearSharedCodeunitSaleTreeIfaceView.al Tree_ClearAllAtEnd :655);
    /// - a local procedure of the test codeunit on the test's instance with no parameter, called by the method
    ///   (ClearSharedCodeunitTreeIface.al ClearViaHelper :368, ClearAllInHelper :449);
    /// - a procedure of an owner other than the test codeunit, called by the method (ClearSharedCodeunitWalkFacts.al
    ///   C12_Owner_* :814-906; the session's ClearInside, Bridge_Base_ViewOnlyInSession :514);
    /// - for a SingleInstance owner, a procedure of it called by a local procedure of the test codeunit on the test's
    ///   instance with no parameter, called by the method (ClearSharedCodeunitTreeIface.al Setup :363 running
    ///   Sess.Construct()).
    ///
    /// Each frame above the method is a procedure called directly: no trigger (so no OnRun started by `Codeunit.Run`,
    /// which ClearSharedCodeunitWalkFacts.al lists as not measured), no event, no interface call, no attribute (so no
    /// TryFunction). The owner's procedure has no parameter, or one `var` codeunit parameter (the session's
    /// ConstructObserved(var Observer), ClearSharedCodeunitSaleTreeIfaceView.al Tree_SessionClearAll_OverDirtyTree :679).
    fn walk_site(&self, kind: Owner, site: &ClearAllSite<'_>) -> Option<WalkSite> {
        let base = self.test_frame_base();
        let top = self.call_stack.len().checked_sub(1)?;
        if top < base || !self.is_test_method_frame(base) {
            return None;
        }
        let test = self.call_stack[base].instance;
        let on_test = |i: usize| std::ptr::eq(self.call_stack[i].instance, test);
        let owner_called =
            |i: usize| !on_test(i) && std::ptr::eq(self.call_stack[i].instance, Rc::as_ptr(site.instance));
        match (top - base, kind) {
            (0, Owner::Test) => Some(WalkSite::TestMethod),
            (1, Owner::Test) if on_test(top) && self.walk_called(top, false) => Some(WalkSite::Helper),
            (1, Owner::Plain | Owner::Normal | Owner::TableNo | Owner::Report | Owner::SingleInstance)
                if owner_called(top) && self.walk_called(top, true) =>
            {
                Some(WalkSite::OwnerByTest)
            }
            (2, Owner::SingleInstance)
                if on_test(base + 1)
                    && self.walk_called(base + 1, false)
                    && owner_called(top)
                    && self.walk_called(top, true) =>
            {
                Some(WalkSite::Helper)
            }
            _ => None,
        }
    }

    /// Whether frame `i` runs a procedure called directly ([`Session::walk_site`]): not a trigger, not an event, not through
    /// an interface, with no attribute, and with no parameter or, when `observer`, one `var` codeunit parameter.
    fn walk_called(&self, i: usize, observer: bool) -> bool {
        let Some((_, _, r)) = self.frame_routine(i) else {
            return false;
        };
        let params = r.params == 0
            || observer
                && r.params == 1
                && r.by_var.first() == Some(&true)
                && matches!(r.locals.first().map(|l| &l.ty), Some(RtType::Codeunit(_)));
        !r.is_trigger && r.attributes.is_empty() && !self.iface_frames.contains(&i) && params
    }

    /// Whether a reference outside the walk holds an instance it reached (`Some(true)`), none does (`Some(false)`), or
    /// a reference to one sits where no probe measures a holder (`None`). A reference that an instance only a reference
    /// cycle keeps holds is not counted: no AL code reads it. The measured holders: another Codeunit or Interface global of a test or
    /// SingleInstance owner, with its copy (ClearSharedCodeunitWalkFacts.al C4_ViewIsRoot_SessionHoldsIt :694; the
    /// session's own ClearAll, Tree_SessionClearAll_OverDirtyTree :685); a global of a live instance [`Holder::names`];
    /// when `ClearAll()` runs in the `[Test]` method, a Codeunit or Interface local of it
    /// (ClearSharedCodeunitWalkFactsNested.al C9_UnsharedRoot_NestedHeldByLocal :160, _NestedHeldByInterface :299, the
    /// root: C9_SharedRoot_NestedHeldByLocal :206), or, of the root, a Variant local or an element of a local array of
    /// codeunits (ClearSharedCodeunitOwnerSlotsCLX.al TGCLX_VariantLocal_Written :7382, TGCLX_ArrayElement_Written :6795);
    /// and when it runs in a procedure without parameters of a SingleInstance owner the method called, a Codeunit local of
    /// the method on the root ([`TestLocals`]). An instance borrowed now (its globals cannot be read) answers `None`.
    fn walk_held(&self, kind: Owner, at: WalkSite, slot: usize, site: &ClearAllSite<'_>, walk: &Walk) -> Option<bool> {
        let mut outside = walk.outside();
        if outside.iter().all(|n| *n == 0) {
            return Some(false);
        }
        let objects = &self.engine.program.objects;
        let mut named = vec![0; outside.len()];
        let mut name = |m: &Value, holds: &dyn Fn(bool) -> bool, n: usize| {
            if let Value::Codeunit(m) = m {
                if let Some(k) = walk.index(m).filter(|k| holds(*k == 0)) {
                    named[k] += n;
                }
            }
        };
        let owner_globals = matches!(kind, Owner::Test | Owner::SingleInstance);
        for (j, (v, g)) in site.globals.iter().zip(&objects[site.object].globals).enumerate() {
            let typed = matches!(g.ty, RtType::Codeunit(_) | RtType::Interface(_));
            name(v, &|_| j != slot && owner_globals && typed, 2);
        }
        let base = self.test_frame_base();
        let test = self.call_stack[base].instance;
        let mut known = true;
        // A reference an instance only a reference cycle keeps holds is one no AL code reads: one of a tree an earlier
        // test of the codeunit built and replaced (ClearSharedCodeunitSaleTreeIfaceView.al Tree_SessionClearAll_OverDirtyTree
        // :685, Tree_SecondSetup_SharedAgain :705 and Tree_ClearAllSameTest :732: each Setup() replaces the session's Sale,
        // and the one before keeps holding Front and Setup through its own cycle). It is taken off the outside count, so a
        // node only such a cycle holds besides the walk keeps main's answer.
        let mut cycle = vec![0; outside.len()];
        let cycle_held = |m: &Rc<RefCell<Instance>>| {
            if let Some(k) = walk.index(m) {
                cycle[k] += 1;
            }
        };
        al_builtins::instance_cycles::for_each_by_reach(
            |h| {
                if !known || Rc::ptr_eq(h, site.instance) || walk.index(h).is_some() {
                    return;
                }
                let Ok(inst) = h.try_borrow() else {
                    known = false;
                    return;
                };
                let object = inst.object as usize;
                let Some(holder) = self.walk_holder(object, std::ptr::eq(Rc::as_ptr(h), test)) else {
                    return;
                };
                for (v, g) in inst.globals.iter().zip(&objects[object].globals) {
                    name(v, &|root| holder.names(&g.ty, root), 1);
                }
            },
            cycle_held,
        );
        if !known {
            return None;
        }
        // A Codeunit local of the `[Test]` method holds the root of the SingleInstance session whose procedure without
        // parameters, called by the method, runs `ClearAll()` (ClearSharedCodeunitWalkFacts.al C8_TestLocalHoldsSessionView
        // :789, Sess.ClearInside()). With a parameter, the procedure could reassign a local of the method.
        let locals = &self.walk_test_locals;
        let mut held_root = 0;
        if (at, kind) == (WalkSite::OwnerByTest, Owner::SingleInstance)
            && self.call_stack.get(base + 1).map(|c| c.serial) == Some(locals.serial)
            && self.frame_routine(base + 1).is_some_and(|(_, _, r)| r.params == 0)
        {
            held_root = locals
                .held
                .iter()
                .filter(|p| **p == Rc::as_ptr(&walk.reached[0]))
                .count();
        }
        if at == WalkSite::TestMethod {
            let slots = &objects[site.object].routines[site.routine].locals;
            for (v, s) in site.locals.iter().zip(slots) {
                match (&s.ty, v) {
                    (RtType::Codeunit(_) | RtType::Interface(_), v) => name(v, &|_| true, 1),
                    (RtType::Variant, v) => name(v, &|root| root, 1),
                    (RtType::Array(_, e), Value::Array(items)) if matches!(**e, RtType::Codeunit(_)) => {
                        for e in items.borrow().iter() {
                            name(e, &|root| root, 1);
                        }
                    }
                    _ => {}
                }
            }
        }
        named[0] += held_root;
        for (n, c) in outside.iter_mut().zip(&cycle) {
            *n = n.saturating_sub(*c);
        }
        (named == outside).then(|| outside.iter().any(|n| *n > 0))
    }

    /// The kind of holder ([`Holder`]) of a live instance of `object` outside the walk, `test` when it is the instance the
    /// running `[Test]` method runs on; `None` for a kind no probe measures as a holder (another test codeunit, a codeunit
    /// with a TableNo or a Subtype, a page, a table).
    fn walk_holder(&self, object: usize, test: bool) -> Option<Holder> {
        match self.owner_kind(object)? {
            Owner::Test if test => Some(Holder::Test),
            Owner::SingleInstance => Some(Holder::Session),
            Owner::Plain => Some(Holder::Plain),
            _ => None,
        }
    }

    /// Notes the Codeunit locals of frame `f` before a procedure it calls runs, when `f` is the frame the test codeunit runs
    /// in ([`TestLocals`]; `Session::finish_call`). The walk reads them only when that frame runs a `[Test]` method.
    pub(crate) fn note_test_locals(&mut self, f: &crate::Frame) {
        let slots = &self.engine.program.objects[f.object].routines[f.routine].locals;
        let t = &mut self.walk_test_locals;
        // The callee's frame takes the next serial (`calls_made` counts up as it is made).
        t.serial = self.calls_made + 1;
        t.held.clear();
        for (v, s) in f.locals.iter().zip(slots) {
            if let (RtType::Codeunit(_), Value::Codeunit(rc)) = (&s.ty, v) {
                t.held.push(Rc::as_ptr(rc));
            }
        }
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
        // The deepest measured node sits four levels below the root (ClearSharedCodeunitTreeIface.al header: Store (level 0) ->
        // Front -> Mid -> Low -> "CSI V4" at level 4); ClearSharedCodeunitSaleTree.al lists a deeper tree as not measured.
        if walk.path.len() > 4 {
            walk.unmeasured = true;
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
            // The tree cells hold a RecordRef only as an element of an array global ([`walk_ref`]); a RecordRef, FieldRef
            // or KeyRef global of its own is in no cell. Any other library value (a TextBuilder) only the instance holds.
            walk.unmeasured |= match (g, &slot.ty) {
                (Value::Array(items), _) => !items.borrow().iter().enumerate().all(|(i, e)| walk_ref(i, e)),
                (_, RtType::Library(LibraryKind::RecordRef | LibraryKind::FieldRef | LibraryKind::KeyRef)) => true,
                (Value::Library(_, l), _) => Rc::strong_count(l) != 1,
                _ => false,
            };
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
                // ClearSharedCodeunitWalkFacts.al Bridge_IfaceVar_ViewInSessionInterface :594). One on a SingleInstance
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

/// Whether element `i` (0 is `[1]`) of an array global of a reached instance is in a state the tree cells measure:
/// "CSB K Node" of ClearSharedCodeunitTreeKinds.al (corpus PR 1789, merged, not pinned) :38 and :63-65 (header :7,
/// "array[3] of RecordRef (one open)") and "CSX Unit" of ClearSharedCodeunitSaleTreeIfaceView*.al (corpus PR 1810) hold
/// every element not open, except the first, open on a table that is not temporary, with exactly one field filter (`'K*'`) and no
/// row read or written (ClearSharedCodeunitSaleTree.al lists a RecordRef with a loaded row as not measured), and only
/// that element holds its record (`X := RR` shares the buffer, `recordref_variant::own_copy`). An element that is no
/// library value is not a reference to a record.
fn walk_ref(i: usize, e: &Value) -> bool {
    let Value::Library(_, l) = e else {
        return true;
    };
    if Rc::strong_count(l) != 1 {
        return false;
    }
    match &*l.borrow() {
        l if al_builtins::recordref_closed::not_open(l) => true,
        LibraryValue::RecordRef(r) => {
            i == 0
                && Rc::strong_count(r) == 1
                && r.try_borrow()
                    .is_ok_and(|r| !r.temporary && r.filters.len() == 1 && crate::state_stamp::no_row_io(&r))
        }
        _ => false,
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
