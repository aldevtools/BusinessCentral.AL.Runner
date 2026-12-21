//! The cell of `ClearAll()` over a store with a TableNo that nothing else holds and whose temporary records hold rows
//! ([`super::Holding::Written`]; assumption clear-all-tableno-temp-store: corpus PR 2018, merged, pin pending, and corpus
//! PR 2345, open, tests/al-language/codeunits/clear-instance/ClearAllTableNoStoreKinds.al). The probes' model of
//! Microsoft's "Gen. Jnl.-Post Line" held by "Sales-Post" and "Purch.-Post". BC resets the instance in place: the rows of
//! its temporary records stay, every global goes back to its declared value (a Label keeps its text, a SingleInstance
//! codeunit it holds is kept as it is, a Dialog is closed).
//! [`Session::tableno_temp_store`] is the one place that says which stores and owners the cells measure.
//!
//! Entry point: `Session::tableno_temp_store` (from `Session::clear_all_in_place`).

use super::*;
use al_builtins::describe::Describe;
use al_builtins::library_kind::LibraryKind;

impl Session {
    /// Whether `ClearAll()` at `site`, in `owner`, resets global `v` (instance `rc`), which nothing else holds and whose
    /// temporary records hold rows, in place. The caller checked: not shared, rows held. Two cells:
    /// - the owner holds the store: a codeunit with a TableNo ("CTO TN Reg Owner", "CGK ... TableNo Owner") or with none
    ///   ("CTO Plain Reg Owner", "CGK ... Plain Owner"), not SingleInstance, no Subtype ([`Session::owner_kind`]); `rc` is
    ///   a store of [`Session::tableno_store`], bound by nothing, none of its routines runs (ClearAllTempStoreTableNoStore.al
    ///   "CTO TN Store", ClearAllTableNoStoreKinds.al "CGK Scalar Store");
    /// - `ClearAll()` runs in the store itself (ClearAllTableNoStoreKinds.al `<Kind>_TableNoOwner_ClearAllInStore`): the
    ///   instance it runs on, held by one variable, is a store of [`Session::tableno_store`] and `rc` is a codeunit that store holds, bound or not
    ///   (the globals of the instance are copied for the call: one holder more).
    pub(super) fn tableno_temp_store(
        &self,
        site: &ClearAllSite<'_>,
        owner: usize,
        v: &Value,
        rc: &Rc<RefCell<Instance>>,
    ) -> bool {
        self.tableno_held_store(site, owner, v, rc) || self.tableno_in_store(site, owner)
    }

    /// The first cell of [`Session::tableno_temp_store`]: the owner holds the store `rc` as global `v`.
    fn tableno_held_store(&self, site: &ClearAllSite<'_>, owner: usize, v: &Value, rc: &Rc<RefCell<Instance>>) -> bool {
        matches!(self.owner_kind(owner), Some(Owner::TableNo | Owner::Plain))
            && !self.holds_bound_codeunit(v)
            && !self.store_runs(v)
            && self.tableno_store(site, rc, 0).is_ok()
    }

    /// Why the owner's store `rc` (global `v`) is no cell of [`Session::tableno_held_store`], when the store itself is the reason:
    /// the first global or nested codeunit of it no cell measures, for the refusal to name (a diagnostic only, ADR-009).
    pub(super) fn tableno_why(
        &self,
        site: &ClearAllSite<'_>,
        owner: usize,
        v: &Value,
        rc: &Rc<RefCell<Instance>>,
    ) -> Option<String> {
        if !matches!(self.owner_kind(owner), Some(Owner::TableNo | Owner::Plain))
            || self.holds_bound_codeunit(v)
            || self.store_runs(v)
            // a store without a TableNo is no shape of this cell: `unmeasured_why` names it
            || self.engine.program.objects[rc.borrow().object as usize].rec_slot.is_none()
        {
            return None;
        }
        self.tableno_store(site, rc, 0).err()
    }

