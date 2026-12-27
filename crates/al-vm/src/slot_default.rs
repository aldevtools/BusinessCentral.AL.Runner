//! The value a variable starts with, from its slot (al-ir `Slot`): the default of its type, and for a record declared with
//! `[SecurityFiltering(x)]` that value. Every place that makes a routine's locals or an object's globals, or sets them back
//! (`ClearAll`, and `Clear` of a record for its table's globals), goes through here.
//!
//! The value a routine's local or an object's global starts with, and gets again from `ClearAll`: the
//! default of its type, and for a record declared with `[SecurityFiltering(x)]` (al-ir
//! `Slot::security_filtering`) that value, kept in `RecordState::declared_security_filtering` for
//! `Clear`. Entry points: `slot_default`, `slot_defaults`, `default_value` (the default of a type, with the elements of an
//! array).

use super::*;

impl Session {
    /// The initial value of a slot of type `t`.
    pub fn default_value(&mut self, t: &RtType) -> Value {
        match t {
            RtType::Record(table, temporary) => {
                // A table declared `TableType = Temporary` is temporary for every variable
                // (corpus record 60198 TempOnly_IsTemporary_AlwaysTrue).
                let temporary = *temporary || self.engine.object_facts[*table as usize].temporary();
                Value::Record(Rc::new(RefCell::new(self.fresh_record(*table, temporary))))
            }
            // Each element of an array is a variable of its own: an array of records holds records, not
            // nulls (Tests-ERM "Discount Setup Notifications": `A: array[2] of Record "General Posting Setup"`).
            RtType::Array(dims, el) => {
                let n = dims.iter().map(|d| *d as usize).product();
                // An element that is a plain value (no shared state behind it) is built once and copied.
                let mut cells: Vec<Value> = if plain_default(el) {
                    vec![Value::default_for(el); n]
                } else {
                    (0..n).map(|_| self.default_value(el)).collect()
                };
                al_builtins::xml::share_array_elements(&mut cells);
                for c in &cells {
                    if let Value::Record(rc) = c {
                        rc.borrow_mut().array_element = true;
                    }
                }
                // The elements of an array of temporary records share one temporary table: Inventory Profile
                // Offsetting keeps demand and supply in `InventoryProfile: array[2] of Record "Inventory Profile"
                // temporary`, fills element 1 and plans with element 2 (Base Application, Microsoft's Tests-SCM-Planning
                // need it). Not pinned by a corpus test (assumption temporary-record-array-shares-table).
                if let Some(Value::Record(first)) = cells.first() {
                    if let Some(id) = first.borrow().temp_id.clone() {
                        for c in cells.iter().skip(1) {
                            if let Value::Record(rc) = c {
                                rc.borrow_mut().temp_id = Some(id.clone());
                            }
                        }
                        // corpus:"LT Rec Temp Array Elements"/P174_NonTempArray_SharesDatabaseTable, P174_Array_ThirdElement_SharesToo.
                    }
                }
                Value::Array(Rc::new(RefCell::new(cells)))
            }
            other => Value::default_for(other),
        }
    }

    /// The initial value of slot `s`. A record declared with `[SecurityFiltering(x)]` starts with x
    /// (corpus:"LT AC Attributes"/AC_Attr_SecurityFiltering_Variable; a codeunit's global: corpus:"LT AC Attributes"/PX_Attr_SecurityFiltering_Global, corpus:"LT PX SecFilter Holder"/GlobalFiltering) and keeps x as the value
    /// `Clear` sets back (`clear_record`). A plain record starts Validated (`default_value`). ClearAll gives a codeunit's
    /// globals these values again (corpus:"LT AC Attributes"/PX_Attr_SecurityFiltering_Global, corpus:"LT PX SecFilter Holder"/ClearAllThenRead), and a table's, a page's and a report's
    /// (corpus:"LT SF Flow"/SF_ObjectGlobals).
    pub fn slot_default(&mut self, s: &al_ir::Slot) -> Value {
        let v = self.default_value(&s.ty);
        if let Value::Query(q) = &v {
            q.borrow_mut().plain_variable = !s.security_filtering_not_kept;
        }
        if s.security_filtering_not_kept {
            for_each_record(&v, |r| r.security_filtering_not_measured());
            return v;
        }
        let Some(x) = s.security_filtering else {
            return v;
        };
        // Every element of an array of records declared with the attribute starts with x and keeps it as the value Clear of
        // the element and of the array sets back (corpus:"LT SF Flow"/SF_ArrayAndTemporaryVariable).
        let in_array = matches!(v, Value::Array(_));
        for_each_record(&v, |r| {
            r.security_filtering = x;
            r.declared_security_filtering = x;
            r.security_filtering_array = in_array;
        });
        v
    }

    /// The initial values of `slots`, in order.
    pub(crate) fn slot_defaults(&mut self, slots: &[al_ir::Slot]) -> Vec<Value> {
        slots.iter().map(|s| self.slot_default(s)).collect()
    }

    /// The values `ClearAll` leaves in `slots`: the initial values, with each XmlNode marked as cleared, as `Clear` leaves
    /// it (al-builtins `xml/emptied.rs`; a cleared XmlNode answers fewer members than a never-assigned one).
    pub(crate) fn cleared_slot_defaults(&mut self, slots: &[al_ir::Slot]) -> Vec<Value> {
        let fresh = self.slot_defaults(slots);
        fresh.iter().for_each(al_builtins::xml::mark_cleared);
        fresh
    }
}

/// Calls `f` on the record `v` holds, or on every record element of the array `v` holds.
fn for_each_record(v: &Value, mut f: impl FnMut(&mut RecordState)) {
    match v {
        Value::Array(a) => a.borrow().iter().for_each(|e| {
            if let Value::Record(r) = e {
                f(&mut r.borrow_mut());
            }
        }),
        Value::Record(r) => f(&mut r.borrow_mut()),
        _ => {}
    }
}

/// Whether the default value of a variable of this type holds no state of its own, so copies of one default are as good as
/// separate defaults.
pub(crate) fn plain_default(t: &RtType) -> bool {
    matches!(
        t,
        RtType::Boolean
            | RtType::Integer
            | RtType::BigInteger
            | RtType::Decimal
            | RtType::Byte
            | RtType::Char
            | RtType::Text(_)
            | RtType::Code(_)
            | RtType::Date
            | RtType::Time
            | RtType::DateTime
            | RtType::Duration
            | RtType::Guid
            | RtType::DateFormula
            | RtType::Option(_)
            | RtType::Enum(_)
            | RtType::Variant
    )
}
