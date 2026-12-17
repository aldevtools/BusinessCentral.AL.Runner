//! The cell of `ClearAll()` over a store with a TableNo that nothing else holds and whose temporary records hold rows
//! ([`super::Holding::Written`]; assumption clear-all-tableno-temp-store, corpus PR 2018, merged, pin pending,
//! tests/al-language/codeunits/clear-instance/ClearAllTempStoreTableNoStore.al, ...TableNoNested.al, ...TableNoChain.al).
//! The probe's model of Microsoft's "Gen. Jnl.-Post Line" held by "Sales-Post" and "Purch.-Post". BC resets the instance in
//! place: the rows of its temporary records stay, every global goes back to its declared value (a Label keeps its text).
//! [`Session::tableno_temp_store`] is the one place that says which stores and owners the cells measure.
//!
//! Entry point: `Session::tableno_temp_store` (from `Session::clear_all_in_place`).

use super::*;

impl Session {
    /// Whether `ClearAll()` in `owner` resets store instance `rc`, which nothing else holds and whose temporary records
    /// hold rows, in place (the caller checked: not shared, not bound, no routine of the store runs, rows held). Each
    /// fact is one the cells have (ClearAllTempStoreTableNoStore.al "CTO TN Store" :40-55, TableNoNested.al "CTN Store"
    /// :83-95, TableNoChain.al "CTN Chain Store" :92-101):
    /// - the owner is a codeunit with a TableNo ("CTO TN Reg Owner") or with none ("CTO Plain Reg Owner"), not
    ///   SingleInstance, no Subtype ([`Session::owner_kind`]);
    /// - the store is a plain codeunit with a TableNo, no Subtype, no manual subscriber and no interface, whose globals
    ///   besides `Rec` are of the kinds of [`Session::tableno_global`] and at least one is a temporary record (any number
    ///   of tables: the cells hold one, a temporary record is one shape wherever it stands).
    pub(super) fn tableno_temp_store(&self, owner: usize, rc: &Rc<RefCell<Instance>>) -> bool {
        let object = rc.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let inst = rc.borrow();
        let mut temps = 0;
        let kinds = (o.globals.iter().enumerate().zip(&inst.globals)).all(|((i, g), v)| {
            if matches!(g.ty, RtType::Record(_, true)) {
                temps += 1;
            }
            o.rec_slot == Some(i) || self.tableno_global(g, v)
        });
        matches!(self.owner_kind(owner), Some(Owner::TableNo | Owner::Plain))
            && self.plain_codeunit(object)
            && o.rec_slot.is_some()
            && self.declared_subtype(object).is_none()
            && !self.engine.object_facts[object].manual_subscriber
            && self.implements_no_interface(object)
            && temps >= 1
            && kinds
    }

    /// Whether global `g` holding `v`, of the store or of a codeunit it holds, is of a kind the corpus measures reset in
    /// place with the instance, each by the file that pins its kind (the reset is the same transfer for every kind):
    /// - a Record, temporary or not, in any state (ClearSharedCodeunitStoreShapes.al header :34-37: a record that is not
    ///   temporary read, wrote and inserted loses its values and filters; "CLV Inner" holds its own temporary record);
    /// - a scalar of [`scalar_kind`] and a List of Integer or Text (ClearSharedCodeunitGlobalKinds.al "CKK Store"
    ///   :107-122 and :137-138, merged corpus PR 1587; the scalars go to their defaults);
    /// - a Label, plain, Comment or Locked (ClearAllTempStoreTableNoStore.al "CTO TN Store" and ClearSharedCodeunitWhseTree.al
    ///   "CWT Reg" :1051-1054; it keeps its text);
    /// - a codeunit that [`Session::tableno_nested`] accepts.
    fn tableno_global(&self, g: &al_ir::Slot, v: &Value) -> bool {
        if g.label {
            return true;
        }
        match (&g.ty, v) {
            (RtType::Record(..), _) => true,
            (RtType::Codeunit(_), Value::Codeunit(n)) => self.tableno_nested(n),
            (RtType::List(e), _) => matches!(**e, RtType::Integer | RtType::Text(_)),
            (t, _) => scalar_kind(t),
        }
    }

    /// Whether codeunit instance `n`, a global of the store or of a codeunit it holds, is one the cells measure: held by
    /// that global alone, not SingleInstance, no Subtype, with or without a TableNo ("CTO Leaf", TableNoStore.al :27-37;
    /// "CTN Check" :28-35; "CTN Chain Outer" holding "CTN Chain Inner", TableNoChain.al :59-70), and globals of the
    /// kinds of [`Session::tableno_global`]: the nodes of ClearSharedCodeunitWhseTree.al hold those kinds
    /// (:1023-1056).
    fn tableno_nested(&self, n: &Rc<RefCell<Instance>>) -> bool {
        let object = n.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let inst = n.borrow();
        Rc::strong_count(n) == 1
            && self.plain_codeunit(object)
            && self.declared_subtype(object).is_none()
            && (o.globals.iter().enumerate().zip(&inst.globals))
                .all(|((i, g), v)| o.rec_slot == Some(i) || self.tableno_global(g, v))
    }
}