    /// Whether `ClearAll()` at `site` runs in the store itself (the second cell of [`Session::tableno_temp_store`]); a
    /// codeunit the store holds and BindSubscription binds is reset in place and stays bound (`Man_TableNoOwner_ClearAllInStore`).
    pub(crate) fn tableno_in_store(&self, site: &ClearAllSite<'_>, owner: usize) -> bool {
        // Two holders: the owner's variable and the running call. A test alias or a second variable makes three and
        // refuses; this counts holders, it is no depth gate.
        self.owner_kind(owner) == Some(Owner::TableNo)
            && site.object == owner
            && Rc::strong_count(site.instance) == 2
            && self.tableno_store(site, site.instance, 1).is_ok()
    }

    /// How many holders of global instance `rc` of the store, besides its own global and the copy `ClearAll()` takes, are
    /// variables inside the store itself, when `ClearAll()` runs in a store of the second cell of
    /// [`Session::tableno_temp_store`] (ClearAllTableNoStoreDiamond.al `Diamond_M4_TableNoOwner_ClearAllInStore`: the store's
    /// global "CGD X" adopted by a codeunit it holds): those are no holder outside, so the instance is not shared. 0 otherwise.
    pub(super) fn in_store_extra_holders(
        &self,
        site: &ClearAllSite<'_>,
        owner: usize,
        rc: &Rc<RefCell<Instance>>,
    ) -> usize {
        if Rc::strong_count(rc) > 2 && self.tableno_in_store(site, owner) {
            holders_inside(site.instance, rc).0.saturating_sub(1)
        } else {
            0
        }
    }

    /// Whether global `slot` of `owner`, which holds instance `rc`, is the alias cell of ClearAllTableNoStoreKinds.al
    /// `Man_OwnerAlias_*` (:3052, :3078, :3104-3148, :3174-3229, :3244; 27.5, 28.5, 29.0): a Manual subscriber the owner bound
    /// through its own variable (`BindSubscription(Alias)`), which another global of the owner, a store [`Session::tableno_held_store`]
    /// serves, holds too. `ClearAll()` resets the one instance, it stays bound in both variables, its temporary rows stay.
    pub(super) fn tableno_owner_alias(
        &self,
        site: &ClearAllSite<'_>,
        owner: usize,
        slot: usize,
        rc: &Rc<RefCell<Instance>>,
    ) -> bool {
        // The owner's variable, its ClearAll copy and the store's global hold it.
        let object = rc.borrow().object as usize;
        Rc::strong_count(rc) == 3
            && owner_aliases(site, rc, 0) == 1
            && self.engine.object_facts[object].manual_subscriber
            && self.is_bound(rc)
            && (site.globals.iter().enumerate()).any(|(j, g)| {
                j != slot
                    && matches!(g, Value::Codeunit(st) if Rc::strong_count(st) == 2
                        && (st.borrow().globals.iter()).any(|h| matches!(h, Value::Codeunit(n) if Rc::ptr_eq(n, rc)))
                        && self.tableno_held_store(site, owner, g, st))
            })
    }

    /// Whether `rc` is a store the cells measure, each fact one the cells have (ClearAllTempStoreTableNoStore.al "CTO TN
    /// Store" :40-55, TableNoNested.al "CTN Store" :83-95, TableNoChain.al "CTN Chain Store" :92-101, ClearAllTableNoStoreKinds.al
    /// "CGK ... Store"): a plain codeunit with a TableNo, no Subtype, no manual subscriber and no interface, whose globals
    /// besides `Rec` are of the kinds of [`Session::tableno_global`] and at least one is a temporary record (any number of
    /// tables: the cells hold one or two, a temporary record is one shape wherever it stands). `copies` is how many copies
    /// of its globals the running `ClearAll()` holds.
    fn tableno_store(&self, site: &ClearAllSite<'_>, rc: &Rc<RefCell<Instance>>, copies: usize) -> Result<(), String> {
        let tree = Tree { root: rc, copies };
        let object = rc.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let inst = rc.borrow();
        let mut temps = 0;
        for ((i, g), v) in o.globals.iter().enumerate().zip(&inst.globals) {
            if matches!(g.ty, RtType::Record(_, true)) {
                temps += 1;
            }
            if o.rec_slot != Some(i) {
                self.tableno_global(site, g, v, tree)
                    .map_err(|why| format!("global \"{}\" of \"{}\": {why}", g.name, o.name))?;
            }
        }
        let facts = [
            (self.plain_codeunit(object), "it is a SingleInstance codeunit"),
            (o.rec_slot.is_some(), "it has no TableNo"),
            (self.declared_subtype(object).is_none(), "it has a Subtype"),
            (
                !self.engine.object_facts[object].manual_subscriber,
                "it is a Manual subscriber",
            ),
            (self.implements_no_interface(object), "it implements an interface"),
            (temps >= 1, "it has no temporary record"),
        ];
        match facts.iter().find(|(ok, _)| !ok) {
            Some((_, why)) => Err(format!(
                "the store \"{}\" is no store the corpus measures: {why}",
                o.name
            )),
            None => Ok(()),
        }
    }

