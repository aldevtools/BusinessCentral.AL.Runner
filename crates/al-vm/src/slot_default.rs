//! The value a variable starts with, from its slot (al-ir `Slot`): the default of its type, and for a record declared with
//! `[SecurityFiltering(x)]` that value. Every place that makes a routine's locals or an object's globals, or sets them back
//! (`ClearAll`, and `Clear` of a record for its table's globals), goes through here.
//!
//! The value a routine's local or an object's global starts with, and gets again from `ClearAll`: the
//! default of its type, and for a record declared with `[SecurityFiltering(x)]` (al-ir
//! `Slot::security_filtering`) that value, kept in `RecordState::declared_security_filtering` for
//! `Clear`. Entry points: `slot_default`, `slot_defaults`.

use super::*;

impl Session {
    /// The initial value of slot `s`. A record declared with `[SecurityFiltering(x)]` starts with x
    /// (al-language/reports/runtime/ACAttributes.al:176-179; a codeunit's global: :432, :451-458) and keeps x as the value
    /// `Clear` sets back (`clear_record`). A plain record starts Validated (`default_value`). ClearAll gives a codeunit's
    /// globals these values again (:436-438, :471-479), and a table's, a page's and a report's
    /// (al-language/reports/runtime/SFSecurityFilteringFlow.al:406-424).
    pub fn slot_default(&mut self, s: &al_ir::Slot) -> Value {
        let v = self.default_value(&s.ty);
        if s.security_filtering_not_kept {
            for_each_record(&v, |r| r.security_filtering_not_measured());
            return v;
        }
        let Some(x) = s.security_filtering else {
            return v;
        };
        // Every element of an array of records declared with the attribute starts with x and keeps it as the value Clear of
        // the element and of the array sets back (al-language/reports/runtime/SFSecurityFilteringFlow.al:429-459).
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
        fresh.iter().for_each(|v| self.note_cleared_reports(v));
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
