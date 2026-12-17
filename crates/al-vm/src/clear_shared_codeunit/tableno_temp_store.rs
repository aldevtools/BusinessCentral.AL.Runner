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
            && self.tableno_store(site, rc, 0)
    }

    /// Whether `ClearAll()` at `site` runs in the store itself (the second cell of [`Session::tableno_temp_store`]); a
    /// codeunit the store holds and BindSubscription binds is reset in place and stays bound (`Man_TableNoOwner_ClearAllInStore`).
    pub(crate) fn tableno_in_store(&self, site: &ClearAllSite<'_>, owner: usize) -> bool {
        // One variable holds the store and the running call: two holders.
        self.owner_kind(owner) == Some(Owner::TableNo)
            && site.object == owner
            && Rc::strong_count(site.instance) == 2
            && self.tableno_store(site, site.instance, 1)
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
    fn tableno_store(&self, site: &ClearAllSite<'_>, rc: &Rc<RefCell<Instance>>, copies: usize) -> bool {
        let object = rc.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let inst = rc.borrow();
        let mut temps = 0;
        let kinds = (o.globals.iter().enumerate().zip(&inst.globals)).all(|((i, g), v)| {
            if matches!(g.ty, RtType::Record(_, true)) {
                temps += 1;
            }
            o.rec_slot == Some(i) || self.tableno_global(site, g, v, copies)
        });
        self.plain_codeunit(object)
            && o.rec_slot.is_some()
            && self.declared_subtype(object).is_none()
            && !self.engine.object_facts[object].manual_subscriber
            && self.implements_no_interface(object)
            && temps >= 1
            && kinds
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
    fn tableno_global(&self, site: &ClearAllSite<'_>, g: &al_ir::Slot, v: &Value, copies: usize) -> bool {
        if g.label {
            return true;
        }
        match (&g.ty, v) {
            (RtType::Record(..), _) => true,
            (RtType::Codeunit(_), Value::Codeunit(n)) => self.tableno_nested(site, n, copies),
            (RtType::List(e), _) => list_element(e),
            (RtType::Array(d, e), _) => array_dims_element(d.len(), e),
            (RtType::Library(LibraryKind::Dialog), _) => true,
            (t, _) => scalar_kind(t),
        }
    }

    /// Whether codeunit instance `n`, a global of the store or of a codeunit it holds, is one the cells measure:
    /// - a plain codeunit held by that global alone, not SingleInstance, no Subtype, with or without a TableNo ("CTO Leaf",
    ///   TableNoStore.al :27-37; "CTN Check" :28-35; "CTN Chain Outer" holding "CTN Chain Inner", TableNoChain.al :59-70),
    ///   with or without EventSubscriberInstance = Manual, bound by the store or not ("CGK Leaf Man", `Man_*`), and globals
    ///   of the kinds of [`Session::tableno_global`] (the nodes of ClearSharedCodeunitWhseTree.al :1023-1056);
    /// - the same, Manual and bound, with one more holder outside, the test's alias (`Man_AliasBoundByTest_ClearAll`);
    /// - a SingleInstance codeunit, kept as it is ("CGK Leaf SI", `Si_*`), whose globals are records or scalars.
    ///
    /// `copies` is how many copies of the globals the running `ClearAll()` holds.
    fn tableno_nested(&self, site: &ClearAllSite<'_>, n: &Rc<RefCell<Instance>>, copies: usize) -> bool {
        let object = n.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let inst = n.borrow();
        let globals = o.globals.iter().enumerate().zip(&inst.globals);
        if self.engine.object_facts[object].single_instance {
            return o.kind == al_ir::ObjKind::Codeunit
                && self.declared_subtype(object).is_none()
                && globals
                    .into_iter()
                    .all(|((_, g), _)| matches!(g.ty, RtType::Record(..)) || scalar_kind(&g.ty));
        }
        // The owner's own variable that holds it and its `ClearAll` copy hold it twice (`Man_OwnerAlias_*`).
        let aliases = owner_aliases(site, n, copies);
        let holders = Rc::strong_count(n) - copies - 2 * aliases;
        let manual_bound = self.engine.object_facts[object].manual_subscriber && self.is_bound(n);
        (aliases == 0 && (holders == 1 || holders == 2 && manual_bound) || aliases == 1 && holders == 1 && manual_bound)
            && self.plain_codeunit(object)
            && self.declared_subtype(object).is_none()
            && globals
                .into_iter()
                .all(|((i, g), v)| o.rec_slot == Some(i) || self.tableno_global(site, g, v, copies))
    }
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