    /// Whether global `g` holding `v`, of the store or of a codeunit it holds, is of a kind the corpus measures reset in
    /// place with the instance, each by the file that pins its kind (the reset is the same transfer for every kind):
    /// - a Record, temporary or not, in any state (ClearSharedCodeunitStoreShapes.al header :34-37; ClearAllTableNoStoreKinds.al
    ///   `Scalar_*` "Rd" and "Ins": a record that read or inserted a row loses filter and buffer, the database row stays);
    /// - a scalar of [`scalar_kind`], and a Label whatever its MaxLength (ClearSharedCodeunitGlobalKinds.al "CKK Store"
    ///   :107-122, WhseTree.al "CWT Reg" :1051-1054, `Scalar_*` "lbl=kept lblmax=4");
    /// - a List of [`list_element`], an array of [`array_dims_element`] (`Lists_*`, `Arrays_*`);
    /// - a Dialog, opened or not (`Dialog_*`: closed afterwards);
    /// - a codeunit that [`Session::tableno_nested`] accepts.
    fn tableno_global(
        &self,
        site: &ClearAllSite<'_>,
        g: &al_ir::Slot,
        v: &Value,
        tree: Tree<'_>,
    ) -> Result<(), String> {
        let kind = |ok: bool, what: &str| {
            if ok {
                Ok(())
            } else {
                Err(format!("{what} is a kind the corpus does not pin"))
            }
        };
        if g.label {
            return Ok(());
        }
        match (&g.ty, v) {
            (RtType::Record(..), _) => Ok(()),
            (RtType::Codeunit(_), Value::Codeunit(n)) => self.tableno_nested(site, n, tree),
            (RtType::List(e), _) => kind(list_element(e), &format!("a List of {}", e.describe())),
            (RtType::Dictionary(k, v), _) => kind(
                reset_dictionary(k, v),
                &format!("a Dictionary of [{}, {}]", k.describe(), v.describe()),
            ),
            (RtType::Array(d, e), _) => kind(
                array_dims_element(d.len(), e),
                &format!("an array of {} dimensions of {}", d.len(), e.describe()),
            ),
            (RtType::Library(LibraryKind::Dialog), _) => Ok(()),
            (t, _) => kind(scalar_kind(t), &t.describe()),
        }
    }

