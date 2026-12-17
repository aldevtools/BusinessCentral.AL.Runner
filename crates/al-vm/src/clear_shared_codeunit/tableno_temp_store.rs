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
    ///   besides `Rec` are: temporary records of one table (at least one), records that are not temporary that read and wrote
    ///   no row, codeunits ([`Session::tableno_nested`]), Integers, Booleans, Decimals, Codes and `Label 'text'`.
    pub(super) fn tableno_temp_store(&self, owner: usize, rc: &Rc<RefCell<Instance>>) -> bool {
        let object = rc.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let inst = rc.borrow();
        let globals = &inst.globals;
        let mut temp_table = None;
        let mut temps = 0;
        let kinds = (o.globals.iter().enumerate().zip(globals)).all(|((i, g), v)| {
            if o.rec_slot == Some(i) {
                return true;
            }
            if g.plain_label {
                return true;
            }
            if g.label {
                return false;
            }
            match (&g.ty, v) {
                (RtType::Record(t, true), _) => {
                    temps += 1;
                    *temp_table.get_or_insert(*t) == *t
                }
                (RtType::Record(_, false), Value::Record(r)) => no_row_read(r),
                (RtType::Codeunit(_), Value::Codeunit(n)) => self.tableno_nested(n),
                (RtType::Integer | RtType::Boolean | RtType::Decimal | RtType::Code(_), _) => true,
                _ => false,
            }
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

    /// Whether codeunit instance `n`, a global of the store or of a codeunit it holds, is one the cells measure: held by
    /// that global alone, not SingleInstance, no Subtype, and either with no TableNo and Integers only ("CTO Leaf",
    /// TableNoStore.al :27-37), or with a TableNo and Integers, Texts and codeunits of this kind ("CTN Check" :28-35, "CTN
    /// Chain Outer" holding "CTN Chain Inner", TableNoChain.al :59-70).
    fn tableno_nested(&self, n: &Rc<RefCell<Instance>>) -> bool {
        let object = n.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let table_no = o.rec_slot.is_some();
        let inst = n.borrow();
        let globals = &inst.globals;
        Rc::strong_count(n) == 1
            && self.plain_codeunit(object)
            && self.declared_subtype(object).is_none()
            && (o.globals.iter().enumerate().zip(globals)).all(|((i, g), v)| {
                if o.rec_slot == Some(i) {
                    return true;
                }
                match (&g.ty, v) {
                    _ if g.label => false,
                    (RtType::Integer, _) => true,
                    (RtType::Text(_), _) => table_no,
                    (RtType::Codeunit(_), Value::Codeunit(m)) => table_no && self.tableno_nested(m),
                    _ => false,
                }
            })
    }
}