    /// Whether codeunit instance `n`, a global of the store or of a codeunit it holds, is one the cells measure:
    /// - a plain codeunit held by that global alone (or, not a Manual one, by several variables inside the store: [`Session::diamond`]), not
    ///   SingleInstance, no Subtype, with or without a TableNo ("CTO Leaf",
    ///   TableNoStore.al :27-37; "CTN Check" :28-35; "CTN Chain Outer" holding "CTN Chain Inner", TableNoChain.al :59-70),
    ///   with or without EventSubscriberInstance = Manual, bound by the store or not ("CGK Leaf Man", `Man_*`), and globals
    ///   of the kinds of [`Session::tableno_global`] (the nodes of ClearSharedCodeunitWhseTree.al :1023-1056);
    /// - the same, Manual and bound, with one more holder outside, the test's alias (`Man_AliasBoundByTest_ClearAll`);
    /// - a SingleInstance codeunit, kept as it is ("CGK Leaf SI", `Si_*`), whose globals are those of [`Session::si_global`].
    ///
    /// `tree` says where the store is and how many copies of its globals the running `ClearAll()` holds; the holders of `n`
    /// are counted by walking the tree: one variable inside it (more only for the diamond), and outside it at most the test's alias of a bound Manual one.
    fn tableno_nested(&self, site: &ClearAllSite<'_>, n: &Rc<RefCell<Instance>>, tree: Tree<'_>) -> Result<(), String> {
        let object = n.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let inst = n.borrow();
        let name = &o.name;
        let single = self.engine.object_facts[object].single_instance;
        if !self.implements_no_interface(object) {
            return Err(format!(
                "the nested codeunit \"{name}\" implements an interface (no cell measures it)"
            ));
        }
        if single {
            if o.kind != al_ir::ObjKind::Codeunit || self.declared_subtype(object).is_some() {
                return Err(format!("the nested object \"{name}\" is no codeunit without a Subtype"));
            }
            // The instance of a SingleInstance codeunit holds no globals (its state is the session's): read the declared ones.
            return match o.globals.iter().find(|g| !self.si_global(g)) {
                Some(g) => Err(format!(
                    "the nested SingleInstance codeunit \"{name}\" has global \"{}\", which is no record, scalar, Label, List of Integer or Text, Dictionary of [Integer, Integer], [Integer, Text], [Text, Integer], [Text, Decimal], [Text, Text] or [Text, Guid], or unbound Manual codeunit of such kinds",
                    g.name
                )),
                None => Ok(()),
            };
        }
        // Where the holders are: inside the store's tree (its globals and those of the codeunits it reaches), the owner's own
        // variable with its `ClearAll` copy (`Man_OwnerAlias_*`), the copy of the store's own globals when `ClearAll()`
        // runs in the store (direct children only), and outside, a variable of the test.
        let aliases = owner_aliases(site, n, tree.copies);
        let (inside, direct) = holders_inside(tree.root, n);
        let copied = if tree.copies == 1 { direct } else { 0 };
        let outside = Rc::strong_count(n).saturating_sub(inside + copied + 2 * aliases);
        let manual_bound = self.engine.object_facts[object].manual_subscriber && self.is_bound(n);
        if inside != 1 {
            self.diamond(n, inside)?;
        }
        if !(aliases == 0 && (outside == 0 || outside == 1 && manual_bound)
            || aliases == 1 && outside == 0 && manual_bound)
        {
            return Err(format!(
                "another variable shares the nested codeunit \"{name}\" ({outside} outside the store)"
            ));
        }
        if !self.plain_codeunit(object) || self.declared_subtype(object).is_some() {
            return Err(format!("the nested object \"{name}\" is no codeunit without a Subtype"));
        }
        for ((i, g), v) in o.globals.iter().enumerate().zip(&inst.globals) {
            if o.rec_slot != Some(i) {
                self.tableno_global(site, g, v, tree)
                    .map_err(|why| format!("global \"{}\" of \"{name}\": {why}", g.name))?;
            }
        }
        Ok(())
    }

    /// Whether global `g` of a SingleInstance codeunit the store holds is one the cells measure kept as it is
    /// (ClearAllTableNoStoreKinds.al `Si_*`, ClearAllTableNoStoreDiamond.al `Lece*`): a record, a scalar, a Label, a List or
    /// Dictionary of [`si_container`], or an unbound Manual codeunit whose globals are records, scalars, Labels or a RecordID
    /// (`LeceDirect_*`, `LeceDeep_*`).
    fn si_global(&self, g: &al_ir::Slot) -> bool {
        // A Manual codeunit, by the kinds of its globals (never their count); bound keeps main's answer: the SingleInstance
        // codeunit's own instance holds no state, so the binding is read from the session.
        let element = |object: u32| {
            let object = object as usize;
            let o = &self.engine.program.objects[object];
            self.engine.object_facts[object].manual_subscriber
                && self.plain_codeunit(object)
                && self.declared_subtype(object).is_none()
                && self.implements_no_interface(object)
                && !self.is_bound_object(object)
                && o.globals
                    .iter()
                    .all(|g| kept_kind(g) || matches!(g.ty, RtType::Library(LibraryKind::RecordId)))
        };
        kept_kind(g) || si_container(&g.ty) || matches!(g.ty, RtType::Codeunit(c) if element(c))
    }

    /// Whether the plain codeunit `n`, held by `inside` (more than one) variables of the store tree, is the diamond of
    /// ClearAllTableNoStoreDiamond.al `Diamond_M1..M4_*` (corpus PR 2345; 27.5, 28.5, 29.0): one codeunit "CGD X" with an
    /// Integer, a temporary record and a SingleInstance codeunit, held by two variables inside the store (the store's own
    /// global and a nested codeunit's, or two nested codeunits'), as one instance or as two. ClearAll in the owner and in
    /// the store resets every holder the same way and keeps the sharing. Not measured: a Manual subscriber held twice, a Dialog,
    /// List, array or codeunit other than SingleInstance inside the diamond's codeunit.
    fn diamond(&self, n: &Rc<RefCell<Instance>>, inside: usize) -> Result<(), String> {
        let object = n.borrow().object as usize;
        let name = &self.engine.program.objects[object].name;
        let refuse = |what: &str| {
            Err(format!(
                "the nested codeunit \"{name}\" is held by {inside} variables inside the store: {what}"
            ))
        };
        if self.engine.object_facts[object].manual_subscriber {
            return refuse("a Manual subscriber (no cell measures it)");
        }
        let single = |g: &al_ir::Slot| matches!(g.ty, RtType::Codeunit(c) if self.engine.object_facts[c as usize].single_instance);
        match self.engine.program.objects[object]
            .globals
            .iter()
            .find(|g| !(kept_kind(g) || single(g)))
        {
            Some(g) => refuse(&format!(
                "global \"{}\" is no record, scalar or SingleInstance codeunit (no cell measures it)",
                g.name
            )),
            None => Ok(()),
        }
    }
}

/// Whether global `g` is a Label, a record or a scalar: the kinds the cells measure reset (or kept) with the codeunit that holds them.
fn kept_kind(g: &al_ir::Slot) -> bool {
    g.label || matches!(g.ty, RtType::Record(..)) || scalar_kind(&g.ty)
}

/// The store of a walk and how many copies of its globals the running `ClearAll()` holds (0 when the owner runs it, 1 when
/// it runs in the store itself).
#[derive(Clone, Copy)]
struct Tree<'a> {
    root: &'a Rc<RefCell<Instance>>,
    copies: usize,
}

/// How many globals of the store `root` and of the codeunits it reaches hold instance `n`, and how many of them are the
/// store's own (the ones `ClearAll()` copies when it runs in the store).
fn holders_inside(root: &Rc<RefCell<Instance>>, n: &Rc<RefCell<Instance>>) -> (usize, usize) {
    let (mut total, mut direct) = (0, 0);
    let mut seen = vec![Rc::as_ptr(root)];
    let mut todo = vec![root.clone()];
    while let Some(node) = todo.pop() {
        for g in &node.borrow().globals {
            let Value::Codeunit(c) = g else { continue };
            if Rc::ptr_eq(c, n) {
                total += 1;
                direct += usize::from(Rc::ptr_eq(&node, root));
            }
            if !seen.contains(&Rc::as_ptr(c)) {
                seen.push(Rc::as_ptr(c));
                todo.push(c.clone());
            }
        }
    }
    (total, direct)
}

/// How many globals of the owner (`site.globals`, the copy `ClearAll()` takes) hold instance `n`, when the owner holds the
/// store itself (`copies` 0). When `ClearAll()` runs in the store (`copies` 1), those globals are the store's own, which
/// `copies` counts already: none.
fn owner_aliases(site: &ClearAllSite<'_>, n: &Rc<RefCell<Instance>>, copies: usize) -> usize {
    if copies != 0 {
        return 0;
    }
    (site.globals.iter())
        .filter(|g| matches!(g, Value::Codeunit(c) if Rc::ptr_eq(c, n)))
        .count()
}

/// Whether `t` is a List or Dictionary global that a SingleInstance codeunit keeps through `ClearAll()` of a holder, each by a
/// cell that measures a SingleInstance codeunit (or a codeunit only it holds) keeping that value (27.5, 28.5, 29.0, the same):
/// - List of Integer: ClearSharedCodeunitSelfTreeKinds.al "CSK A Setup" `LI` :1062 (corpus PR 1673, "The SingleInstance Setup
///   keeps every value", header :28); List of Text and Dictionary of [Text, Integer]: ClearSharedCodeunitSiInSi.al "CSS a L0"
///   `L` :27, `D` :28 (corpus PR 1606, header :9-10); Dictionary of [Integer, Text]: "CSK A Setup" `DI` :1063;
/// - Dictionary of [Text, Integer], [Text, Decimal], [Text, Text] and [Text, Guid]: ClearSharedCodeunitSaleTree.al "CSB Sess"
///   `IntMap`, `DecMap`, `TxtMap`, `GuidMap` :334-337 (corpus PR 1789, header :20);
/// - Dictionary of [Integer, Integer]: the step of "CSB TaskMgr" `Map` :203, a codeunit only the session holds, which keeps its
///   state (header :20-21), composed with the SingleInstance codeunit keeping its globals above.
fn si_container(t: &RtType) -> bool {
    match t {
        RtType::List(e) => matches!(**e, RtType::Integer | RtType::Text(_)),
        RtType::Dictionary(k, v) => matches!(
            (&**k, &**v),
            (RtType::Integer, RtType::Integer | RtType::Text(_))
                | (
                    RtType::Text(_),
                    RtType::Integer | RtType::Decimal | RtType::Text(_) | RtType::Guid
                )
        ),
        _ => false,
    }
}

/// Whether `t` is the element of a List the cells reset: ClearAllTableNoStoreKinds.al `Lists_*` (Integer, Text, Code[20],
/// Decimal, Date, Guid, Boolean, BigInteger, Enum, DateTime, Time, Duration, Char).
fn list_element(t: &RtType) -> bool {
    matches!(
        t,
        RtType::Integer
            | RtType::Text(_)
            | RtType::Code(_)
            | RtType::Decimal
            | RtType::Date
            | RtType::Guid
            | RtType::Boolean
            | RtType::BigInteger
            | RtType::Enum(_)
            | RtType::DateTime
            | RtType::Time
            | RtType::Duration
            | RtType::Char
    )
}

/// Whether `[k, v]` is a Dictionary the cells reset to an empty one, as a global of the store or of a plain codeunit it holds
/// (corpus PR 2401, open, head 9a3e70ef7: ClearAllSharedDictInt.al :325-906, "CSL DI Nest" and "CSL DI Store", Dictionary of
/// [Integer, Integer]; ClearAllSharedDictText.al :325-906, "CSL DT Nest" and "CSL DT Store", Dictionary of [Text, Text]; both
/// files the same cells `Own_*`, `OwnVar_*`, `Nest_*`, `Both_*`, `None_*`, `TestGlobal_*`; 27.5, 28.5, 29.0, the same;
/// assumption `ClearAllTableNoTempStore`), whether a SingleInstance codeunit shares it ([`si_container`]) or not. Every other
/// Dictionary keeps main's refusal.
fn reset_dictionary(k: &RtType, v: &RtType) -> bool {
    matches!(
        (k, v),
        (RtType::Integer, RtType::Integer) | (RtType::Text(_), RtType::Text(_))
    )
}

/// Whether an array of `dims` dimensions of `t` is one the cells reset: ClearAllTableNoStoreKinds.al `Arrays_*` (one
/// dimension of Integer, Text, Code[20], Decimal, Date, Boolean, Enum, Guid, DateTime, Option or BigInteger; two of Integer).
fn array_dims_element(dims: usize, t: &RtType) -> bool {
    match dims {
        1 => matches!(
            t,
            RtType::Integer
                | RtType::Text(_)
                | RtType::Code(_)
                | RtType::Decimal
                | RtType::Date
                | RtType::Boolean
                | RtType::Enum(_)
                | RtType::Guid
                | RtType::DateTime
                | RtType::Option(_)
                | RtType::BigInteger
        ),
        2 => matches!(t, RtType::Integer),
        _ => false,
    }
}
